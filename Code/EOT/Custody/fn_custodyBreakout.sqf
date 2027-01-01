/* Getting out of the cuffs. Loosening them takes time that nobody is looking, and the work done so far is
   kept. Loose cuffs stay on until the prisoner slips them. It is quicker while a fight keeps the guards
   busy, and quickest when a teammate cuts them off. Server only, except for the parts marked as client. */

// --- Rule without side effects ---
EOT_fnc_chooseBreakout = {
	params ["_isTeammateNear", "_isFightNear"];
	switch (true) do {
		case (_isTeammateNear && _isFightNear): {"RESCUE"};
		case (_isTeammateNear): {"WAIT"};
		default {"SOLO"};
	}
};

// One more second of work. It is counted in seconds of somebody who is alone
EOT_fnc_loosenCuffs = {
	params ["_loosened", "_way"];
	private _speed = [1, EOT_looseningTime / EOT_rescueLooseningTime] select (_way == "RESCUE");
	(_loosened + _speed) min EOT_looseningTime
};

EOT_fnc_breakoutWay = {
	params ["_player"];
	[[_player] call EOT_fnc_isTeammateNear, [_player] call EOT_fnc_isFightNear] call EOT_fnc_chooseBreakout
};

EOT_fnc_isTeammateNear = {
	params ["_player"];
	(call A3E_fnc_GetPlayers) findIf {
		_x != _player
		&& {(_x distance _player) < EOT_teammateDistance}
		&& {(_x getVariable ["EOT_custody", ""]) == ""}
		&& {!([_x] call EOT_fnc_isDown)}
	} >= 0
};

// Guards who fight, or one who has just fallen
EOT_fnc_isFightNear = {
	params ["_player"];
	private _soldiers = _player nearEntities ["CAManBase", 60];
	private _isGuardFighting = _soldiers findIf {
		(side group _x) in DUO_enemySides && {behaviour _x == "COMBAT"}
	} >= 0;
	_isGuardFighting || {[_player, 60] call EOT_fnc_findFallenGuard isNotEqualTo objNull}
};

// Works on every machine: the client needs it to offer the action
EOT_fnc_findFallenGuard = {
	params ["_player", "_radius"];
	private _fallen = (nearestObjects [_player, ["CAManBase"], _radius]) select {
		!alive _x && {!isPlayer _x} && {handgunWeapon _x != "" || {primaryWeapon _x != ""}}
	};
	_fallen param [0, objNull]
};

EOT_fnc_requestUnfasten = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "unfasten", 0] call EOT_fnc_acceptRequest) exitWith {};
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	private _canWork = (_custody getOrDefault ["phase", ""]) == "JAILED" && {!([_player] call EOT_fnc_isDown)};
	if (_canWork && {(_custody get "loosened") < EOT_looseningTime}) then {
		_custody set ["isWorking", true];
	};
};

// The player let go of the key
EOT_fnc_requestStopUnfasten = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "stopUnfasten", 0] call EOT_fnc_acceptRequest) exitWith {};
	[_player, ([_player] call EOT_fnc_playerState) get "custody"] call EOT_fnc_pauseLoosening;
};

// What is done stays done, and the client shows how much is left
EOT_fnc_pauseLoosening = {
	params ["_player", "_custody"];
	if !(_custody getOrDefault ["isWorking", false]) exitWith {};
	_custody set ["isWorking", false];
	[_player, "EOT_fnc_setLoosened", [_custody get "loosened"]] call EOT_fnc_sendToPlayer;
};

// Loose cuffs come off whenever the prisoner wants, even in front of a guard. That is his own risk
EOT_fnc_requestSlip = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "slip"] call EOT_fnc_acceptRequest) exitWith {};
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	private _canSlip = (_custody getOrDefault ["phase", ""]) == "JAILED" && {(_custody get "loosened") >= EOT_looseningTime};
	if (_canSlip && {!([_player] call EOT_fnc_isDown)}) then {
		[_player] call EOT_fnc_breakLoose;
	};
};

// A free teammate cuts the cuffs off. A guard who sees that treats him as an enemy
EOT_fnc_requestUntie = {
	params [["_player", objNull, [objNull]], ["_prisoner", objNull, [objNull]]];
	if !([_player, "untie"] call EOT_fnc_acceptRequest) exitWith {};
	if !([_player, _prisoner] call EOT_fnc_canUntie) exitWith {};
	private _isSeen = ([_player, EOT_guardSight] call EOT_fnc_findGuards) findIf {
		[_x, _player] call EOT_fnc_canSee
	} >= 0;
	if (_isSeen) then {
		([_player] call EOT_fnc_playerState) set ["hostileUntil", time + EOT_hostileTime];
	};
	[_prisoner] call EOT_fnc_breakLoose;
};

// Works on every machine: the client needs it to offer the action
EOT_fnc_canUntie = {
	params ["_player", "_prisoner"];
	isPlayer _prisoner
	&& {_prisoner != _player}
	&& {(_prisoner distance _player) < EOT_untieDistance}
	&& {(_prisoner getVariable ["EOT_custody", ""]) in ["ESCORT", "JAILED"]}
	&& {(_player getVariable ["EOT_custody", ""]) == ""}
	&& {isNull objectParent _player}
	&& {!([_player] call EOT_fnc_isDown)}
	&& {!([_prisoner] call EOT_fnc_isDown)}
};

