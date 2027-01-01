/* Best concealed spot near a position, preferring ground hidden from _from if given. */
params ["_pos", "_range", ["_from", []]];
private _spots = selectBestPlaces [_pos, _range, "forest + 0.8*trees + 0.7*houses + 0.2*hills", 10, 4];
private _best = _pos;
private _bestScore = -1;
{
	_x params ["_spot", "_score"];
	_spot = [_spot # 0, _spot # 1, 0];
	if (!surfaceIsWater _spot) then {
		if (_from isNotEqualTo [] && {terrainIntersect [_from vectorAdd [0, 0, 1.6], _spot vectorAdd [0, 0, 1]]}) then { _score = _score + 1 };
		if (_score > _bestScore) then { _bestScore = _score; _best = _spot };
	};
} forEach _spots;
_best
