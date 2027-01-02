/* Finds places that really work on the terrain: water that is deep enough, a free way out to sea,
   roads, and flat ground for an aircraft. */

EOT_fnc_isDeepWater = {
	params ["_position", "_depth"];
	surfaceIsWater _position && {(getTerrainHeightASL _position) < _depth}
};

// True when a boat can go straight out in this direction
EOT_fnc_hasSeaLane = {
	params ["_position", "_direction", "_length"];
	private _isClear = true;
	for "_distance" from 50 to _length step 50 do {
		if !([_position getPos [_distance, _direction], EOT_harbourDepth] call EOT_fnc_isDeepWater) exitWith {
			_isClear = false;
		};
	};
	_isClear
};

// The first free way out to sea, or -1
EOT_fnc_findSeaLane = {
	params ["_position", "_length"];
	private _foundDirection = -1;
	for "_direction" from 0 to 345 step 15 do {
		if ([_position, _direction, _length] call EOT_fnc_hasSeaLane) exitWith {
			_foundDirection = _direction;
		};
	};
	_foundDirection
};

// A mooring near a pier or beach: [position, direction out to sea], or [] if the place is unsuitable
EOT_fnc_findMooring = {
	params ["_position", ["_radius", 80]];
	private _mooring = [];
	for "_distance" from 10 to _radius step 10 do {
		for "_direction" from 0 to 330 step 30 do {
			private _candidate = _position getPos [_distance, _direction];
			if ([_candidate, EOT_harbourDepth] call EOT_fnc_isDeepWater) then {
				private _lane = [_candidate, EOT_seaLaneLength] call EOT_fnc_findSeaLane;
				if (_lane >= 0) then {
					_mooring = [_candidate, _lane];
				};
			};
			if (_mooring isNotEqualTo []) exitWith {};
		};
		if (_mooring isNotEqualTo []) exitWith {};
	};
	_mooring
};

// True when there is no land within this distance. Looks at rings of points, every 250 m and 15 degrees
EOT_fnc_isBeyondCoast = {
	params ["_position", "_distance"];
	if (!surfaceIsWater _position) exitWith {
		false
	};
	private _isClear = true;
	for "_radius" from 250 to _distance step 250 do {
		for "_direction" from 0 to 345 step 15 do {
			if (!surfaceIsWater (_position getPos [_radius, _direction])) exitWith {
				_isClear = false;
			};
		};
		if (!_isClear) exitWith {};
	};
	_isClear
};

// Direction of the closest open sea, seen from a place on land
EOT_fnc_findSeaDirection = {
	params ["_position"];
	private _bestDirection = 0;
	private _bestDistance = 1e9;
	for "_direction" from 0 to 345 step 15 do {
		private _distance = 500;
		while {_distance < worldSize && {!([_position getPos [_distance, _direction], 1000] call EOT_fnc_isBeyondCoast)}} do {
			_distance = _distance + 500;
		};
		if (_distance < _bestDistance) then {
			_bestDistance = _distance;
			_bestDirection = _direction;
		};
	};
	_bestDirection
};

