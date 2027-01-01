/* Picks the next place to search: likely hiding spots first, nowhere twice,
   and not where another group is already looking. */
params ["_contact", "_centre", "_radius", "_role", "_lead"];
private _searched = (_contact get "searched") select {time - (_x # 1) < 240};
private _vel = _contact get "vel";
private _heading = if (vectorMagnitude _vel > 0.5) then { (_vel # 0) atan2 (_vel # 1) } else { -1 };
private _others = ((call DUO_fnc_groups) select {(_x getVariable ["DUO_role", ""]) != "" && {leader _x != _lead}}) apply {waypointPosition [_x, 1]};

private _bestPos = [];
private _bestScore = -1e9;
for "_i" from 1 to 7 do {
	private _dir = random 360;
	private _try = _centre getPos [(_radius max 30) * sqrt (random 1), _dir];
	if (!surfaceIsWater _try) then {
		private _spot = selectBestPlaces [_try, 40, "forest + 0.6*trees + 0.8*houses + 0.3*hills", 8, 1];
		private _score = 0;
		if (_spot isNotEqualTo []) then { _try = (_spot # 0 # 0) + [0]; _score = 2 * (_spot # 0 # 1) };
		if (_heading >= 0) then {
			private _along = cos (_dir - _heading);
			_score = _score + (if (_role == "SWEEP") then { -0.5 * _along } else { 0.8 * _along });
		};
		{ if ((_x # 0) distance2D _try < 70) then { _score = _score - 2 } } forEach _searched;
		{ if (_x distance2D _try < 120) then { _score = _score - 1.5 } } forEach _others;
		_score = _score - ((_lead distance2D _try) / 400);
		if (_score > _bestScore) then { _bestScore = _score; _bestPos = _try };
	};
};
if (_bestPos isNotEqualTo []) then {
	_searched pushBack [_bestPos, time];
	_contact set ["searched", _searched];
};
_bestPos
