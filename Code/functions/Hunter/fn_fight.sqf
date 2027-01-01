/* A group in contact. Re-decides every half minute or so:
   break off when beaten, fix and flank when strong enough, otherwise hold and pin
   while another group moves round. */
params ["_grp", "_fit", "_enemy", "_enemyPos"];
if (time < (_grp getVariable ["DUO_nextTactic", 0])) exitWith {};

private _lead = leader _grp;
private _strength = (count _fit) / ((_grp getVariable ["DUO_strength", count _fit]) max 1);
private _gap = _lead distance2D _enemyPos;
private _armour = _enemy isKindOf "Tank" || {_enemy isKindOf "Wheeled_APC_F"};
private _hasAT = _fit findIf {secondaryWeapon _x != ""} >= 0;

if ((_strength < 0.45 || {_armour && {!_hasAT}}) && {random 1 < 0.8}) exitWith {
	[_grp, _fit, _enemyPos] call DUO_fnc_fallBack;
};

_grp setVariable ["DUO_nextTactic", time + 25 + random 12];
_grp setBehaviour "COMBAT";
_grp setCombatMode "RED";
_grp setSpeedMode "FULL";              // patrols walk, and that pace would stick in a fight

// First shots: squads close enough to hear the shouting join in a few seconds later
if (time - (_grp getVariable ["DUO_tacticTime", -1e6]) > 60) then {
	{
		[_x, _enemy] spawn {
			params ["_friends", "_enemy"];
			sleep (3 + random 4);
			if (isNull _friends || {!alive _enemy}) exitWith {};
			if (behaviour leader _friends in ["CARELESS", "SAFE"]) then { _friends setBehaviour "AWARE" };
			_friends setSpeedMode "NORMAL";
			_friends reveal [_enemy, 1.8];
			{ _x doWatch _enemy } forEach units _friends;
		};
	} forEach ((call DUO_fnc_groups) select {_x != _grp && {(leader _x) distance2D _lead < DUO_shoutRange}});
};

// Drop the old orders, or the leader walks off to his last waypoint in the middle of the fight.
// Roaming squads that are far away close in first; fn_think resumes the orders afterwards.
if (count waypoints _grp <= 1) then { _grp addWaypoint [getPosATL _lead, 0] };
private _wp = [_grp, (count waypoints _grp - 1) min 1];
private _post = getPosATL _lead;
private _close = _gap > 300 && {(_grp getVariable ["a3e_homeMarker", "noMarker"]) == "noMarker"};
if (_close) then { _post = [_enemyPos getPos [220, _enemyPos getDir _lead], 60, _enemyPos] call DUO_fnc_cover };
if (_close || {!(_grp getVariable ["DUO_holding", false])}) then {
	_wp setWaypointPosition [_post, 0];
	_wp setWaypointType (["HOLD", "MOVE"] select _close);
	_wp setWaypointBehaviour "COMBAT";
	_wp setWaypointSpeed "FULL";
	_wp setWaypointTimeout [0, 0, 0];
	_wp setWaypointStatements ["true", ""];
	_grp setCurrentWaypoint _wp;
};
_grp setVariable ["DUO_holding", !_close];
_grp setVariable ["DUO_resume", true];

// Is somebody else already pinning them?
private _pinned = (call DUO_fnc_groups) findIf {
	_x != _grp && {(_x getVariable ["DUO_tactic", ""]) == "FIX"}
	&& {time - (_x getVariable ["DUO_tacticTime", -1e6]) < 45}
	&& {(leader _x) distance2D _enemyPos < 400}
} >= 0;

private _base = [];
private _flank = [];
if (_gap > 35 && {_gap < 380}) then {
	if (count _fit >= 4) then {
		// Machine gunners and the leader stay as the base of fire
		private _sorted = [_fit, [], {
			if (_x == _lead) then { 2 } else { [0, 1] select (getNumber (configFile >> "CfgWeapons" >> primaryWeapon _x >> "WeaponSlotsInfo" >> "mass") > 130 || {(primaryWeaponMagazine _x) findIf {getNumber (configFile >> "CfgMagazines" >> _x >> "count") > 60} >= 0}) }
		}, "DESCEND"] call BIS_fnc_sortBy;
		private _half = ceil (count _sorted / 2);
		_base = _sorted select [0, _half];
		_flank = _sorted select [_half, count _sorted];
	} else {
		if (_pinned) then { _flank = _fit } else { _base = _fit };
	};
} else {
	_base = _fit;
};

_grp setVariable ["DUO_tactic", ["FIX", "FLANK"] select (_base isEqualTo [])];
_grp setVariable ["DUO_tacticTime", time];

private _aim = AGLToASL (_enemyPos vectorAdd [0, 0, 0.8]);
{
	_x doWatch _enemyPos;
	if (_gap > 30 && {random 1 < 0.75}) then { _x doSuppressiveFire _aim };
} forEach _base;

if (_flank isEqualTo []) exitWith {};

// Go round whichever side hides them better, and not the side used last time
private _toUs = _enemyPos getDir _lead;
private _reach = ((_gap * 0.6) max 45) min 130;
private _last = _grp getVariable ["DUO_side", selectRandom [-1, 1]];
private _options = [-_last, _last] apply {
	private _p = [_enemyPos getPos [_reach, _toUs + _x * (65 + random 35)], 35, _enemyPos] call DUO_fnc_cover;
	[[0, 1] select (terrainIntersect [_enemyPos vectorAdd [0, 0, 1.6], _p vectorAdd [0, 0, 1]]), _p, _x]
};
private _pick = if ((_options # 1 # 0) > (_options # 0 # 0)) then { _options # 1 } else { _options # 0 };
_pick params ["", "_point", "_side"];
if (surfaceIsWater _point) exitWith {};
_grp setVariable ["DUO_side", _side];

if (_gap < 250 && {random 1 < 0.5}) then { [_flank # 0, _enemyPos] call DUO_fnc_smoke };
// Arma's soldiers stop to shoot whenever they have a target, so flankers run blind first
// and fight once they are round the side.
_grp enableAttack false;
{
	_x disableAI "AUTOCOMBAT";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "SUPPRESSION";
	_x setCombatBehaviour "AWARE";
	_x setUnitCombatMode "BLUE";
	_x setUnitPos "UP";
	_x forceSpeed -1;
	_x doWatch objNull;
	_x doMove (_point getPos [2 + random 7, random 360]);
} forEach _flank;
private _runTime = ((((_flank # 0) distance2D _point) / 4) + 10) max 25 min 75;
_grp setVariable ["DUO_nextTactic", time + _runTime + 8];
_grp setVariable ["DUO_flankers", _flank];

[_grp, _flank, _point, _enemyPos, _runTime] spawn {
	params ["_grp", "_flank", "_point", "_enemyPos", "_runTime"];
	private _end = time + _runTime;
	waitUntil {
		sleep 1;
		time > _end || {_flank findIf {alive _x && {_x distance2D _point > 15}} < 0}
	};
	if (isNull _grp || {(_grp getVariable ["DUO_fallBackUntil", 0]) > 0}) exitWith {};
	[_grp, _flank select {alive _x}] call DUO_fnc_rally;
	{
		if (alive _x) then { _x setCombatBehaviour "COMBAT"; _x doWatch _enemyPos };
	} forEach _flank;
	_grp setCombatMode "RED";
};
