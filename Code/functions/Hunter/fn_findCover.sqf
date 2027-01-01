/* Best concealed spot near a position, preferring ground hidden from _hiddenFrom if given. */
params ["_position", "_range", ["_hiddenFrom", []]];

private _bestPosition = _position;
private _bestScore = -1;
private _candidates = selectBestPlaces [_position, _range, "forest + 0.8*trees + 0.7*houses + 0.2*hills", 10, 4];
{
	_x params ["_candidate", "_score"];
	_candidate = [_candidate # 0, _candidate # 1, 0];
	if (!surfaceIsWater _candidate) then {
		if (_hiddenFrom isNotEqualTo []) then {
			private _isHidden = terrainIntersect [_hiddenFrom vectorAdd [0, 0, 1.6], _candidate vectorAdd [0, 0, 1]];
			if (_isHidden) then {
				_score = _score + 1;
			};
		};
		if (_score > _bestScore) then {
			_bestScore = _score;
			_bestPosition = _candidate;
		};
	};
} forEach _candidates;
_bestPosition
