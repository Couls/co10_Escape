/* Finds flat, empty ground anywhere on the map: picks random places and searches around each.
   Returns [] when _maximumPlaces is set and none of them has such ground. */
params [
	["_flatRadius", 3],
	["_searchRadius", 200],
	["_gradient", 0.1],
	["_triesPerPlace", 1000],
	["_maximumPlaces", 0]
];

private _margin = [_searchRadius, _searchRadius, 0];
private _southWest = (getPosATL SouthWest) vectorAdd _margin;
private _mapSize = ((getPosATL NorthEast) vectorDiff _margin) vectorDiff _southWest;

private _result = [];
private _placesTried = 0;
while {_result isEqualTo [] && {_maximumPlaces == 0 || {_placesTried < _maximumPlaces}}} do {
	_placesTried = _placesTried + 1;
	private _place = _southWest vectorAdd [random (_mapSize # 0), random (_mapSize # 1), 0];
	_result = [_place, _searchRadius, _flatRadius, _gradient, _triesPerPlace] call A3E_fnc_findFlatAreaNear;
};
if (_result isNotEqualTo []) then {
	_result set [2, 0];
};
_result