EOT_fnc_breakLoose = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	_state set ["isSlipping", true];
	_state set ["slippedFrom", getPosATL _player];
	[_player, "The cuffs are off. Get out before anybody sees you."] call EOT_fnc_informPlayer;
	[_player] call EOT_fnc_endCustody;
};

// Tells the prisoner which way out there is. The key he holds stops working when that changes
EOT_fnc_setWay = {
	params ["_player", "_custody", "_way"];
	private _oldWay = _custody getOrDefault ["way", ""];
	if (_oldWay == _way) exitWith {};
	_custody set ["way", _way];
	// A teammate who comes or goes does not interrupt the work, because it is the same key
	private _isSameHold = _oldWay in ["SOLO", "WAIT"] && {_way in ["SOLO", "WAIT"]};
	if (!_isSameHold) then {
		[_player, _custody] call EOT_fnc_pauseLoosening;
	};
	[_player, "EOT_fnc_setBreakoutWay", [_way]] call EOT_fnc_sendToPlayer;
	if (_way == "WAIT") then {
		[_player, "Your team is close. Loosen the cuffs and wait for them, or let one of them cut you free."] call EOT_fnc_informPlayer;
	};
};

// Once a second while somebody is locked up
EOT_fnc_updateLoosening = {
	params ["_player", "_custody"];
	[_player, _custody] call EOT_fnc_moveJailGuards;
	private _way = [_player] call EOT_fnc_breakoutWay;
	private _isSuspected = _way != "RESCUE" && {time < (_custody getOrDefault ["watchedUntil", -1])};
	if (_isSuspected) exitWith {};
	[_player, _custody, _way] call EOT_fnc_setWay;
	if !(_custody get "isWorking") exitWith {};

	private _isCaught = _way != "RESCUE" && {
		([_player, 15] call EOT_fnc_findGuards) findIf {[_x, _player] call EOT_fnc_canSee} >= 0
	};
	if (_isCaught) exitWith {
		_custody set ["watchedUntil", time + 4];
		[_player, _custody, "WATCHED"] call EOT_fnc_setWay;
		[_player, _custody get "guard", "Hands still! I am watching you."] call EOT_fnc_sayToPlayer;
	};
	private _loosened = [_custody get "loosened", _way] call EOT_fnc_loosenCuffs;
	_custody set ["loosened", _loosened];
	if (_loosened < EOT_looseningTime) exitWith {};

	if (_way == "RESCUE") then {
		[_player] call EOT_fnc_breakLoose;
	} else {
		[_player, _custody] call EOT_fnc_pauseLoosening;
		[_player, "The cuffs are loose. Keep them on, and slip them when the moment is right."] call EOT_fnc_informPlayer;
	};
};

// Guards stretch their legs for a while every minute. That is the chance of somebody who is alone
EOT_fnc_moveJailGuards = {
	params ["_player", "_custody"];
	if (time < (_custody getOrDefault ["nextBreak", time + 20])) exitWith {
		if !("nextBreak" in _custody) then {
			_custody set ["nextBreak", time + 20];
		};
	};
	_custody set ["nextBreak", time + 60];
	{
		private _outside = (getPosATL _player) getPos [30, random 360];
		[_x, _outside] remoteExec ["doMove", _x];
		[_x] spawn {
			params ["_guard"];
			sleep 40;
			if (alive _guard) then {
				[_guard, leader _guard] remoteExec ["doFollow", _guard];
			};
		};
	} forEach ([_player, 20] call EOT_fnc_findGuards);
};

// Takes the pistol of a guard who is down, or his rifle if he has none
EOT_fnc_requestSidearm = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "sidearm"] call EOT_fnc_acceptRequest) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	private _isCuffed = count (_state get "custody") > 0;
	private _mayGrab = !_isCuffed || {[_player] call EOT_fnc_isFightNear && {[_player] call EOT_fnc_isTeammateNear}};
	private _fallen = [_player, 4] call EOT_fnc_findFallenGuard;
	if (!_mayGrab || {isNull _fallen} || {[_player] call EOT_fnc_isDown}) exitWith {};

	private _weapon = handgunWeapon _fallen;
	if (_weapon == "") then {
		_weapon = primaryWeapon _fallen;
	};
	private _usable = (compatibleMagazines _weapon) apply {
		toLowerANSI _x
	};
	private _magazines = (magazinesAmmoFull _fallen) select {
		(toLowerANSI (_x # 0)) in _usable
	};
	_fallen removeWeaponGlobal _weapon;
	{
		_fallen removeMagazineGlobal (_x # 0);
	} forEach _magazines;
	if (_isCuffed) then {
		[_player] call EOT_fnc_endCustody;
	};
	_state set ["hostileUntil", time + EOT_hostileTime];
	[_player, "EOT_fnc_takeWeapon", [_weapon, _magazines apply {[_x # 0, _x # 1]}]] call EOT_fnc_sendToPlayer;
};

// Client
EOT_fnc_takeWeapon = {
	params ["_weapon", "_magazines"];
	{
		player addMagazine _x;
	} forEach _magazines;
	player addWeapon _weapon;
	player selectWeapon _weapon;
};
