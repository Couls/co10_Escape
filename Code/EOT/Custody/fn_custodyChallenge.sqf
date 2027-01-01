/* A guard stops a player before anybody shoots. Raising the hands leads to an ID check, standing still to
   an arrest, and running to a warning shot and then to real ones. Nobody is frozen in place. Server only. */

// --- Rule without side effects ---
// Phases: DEMAND, LAST_WARNING, REFUSED, and the ends COMPLIED, BOLTED and ARMED
EOT_fnc_nextChallengePhase = {
	params ["_phase", "_elapsed", "_isComplying", "_hasBolted", "_isArmed"];
	switch (true) do {
		case (_isArmed): {"ARMED"};
		case (_hasBolted): {"BOLTED"};
		case (_isComplying): {"COMPLIED"};
		case (_elapsed >= EOT_warningTime + EOT_refusalTime): {"REFUSED"};
		case (_elapsed >= EOT_warningTime): {"LAST_WARNING"};
		default {_phase};
	}
};

EOT_fnc_startChallenge = {
	params ["_guard", "_player"];
	private _state = [_player] call EOT_fnc_playerState;
	if (count (_state get "challenge") > 0 || {_guard getVariable ["EOT_isHeld", false]}) exitWith {};
	private _isInVehicle = !isNull objectParent _player;
	_state set ["challenge", createHashMapFromArray [
		["guard", _guard],
		["phase", "DEMAND"],
		// He can only raise his hands outside, and getting out takes a moment
		["startedAt", time + ([0, EOT_dismountTime] select _isInVehicle)],
		["position", getPosATL _player],
		["seenAt", time]
	]];
	[_guard, true] call EOT_fnc_holdGuard;
	[_guard, _player] remoteExec ["doWatch", _guard];
	_player setVariable ["EOT_isChallenged", true, true];
	private _demand = ["Halt! Hands up, and show me your papers!", "Keep your hands up! Don't move!"] select (_state get "isSurrendering");
	if (_isInVehicle) then {
		_demand = "Halt! Stop the engine, get out, and hands up!";
	};
	[_player, _guard, _demand, true] call EOT_fnc_sayToPlayer;
};

EOT_fnc_endChallenge = {
	params ["_player", ["_isGuardReleased", true]];
	private _state = [_player] call EOT_fnc_playerState;
	private _guard = (_state get "challenge") getOrDefault ["guard", objNull];
	_state set ["challenge", createHashMap];
	_player setVariable ["EOT_isChallenged", false, true];
	if (_isGuardReleased) then {
		[_guard, false] call EOT_fnc_holdGuard;
	};
};

