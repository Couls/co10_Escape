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

// --- The click of an empty gun ---
// What those who are near make of it: "" when nobody hears it, EMPTY, or CLICK when they know of nobody here
EOT_fnc_judgeClick = {
	params ["_distance", "_isInTheOpen", "_isKnown"];
	private _range = EOT_clickRange select ([1, 0] select _isInTheOpen);
	if (_distance > _range) exitWith {
		""
	};
	["CLICK", "EMPTY"] select _isKnown
};

// The machine of the player has noticed it. Whoever clicks on purpose only draws them to himself
EOT_fnc_requestClick = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "click", 1.5] call EOT_fnc_acceptRequest) exitWith {};
	private _isFree = isNull objectParent _player && {(_player getVariable ["EOT_custody", ""]) == ""} && {!([_player] call EOT_fnc_isDown)};
	// Nobody hears it while others shoot
	if (!_isFree || {[getPosATL _player] call DUO_fnc_isBattleNearby}) exitWith {};
	private _groups = [];
	{
		private _group = group _x;
		private _isNew = !(_group in _groups);
		if (_isNew && {!(_x getVariable ["EOT_isHeld", false])}) then {
			private _isKnown = ([_group] call EOT_fnc_seenPlayers) findIf {(_x # 0) isEqualTo _player} >= 0;
			private _answer = [_x distance _player, [_x, _player] call EOT_fnc_hasSightline, _isKnown] call EOT_fnc_judgeClick;
			if (_answer != "") then {
				_groups pushBack _group;
				[_group, _x, _player, _answer] call EOT_fnc_reactToClick;
			};
		};
	} forEach ([_player, EOT_clickRange # 0] call EOT_fnc_findGuards);
};

// The call stays within the squads. Headquarters hears nothing of a click
EOT_fnc_reactToClick = {
	params ["_group", "_listener", "_player", "_answer"];
	private _direction = [_listener getDir _player] call EOT_fnc_directionName;
	// Ears are good for the direction, and not quite for the place
	private _heardAt = (getPosATL _player) getPos [random 4, random 360];
	if (_answer == "EMPTY") exitWith {
		[_group, "EMPTY", _direction, _listener, 1] call EOT_fnc_callOut;
		[_group, _listener, _heardAt, 2, EOT_rushTime] spawn EOT_fnc_goForClick;
	};
	[_group, "CLICK", _direction, _listener] call EOT_fnc_callOut;
	if ((behaviour _listener) in ["CARELESS", "SAFE"]) then {
		_group setBehaviour "AWARE";
	};
	{
		_x doWatch _heardAt;
	} forEach units _group;
	[_group, _listener, _heardAt, 1, EOT_clickCheckTime] spawn EOT_fnc_goForClick;
};

// The nearest of them go there, while the others stay where they are. They shoot as well as ever
EOT_fnc_goForClick = {
	params ["_group", "_listener", "_heardAt", "_count", "_duration"];
	private _free = ([_group] call DUO_fnc_ableSoldiers) select {
		isNull objectParent _x
		&& {!(_x getVariable ["EOT_isLent", false])}
		&& {!(_x getVariable ["EOT_isHeld", false])}
		&& {!(_x getVariable ["EOT_isGunner", false])}
		&& {_x checkAIFeature "PATH"}
	};
	private _team = ([_free, [], {_x distance _heardAt}, "ASCEND"] call BIS_fnc_sortBy) select [0, _count];
	if (_team isEqualTo []) exitWith {};
	[_team, true] call EOT_fnc_lendSoldiers;
	{
		_x setUnitPos "UP";
		_x doMove _heardAt;
	} forEach _team;
	private _giveUpAt = time + _duration;
	waitUntil {
		sleep 0.5;
		time > _giveUpAt || {_team findIf {alive _x && {(_x distance2D _heardAt) > 3}} < 0}
	};
	// A newer tactic may have taken them over in the meantime
	private _returning = _team select {
		alive _x && {_x getVariable ["EOT_isLent", false]}
	};
	if (_returning isEqualTo [] || {isNull _group}) exitWith {};
	[_group, _returning] call DUO_fnc_restoreNormalBehaviour;
	{
		_x doFollow leader _group;
	} forEach _returning;
};

// Client: Arma has no event for a gun that does not fire, so the trigger itself is watched
EOT_fnc_watchTrigger = {
	(weaponState player) params ["_weapon", "", "", "", "_roundCount", "", "_reloadPhase"];
	private _isGun = _weapon != "" && {_weapon in [primaryWeapon player, handgunWeapon player]};
	private _isReady = isNull objectParent player && {!dialog} && {!visibleMap} && {!weaponLowered player} && {_reloadPhase <= 0};
	// With ACE a jammed gun clicks as well
	private _isJammed = _weapon in (player getVariable ["ace_overheating_jammedWeapons", []]);
	// The shot that empties the magazine is no click
	private _hasJustFired = time < (missionNamespace getVariable ["EOT_lastShotAt", -1]) + 0.3;
	if (_isGun && _isReady && {_roundCount == 0 || _isJammed} && {!_hasJustFired}) then {
		[player] remoteExecCall ["EOT_fnc_requestClick", 2];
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
