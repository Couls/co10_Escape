/* A road a few hundred metres short of the players' supposed position, on the side the vehicle comes from. */
params ["_searchCentre", "_vehiclePosition"];

private _idealPosition = _searchCentre getPos [DUO_unloadingDistance, _searchCentre getDir _vehiclePosition];
private _roads = _idealPosition nearRoads 300;
if (_roads isEqualTo []) exitWith {_idealPosition};

_roads = [_roads, [], {_x distance2D _idealPosition}, "ASCEND"] call BIS_fnc_sortBy;
getPosATL (_roads # 0)
