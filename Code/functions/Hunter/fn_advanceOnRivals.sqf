/* A squad marches on a squad of the other army. It goes in short legs and checks after each where its
   target is by now. When it has run out of legs it goes back to its patrol. */
params ["_squad"];

// The commander has other plans for it by now
if ((_squad getVariable ["DUO_role", ""]) != "") exitWith {};

private _target = _squad getVariable ["DUO_attackTarget", grpNull];
private _legsLeft = _squad getVariable ["DUO_legsLeft", 0];
private _isTargetAlive = (units _target) findIf {alive _x} >= 0;
if (_legsLeft < 1 || {!_isTargetAlive}) exitWith {
	[_squad] call A3E_fnc_Patrol;
};
_squad setVariable ["DUO_legsLeft", _legsLeft - 1];

// They know roughly where the other side is, not exactly
private _destination = (leader _target) getPos [random 100, random 360];
private _waypointType = "SAD";
private _pause = [5, 10, 20];
private _legEnd = (leader _squad) getPos [300, (leader _squad) getDir _destination];
private _isFarAway = (leader _squad) distance2D _destination > 400;
if (_isFarAway && {!surfaceIsWater _legEnd}) then {
	_destination = _legEnd;
	_waypointType = "MOVE";
	_pause = [0, 0, 0];
};
private _onArrival = "[group this] spawn DUO_fnc_advanceOnRivals";
private _waypoint = [_squad, _destination, _waypointType, "WEDGE", "NORMAL", "AWARE", _onArrival] call A3E_fnc_move;
_waypoint setWaypointTimeout _pause;
// The exact spot may be inside a wall or a rock
_waypoint setWaypointCompletionRadius 50;
[_squad, "ATTACK"] call A3E_fnc_SetTaskState;
