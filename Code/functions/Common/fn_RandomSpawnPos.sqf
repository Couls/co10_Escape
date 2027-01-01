/* A random position on land, at least _minimumDistance from everybody in the list. Returns [] when
   there is none nearby, for example far out at sea. */
params ["_referenceUnits", "_minimumDistance", "_maximumDistance"];

private _result = [];
if (_referenceUnits isEqualTo []) exitWith {
	_result
};
for "_attempt" from 1 to 50 do {
	private _distance = _minimumDistance + random (_maximumDistance - _minimumDistance);
	private _position = (selectRandom _referenceUnits) getPos [_distance, random 360];
	_position set [2, 0];
	private _isTooClose = (_referenceUnits findIf {(_x distance2D _position) < _minimumDistance}) >= 0;
	if (!surfaceIsWater _position && !_isTooClose) exitWith {
		_result = _position;
	};
};
_result
