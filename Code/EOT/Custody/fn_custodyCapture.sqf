/* Players who are down may be taken prisoner. Whoever can still fight comes first: a guard only goes to
   somebody on the ground once his side has seen no other player for a while. He gets him on his feet and
   arrests him, and from there on it is the usual custody. Server only. */

// --- Rule without side effects ---
// What the guards do about somebody who is down: WAIT, SEND, GO_ON or BREAK_OFF
EOT_fnc_judgeCapture = {
	params ["_isFighting", "_calmTime", "_hasGuard"];
	switch (true) do {
		case (_isFighting && _hasGuard): {"BREAK_OFF"};
		case (_isFighting): {"WAIT"};
		case (_hasGuard): {"GO_ON"};
		case (_calmTime >= EOT_captureCalm): {"SEND"};
		default {"WAIT"};
	}
};

// Chance decides once for each time that somebody goes down
EOT_fnc_captureOf = {
	params ["_state"];
	private _capture = _state get "capture";
	if (count _capture == 0) then {
		_capture = createHashMapFromArray [
			["isWanted", random 1 < EOT_captureChance],
			["downAt", time],
			["calmSince", time],
			["guard", objNull],
			["giveUpAt", -1],
			["reviveAt", -1]
		];
		_state set ["capture", _capture];
	};
	_capture
};

// Once a second while somebody is down and free
EOT_fnc_updateCapture = {
	params ["_player", "_state"];
	private _capture = [_state] call EOT_fnc_captureOf;
	if !(_capture get "isWanted") exitWith {};
	private _guard = _capture get "guard";
	private _guards = [_player, EOT_captureDistance] call EOT_fnc_findGuards;
	private _groups = [];
	{
		_groups pushBackUnique (group _x);
	} forEach _guards;
	private _isFighting = _groups findIf {([_x] call EOT_fnc_seenPlayers) isNotEqualTo []} >= 0;
	if (_isFighting) then {
		_capture set ["calmSince", time];
	};

	switch ([_isFighting, time - (_capture get "calmSince"), !isNull _guard] call EOT_fnc_judgeCapture) do {
		case "BREAK_OFF": {
			[_capture] call EOT_fnc_dropCapture;
		};
		case "SEND": {
			[_player, _capture, _guards] call EOT_fnc_sendCaptor;
		};
		case "GO_ON": {
			[_player, _state, _capture] call EOT_fnc_goOnCapturing;
		};
	};
};

// The nearest soldier on foot who sees him and has nothing else to do
EOT_fnc_sendCaptor = {
	params ["_player", "_capture", "_guards"];
	if (!isNull objectParent _player) exitWith {};
	private _index = _guards findIf {
		isNull objectParent _x
		&& {!(_x getVariable ["EOT_isHeld", false])}
		&& {!(_x getVariable ["EOT_isLent", false])}
		&& {[_x, _player] call EOT_fnc_hasSightline}
	};
	if (_index < 0) exitWith {};
	private _guard = _guards # _index;
	_capture set ["guard", _guard];
	_capture set ["giveUpAt", time + EOT_captureTime];
	_capture set ["reviveAt", -1];
	[_guard, true] call EOT_fnc_holdGuard;
	// In combat mode he would crawl from cover to cover
	[_guard, "AWARE"] remoteExec ["setCombatBehaviour", _guard];
	[group _guard, "CAPTURE", "", _guard, 1, 1] call EOT_fnc_callOut;
};

EOT_fnc_goOnCapturing = {
	params ["_player", "_state", "_capture"];
	private _guard = _capture get "guard";
	private _canGoOn = alive _guard && {lifeState _guard != "INCAPACITATED"} && {isNull objectParent _player} && {time < (_capture get "giveUpAt")};
	if (!_canGoOn) exitWith {
		[_capture] call EOT_fnc_dropCapture;
	};
	if !([_guard, _player] call EOT_fnc_approachPlayer) exitWith {
		_capture set ["reviveAt", -1];
	};
	private _reviveAt = _capture get "reviveAt";
	if (_reviveAt < 0) exitWith {
		_capture set ["reviveAt", time + DUO_reviveTime];
		_capture set ["giveUpAt", time + 2 * DUO_reviveTime];
		[_guard, "MedicOther"] remoteExec ["playActionNow", _guard];
		[_player, _guard, "This one is still breathing. Hold still, you're coming with me."] call EOT_fnc_sayToPlayer;
	};
	if (time < _reviveAt) exitWith {};
	// The guard stays with his prisoner, so he must not be let go together with the capture
	_state set ["capture", createHashMap];
	[_player, _guard, "is still alive"] call EOT_fnc_arrest;
	[_player] call EOT_fnc_bringRound;
};

// Leaves him lying there. Another guard may try later
EOT_fnc_dropCapture = {
	params ["_capture"];
	private _guard = _capture getOrDefault ["guard", objNull];
	if (isNull _guard) exitWith {};
	_capture set ["guard", objNull];
	_capture set ["calmSince", time];
	[_guard, false] call EOT_fnc_holdGuard;
};

EOT_fnc_bringRound = {
	params ["_player"];
	if (!ACE_MedicalServer) then {
		// co10's revive leaves the healing to whoever revives
		[_player, 0.3] remoteExec ["setDamage", _player];
	};
	_player setVariable ["AT_Revive_isUnconscious", false, true];
};

// The mission is not over as long as somebody who is down may still be taken prisoner
EOT_fnc_mayBeCaptured = {
	params ["_player"];
	if (!EOT_isActive || {!([_player] call EOT_fnc_isDown)}) exitWith {
		false
	};
	private _capture = [[_player] call EOT_fnc_playerState] call EOT_fnc_captureOf;
	if (!(_capture get "isWanted") || {!isNull objectParent _player}) exitWith {
		false
	};
	!isNull (_capture get "guard")
	|| {
		time < (_capture get "downAt") + EOT_captureHope
		&& {([_player, EOT_captureDistance] call EOT_fnc_findGuards) isNotEqualTo []}
	}
};
