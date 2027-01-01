/* What single soldiers do by themselves: get behind something when bullets come close, and take over a gun
   whose crew is dead. LAMBS moves its soldiers out of the line of fire itself, so with it they only call out.
   Server only. */

EOT_fnc_watchNearMisses = {
	params ["_group"];
	{
		if (isNil {_x getVariable "EOT_nextReaction"}) then {
			_x setVariable ["EOT_nextReaction", 0];
			_x addEventHandler ["Suppressed", {call EOT_fnc_reactToFire}];
		};
	} forEach units _group;
};

EOT_fnc_reactToFire = {
	params ["_soldier", "", "_shooter"];
	if (time < (_soldier getVariable ["EOT_nextReaction", 0])) exitWith {};
	_soldier setVariable ["EOT_nextReaction", time + 6 + random 6];
	private _isAble = alive _soldier && {lifeState _soldier != "INCAPACITATED"} && {isNull objectParent _soldier};
	private _isTold = _soldier getVariable ["EOT_isLent", false]
		|| {_soldier getVariable ["EOT_isHeld", false]}
		|| {((group _soldier) getVariable ["DUO_fallBackUntil", 0]) > 0};
	if (!_isAble || {_isTold} || {isNull _shooter} || {(side group _shooter) == side group _soldier}) exitWith {};

	if (_soldier == leader _soldier && {getSuppression _soldier > 0.7}) then {
		[group _soldier, "PINNED", "", _soldier] call EOT_fnc_callOut;
	};
	if (!isNil "lambs_danger_fnc_brain") exitWith {};
	// He hears roughly where the shots come from, and no more
	private _direction = [_soldier getDir _shooter] call EOT_fnc_quantizeHeading;
	private _mayMove = _soldier checkAIFeature "PATH" && {insideBuilding _soldier < 0.5};
	private _objects = [];
	if (_mayMove) then {
		_objects = nearestTerrainObjects [_soldier, ["TREE", "ROCK", "ROCKS", "WALL", "HIDE"], EOT_coverDistance, true];
	};
	private _hasCover = _objects isNotEqualTo [];
	_soldier setUnitPosWeak (["DOWN", "MIDDLE"] select _hasCover);
	if (_hasCover) then {
		_soldier doMove ((_objects # 0) getPos [1.5, _direction + 180]);
		[group _soldier, "TAKE_COVER", "", _soldier] call EOT_fnc_callOut;
	};
	[_soldier, _hasCover] spawn {
		params ["_soldier", "_hasMoved"];
		sleep 12;
		if (!alive _soldier || {_soldier getVariable ["EOT_isLent", false]}) exitWith {};
		_soldier setUnitPosWeak "AUTO";
		if (_hasMoved) then {
			_soldier doFollow leader _soldier;
		};
	};
};

// One man of a squad in a fight takes over an empty gun close by, and comes back after the fight
EOT_fnc_manGun = {
	params ["_group", "_ableSoldiers", "_enemyPosition"];
	if (!EOT_isActive || {count _ableSoldiers < EOT_assaultStrength}) exitWith {};
	private _leader = leader _group;
	private _guns = (nearestObjects [_leader, ["StaticWeapon"], EOT_gunDistance]) select {
		alive _x
		&& {crew _x isEqualTo []}
		&& {someAmmo _x}
		&& {locked _x < 2}
		&& {(_x distance2D _enemyPosition) > 40}
		&& {time > (_x getVariable ["EOT_claimedUntil", 0])}
	};
	if (_guns isEqualTo []) exitWith {};
	private _gun = _guns # 0;
	private _candidates = _ableSoldiers select {
		_x != _leader && {isNull objectParent _x} && {!(_x getVariable ["EOT_isLent", false])} && {!(_x getVariable ["EOT_isGunner", false])}
	};
	if (_candidates isEqualTo []) exitWith {};
	_candidates = [_candidates, [], {_x distance2D _gun}, "ASCEND"] call BIS_fnc_sortBy;
	private _gunner = _candidates # 0;

	_gun setVariable ["EOT_claimedUntil", time + 60];
	_gunner setVariable ["EOT_isGunner", true];
	_gunner assignAsGunner _gun;
	[_gunner] orderGetIn true;
	[_group, "GUN", "", _gunner] call EOT_fnc_callOut;
	private _direction = [_gun getDir _enemyPosition] call EOT_fnc_directionName;
	[_group, _gunner, _gun, _direction] spawn {
		params ["_group", "_gunner", "_gun", "_direction"];
		private _arriveBy = time + 60;
		waitUntil {
			sleep 1;
			!alive _gunner || {gunner _gun == _gunner} || {time > _arriveBy}
		};
		private _isManned = alive _gunner && {gunner _gun == _gunner};
		if (_isManned) then {
			[_group, "GUN_READY", _direction, _gunner] call EOT_fnc_callOut;
		};
		waitUntil {
			sleep 5;
			!alive _gunner || {isNull _group} || {!(_group getVariable ["DUO_resume", false])}
		};
		if (_isManned && {!alive _gunner} && {!isNull _group}) then {
			[_group, "GUN_LOST"] call EOT_fnc_callOut;
		};
		if (alive _gunner) then {
			_gunner setVariable ["EOT_isGunner", false];
			unassignVehicle _gunner;
			[_gunner] orderGetIn false;
			_gunner doFollow leader _gunner;
		};
	};
};
