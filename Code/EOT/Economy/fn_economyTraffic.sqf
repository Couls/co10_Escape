/* Civilian cars that drive along the road a player is on, so that he meets somebody on side roads as well.
   They take their share of the limit for civilian cars, and A3E_fnc_CivilianCommuters keeps the rest moving.
   It uses where players really are, and only to place cars out of their sight. Nothing in here tells an enemy.
   Server only. Works on every map, also where Escape 2.0 is switched off. */

// --- Rules without side effects ---
// [cars that drive about, cars that pass players]
EOT_fnc_splitTraffic = {
	params ["_maximum"];
	private _passers = round (_maximum * EOT_passShare);
	[_maximum - _passers, _passers]
};

// How many times longer than usual somebody waits for the next car. 0 when none can come
EOT_fnc_passFactor = {
	params ["_roadDistance", "_isRemote"];
	if (_roadDistance > EOT_passRoadReach) exitWith {
		0
	};
	private _factor = [1, 1.5] select (_roadDistance > EOT_passOnRoad);
	_factor * ([1, 2] select _isRemote)
};

// Number of the one whose car was due first, or -1
EOT_fnc_longestWaiting = {
	params ["_dueTimes", "_currentTime"];
	if (_dueTimes isEqualTo [] || {selectMin _dueTimes > _currentTime}) exitWith {
		-1
	};
	_dueTimes find (selectMin _dueTimes)
};

