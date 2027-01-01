/* Stops a vehicle and orders a squad out of it. */
params ["_vehicle", "_squad"];

_vehicle forceSpeed 0;
if (isNull _squad) exitWith {};
_squad leaveVehicle _vehicle;
{
	unassignVehicle _x;
} forEach units _squad;
(units _squad) allowGetIn false;
