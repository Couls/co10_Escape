/* Rides with somebody else at the wheel: a car that was stopped, a taxi that was called from a payphone, and
   the bus. All of them are real vehicles that drive the whole way. The driver takes nobody who shows a gun,
   body armour or a helmet. He stops when a guard wants to see his passengers, and remembers a wanted face.
   Server only, except for the part marked as client. */

// --- Rules without side effects ---
// What keeps the driver from taking somebody along, or ""
EOT_fnc_judgeRider = {
	params ["_isArmed", "_isDisguised", "_freeSeats"];
	switch (true) do {
		case (_isArmed): {"not with a gun"};
		case (!_isDisguised): {"not with that armour"};
		case (_freeSeats < 1): {"no seat left"};
		default {""};
	}
};

EOT_fnc_ridePrice = {
	params ["_kind", "_distance"];
	(EOT_ridePrices get _kind) params ["_base", "_perKilometre"];
	round (_base + _perKilometre * _distance / 1000)
};

// COMING, WAITING, DRIVING, HALTED or ARRIVED. What happened decides what comes next
EOT_fnc_nextRidePhase = {
	params ["_phase", "_isChecked", "_hasArrived", "_mustStop"];
	switch (true) do {
		case (_phase == "DRIVING" && _isChecked): {"HALTED"};
		case (_phase == "HALTED" && !_isChecked): {"DRIVING"};
		case (_phase == "DRIVING" && {_hasArrived || _mustStop}): {"ARRIVED"};
		case (_phase == "COMING" && _hasArrived): {"WAITING"};
		default {_phase};
	}
};

// --- Where one can go ---
// [place in words, position] of a town, a fuel station or a port
EOT_fnc_destinationOf = {
	params ["_id"];
	if (_id in EOT_ports) exitWith {
		private _port = EOT_ports get _id;
		[format ["the port %1", _port get "place"], _port get "shore"]
	};
	private _hub = EOT_hubs get _id;
	private _word = ["the town", "the fuel station"] select (_hub get "isStation");
	[format ["%1 %2", _word, _hub get "place"], _hub get "position"]
};

