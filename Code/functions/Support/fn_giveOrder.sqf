/* Replaces all of a crew's orders with a single waypoint, and returns it. */
params ["_group", "_position", "_waypointType", ["_behaviour", "AWARE"]];

for "_index" from (count waypoints _group - 1) to 0 step -1 do {
	deleteWaypoint [_group, _index];
};
private _waypoint = _group addWaypoint [_position, 0];
_waypoint setWaypointType _waypointType;
_waypoint setWaypointBehaviour _behaviour;
_waypoint setWaypointCombatMode "YELLOW";
_waypoint setWaypointSpeed "FULL";
_group setCurrentWaypoint _waypoint;
_waypoint