// The distance is that to the closest player, the speed that of the player in metres per second
EOT_fnc_mayAppear = {
	params ["_distance", "_isHidden", "_speed"];
	private _isFarEnough = _distance >= (EOT_passStart # 0) + 10 * _speed;
	_isFarEnough && {_isHidden || {_distance >= EOT_passOpen}}
};

/* Number of the road that goes on most naturally, or -1. Each option is [direction, kind]. A driver stays on
   the same kind of road unless that means a sharp turn. */
EOT_fnc_chooseRoad = {
	params ["_heading", "_kind", "_options"];
	private _bestIndex = -1;
	private _bestScore = 1e9;
	{
		_x params ["_direction", "_otherKind"];
		private _turn = abs ((_direction - _heading + 540) mod 360 - 180);
		private _score = _turn + ([0, 45] select (_otherKind != _kind));
		if (_turn < 110 && {_score < _bestScore}) then {
			_bestIndex = _forEachIndex;
			_bestScore = _score;
		};
	} forEach _options;
	_bestIndex
};

EOT_fnc_fitsRoad = {
	params ["_isTruck", "_kinds", "_width"];
	!_isTruck || {_width >= EOT_truckRoadWidth && {_kinds findIf {!(_x in ["ROAD", "MAIN ROAD"])} < 0}}
};

// The points a driver has to pass so that he stays on this road. The first is where he starts, and left out
EOT_fnc_thinRoute = {
	params ["_points", "_spacing"];
	private _legs = [];
	private _travelled = 0;
	for "_index" from 1 to (count _points - 1) do {
		_travelled = _travelled + ((_points # _index) distance2D (_points # (_index - 1)));
		if (_travelled >= _spacing || {_index == count _points - 1}) then {
			_legs pushBack (_points # _index);
			_travelled = 0;
		};
	};
	_legs
};

// km/h. The place of somebody on foot is seen from the car: metres to the side and ahead
EOT_fnc_passSpeed = {
	params ["_aside", "_ahead", "_isTrack"];
	EOT_passSpeeds params ["_onRoad", "_onTrack", "_nearPeople", "_inTheWay"];
	switch (true) do {
		case (_ahead > 0 && {_ahead < 20} && {abs _aside < 3}): {_inTheWay};
		case (_ahead > -5 && {_ahead < 80} && {abs _aside < 20}): {_nearPeople};
		case (_isTrack): {_onTrack};
		default {_onRoad};
	}
};

// Metres from a place to the closest point of a way
EOT_fnc_distanceToWay = {
	params ["_position", "_points"];
	private _closest = 1e9;
	for "_index" from 1 to (count _points - 1) do {
		_closest = _closest min ([_position, _points # (_index - 1), _points # _index] call EOT_fnc_distanceToLine);
	};
	_closest
};

/* Whether a car makes room for another one. The distances are those to the closest player, now and on the
   rest of its way. */
EOT_fnc_mayVanish = {
	params ["_distance", "_distanceOnWay", "_hasPassed", "_isHidden"];
	EOT_passVanish params ["_unseenDistance", "_anyDistance"];
	if (_distance < _unseenDistance || {!_isHidden && {_distance < _anyDistance}}) exitWith {
		false
	};
	_hasPassed || {_distanceOnWay > EOT_wayTooFar}
};

// --- Roads ---
EOT_fnc_isDrivable = {
	params ["_road"];
	(getRoadInfo _road) params ["_kind", "", "_isPedestrian"];
	!_isPedestrian && {_kind != "TRAIL"}
};

// The closest road with room for cars, or objNull
EOT_fnc_roadOf = {
	params ["_position"];
	private _roads = [];
	{
		_roads = (_position nearRoads _x) select {
			[_x] call EOT_fnc_isDrivable
		};
		if (_roads isNotEqualTo []) exitWith {};
	} forEach [EOT_passOnRoad, EOT_passRoadReach];
	if (_roads isEqualTo []) exitWith {
		objNull
	};
	private _distances = _roads apply {_x distance2D _position};
	_roads # (_distances find selectMin _distances)
};

EOT_fnc_roadsFrom = {
	params ["_road"];
	private _roads = (roadsConnectedTo _road) select {
		[_x] call EOT_fnc_isDrivable
	};
	if (count _roads < 2) then {
		// Some links are only known from the other side. The thorough search finds those too, but is slower
		_roads = (roadsConnectedTo [_road, true]) select {
			[_x] call EOT_fnc_isDrivable
		};
	};
	_roads
};

EOT_fnc_describeRoad = {
	params ["_road", "_travelled"];
	(getRoadInfo _road) params ["_kind", "_width", "", "", "", "", "", "", "_isBridge"];
	createHashMapFromArray [
		["position", getPosATL _road],
		["travelled", _travelled],
		["kind", _kind],
		["width", _width],
		["isBridge", _isBridge]
	]
};

// Every piece of road from here on, in the direction of the given neighbour and straight on at crossings
EOT_fnc_followRoad = {
	params ["_origin", "_next", "_length"];
	private _pieces = [];
	private _visited = [_origin];
	private _road = _origin;
	private _travelled = 0;
	while {!isNull _next} do {
		_travelled = _travelled + (_road distance2D _next);
		private _heading = _road getDir _next;
		_road = _next;
		_next = objNull;
		_visited pushBack _road;
		private _piece = [_road, _travelled] call EOT_fnc_describeRoad;
		_pieces pushBack _piece;
		if (_travelled < _length) then {
			_next = [_road, _heading, _piece get "kind", _visited] call EOT_fnc_nextRoad;
		};
	};
	_pieces
};

EOT_fnc_nextRoad = {
	params ["_road", "_heading", "_kind", "_visited"];
	private _roads = ([_road] call EOT_fnc_roadsFrom) - _visited;
	private _options = _roads apply {
		[_road getDir _x, (getRoadInfo _x) # 0]
	};
	private _index = [_heading, _kind, _options] call EOT_fnc_chooseRoad;
	if (_index < 0) exitWith {
		objNull
	};
	_roads # _index
};

// This piece of road and the ones behind it, for somebody who arrives with this heading. Ends here at a dead end
EOT_fnc_goOnFrom = {
	params ["_road", "_heading", ["_excluded", []]];
	private _piece = [_road, 0] call EOT_fnc_describeRoad;
	private _next = [_road, _heading, _piece get "kind", [_road] + _excluded] call EOT_fnc_nextRoad;
	[_piece] + ([_road, _next, EOT_passBeyond] call EOT_fnc_followRoad)
};

// --- Who sees what ---
EOT_fnc_distanceToPlayers = {
	params ["_position", "_players"];
	selectMin (_players apply {_x distance2D _position})
};

// A place a little above the ground. The car that stands there is left out, or it would hide itself
EOT_fnc_isHiddenFrom = {
	params ["_position", "_players", ["_car", objNull]];
	private _target = (ATLToASL _position) vectorAdd [0, 0, 1.5];
	_players findIf {
		([vehicle _x, "VIEW", _car] checkVisibility [eyePos _x, _target]) > 0.05
	} < 0
};

// --- Sending a car ---
/* The pieces of road from where the car appears, past the player, to somewhere beyond. It comes from the front
   or from behind. Empty when there is no place where nobody sees it appear. */
EOT_fnc_planPass = {
	params ["_road", "_speed", "_players"];
	private _route = [];
	{
		private _way = [_road, _x, EOT_passStart # 1] call EOT_fnc_followRoad;
		private _startIndex = [_way, _speed, _players] call EOT_fnc_findStart;
		if (_startIndex >= 0) exitWith {
			private _before = _way select [0, _startIndex + 1];
			reverse _before;
			_route = _before + ([_road, _x getDir _road, [_x]] call EOT_fnc_goOnFrom);
		};
	} forEach (([_road] call EOT_fnc_roadsFrom) call BIS_fnc_arrayShuffle);
	_route
};

EOT_fnc_findStart = {
	params ["_way", "_speed", "_players"];
	private _nextLook = EOT_passStart # 0;
	private _startIndex = -1;
	{
		private _position = _x get "position";
		private _travelled = _x get "travelled";
		if (_travelled >= _nextLook && {!(_x get "isBridge")} && {!surfaceIsWater _position}) then {
			// Looking along every few metres of road would cost much and change little
			_nextLook = _travelled + 40;
			private _distance = [_position, _players] call EOT_fnc_distanceToPlayers;
			private _isPossible = [_distance, true, _speed] call EOT_fnc_mayAppear && {
				[_distance, [_position, _players] call EOT_fnc_isHiddenFrom, _speed] call EOT_fnc_mayAppear
			};
			if (_isPossible && {(_position nearEntities ["AllVehicles", 12]) isEqualTo []}) then {
				_startIndex = _forEachIndex;
			};
		};
		if (_startIndex >= 0) exitWith {};
	} forEach _way;
	_startIndex
};

EOT_fnc_pickCarFor = {
	params ["_route"];
	private _kinds = _route apply {_x get "kind"};
	_kinds = _kinds arrayIntersect _kinds;
	// Bridges have no width of their own
	private _widths = (_route apply {_x get "width"}) select {_x > 0};
	private _width = 0;
	if (_widths isNotEqualTo []) then {
		_width = selectMin _widths;
	};
	private _types = (missionNamespace getVariable ["a3e_arr_Escape_MilitaryTraffic_CivilianVehicleClasses", []]) select {
		[_x isKindOf "Truck_F", _kinds, _width] call EOT_fnc_fitsRoad
	};
	if (_types isEqualTo []) exitWith {
		""
	};
	selectRandom _types
};

// Seconds until the next one is due, or 0 when none could be sent
EOT_fnc_sendPasser = {
	params ["_player", "_players"];
	private _position = getPosATL vehicle _player;
	private _road = [_position] call EOT_fnc_roadOf;
	if (isNull _road) exitWith {
		0
	};
	private _route = [_road, vectorMagnitude velocity vehicle _player, _players] call EOT_fnc_planPass;
	if (_route isEqualTo []) exitWith {
		0
	};
	private _type = [_route] call EOT_fnc_pickCarFor;
	if (_type == "") exitWith {
		0
	};
	private _points = _route apply {_x get "position"};
	private _start = [_points # 0 # 0, _points # 0 # 1, 0];
	private _group = [_start, _type, _start getDir (_points # 1)] call A3E_fnc_SpawnCivilianVehicle;
	_group setVariable ["A3E_groupVehicle", objectParent leader _group];
	EOT_passers pushBack _group;
	private _isTrack = _route findIf {(_x get "kind") == "TRACK"} >= 0;
	[_group, _player, [_points, EOT_passLeg] call EOT_fnc_thinRoute, _isTrack] spawn EOT_fnc_guidePasser;
	private _roadDistance = (_road distance2D _position) min EOT_passRoadReach;
	private _isRemote = (nearestLocations [_position, ["NameCityCapital", "NameCity", "NameVillage"], EOT_passWild]) isEqualTo [];
	(EOT_passInterval call EOT_fnc_randomBetween) * ([_roadDistance, _isRemote] call EOT_fnc_passFactor)
};

// Not into a fight, and not behind another one that is still here
EOT_fnc_isPasserWelcome = {
	params ["_player"];
	private _isCarNear = EOT_passers findIf {
		!isNull objectParent leader _x && {(leader _x distance2D _player) < EOT_passSpacing}
	} >= 0;
	private _wasFightLately = time - (missionNamespace getVariable ["DUO_lastFight", -1e6]) < EOT_passQuiet;
	private _isFightNear = _wasFightLately && {
		(_player nearEntities ["CAManBase", 500]) findIf {
			side group _x in [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind] && {behaviour _x == "COMBAT"}
		} >= 0
	};
	!_isCarNear && {!_isFightNear}
};

EOT_fnc_sendNextPasser = {
	params ["_players"];
	private _candidates = _players select {
		!([_x] call EOT_fnc_isDown)
		&& {(_x getVariable ["EOT_custody", ""]) == ""}
		&& {!(vehicle _x isKindOf "Air")}
		&& {!(vehicle _x isKindOf "Ship")}
	};
	private _index = [_candidates apply {_x getVariable ["EOT_nextCarAt", 0]}, time] call EOT_fnc_longestWaiting;
	if (_index < 0) exitWith {};
	private _player = _candidates # _index;
	private _pause = 0;
	if ([_player] call EOT_fnc_isPasserWelcome) then {
		_pause = [_player, _players] call EOT_fnc_sendPasser;
	};
	if (_pause == 0) exitWith {
		_player setVariable ["EOT_nextCarAt", time + EOT_passRetry];
	};
	{
		if ((_x distance2D _player) < EOT_passGroup) then {
			_x setVariable ["EOT_nextCarAt", time + _pause];
		};
	} forEach _players;
};

// --- Underway ---
EOT_fnc_orderLeg = {
	params ["_group", "_point"];
	// Should he get there unnoticed, he goes on like any other driver
	[_group, _point, "MOVE", "COLUMN", "NORMAL", "SAFE", "[group this] spawn A3E_fnc_CivilianCommuter"] call A3E_fnc_move;
	_group getVariable "A3E_orderNumber"
};

/* Arma's drivers take the main road when their goal is far away. So he gets one point of the road after the
   other, the next one before he has to brake for the last. */
EOT_fnc_guidePasser = {
	params ["_group", "_player", "_legs", "_isTrack"];
	private _car = _group getVariable "A3E_groupVehicle";
	private _driver = driver _car;
	private _hasRejoined = false;
	private _order = [_group, _legs # 0] call EOT_fnc_orderLeg;
	private _lastPosition = getPosATL _car;
	private _movedAt = time;
	private _isOnHisWay = {
		alive _driver
		&& {alive _car}
		&& {driver _car == _driver}
		&& {!(_driver getVariable ["A3E_IsScared", false])}
		&& {(_group getVariable ["A3E_orderNumber", 0]) == _order}
		&& {time < _movedAt + EOT_passGiveUp}
	};
	while {_legs isNotEqualTo [] && _isOnHisWay} do {
		[_car, _isTrack] call EOT_fnc_limitPasser;
		if ((_car distance2D _lastPosition) > 10) then {
			_lastPosition = getPosATL _car;
			_movedAt = time;
		};
		if ((_car distance2D (_legs # 0)) < 60) then {
			_legs deleteAt 0;
			if (!_hasRejoined) then {
				private _newLegs = [_car, _player, _legs] call EOT_fnc_legsToHisRoad;
				if (_newLegs isNotEqualTo []) then {
					_legs = _newLegs;
					_hasRejoined = true;
				};
			};
			if (_legs isNotEqualTo []) then {
				_order = [_group, _legs # 0] call EOT_fnc_orderLeg;
			};
		};
		sleep 1;
	};
	if (isNull _group) exitWith {};
	_group setVariable ["EOT_hasPassed", true];
	if (alive _car) then {
		_car limitSpeed (2 * getNumber (configOf _car >> "maxSpeed"));
	};
};

EOT_fnc_limitPasser = {
	params ["_car", "_isTrack"];
	private _speeds = [[0, 1000, _isTrack] call EOT_fnc_passSpeed];
	{
		if (isNull objectParent _x) then {
			(_car worldToModel ASLToAGL getPosASL _x) params ["_aside", "_ahead"];
			_speeds pushBack ([_aside, _ahead, _isTrack] call EOT_fnc_passSpeed);
		};
	} forEach (call A3E_fnc_GetPlayers);
	_car limitSpeed (selectMin _speeds);
};

// The player has turned off since the car set out: new points along the road he is on now, or []
EOT_fnc_legsToHisRoad = {
	params ["_car", "_player", "_legs"];
	if (!alive _player || {(_car distance2D _player) < 150}) exitWith {
		[]
	};
	private _road = [getPosATL vehicle _player] call EOT_fnc_roadOf;
	if (isNull _road) exitWith {
		[]
	};
	private _angle = _car getRelDir _road;
	private _isBehind = (_angle min (360 - _angle)) > 90;
	private _isStillOnWay = ([getPosATL _road, [getPosATL _car] + _legs] call EOT_fnc_distanceToWay) < 80;
	if (_isBehind || {_isStillOnWay}) exitWith {
		[]
	};
	private _points = ([_road, _car getDir _road] call EOT_fnc_goOnFrom) apply {_x get "position"};
	[_points # 0] + ([_points, EOT_passLeg] call EOT_fnc_thinRoute)
};

// --- Every few seconds ---
// Returns how many cars may drive about elsewhere
EOT_fnc_updateTraffic = {
	params ["_maximum"];
	if (isNil "EOT_passers") then {
		EOT_passers = [];
	};
	([_maximum] call EOT_fnc_splitTraffic) params ["_commuterCount", "_passerCount"];
	private _players = call A3E_fnc_GetPlayers;
	if (_players isEqualTo []) exitWith {
		_commuterCount
	};
	[EOT_passers] call A3E_fnc_removeDistantGroups;
	[EOT_passers, _players] call EOT_fnc_makeRoom;
	[missionNamespace getVariable ["A3E_CivilianCommuterGroups", []], _players] call EOT_fnc_makeRoom;
	// Who was robbed walks away, and needs no place on the road
	private _drivingCount = {!isNull objectParent leader _x} count EOT_passers;
	if (_drivingCount < _passerCount) then {
		[_players] call EOT_fnc_sendNextPasser;
	};
	_commuterCount
};

// Cars that have passed, or that come near nobody, are removed long before they are 2 km away
EOT_fnc_makeRoom = {
	params ["_groups", "_players"];
	for "_index" from (count _groups - 1) to 0 step -1 do {
		private _group = _groups # _index;
		if ([_group, _players] call EOT_fnc_isOfNoUse) then {
			private _car = objectParent leader _group;
			deleteVehicleCrew _car;
			deleteVehicle _car;
			{
				deleteVehicle _x;
			} forEach units _group;
			deleteGroup _group;
			_groups deleteAt _index;
		};
	};
};

EOT_fnc_isOfNoUse = {
	params ["_group", "_players"];
	private _driver = leader _group;
	private _car = objectParent _driver;
	// Somebody deals with him, or he is about to tell what he has seen
	private _isBusy = isNull _car
		|| {_driver getVariable ["A3E_IsScared", false]}
		|| {_group getVariable ["A3E_IsReporting", false]}
		|| {time < (_group getVariable ["EOT_callsUntil", 0])}
		|| {time < (_car getVariable ["EOT_nextStop", 0])}
		|| {count waypoints _group < 2};
	if (_isBusy) exitWith {
		false
	};
	private _position = getPosATL _car;
	private _distance = [_position, _players] call EOT_fnc_distanceToPlayers;
	if (_distance < EOT_passVanish # 0) exitWith {
		false
	};
	private _distanceOnWay = 0;
	if !(_group in EOT_passers) then {
		private _way = [_position, waypointPosition [_group, 1]];
		_distanceOnWay = selectMin (_players apply {[getPosATL _x, _way] call EOT_fnc_distanceToWay});
	};
	private _hasPassed = _group getVariable ["EOT_hasPassed", false];
	([_distance, _distanceOnWay, _hasPassed, true] call EOT_fnc_mayVanish) && {
		[_distance, _distanceOnWay, _hasPassed, [_position, _players, _car] call EOT_fnc_isHiddenFrom] call EOT_fnc_mayVanish
	}
};