// A dry piece of road: [position, direction], or []
EOT_fnc_findRoad = {
	params ["_position", "_radius"];
	private _roads = (_position nearRoads _radius) select {
		!surfaceIsWater getPosATL _x && {(roadsConnectedTo _x) isNotEqualTo []}
	};
	if (_roads isEqualTo []) exitWith {
		[]
	};
	_roads = [_roads, [], {_x distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	private _road = _roads # 0;
	[getPosATL _road, _road getDir ((roadsConnectedTo _road) # 0)]
};

// Flat and free ground, or [] when there is none
EOT_fnc_findClearGround = {
	params ["_position", "_radius", "_size"];
	private _found = [_position, 0, _radius, _size, 0, 0.15, 0, [], [[0, 0, 0], [0, 0, 0]]] call BIS_fnc_findSafePos;
	if ((_found # 0) == 0 && {(_found # 1) == 0}) exitWith {
		[]
	};
	[_found # 0, _found # 1, 0]
};

// --- A pad for a generator, a stall or a desk ---
// Metres from a point to the closest point of a line that ends where it ends
EOT_fnc_distanceToLine = {
	params ["_point", "_begin", "_end"];
	private _alongX = (_end # 0) - (_begin # 0);
	private _alongY = (_end # 1) - (_begin # 1);
	private _lengthSquared = _alongX * _alongX + _alongY * _alongY;
	private _share = 0;
	if (_lengthSquared > 0) then {
		_share = (((_point # 0) - (_begin # 0)) * _alongX + ((_point # 1) - (_begin # 1)) * _alongY) / _lengthSquared;
		_share = (_share max 0) min 1;
	};
	private _offsetX = (_point # 0) - ((_begin # 0) + _share * _alongX);
	private _offsetY = (_point # 1) - ((_begin # 1) + _share * _alongY);
	sqrt (_offsetX * _offsetX + _offsetY * _offsetY)
};

// Each piece of road is [begin, end, width]. isOnRoad misses the shoulders and the crossings
EOT_fnc_isClearOfRoads = {
	params ["_position", "_radius", "_roads"];
	_roads findIf {
		_x params ["_begin", "_end", "_width"];
		([_position, _begin, _end] call EOT_fnc_distanceToLine) < _width / 2 + _radius + EOT_padShoulder
	} < 0
};

EOT_fnc_readRoads = {
	params ["_position", "_radius"];
	(_position nearRoads _radius) apply {
		(getRoadInfo _x) params ["", "_width", "", "", "", "", "_begin", "_end"];
		// A crossing is wider than the roads that meet there
		if (count (roadsConnectedTo _x) > 2) then {
			_width = _width * 1.5;
		};
		[_begin, _end, _width max 4]
	}
};

// True when a position lies within a building or another object, or closer to it than the margin
EOT_fnc_isInFootprint = {
	params ["_object", "_position", "_margin"];
	(boundingBoxReal _object) params ["_lowCorner", "_highCorner"];
	(_object worldToModel _position) params ["_right", "_front"];
	_right > (_lowCorner # 0) - _margin
	&& {_right < (_highCorner # 0) + _margin}
	&& {_front > (_lowCorner # 1) - _margin}
	&& {_front < (_highCorner # 1) + _margin}
};

EOT_fnc_isPadLevel = {
	params ["_normalZ", "_heights", "_tryNumber"];
	_normalZ >= (EOT_padSlope # _tryNumber)
	&& {(selectMax _heights) - (selectMin _heights) <= (EOT_padHeight # _tryNumber)}
};

EOT_fnc_isGroundLevel = {
	params ["_position", "_radius", "_tryNumber"];
	private _samples = [0, 45, 90, 135, 180, 225, 270, 315] apply {
		_position getPos [_radius, _x]
	};
	_samples pushBack _position;
	if (_samples findIf {surfaceIsWater _x || {isOnRoad _x}} >= 0) exitWith {
		false
	};
	[(surfaceNormal _position) # 2, _samples apply {getTerrainHeightASL _x}, _tryNumber] call EOT_fnc_isPadLevel
};

// Nothing stands here: no house, wall, tree or rock of the map, and nothing that was put there later
EOT_fnc_isGroundFree = {
	params ["_position", "_radius"];
	private _solidTypes = ["TREE", "SMALL TREE", "WALL", "FENCE", "ROCK", "ROCKS", "HIDE", "POWER LINES", "STACK", "CROSS", "FOUNTAIN"];
	if ((nearestTerrainObjects [_position, _solidTypes, _radius + 1, false, true]) isNotEqualTo []) exitWith {
		false
	};
	private _others = (_position nearObjects ["Building", 35]) + ((_position nearObjects (_radius + 6)) select {
		_x isKindOf "AllVehicles" && {!(_x isKindOf "Animal")} || {_x isKindOf "Thing"}
	});
	_others findIf {[_x, _position, _radius] call EOT_fnc_isInFootprint} < 0
};

// A free place to stand next to the pad, from which the player sees what he uses: a position, or []
EOT_fnc_findStand = {
	params ["_position", "_radius", "_roads", ["_tryNumber", 0]];
	private _stand = [];
	{
		private _candidate = _position getPos [_radius + EOT_padStand + 0.3, _x];
		private _isUsable = !surfaceIsWater _candidate
			&& {[_candidate, EOT_padStand - EOT_padShoulder, _roads] call EOT_fnc_isClearOfRoads}
			&& {[_candidate, EOT_padStand, _tryNumber] call EOT_fnc_isGroundLevel}
			&& {[_candidate, EOT_padStand] call EOT_fnc_isGroundFree};
		if (_isUsable) then {
			private _eyes = (AGLToASL _candidate) vectorAdd [0, 0, 1.5];
			private _target = (AGLToASL _position) vectorAdd [0, 0, 0.9];
			if ((lineIntersectsSurfaces [_eyes, _target, objNull, objNull, true, 1, "VIEW", "GEOM"]) isEqualTo []) then {
				_stand = _candidate;
			};
		};
		if (_stand isNotEqualTo []) exitWith {};
	} forEach [0, 90, 180, 270, 45, 135, 225, 315];
	_stand
};

/* [centre, metres at least, metres at most, radius of what will stand there, places to keep free] call EOT_fnc_findPad.
   Returns [position, where to stand], or [] when there is no good place. Steeper ground is accepted on the
   second try, a road, water or a wall never. What is to be kept free is given like a piece of road. */
EOT_fnc_findPad = {
	params ["_centre", "_nearest", "_farthest", "_radius", ["_taken", []]];
	private _roads = ([_centre, _farthest + 30] call EOT_fnc_readRoads) + _taken;
	private _pad = [];
	for "_tryNumber" from 0 to 1 do {
		for "_distance" from _nearest to _farthest step 3 do {
			for "_direction" from 0 to 330 step 30 do {
				private _candidate = _centre getPos [_distance, _direction];
				private _isUsable = !surfaceIsWater _candidate
					&& {[_candidate, _radius, _roads] call EOT_fnc_isClearOfRoads}
					&& {[_candidate, _radius, _tryNumber] call EOT_fnc_isGroundLevel}
					&& {[_candidate, _radius] call EOT_fnc_isGroundFree};
				if (_isUsable) then {
					private _stand = [_candidate, _radius, _roads, _tryNumber] call EOT_fnc_findStand;
					if (_stand isNotEqualTo []) then {
						_pad = [_candidate, _stand];
					};
				};
				if (_pad isNotEqualTo []) exitWith {};
			};
			if (_pad isNotEqualTo []) exitWith {};
		};
		if (_pad isNotEqualTo []) exitWith {};
	};
	if (_pad isEqualTo []) then {
		diag_log format ["Escape 2.0: no free ground within %1 m of %2.", _farthest, _centre];
	};
	_pad
};

// The first class that exists in the loaded game and mods, in random order, or ""
EOT_fnc_pickClass = {
	params ["_classNames"];
	private _available = _classNames select {
		isClass (configFile >> "CfgVehicles" >> _x)
	};
	if (_available isEqualTo []) exitWith {
		""
	};
	selectRandom _available
};
