/* Sends the flankers round the side that hides them best, and not the side used last time. */
params ["_group", "_flankers", "_enemyPosition"];

private _leader = leader _group;
private _enemyDistance = _leader distance2D _enemyPosition;
private _directionToGroup = _enemyPosition getDir _leader;
private _flankingDistance = ((_enemyDistance * 0.6) max 45) min 130;
private _lastSide = _group getVariable ["DUO_side", selectRandom [-1, 1]];

private _routes = [-_lastSide, _lastSide] apply {
	private _side = _x;
	private _flankDirection = _directionToGroup + _side * (65 + random 35);
	private _position = [_enemyPosition getPos [_flankingDistance, _flankDirection], 35, _enemyPosition] call DUO_fnc_findCover;
	private _isHidden = terrainIntersect [_enemyPosition vectorAdd [0, 0, 1.6], _position vectorAdd [0, 0, 1]];
	[_isHidden, _position, _side]
};
_routes params ["_otherSideRoute", "_lastSideRoute"];
private _chosenRoute = _otherSideRoute;
if ((_lastSideRoute # 0) && {!(_otherSideRoute # 0)}) then {
	_chosenRoute = _lastSideRoute;
};

_chosenRoute params ["", "_flankPosition", "_chosenSide"];
if (surfaceIsWater _flankPosition) exitWith {};
_group setVariable ["DUO_side", _chosenSide];
[_group, _flankPosition, _enemyPosition] call EOT_fnc_callOutFlank;

if (_enemyDistance < 250 && {random 1 < 0.5}) then {
	[_flankers # 0, _enemyPosition] call DUO_fnc_throwSmoke;
};

// Arma's soldiers stop to shoot whenever they have a target, so flankers run blind first
// and fight once they are round the side
_group enableAttack false;
[_flankers, true] call EOT_fnc_lendSoldiers;
private _corner = [getPosATL _leader, _enemyPosition, _flankPosition] call EOT_fnc_flankCorner;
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
	_x doMove (_corner getPos [2 + random 7, random 360]);
} forEach _flankers;

private _runDistance = ((_flankers # 0) distance2D _corner) + (_corner distance2D _flankPosition);
private _runTime = ((_runDistance / 4) + 10) max 25 min 90;
_group setVariable ["DUO_nextTactic", time + _runTime + 8];
_group setVariable ["DUO_flankers", _flankers];

[_group, _flankers, _flankPosition, _enemyPosition, _runTime, _corner] spawn {
	params ["_group", "_flankers", "_flankPosition", "_enemyPosition", "_runTime", "_corner"];
	private _giveUpAt = time + _runTime;
	[_flankers, _corner, _flankPosition, _giveUpAt] call EOT_fnc_turnCorner;
	waitUntil {
		sleep 1;
		private _flankerStillRunning = _flankers findIf {
			alive _x && {(_x distance2D _flankPosition) > 15}
		};
		time > _giveUpAt || {_flankerStillRunning < 0}
	};
	if (isNull _group || {(_group getVariable ["DUO_fallBackUntil", 0]) > 0}) exitWith {};

	private _survivors = _flankers select {
		alive _x
	};
	[_group, ["FLANK_SET", "FLANK_LOST"] select (_survivors isEqualTo []), "", _survivors param [0, objNull]] call EOT_fnc_callOut;
	[_group, _survivors] call DUO_fnc_restoreNormalBehaviour;
	{
		_x setCombatBehaviour "COMBAT";
		_x doWatch _enemyPosition;
	} forEach _survivors;
	_group setCombatMode "RED";
};
