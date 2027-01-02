/* The living places of the island: one town in each district and every fuel station. Each is a record that
   always exists, and its things and people only appear while a player is near. Nothing that happened there
   is lost when it sleeps. Server only, except for the part marked as client. */

// --- Rules without side effects ---
EOT_fnc_districtName = {
	params ["_position"];
	format ["%1_%2", floor ((_position # 0) / EOT_districtSize), floor ((_position # 1) / EOT_districtSize)]
};

// District: its village markers, the largest first
EOT_fnc_groupDistricts = {
	params ["_markers"];
	private _districts = createHashMap;
	{
		_x params ["_position", "", "", "_size"];
		private _villages = _districts getOrDefault [[_position] call EOT_fnc_districtName, [], true];
		_villages pushBack [(_size # 0) * (_size # 1), _position];
	} forEach _markers;
	{
		_x sort false;
	} forEach (values _districts);
	_districts
};

/* [[[ID, metres to the closest player, is it awake], ...], [wake, sleep] in metres, [target, maximum]].
   Returns the IDs that should be awake. Places that are awake stay so a little longer, or they would flicker */
EOT_fnc_chooseAwake = {
	params ["_places", "_range", "_limits"];
	private _sorted = _places apply {
		_x params ["_id", "_distance", "_isAwake"];
		[_distance, _id, _isAwake]
	};
	_sorted sort true;
	private _awake = [];
	{
		_x params ["_distance", "_id", "_isAwake"];
		private _farthest = [_range # 0, _range # 1] select _isAwake;
		private _limit = [_limits # 0, _limits # 1] select _isAwake;
		if (_distance < _farthest && {count _awake < _limit}) then {
			_awake pushBack _id;
		};
	} forEach _sorted;
	_awake
};

/* What a district learns from a crime at one of its places. The power only matters for the fuel where there
   are pumps that need it. */
EOT_fnc_crimeCategory = {
	params ["_isStation", "_hasPumps", "_isAboutSupply", "_look"];
	if (_isStation || {_isAboutSupply && _hasPumps}) exitWith {
		"fuel"
	};
	_look call EOT_fnc_loudCategory
};

/* Why a place is shut, or "" when it is open. Stations that closed because of fuel open again when the district
   has calmed down, and careful owners do not open at night. */
EOT_fnc_closureReason = {
	params ["_currentTime", "_closedUntil", "_reason", "_isAboutFuel", "_fuel", "_loudCiv", "_isDark"];
	switch (true) do {
		case (_currentTime < _closedUntil && {!_isAboutFuel || {_fuel > 0}}): {_reason};
		case (_loudCiv >= 2 && _isDark): {"Closed until it is light, because of the robberies."};
		default {""};
	}
};

// --- Records ---
EOT_fnc_createHubs = {
	EOT_hubs = createHashMap;
	EOT_districts = createHashMap;
	{
		private _villages = _y;
		// A district without a good village still gets its largest one
		private _index = _villages findIf {
			((_x # 1) nearRoads 100) isNotEqualTo [] && {!isNull ([_x # 1, 120] call A3E_fnc_findBuildingNearby)}
		};
		(_villages # (_index max 0)) params ["_area", "_position"];
		[_x, _position, _area >= EOT_largeHubArea, false] call EOT_fnc_addHub;
	} forEach ([a3e_villageMarkers] call EOT_fnc_groupDistricts);

	{
		private _pumps = _x;
		private _position = getPosATL (_pumps # 0);
		private _hub = [_position, EOT_stationReach] call EOT_fnc_findHub;
		if (count _hub == 0 || {(_hub get "pumps") isNotEqualTo []}) then {
			_hub = [format ["STATION%1", _forEachIndex], _position, false, true] call EOT_fnc_addHub;
		};
		_hub set ["pumps", _pumps];
		_hub set ["tank", EOT_stationTank call EOT_fnc_randomBetween];
	} forEach (call EOT_fnc_findStations);
	diag_log format ["Escape 2.0: %1 places, %2 of them with fuel.", count EOT_hubs, {(_x get "pumps") isNotEqualTo []} count (values EOT_hubs)];
};

EOT_fnc_addHub = {
	params ["_id", "_position", "_isLarge", "_isStation"];
	private _place = [_position] call EOT_fnc_describePlace;
	private _hub = createHashMapFromArray [
		["id", _id],
		["position", [_position # 0, _position # 1, 0]],
		["place", _place],
		["isLarge", _isLarge],
		["isStation", _isStation],
		["stock", createHashMap],
		["freeUntil", -1],
		["plan", createHashMap],
		["isAwake", false],
		["hasPeople", false],
		["objects", []],
		["people", []],
		["clerk", objNull],
		["hasClerk", true],
		["isVanGone", false],
		["till", round ([60, 320] call EOT_fnc_randomBetween)],
		["closedUntil", -1],
		["closedReason", ""],
		["isClosedForFuel", false],
		["knownFaces", []],
		["unlockedUntil", -1],
		["isReporting", false],
		["leftAt", time],
		["pumps", []],
		["tank", 0],
		["powerAt", time]
	];
	[_hub] call EOT_fnc_createPower;
	[_hub] call EOT_fnc_fillStock;
	EOT_hubs set [_id, _hub];
	_hub
};

// Pumps that stand together are one station
EOT_fnc_findStations = {
	private _mapCentre = [worldSize / 2, worldSize / 2, 0];
	private _pumps = [];
	{
		{
			_pumps pushBackUnique _x;
		} forEach (nearestObjects [getPosATL _x, EOT_pumpTypes, 40]);
	} forEach (nearestTerrainObjects [_mapCentre, ["FUELSTATION"], worldSize, false, true]);
	private _stations = [];
	{
		private _pump = _x;
		private _index = _stations findIf {
			((_x # 0) distance2D _pump) < 60
		};
		if (_index < 0) then {
			_stations pushBack [_pump];
		} else {
			(_stations # _index) pushBack _pump;
		};
	} forEach _pumps;
	_stations
};

// The closest place within a distance, or an empty map
EOT_fnc_findHub = {
	params ["_position", "_radius"];
	private _found = createHashMap;
	private _closestDistance = _radius;
	{
		private _distance = (_y get "position") distance2D _position;
		if (_distance < _closestDistance) then {
			_closestDistance = _distance;
			_found = _y;
		};
	} forEach EOT_hubs;
	_found
};

// --- What people think in a district. What the army has learned there is in fn_memoryStore.sqf ---
EOT_fnc_districtAt = {
	params ["_position"];
	private _name = [_position] call EOT_fnc_districtName;
	if !(_name in EOT_districts) then {
		EOT_districts set [_name, createHashMapFromArray [["reputation", 0]]];
	};
	EOT_districts get _name
};

// From -4 to 4. People talk, but only within their district
EOT_fnc_changeReputation = {
	params ["_position", "_amount"];
	private _district = [_position] call EOT_fnc_districtAt;
	_district set ["reputation", (((_district get "reputation") + _amount) max -4) min 4];
};

// --- Every five seconds ---
EOT_fnc_updateHubs = {
	private _players = call A3E_fnc_GetPlayers;
	if (_players isEqualTo []) exitWith {};
	private _distances = createHashMap;
	{
		private _position = _y get "position";
		_distances set [_x, selectMin (_players apply {_x distance2D _position})];
	} forEach EOT_hubs;

	{
		_x params ["_key", "_range", "_wake", "_sleep"];
		private _places = (keys EOT_hubs) apply {
			[_x, _distances get _x, (EOT_hubs get _x) get _key]
		};
		private _awake = [_places, _range, EOT_activeHubs] call EOT_fnc_chooseAwake;
		{
			_x params ["_id", "", "_isAwake"];
			if (_isAwake && {!(_id in _awake)}) then {
				[EOT_hubs get _id] call _sleep;
			};
			if (!_isAwake && {_id in _awake}) then {
				[EOT_hubs get _id] call _wake;
			};
		} forEach _places;
	} forEach [
		["hasPeople", EOT_peopleRange, EOT_fnc_wakePeople, EOT_fnc_sleepPeople],
		["isAwake", EOT_propRange, EOT_fnc_wakeHub, EOT_fnc_sleepHub]
	];

	{
		if (_y get "isAwake") then {
			[_y] call EOT_fnc_updatePower;
		};
		if (_y get "hasPeople") then {
			[_y] call EOT_fnc_watchClerk;
		};
	} forEach EOT_hubs;
	{
		[_x] call EOT_fnc_refreshTerminal;
	} forEach (EOT_radio get "masts");
	[_players] call EOT_fnc_shareHubLights;
};

// Where everything of a place stands. Worked out on the first visit, because it costs some time
EOT_fnc_planHub = {
	params ["_hub"];
	private _plan = _hub get "plan";
	if (count _plan > 0) exitWith {
		_plan
	};
	private _centre = _hub get "position";
	// People look for a shop along the street, in front of a house
	private _house = [_centre, 120] call A3E_fnc_findBuildingNearby;
	private _streetCentre = [getPosATL _house, _centre] select (isNull _house);
	private _road = [_streetCentre, 120] call EOT_fnc_findRoad;
	private _anchor = _road param [0, _centre];
	if (_hub get "isStation" || {(_hub get "pumps") isNotEqualTo []}) then {
		_anchor = getPosATL ((_hub get "pumps") # 0);
	};
	_plan set ["anchor", _anchor];
	private _taken = [];
	if ((_hub get "pumps") isEqualTo []) then {
		private _interior = [_anchor] call EOT_fnc_indoorCounter;
		if (_interior isNotEqualTo []) then {
			_plan set ["inside", true];
			_plan set ["COUNTER", _interior];
		};
	};
	{
		_x params ["_name", "_near", "_far", "_radius"];
		if (_name in _plan) then {
			continue;
		};
		private _centreOfSearch = (_plan getOrDefault ["COUNTER", [_anchor]]) # 0;
		private _pad = [_centreOfSearch, _near, _far, _radius, _taken] call EOT_fnc_findPad;
		if (_pad isNotEqualTo []) then {
			_plan set [_name, _pad];
			// The things are not there yet, so the next pad has to be told about this one and its customer
			_pad params ["_position", "_stand"];
			_taken pushBack [_position, _stand, 2 * _radius];
		};
	} forEach [
		["COUNTER", 4, 40, 1.5],
		["SIGN", 4, 16, 0.8],
		["CRATES", 6, 20, 1.5],
		["GENERATOR", 9, 50, 1.3],
		["PHONE", 12, 40, 0.7],
		["BUSSTOP", 4, 60, 2],
		["VAN", 16, 60, 3.5]
	];
	if !("COUNTER" in _plan) then {
		// Keep a seller at the goods even in a town with only one usable pad.
		if ("CRATES" in _plan) then {
			_plan set ["COUNTER", _plan deleteAt "CRATES"];
		};
	};
	// From now on it is known where in the town the shop is
	if ("COUNTER" in _plan && {(_hub get "pumps") isEqualTo []}) then {
		([_hub get "id"] call EOT_fnc_markName) setMarkerPos ((_plan get "COUNTER") # 0);
	};
	_plan
};

EOT_fnc_placeProp = {
	params ["_hub", "_name", "_types"];
	private _pad = (_hub get "plan") getOrDefault [_name, []];
	private _type = [_types] call EOT_fnc_pickClass;
	if (_pad isEqualTo [] || {_type == ""}) exitWith {
		objNull
	};
	_pad params ["_position", "_stand"];
	private _object = createVehicle [_type, _position, [], 0, "CAN_COLLIDE"];
	_object setDir (_position getDir _stand);
	_object setPosATL [_position # 0, _position # 1, 0];
	_object setVectorUp (surfaceNormal _position);
	(_hub get "objects") pushBack _object;
	_object
};

EOT_fnc_wakeHub = {
	params ["_hub"];
	[_hub] call EOT_fnc_planHub;
	_hub set ["isAwake", true];
	if (time > (_hub get "leftAt") + EOT_restockTime) then {
		[_hub] call EOT_fnc_restockHub;
	};
	private _sign = [_hub, "SIGN", ["Land_Noticeboard_F", "Land_InfoStand_V1_F"]] call EOT_fnc_placeProp;
	// Its face is for the street, or for who stands at the pumps
	if (!isNull _sign) then {
		_sign setDir (_sign getDir ((_hub get "plan") get "anchor"));
		[_sign, "SHOP_SIGN", "Shop directions", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	};
	_hub set ["sign", _sign];
	[_hub] call EOT_fnc_stockCounter;
	private _crates = [_hub, "CRATES", ["Land_CratesWooden_F", "Land_Pallets_stack_F"]] call EOT_fnc_placeProp;
	if (!isNull _crates) then {
		// Also there when nobody is, for those who help themselves
		private _isInside = "inside" in (_hub get "plan");
		[_crates, ["SHOP", "SHOP_SIGN"] select _isInside, ["Goods", "Shop directions"] select _isInside, createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	};
	[_hub] call EOT_fnc_offerJobs;
	private _phone = [_hub, "PHONE", ["Land_PhoneBooth_02_F", "Land_PhoneBooth_01_F"]] call EOT_fnc_placeProp;
	_hub set ["phone", _phone];
	if (!isNull _phone) then {
		[_phone, "PHONE", "Payphone", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	};
	if !(_hub get "isStation") then {
		private _busStop = [_hub, "BUSSTOP", EOT_busStopTypes] call EOT_fnc_placeProp;
		_hub set ["busStop", _busStop];
		if (!isNull _busStop) then {
			[_busStop, "BUSSTOP", "Bus timetable", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
		};
	};
	private _generator = [_hub, "GENERATOR", EOT_generatorTypes] call EOT_fnc_placeProp;
	_hub set ["generator", _generator];
	if (!isNull _generator) then {
		if ((_hub get "powerState") == "DESTROYED") then {
			_generator setDamage [1, false];
		};
		[_generator, "GENERATOR", "Generator", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	};
	{
		[_x, "PUMP", "Fuel pump", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	} forEach (_hub get "pumps");
	if !(_hub get "isVanGone") then {
		private _van = [_hub, "VAN", ["C_Van_01_box_F", "C_Van_01_transport_F", "C_Offroad_01_F"]] call EOT_fnc_placeProp;
		_hub set ["van", _van];
		_van setFuel 0.2;
	};
};

EOT_fnc_sleepHub = {
	params ["_hub"];
	_hub set ["isAwake", false];
	_hub set ["leftAt", time];
	[_hub] call EOT_fnc_updatePower;
	{
		[_x] call EOT_fnc_removeService;
	} forEach (_hub get "pumps");
	private _van = _hub getOrDefault ["van", objNull];
	private _plannedPosition = ((_hub get "plan") getOrDefault ["VAN", [[0, 0, 0]]]) # 0;
	if (!isNull _van && {!alive _van || {(_van distance2D _plannedPosition) > 25}}) then {
		// Somebody has taken it. It is his now
		_hub set ["isVanGone", true];
		_hub set ["objects", (_hub get "objects") - [_van]];
	};
	{
		[_x] call EOT_fnc_removeService;
		deleteVehicle _x;
	} forEach (_hub get "objects");
	_hub set ["objects", []];
	_hub set ["food", []];
};

// Nobody was here for a while. Deliveries have come, and somebody has looked after the generator
EOT_fnc_restockHub = {
	params ["_hub"];
	if (([_hub] call EOT_fnc_closureOf) != "") exitWith {};
	_hub set ["hasClerk", true];
	[_hub] call EOT_fnc_fillStock;
	_hub set ["till", (_hub get "till") max round ([60, 320] call EOT_fnc_randomBetween)];
	if ((_hub get "pumps") isNotEqualTo []) then {
		_hub set ["tank", (_hub get "tank") max (EOT_stationTank call EOT_fnc_randomBetween)];
	};
	if ((_hub get "powerState") in ["NOFUEL", "OFF"]) then {
		_hub set ["powerState", "RUNNING"];
	};
	_hub set ["generatorFuel", (_hub get "generatorFuel") max (EOT_generatorFuel # 0)];
};

// --- People ---
EOT_fnc_createCivilian = {
	params ["_position", "_direction"];
	private _types = missionNamespace getVariable ["A3E_UNITS_civilian_InfantryTypes", ["C_man_1", "C_man_polo_1_F", "C_man_polo_2_F", "C_man_polo_4_F"]];
	private _group = createGroup [civilian, true];
	private _civilian = _group createUnit [selectRandom _types, _position, [], 0, "CAN_COLLIDE"];
	_civilian setPosATL _position;
	_civilian setDir _direction;
	_civilian disableAI "MOVE";
	_civilian setUnitPos "UP";
	_civilian setVariable ["EOT_stance", "UP"];
	_group setBehaviour "CARELESS";
	_group enableDynamicSimulation true;
	[_civilian] call A3E_fnc_onCivilianSpawn;
	_civilian
};

EOT_fnc_wakePeople = {
	params ["_hub"];
	[_hub] call EOT_fnc_planHub;
	_hub set ["hasPeople", true];
	[_hub] call EOT_fnc_wakeContacts;
	if (([_hub] call EOT_fnc_closureOf) == "") then {
		[_hub] call EOT_fnc_placeClerk;
	};
};

EOT_fnc_placeClerk = {
	params ["_hub"];
	private _pad = (_hub get "plan") getOrDefault ["COUNTER", []];
	if (_pad isEqualTo [] || {!(_hub get "hasClerk")}) exitWith {};
	_pad params ["_position", "_stand"];
	private _clerk = [_position, _position getDir _stand] call EOT_fnc_createCivilian;
	_hub set ["clerk", _clerk];
	(_hub get "people") pushBack _clerk;
	[_clerk, "SHOP", "Owner", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
};

EOT_fnc_sleepPeople = {
	params ["_hub"];
	_hub set ["hasPeople", false];
	{
		[_x] call EOT_fnc_removeService;
		deleteVehicle _x;
	} forEach (_hub get "people");
	_hub set ["people", []];
	_hub set ["clerk", objNull];
};

EOT_fnc_watchClerk = {
	params ["_hub"];
	private _clerk = _hub get "clerk";
	if (_hub get "hasClerk" && {!isNull _clerk} && {!alive _clerk}) then {
		_hub set ["hasClerk", false];
		// The next one has not met anybody yet
		_hub set ["knownFaces", []];
		[_hub, "The owner is dead."] call EOT_fnc_closeHub;
	};
	[_hub, _clerk] call EOT_fnc_updateClerk;
};

// He goes home when the place shuts and comes back when it opens, while nobody is looking
EOT_fnc_updateClerk = {
	params ["_hub", "_clerk"];
	private _isShut = ([_hub] call EOT_fnc_closureOf) != "";
	if (isNull _clerk) exitWith {
		private _counter = ((_hub get "plan") getOrDefault ["COUNTER", [_hub get "position"]]) # 0;
		if (!_isShut && {_hub get "hasClerk"} && {[_counter] call EOT_fnc_isUnseen}) then {
			[_hub] call EOT_fnc_placeClerk;
		};
	};
	private _mayLeave = alive _clerk && {lifeState _clerk != "INCAPACITATED"} && {!(_hub get "isReporting")};
	if (_isShut && {_mayLeave} && {[getPosATL _clerk, EOT_serviceReach * 4] call EOT_fnc_isUnseen}) then {
		[_clerk] call EOT_fnc_removeService;
		_hub set ["people", (_hub get "people") - [_clerk]];
		_hub set ["clerk", objNull];
		deleteVehicle _clerk;
	};
};

EOT_fnc_closureOf = {
	params ["_hub"];
	private _position = _hub get "position";
	[
		time,
		_hub get "closedUntil",
		_hub get "closedReason",
		_hub get "isClosedForFuel",
		["fuel", _position] call EOT_fnc_adaptationLevel,
		["loudCiv", _position] call EOT_fnc_adaptationLevel,
		sunOrMoon < 0.4
	] call EOT_fnc_closureReason
};

EOT_fnc_closeHub = {
	params ["_hub", "_reason", ["_isAboutFuel", false]];
	_hub set ["closedUntil", time + (EOT_closedTime call EOT_fnc_randomBetween)];
	_hub set ["closedReason", _reason];
	_hub set ["isClosedForFuel", _isAboutFuel];
};

// Trouble at one station shuts all of them in the district
EOT_fnc_closeStations = {
	params ["_position"];
	private _district = [_position] call EOT_fnc_districtName;
	{
		private _isNeighbour = (_x get "pumps") isNotEqualTo [] && {([_x get "position"] call EOT_fnc_districtName) == _district};
		// A dead owner does not open again because the district is calm
		if (_isNeighbour && {_x get "hasClerk"}) then {
			[_x, "Closed after the trouble about fuel.", true] call EOT_fnc_closeHub;
		};
	} forEach (values EOT_hubs);
};

// Somebody is here and does business
EOT_fnc_isHubOpen = {
	params ["_hub"];
	private _clerk = _hub get "clerk";
	alive _clerk && {lifeState _clerk != "INCAPACITATED"} && {([_hub] call EOT_fnc_closureOf) == ""}
};

// --- Calls for help ---
// Somebody with a gun watches the witness, who will not reach for a phone
EOT_fnc_isUnderControl = {
	params ["_person"];
	(call A3E_fnc_GetPlayers) findIf {
		private _angle = _x getRelDir _person;
		(_x distance _person) < 25
		&& {[_x] call EOT_fnc_hasVisibleWeapon}
		&& {_angle < 35 || {_angle > 325}}
		&& {[_x, _person] call EOT_fnc_hasSightline}
	} >= 0
};

// Whoever saw it: the owner, or a passer-by. objNull when nobody did
EOT_fnc_findReporter = {
	params ["_hub", "_player"];
	private _clerk = _hub get "clerk";
	private _bystanders = (_player nearEntities ["CAManBase", 60]) select {
		side group _x == civilian && {!isPlayer _x} && {alive _x} && {lifeState _x != "INCAPACITATED"}
	};
	private _witnesses = ([_clerk] + _bystanders) select {
		!isNull _x && {alive _x} && {lifeState _x != "INCAPACITATED"} && {[_x, _player] call EOT_fnc_hasSightline}
	};
	_witnesses param [0, objNull]
};

// [place, player, what is said about it, is it about fuel or power]. Returns false when nobody saw anything
EOT_fnc_reportCrime = {
	params ["_hub", "_player", "_offence", ["_isAboutSupply", false]];
	private _reporter = [_hub, _player] call EOT_fnc_findReporter;
	if (isNull _reporter || {_hub get "isReporting"}) exitWith {
		false
	};
	_hub set ["isReporting", true];
	// He remembers who it was, whether his call gets through or not
	if (_reporter isEqualTo (_hub get "clerk")) then {
		(_hub get "knownFaces") pushBackUnique (([_player] call EOT_fnc_playerState) get "id");
	};
	private _look = [_player] call EOT_fnc_readLook;
	private _category = [_hub get "isStation", (_hub get "pumps") isNotEqualTo [], _isAboutSupply, _look] call EOT_fnc_crimeCategory;
	[_hub, _reporter, _offence, [_player] call EOT_fnc_describePerson, _look, _category] spawn EOT_fnc_callForHelp;
	true
};

/* He waits until nobody points a gun at him, and then needs a few seconds on the phone. Turning back to
   him, stopping him or cutting the line in time means that nobody hears of it. */
EOT_fnc_callForHelp = {
	params ["_hub", "_reporter", "_offence", "_description", "_look", "_category"];
	private _phone = _hub getOrDefault ["phone", objNull];
	// A payphone needs the battery of the place, a cellphone does not
	private _usesPayphone = !isNull _phone && {random 1 < 0.4};
	private _giveUpAt = time + 300;
	private _hasReported = false;
	while {!_hasReported && {alive _reporter} && {time < _giveUpAt}} do {
		sleep ([3, 8] call EOT_fnc_randomBetween);
		private _canCall = alive _reporter
			&& {lifeState _reporter != "INCAPACITATED"}
			&& {!([_reporter] call EOT_fnc_isUnderControl)}
			&& {!_usesPayphone || {[_hub] call EOT_fnc_hasPhonePower}};
		if (!_canCall) then {
			continue;
		};
		// He lowers his hands to make the call
		[_reporter, ""] remoteExec ["switchMove", 0];
		private _text = format ["Reports of %1 %2, can anyone report? They describe %3.", _offence, _hub get "place", _description];
		private _call = ["LOCAL", _reporter, _text, createHashMapFromArray [
			["hub", _hub],
			["position", [_hub get "position"] call EOT_fnc_quantizePosition],
			["look", _look],
			["category", _category],
			["usesPayphone", _usesPayphone],
			["isBroken", {
				params ["_transmission"];
				private _isCut = _transmission get "usesPayphone" && {!([_transmission get "hub"] call EOT_fnc_hasPhonePower)};
				_isCut || {[_transmission get "speaker"] call EOT_fnc_isUnderControl}
			}],
			["onSent", {
				params ["_transmission"];
				[_transmission] call EOT_fnc_receiveCrime;
			}]
		]] call EOT_fnc_transmit;
		waitUntil {
			sleep 0.5;
			!((_call get "status") in ["WAITING", "TRANSMITTING"])
		};
		_hasReported = (_call get "status") == "SENT";
	};
	_hub set ["isReporting", false];
};

// What they know is the place and the clothes, and not where anybody is now
EOT_fnc_receiveCrime = {
	params ["_transmission"];
	private _hub = _transmission get "hub";
	private _position = _transmission get "position";
	["SIGHTING", _position, 0, 150, EOT_lookLifetime call EOT_fnc_randomBetween, createHashMapFromArray [["look", _transmission get "look"]]] call EOT_fnc_raiseAlert;
	[_transmission get "category", _transmission] call EOT_fnc_adaptDistrict;
	[_position, -2] call EOT_fnc_changeReputation;
	if ((_transmission get "category") == "fuel") then {
		[_hub get "position"] call EOT_fnc_closeStations;
	} else {
		[_hub, "Closed after the trouble."] call EOT_fnc_closeHub;
	};
	// Soldiers in the street are bad for everybody who lives by not being noticed
	{
		[_x] call EOT_fnc_worsenContact;
	} forEach ([_hub] call EOT_fnc_contactsOf);
};

// --- Lights ---
// Each player gets the state of a place only when he comes near it or when it changes
EOT_fnc_shareHubLights = {
	params ["_players"];
	private _sites = values EOT_hubs;
	_sites append (EOT_ops get "terminals");
	{
		private _player = _x;
		private _shown = ([_player] call EOT_fnc_playerState) getOrDefault ["shownHubs", createHashMap, true];
		{
			private _site = _x;
			private _id = _site get "id";
			private _isNear = _site get "isAwake" && {(_player distance2D (_site get "position")) < (EOT_propRange # 1)};
			if (_isNear) then {
				private _shut = _id in EOT_hubs && {([_site] call EOT_fnc_closureOf) != ""};
				private _state = [[_site] call EOT_fnc_hasMainPower, _site get "powerState", _shut];
				if ((_shown getOrDefault [_id, []]) isNotEqualTo _state) then {
					_shown set [_id, _state];
					[_player, "EOT_fnc_showHub", [_id, _site get "position"] + _state + [_site getOrDefault ["generator", objNull], _site getOrDefault ["sign", objNull]]] call EOT_fnc_sendToPlayer;
				};
			} else {
				if (_id in _shown) then {
					_shown deleteAt _id;
					[_player, "EOT_fnc_hideHub", [_id, _site get "position"]] call EOT_fnc_sendToPlayer;
				};
			};
		} forEach _sites;
	} forEach _players;
};

// --- Client ---
EOT_fnc_switchLamps = {
	params ["_position", "_mode"];
	{
		_x switchLight _mode;
	} forEach (nearestObjects [_position, ["Lamps_base_F", "PowerLines_Small_base_F"], 200]);
};

EOT_fnc_hideHub = {
	params ["_id", "_position"];
	{
		deleteVehicle _x;
	} forEach (EOT_hubLights getOrDefault [_id, []]);
	EOT_hubLights deleteAt _id;
	[_position, "AUTO"] call EOT_fnc_switchLamps;
};

// Street lamps, a light over the sign, and a generator whose lamp, hum and exhaust tell its state
EOT_fnc_showHub = {
	params ["_id", "_position", "_hasPower", "_powerState", "_isShut", "_generator", "_sign"];
	[_id, _position] call EOT_fnc_hideHub;
	[_position, ["OFF", "AUTO"] select _hasPower] call EOT_fnc_switchLamps;
	// The terrain streams in, so pumps are closed again for whoever comes near
	[_position] call EOT_fnc_closePumps;
	private _lamps = [];
	private _addLamp = {
		params ["_object", "_height", "_colour", "_brightness"];
		if (isNull _object) exitWith {};
		private _lamp = "#lightpoint" createVehicleLocal (getPosATL _object);
		_lamp setLightColor _colour;
		_lamp setLightAmbient _colour;
		_lamp setLightBrightness _brightness;
		_lamp lightAttachObject [_object, [0, 0, _height]];
		_lamps pushBack _lamp;
	};
	private _colour = switch (_powerState) do {
		case "RUNNING": {[0.1, 1, 0.1]};
		case "NOFUEL": {[1, 0.6, 0.1]};
		case "FAULTY": {[1, 0.1, 0.1]};
		default {[]};
	};
	if (_colour isNotEqualTo []) then {
		[_generator, 1, _colour, 0.03] call _addLamp;
	};
	if (_hasPower && {!isNull _generator}) then {
		_lamps append ([_generator] call EOT_fnc_showEngine);
	};
	// A dark sign means that the place is shut
	if (_hasPower && {!_isShut}) then {
		[_sign, 2.4, [1, 0.85, 0.6], 0.25] call _addLamp;
	};
	EOT_hubLights set [_id, _lamps];
};
