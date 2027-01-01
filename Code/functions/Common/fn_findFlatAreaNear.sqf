/* Finds flat, empty ground near a position. Returns [] when there is none within the allowed tries
   (0 = keep trying). The gradient is the steepest slope over _flatRadius, in metres per metre. */
params [
	"_centre",
	["_searchRadius", 1000],
	["_flatRadius", 3],
	["_gradient", 0.1],
	["_maximumTries", 0]
];

private _result = [];
private _tries = 0;
while {_result isEqualTo [] && {_maximumTries == 0 || {_tries < _maximumTries}}} do {
	_tries = _tries + 1;
	private _offset = [random (2 * _searchRadius) - _searchRadius, random (2 * _searchRadius) - _searchRadius, 0];
	private _position = _centre vectorAdd _offset;

	// The cheap checks go first, because most positions fail one of them
	if (!surfaceIsWater _position) then {
		private _flatPosition = _position isFlatEmpty [5, 0, _gradient, _flatRadius, 0, false, objNull];
		private _isFree = _flatPosition isNotEqualTo []
			&& {(_position nearRoads 30) isEqualTo []}
			&& {(_position nearObjects 30) isEqualTo []}
			&& {(_position nearObjects ["House", 50]) isEqualTo []};
		if (_isFree) then {
			_result = _flatPosition;
		};
	};
};
_result
