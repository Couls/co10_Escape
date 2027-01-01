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
