/* Flat places for camps: spread over the four quarters of the map, and away from everything built so
   far. Adds them to A3E_Var_ClearedPositions. May find fewer than _wantedCount on a crowded map. */
params ["_wantedCount"];

private _mapCentre = getPosATL center;
private _maximumPerQuarter = ceil (_wantedCount / 4) + 1;
private _quarterCounts = [0, 0, 0, 0];
private _positions = [];

for "_attempt" from 1 to 400 do {
	if (count _positions >= _wantedCount) exitWith {};

	private _position = [] call A3E_fnc_findFlatArea;
	private _isEast = (_position # 0) > (_mapCentre # 0);
	private _isNorth = (_position # 1) > (_mapCentre # 1);
	private _quarter = (parseNumber _isEast) + 2 * (parseNumber _isNorth);
	// Some islands are mostly sea in one quarter, so the spread is dropped when it takes too long
	private _hasRoom = (_quarterCounts # _quarter) < _maximumPerQuarter || _attempt > 200;
	private _isFarFromOthers = (A3E_Var_ClearedPositions findIf {(_x distance _position) < A3E_ClearedPositionDistance}) < 0;
	if (_hasRoom && _isFarFromOthers) then {
		_quarterCounts set [_quarter, (_quarterCounts # _quarter) + 1];
		_positions pushBack _position;
		A3E_Var_ClearedPositions pushBack _position;
	};
};
_positions