EOT_fnc_updateChallenge = {
	params ["_player", "_state"];
	private _challenge = _state get "challenge";
	private _guard = _challenge get "guard";
	if ([_guard, _player] call EOT_fnc_hasSightline) then {
		_challenge set ["seenAt", time];
	};
	private _isOver = !alive _guard || {lifeState _guard == "INCAPACITATED"} || {(time - (_challenge get "seenAt")) > 5};
	if (_isOver) exitWith {
		[_player] call EOT_fnc_endChallenge;
	};

	private _vehicle = vehicle _player;
	private _hasBolted = (_player distance (_challenge get "position")) > EOT_boltDistance && {(_guard distance _player) > EOT_arrestDistance};
	private _isComplying = _state get "isSurrendering" && {abs speed _vehicle < 3};
	// A rifle on the back of somebody with raised hands is no threat. It is taken from him at the arrest
	private _isArmed = !(_state get "isSurrendering") && {[_player] call EOT_fnc_hasVisibleWeapon};
	private _phase = _challenge get "phase";
	private _nextPhase = [_phase, time - (_challenge get "startedAt"), _isComplying, _hasBolted, _isArmed] call EOT_fnc_nextChallengePhase;
	_challenge set ["phase", _nextPhase];
	private _hasChanged = _nextPhase != _phase;

	switch (_nextPhase) do {
		case "ARMED": {
			[_player, _guard, "He has a gun!", true] call EOT_fnc_sayToPlayer;
			_state set ["hostileUntil", time + EOT_hostileTime];
			[_player] call EOT_fnc_endChallenge;
		};
		case "BOLTED": {
			[_player, _guard] spawn EOT_fnc_startRunner;
			[_player, false] call EOT_fnc_endChallenge;
		};
		case "LAST_WARNING": {
			if (_hasChanged) then {
				[_player, _guard, "Last warning! Hands up, now!", true] call EOT_fnc_sayToPlayer;
			};
		};
		case "REFUSED": {
			if (_hasChanged) then {
				[_player, _guard, "You are coming with me."] call EOT_fnc_sayToPlayer;
				private _place = [[getPosATL _player] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
				["LOCAL", _guard, format ["Somebody refuses an ID check %1. Arresting him.", _place]] call EOT_fnc_transmit;
			};
			if ([_guard, _player] call EOT_fnc_approachPlayer) then {
				[_player, false] call EOT_fnc_endChallenge;
				[_player, _guard, "refused an ID check"] call EOT_fnc_arrest;
			};
		};
		case "COMPLIED": {
			if ([_guard, _player] call EOT_fnc_approachPlayer) then {
				[_player, false] call EOT_fnc_endChallenge;
				[_player, _guard] call EOT_fnc_startIdCheck;
			};
		};
	};
};

// The guard walks over. Returns true once he is close enough to lay hands on the player
EOT_fnc_approachPlayer = {
	params ["_guard", "_player"];
	if ((_guard distance _player) <= EOT_arrestDistance) exitWith {
		[_guard] remoteExec ["doStop", _guard];
		true
	};
	[_guard, getPosATL _player] remoteExec ["doMove", _guard];
	false
};

/* Somebody ran from a guard. One shot into the air, then real ones, and a report with his clothes, the
   rounded place and his heading. */
EOT_fnc_startRunner = {
	params ["_player", "_guard"];
	private _state = [_player] call EOT_fnc_playerState;
	_state set ["isSurrendering", false];
	[_player, _guard, "Runner! Stop or I shoot!", true] call EOT_fnc_sayToPlayer;
	private _look = [_player] call EOT_fnc_readLook;
	[[_guard] call EOT_fnc_postOf, _look] call EOT_fnc_tellPost;
	[_guard] remoteExec ["EOT_fnc_fireWarningShot", _guard];
	sleep 2;
	_state set ["hostileUntil", time + EOT_hostileTime];
	[_guard, false] call EOT_fnc_holdGuard;

	private _position = [getPosATL _player] call EOT_fnc_quantizePosition;
	private _heading = [getDir vehicle _player] call EOT_fnc_quantizeHeading;
	private _place = [_position] call EOT_fnc_describePlace;
	private _text = format ["Runner %1: %2, heading %3.", _place, [_player] call EOT_fnc_describePerson, [_heading] call EOT_fnc_compassName];
	["LOCAL", _guard, _text, createHashMapFromArray [
		["position", _position],
		["heading", _heading],
		["look", _look],
		["onSent", {
			params ["_transmission"];
			private _details = createHashMapFromArray [["look", _transmission get "look"], ["side", _transmission get "side"]];
			["RUNNER", _transmission get "position", _transmission get "heading", EOT_runnerRadius # 0, EOT_runnerLifetime, _details] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
	[_guard, _player, "ran from a checkpoint"] call EOT_fnc_reportVehicle;
};

EOT_fnc_fireWarningShot = {
	params ["_guard"];
	if (!local _guard || {primaryWeapon _guard == ""}) exitWith {};
	_guard doWatch ((getPosATL _guard) vectorAdd [0, 0, 60]);
	sleep 0.8;
	private _weapon = primaryWeapon _guard;
	_guard forceWeaponFire [_weapon, (getArray (configFile >> "CfgWeapons" >> _weapon >> "modes")) param [0, "Single"]];
	sleep 0.5;
	_guard doWatch objNull;
};

// --- Raising and lowering the hands ---
EOT_fnc_requestHands = {
	params [["_player", objNull, [objNull]], ["_areRaised", false, [false]]];
	if !([_player, "hands", 0.5] call EOT_fnc_acceptRequest) exitWith {};
	if ([_player] call EOT_fnc_isDown || {(_player getVariable ["EOT_custody", ""]) != ""}) exitWith {};
	if (_areRaised && {!isNull objectParent _player}) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	if (_areRaised isEqualTo (_state get "isSurrendering")) exitWith {};
	_state set ["isSurrendering", _areRaised];
	[_player, ["HANDS_DOWN", "HANDS_UP"] select _areRaised] call EOT_fnc_callOutSeen;
};

// Without a challenge, the closest guard who sees the raised hands comes over
EOT_fnc_answerSurrender = {
	params ["_player", "_state"];
	private _guards = ([_player, EOT_guardSight] call EOT_fnc_findGuards) select {
		[_x, _player] call EOT_fnc_canSee
	};
	if (_guards isEqualTo []) exitWith {};
	[_guards # 0, _player] call EOT_fnc_startChallenge;
};
