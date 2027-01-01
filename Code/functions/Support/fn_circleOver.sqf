/* Lets an aircraft circle over a place. Fixed-wing drones need more room than helicopters. */
params ["_aircraft", "_group", "_position"];

private _circleRadius = 200 + random 60;
private _height = 70 + random 40;
if (_aircraft isKindOf "Plane") then {
	_circleRadius = 500;
	_height = 250;
};

_aircraft flyInHeight _height;
private _waypoint = [_group, _position, "LOITER"] call DUO_fnc_giveOrder;
_waypoint setWaypointLoiterType "CIRCLE_L";
_waypoint setWaypointLoiterRadius _circleRadius;
_waypoint setWaypointSpeed "NORMAL";
