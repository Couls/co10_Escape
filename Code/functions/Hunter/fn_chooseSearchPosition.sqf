/* Picks the next place to search: likely hiding spots first, nowhere twice,
   and not where another group is already looking. */
params ["_contact", "_searchCentre", "_searchRadius", "_role", "_leader"];

private _searchedPlaces = (_contact get "searched") select {
	_x params ["", "_searchedAt"];
	(time - _searchedAt) < 240
};
private _friendlySides = ([side group _leader] call DUO_fnc_findHeadquarters) get "sides";
private _otherHunters = ([_friendlySides] call DUO_fnc_enemyGroups) select {
	(_x getVariable ["DUO_role", ""]) != "" && {leader _x != _leader}
};
private _otherDestinations = _otherHunters apply {
	waypointPosition [_x, 1]
};

private _velocity = _contact get "velocity";
private _isHeadingKnown = vectorMagnitude _velocity > 0.5;
private _playerHeading = (_velocity # 0) atan2 (_velocity # 1);

private _bestPosition = [];
private _bestScore = -1e9;
for "_attempt" from 1 to 7 do {
	private _direction = random 360;
	private _candidate = _searchCentre getPos [(_searchRadius max 30) * sqrt (random 1), _direction];
	if (!surfaceIsWater _candidate) then {
		private _score = 0;
		private _hidingSpots = selectBestPlaces [_candidate, 40, "forest + 0.6*trees + 0.8*houses + 0.3*hills", 8, 1];
		if (_hidingSpots isNotEqualTo []) then {
			(_hidingSpots # 0) params ["_spotPosition", "_concealment"];
			_candidate = _spotPosition + [0];
			_score = 2 * _concealment;
		};

		if (_isHeadingKnown) then {
			private _matchesHeading = cos (_direction - _playerHeading);
			if (_role == "SWEEP") then {
				_score = _score - 0.5 * _matchesHeading;
			} else {
				_score = _score + 0.8 * _matchesHeading;
			};
		};
		{
			_x params ["_searchedPosition"];
			if ((_searchedPosition distance2D _candidate) < 70) then {
				_score = _score - 2;
			};
		} forEach _searchedPlaces;
		{
			if ((_x distance2D _candidate) < 120) then {
				_score = _score - 1.5;
			};
		} forEach _otherDestinations;
		_score = _score - ((_leader distance2D _candidate) / 400);

		if (_score > _bestScore) then {
			_bestScore = _score;
			_bestPosition = _candidate;
		};
	};
};

if (_bestPosition isNotEqualTo []) then {
	_searchedPlaces pushBack [_bestPosition, time];
	_contact set ["searched", _searchedPlaces];
};
_bestPosition
