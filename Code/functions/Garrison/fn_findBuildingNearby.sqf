/* A random building near a position that people can go into, or objNull. */
params ["_position", ["_radius", 50]];

private _buildings = (nearestObjects [_position, ["House", "Building"], _radius]) call BIS_fnc_arrayShuffle;
private _index = _buildings findIf {
	(_x buildingPos -1) isNotEqualTo []
};
if (_index < 0) exitWith {
	objNull
};
_buildings # _index