EOT_fnc_listDestinations = {
	params ["_ride", "_position"];
	if ((_ride get "kind") == "BUS") exitWith {
		[_ride get "hub", EOT_busStops] call EOT_fnc_townsOnLine
	};
	private _hubs = (values EOT_hubs) select {
		((_x get "position") distance2D _position) > EOT_rideShortest
	};
	if ((_ride get "kind") == "HITCH") then {
		// He was on his way somewhere, and only takes people along
		private _car = _ride get "car";
		_hubs = _hubs select {
			private _angle = _car getRelDir (_x get "position");
			(_angle min (360 - _angle)) < 80
		};
	};
	_hubs = [_hubs, [], {(_x get "position") distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	private _ids = (_hubs select [0, EOT_destinationCounts get (_ride get "kind")]) apply {_x get "id"};
	if ((_ride get "kind") == "TAXI") then {
		// A port that nobody has told the squad about is not offered either
		_ids append ((keys EOT_ports) select {(EOT_ports get _x) getOrDefault ["isHeard", false]});
	};
	_ids
};

// --- A ride and its driver ---
EOT_fnc_newRide = {
	params ["_kind", "_car", ["_hub", ""]];
	// Nobody else may stop or rob him by the rules for ordinary traffic
	_car setVariable ["EOT_nextStop", 1e9];
	_car setVariable ["EOT_ride", true, true];
	{
		_x setVariable ["A3E_IsScared", true];
	} forEach crew _car;
	private _ride = createHashMapFromArray [
		["kind", _kind],
		["car", _car],
		["driver", driver _car],
		["hub", _hub],
		["phase", "WAITING"],
		["stops", []],
		["waitsUntil", time + EOT_rideWait],
		["pickup", getPosATL _car],
		["lastPosition", getPosATL _car],
		["movedAt", time],
		["stuckCount", 0],
		["mustStop", false],
		["paid", createHashMap],
		["look", []],
		["description", ""]
	];
	EOT_rides pushBack _ride;
	_ride
};

// A taxi or a bus starts where nobody sees it. Returns an empty map when there is no road for it
EOT_fnc_sendRide = {
	params ["_kind", "_types", "_position", ["_hub", ""]];
	private _road = [];
	for "_try" from 1 to 15 do {
		private _candidate = [_position getPos [[600, 1100] call EOT_fnc_randomBetween, random 360], 150] call EOT_fnc_findRoad;
		if (_candidate isNotEqualTo [] && {[_candidate # 0, 400] call EOT_fnc_isOutOfView}) exitWith {
			_road = _candidate;
		};
	};
	private _type = [_types] call EOT_fnc_pickClass;
	if (_road isEqualTo [] || {_type == ""}) exitWith {
		createHashMap
	};
	_road params ["_start", "_direction"];
	([_start, _direction, _type, civilian] call BIS_fnc_spawnVehicle) params ["_car", "_crew", "_group"];
	[_group] call A3E_fnc_onCivilianGroupSpawn;
	{
		[_x] call A3E_fnc_onCivilianSpawn;
	} forEach _crew;
	_group setVariable ["A3E_groupVehicle", _car];
	EOT_rideGroups pushBack _group;
	private _ride = [_kind, _car, _hub] call EOT_fnc_newRide;
	_ride set ["phase", "COMING"];
	_ride set ["pickup", ([_position, 120] call EOT_fnc_findRoad) param [0, _position]];
	_ride set ["waitsUntil", time + EOT_rideGiveUpTime];
	[_ride, _ride get "pickup"] call EOT_fnc_driveTo;
	_ride
};

EOT_fnc_driveTo = {
	params ["_ride", "_position"];
	private _driver = _ride get "driver";
	_ride set ["movedAt", time];
	_ride set ["lastPosition", getPosATL (_ride get "car")];
	[_driver, "RIDE", _position] remoteExec ["EOT_fnc_steerDriver", _driver];
};

EOT_fnc_sayInRide = {
	params ["_ride", "_text"];
	private _car = _ride get "car";
	{
		if (_x in _car || {(_x distance _car) < 20}) then {
			[_x, "EOT_fnc_showCaption", ["Driver", _text, false]] call EOT_fnc_sendToPlayer;
		};
	} forEach (call A3E_fnc_GetPlayers);
};

// --- Getting in ---
EOT_fnc_listRides = {
	params ["_player", "_ride"];
	private _car = _ride get "car";
	private _position = getPosATL _car;
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _problem = [[_player] call EOT_fnc_hasVisibleWeapon, [_player] call EOT_fnc_isDisguised, _car emptyPositions "Cargo"] call EOT_fnc_judgeRider;
	([_ride, _position] call EOT_fnc_listDestinations) apply {
		([_x] call EOT_fnc_destinationOf) params ["_place", "_target"];
		private _price = [_ride get "kind", _target distance2D _position] call EOT_fnc_ridePrice;
		private _right = [_problem, format ["%1 km, %2 euros", ((_target distance2D _position) / 1000) toFixed 1, _price]] select (_problem == "");
		["RIDE:" + _x, format ["To %1", _place], _right, _problem == "" && {_cash >= _price}]
	}
};

EOT_fnc_boardRide = {
	params ["_player", "_ride", "_destinationId"];
	private _car = _ride get "car";
	([_destinationId] call EOT_fnc_destinationOf) params ["_place", "_target"];
	private _price = [_ride get "kind", _target distance2D _car] call EOT_fnc_ridePrice;
	[_player, -_price] call EOT_fnc_changeCash;
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	(_ride get "paid") set [_playerId, _price];
	private _road = [_target, 200] call EOT_fnc_findRoad;
	private _stop = [_destinationId, _place, _road param [0, _target]];
	private _stops = _ride get "stops";
	if (_stops findIf {(_x # 0) == _destinationId} < 0) then {
		_stops pushBack _stop;
	};
	// The bus goes along its line, in whatever order the tickets were bought
	if ((_ride get "kind") == "BUS") then {
		private _line = [_ride get "hub", EOT_busStops] call EOT_fnc_townsOnLine;
		_ride set ["stops", [_stops, [], {_line find (_x # 0)}, "ASCEND"] call BIS_fnc_sortBy];
	} else {
		_ride set ["waitsUntil", time + EOT_companionWait];
		[_car] call EOT_fnc_removeService;
	};
	[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
	[_player, _car] remoteExec ["moveInCargo", _player];
	[_ride, format ["To %1. Get in, all of you.", _place]] call EOT_fnc_sayInRide;
};

// Taxis and buses. An ordinary car becomes one when somebody asks its driver for a lift
EOT_fnc_viewRide = {
	params ["_player", "_service"];
	private _ride = _service get "ride";
	// Who has paid is sitting in it by now
	if ((([_player] call EOT_fnc_playerState) get "id") in (_ride get "paid")) exitWith {
		[]
	};
	private _isBus = (_ride get "kind") == "BUS";
	private _title = ["Taxi", "Bus"] select _isBus;
	private _line = ["Where to?", format ["We leave in %1 seconds.", round (((_ride get "waitsUntil") - time) max 0)]] select _isBus;
	[_title, [_line], [_player, _ride] call EOT_fnc_listRides]
};

EOT_fnc_useRide = {
	params ["_player", "_service", "_row"];
	[_player, _service get "ride", _row select [5]] call EOT_fnc_boardRide;
};

// --- Once a second ---
EOT_fnc_updateRides = {
	[EOT_rideGroups] call A3E_fnc_removeDistantGroups;
	private _players = call A3E_fnc_GetPlayers;
	{
		[_x, _players] call EOT_fnc_updateRide;
	} forEach EOT_rides;
	EOT_rides = EOT_rides select {
		!(_x getOrDefault ["isOver", false])
	};
};

EOT_fnc_updateRide = {
	params ["_ride", "_players"];
	private _car = _ride get "car";
	private _driver = _ride get "driver";
	private _canDrive = alive _driver && {lifeState _driver != "INCAPACITATED"} && {alive _car} && {driver _car == _driver};
	if (!_canDrive) exitWith {
		[_ride] call EOT_fnc_closeRide;
	};
	private _aboard = _players select {_x in _car};
	private _phase = _ride get "phase";
	if (_phase in ["COMING", "WAITING"] && {[_ride, _players] call EOT_fnc_isRideRobbed}) exitWith {};

	private _isChecked = _aboard findIf {
		_x getVariable ["EOT_isChallenged", false] || {(_x getVariable ["EOT_custody", ""]) != ""}
	} >= 0;
	private _isTrouble = _aboard findIf {
		time < (([_x] call EOT_fnc_playerState) get "hostileUntil") || {[_x] call EOT_fnc_hasVisibleWeapon}
	} >= 0;
	private _goal = _ride get "pickup";
	if ((_ride get "stops") isNotEqualTo []) then {
		_goal = ((_ride get "stops") # 0) # 2;
	};
	private _hasArrived = (_car distance2D _goal) < EOT_rideStopRange;
	private _nextPhase = [_phase, _isChecked, _hasArrived, _ride get "mustStop" || _isTrouble] call EOT_fnc_nextRidePhase;
	_ride set ["phase", _nextPhase];
	if (_nextPhase != _phase) then {
		[_ride, _nextPhase, _isTrouble] call EOT_fnc_enterRidePhase;
	};

	switch (_nextPhase) do {
		case "COMING": {
			[_ride, _goal] call EOT_fnc_keepMoving;
			if (time > (_ride get "waitsUntil")) then {
				[_ride] call EOT_fnc_endRide;
			};
		};
		case "WAITING": {
			[_ride, _players, _aboard] call EOT_fnc_waitForRiders;
		};
		case "DRIVING": {
			if (_aboard isEqualTo []) exitWith {
				[_ride] call EOT_fnc_endRide;
			};
			[_ride, _goal] call EOT_fnc_keepMoving;
		};
		case "HALTED": {
			if (_aboard isEqualTo []) then {
				[_ride] call EOT_fnc_endRide;
			};
		};
		case "ARRIVED": {
			[_ride, _aboard] call EOT_fnc_letRidersOut;
		};
	};
};

EOT_fnc_enterRidePhase = {
	params ["_ride", "_phase", "_isTrouble"];
	private _driver = _ride get "driver";
	private _stops = _ride get "stops";
	if (_phase == "DRIVING") exitWith {
		[_ride, (_stops # 0) # 2] call EOT_fnc_driveTo;
	};
	[_driver, "HALT"] remoteExec ["EOT_fnc_steerDriver", _driver];
	switch (_phase) do {
		case "WAITING": {
			_ride set ["waitsUntil", time + EOT_rideWait];
			private _label = ["Taxi", "Bus"] select ((_ride get "kind") == "BUS");
			[_ride get "car", "RIDE", _label, createHashMapFromArray [["ride", _ride]]] call EOT_fnc_addService;
			[_ride, ["Somebody called a taxi?", "All aboard!"] select ((_ride get "kind") == "BUS")] call EOT_fnc_sayInRide;
		};
		case "HALTED": {
			[_ride, "They want us to stop. Stay calm."] call EOT_fnc_sayInRide;
		};
		case "ARRIVED": {
			_ride set ["waitsUntil", time + EOT_rideUnloadTime];
			private _text = format ["Here we are: %1.", (_stops # 0) # 1];
			if (_isTrouble) then {
				_text = "I want no part in this. Out of my car!";
				_ride set ["stops", [_stops # 0]];
			} else {
				if (_ride get "mustStop") then {
					_text = "As you like. Mind the road.";
				};
			};
			[_ride, _text] call EOT_fnc_sayInRide;
		};
	};
};

// The bus keeps to its time. A taxi or a lift leaves once the friends of whoever paid are in
EOT_fnc_waitForRiders = {
	params ["_ride", "_players", "_aboard"];
	private _car = _ride get "car";
	private _isTimeUp = time > (_ride get "waitsUntil");
	private _isSomebodyMissing = _players findIf {
		!(_x in _car) && {(_x distance _car) < 15} && {(_x getVariable ["EOT_custody", ""]) == ""}
	} >= 0 && {(_car emptyPositions "Cargo") > 0};
	private _hasFare = (_ride get "stops") isNotEqualTo [];
	private _mayLeave = _hasFare && {_aboard isNotEqualTo []} && {(_ride get "kind") != "BUS"} && {!_isSomebodyMissing};
	if (!_isTimeUp && {!_mayLeave}) exitWith {};
	[_car] call EOT_fnc_removeService;
	if (_aboard isEqualTo [] || {!_hasFare}) exitWith {
		[_ride] call EOT_fnc_endRide;
	};
	_ride set ["phase", "DRIVING"];
	[_ride, "DRIVING", false] call EOT_fnc_enterRidePhase;
};

EOT_fnc_letRidersOut = {
	params ["_ride", "_aboard"];
	private _isLast = count (_ride get "stops") <= 1;
	private _isTimeUp = time > (_ride get "waitsUntil");
	if (!_isTimeUp && {_aboard isNotEqualTo []}) exitWith {};
	if (!_isLast && {_aboard isNotEqualTo []}) exitWith {
		// Who wants to go further stays in his seat
		if !(_ride get "mustStop") then {
			(_ride get "stops") deleteAt 0;
		};
		_ride set ["mustStop", false];
		_ride set ["phase", "DRIVING"];
		[_ride, "DRIVING", false] call EOT_fnc_enterRidePhase;
	};
	{
		[_x] remoteExec ["moveOut", _x];
	} forEach _aboard;
	[_ride] call EOT_fnc_endRide;
};

/* Arma's drivers get stuck now and then. First he tries again, then he is put back onto the road a little
   further on, and in the end he gives the money back. */
EOT_fnc_keepMoving = {
	params ["_ride", "_goal"];
	private _car = _ride get "car";
	if ((_car distance2D (_ride get "lastPosition")) > 15) then {
		_ride set ["lastPosition", getPosATL _car];
		_ride set ["movedAt", time];
	};
	if (time < (_ride get "movedAt") + EOT_rideStuckTime) exitWith {};
	private _count = (_ride get "stuckCount") + 1;
	_ride set ["stuckCount", _count];
	if (_count > 6 || {!canMove _car}) exitWith {
		[_ride, "The engine is dead. Here is your money back."] call EOT_fnc_sayInRide;
		{
			private _paid = (_ride get "paid") getOrDefault [getPlayerUID _x, 0];
			if (_x in _car && {_paid > 0}) then {
				[_x, _paid] call EOT_fnc_changeCash;
			};
			if (_x in _car) then {
				[_x] remoteExec ["moveOut", _x];
			};
		} forEach (call A3E_fnc_GetPlayers);
		[_ride] call EOT_fnc_endRide;
	};
	if (_count mod 2 == 0) then {
		private _roads = (_car nearRoads 60) select {
			(_x distance2D _car) > 15 && {(roadsConnectedTo _x) isNotEqualTo []} && {((_x nearEntities ["AllVehicles", 7]) - [_car]) isEqualTo []}
		};
		_roads = [_roads, [], {_x distance2D _goal}, "ASCEND"] call BIS_fnc_sortBy;
		if (_roads isNotEqualTo []) then {
			private _road = _roads # 0;
			[_car, _road getDir ((roadsConnectedTo _road) # 0)] remoteExec ["setDir", _car];
			[_car, (getPosATL _road) vectorAdd [0, 0, 0.3]] remoteExec ["setPosATL", _car];
		};
	};
	[_ride, _goal] call EOT_fnc_driveTo;
};

// The same as with any other car that has stopped
EOT_fnc_isRideRobbed = {
	params ["_ride", "_players"];
	private _car = _ride get "car";
	if (abs speed _car > 5) exitWith {
		false
	};
	private _index = _players findIf {
		(_x distance _car) < 25 && {([_x, _car] call EOT_fnc_demandOn) == "THREAT"}
	};
	if (_index < 0) exitWith {
		false
	};
	private _robber = _players # _index;
	_ride set ["look", [_robber] call EOT_fnc_readLook];
	_ride set ["description", [_robber] call EOT_fnc_describePerson];
	_car setVariable ["EOT_ride", false, true];
	[_ride, _robber, "GET_OUT"] call EOT_fnc_giveUpCar;
	true
};

EOT_fnc_closeRide = {
	params ["_ride"];
	private _car = _ride get "car";
	_ride set ["isOver", true];
	[_car] call EOT_fnc_removeService;
	if (!isNull _car) then {
		_car setVariable ["EOT_ride", false, true];
	};
};

// From here on he is one car among others
EOT_fnc_endRide = {
	params ["_ride"];
	[_ride] call EOT_fnc_closeRide;
	[_ride] call EOT_fnc_rememberRiders;
	[_ride] call EOT_fnc_driveOn;
};

// He has heard the description on the news. What he knows is where he let them out
EOT_fnc_rememberRiders = {
	params ["_ride"];
	private _position = getPosATL (_ride get "car");
	private _headquarters = [A3E_VAR_Side_Ind] call EOT_fnc_headquartersOf;
	private _paid = _ride get "paid";
	private _index = (call A3E_fnc_GetPlayers) findIf {
		(getPlayerUID _x) in _paid && {(_x distance2D _position) < 60} && {[_headquarters, [_x] call EOT_fnc_readLook, _position, time] call EOT_fnc_isLookWanted}
	};
	if (_index < 0 || {random 1 > EOT_driverTellsShare}) exitWith {};
	private _rider = (call A3E_fnc_GetPlayers) # _index;
	private _place = [[_position] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["A driver let somebody out %1 whom we are looking for: %2.", _place, [_rider] call EOT_fnc_describePerson];
	[_ride get "driver", _position, _text, [_rider] call EOT_fnc_readLook] spawn EOT_fnc_phoneIn;
};

// --- Asking to be let out on the way ---
EOT_fnc_requestStopRide = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "stopRide", 2] call EOT_fnc_acceptRequest) exitWith {};
	private _index = EOT_rides findIf {
		_player in (_x get "car") && {(_x get "phase") == "DRIVING"}
	};
	if (_index >= 0) then {
		(EOT_rides # _index) set ["mustStop", true];
	};
};

// --- Works on every machine ---
// A passenger of somebody else. Where the car goes is not his decision
EOT_fnc_isRidden = {
	params ["_player"];
	private _car = objectParent _player;
	!isNull _car && {_car getVariable ["EOT_ride", false]} && {driver _car != _player}
};
