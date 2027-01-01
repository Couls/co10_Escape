/* The crew of a vehicle watches over a place. */
params ["_group", "_position"];

[_group, "VEHICLE GUARD"] call A3E_fnc_SetTaskState;
private _waypoint = _group addWaypoint [_position, 70];
_waypoint setWaypointType "GUARD";
_waypoint setWaypointBehaviour "AWARE";
_waypoint setWaypointCombatMode "YELLOW";
