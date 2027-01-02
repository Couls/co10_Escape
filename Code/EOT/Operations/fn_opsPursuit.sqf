/* What headquarters does about a vehicle that is reported again and again: wire across the road ahead, cars
   that try to ram it, soldiers with launchers, patrol boats, a helicopter. All of it goes to the place and
   the heading of the last report. Who has broken the line of sight is looked for where he was. Server only. */

EOT_fnc_createPursuit = {
	// Kind and quarter of the map: when each of its tokens is free again. And how often a vehicle was reported
	EOT_pursuit = createHashMapFromArray [["tokens", createHashMap], ["reports", createHashMap], ["launcherTeams", createHashMap]];
};

// --- Rule without side effects ---
EOT_fnc_choosePursuit = {
	params ["_category", "_isArmed", "_reportCount", ["_isEscalated", true]];
	if (!_isEscalated) exitWith {
		[]
	};
	switch (_category) do {
		case "SEA": {["BOAT"]};
		case "AIR": {[["AIRCRAFT"], ["INTERCEPT"]] select (_reportCount >= 2)};
		default {
			private _kinds = [];
			if (_reportCount >= 2) then {
				_kinds pushBack "SPIKES";
			};
			if (_reportCount >= 3) then {
				_kinds pushBack "RAMMER";
			};
			if (_isArmed) then {
				_kinds pushBack "LAUNCHERS";
			};
			_kinds
		};
	}
};

EOT_fnc_pursuitCapacity = {
	params ["_ceiling", "_supportLimit"];
	_ceiling min _supportLimit
};

// --- Vehicles of whatever mod, by what they can do ---
EOT_fnc_isArmedType = {
	params ["_className"];
	private _vehicles = configFile >> "CfgVehicles";
	if (_className isKindOf ["Tank", _vehicles] || {_className isKindOf ["Wheeled_APC_F", _vehicles]}) exitWith {
		true
	};
	private _hasWeapons = {
		params ["_config"];
		private _weapons = (getArray (_config >> "weapons")) select {
			private _weapon = toLowerANSI _x;
			// Horns, smoke and, with RHS, fire control systems and the smoke launchers 902 and M259
			_weapon != "" && {["horn", "smoke", "fake", "fcs", "_902", "m259"] findIf {_x in _weapon} < 0}
		};
		_weapons isNotEqualTo []
	};
	private _config = configFile >> "CfgVehicles" >> _className;
	[_config] call _hasWeapons || {
		("true" configClasses (_config >> "Turrets")) findIf {[_x] call _hasWeapons} >= 0
	}
};

EOT_fnc_vehicleCategory = {
	params ["_vehicle"];
	switch (true) do {
		case (_vehicle isKindOf "Ship"): {"SEA"};
		case (_vehicle isKindOf "Air"): {"AIR"};
		default {"LAND"};
	}
};

EOT_fnc_launcherTypes = {
	params ["_side"];
	([_side] call DUO_fnc_soldierTypes) select {
		(getArray (configFile >> "CfgVehicles" >> _x >> "weapons")) findIf {
			getNumber (configFile >> "CfgWeapons" >> _x >> "type") == 4
		} >= 0
	}
};

// Keep a slot while the order is on the air. A failed deployment frees only its own reservation.
EOT_fnc_releasePursuitSlot = {
	params ["_busyUntil", "_expiry"];
	private _index = _busyUntil find _expiry;
	if (_index >= 0) then {
		_busyUntil deleteAt _index;
	};
	_busyUntil
};

EOT_fnc_cancelPursuitOrder = {
	params ["_reservation"];
	_reservation params ["_key", "_expiry"];
	private _tokens = EOT_pursuit get "tokens";
	[_tokens getOrDefault [_key, []], _expiry] call EOT_fnc_releasePursuitSlot;
};

// --- Deciding ---
// A report about a vehicle has reached headquarters
EOT_fnc_considerPursuit = {
	params ["_alert", "_headquarters"];
	private _vehicleKey = _alert get "vehicleKey";
	private _reportKey = format ["%1/%2", _headquarters get "id", _vehicleKey];
	private _reports = EOT_pursuit get "reports";
	private _previous = _reports getOrDefault [_reportKey, createHashMap];
	private _count = 1;
	if (time < (_previous getOrDefault ["expiresAt", -1])) then {
		_count = (_previous get "count") + 1;
	};
	_reports set [_reportKey, createHashMapFromArray [["count", _count], ["expiresAt", _alert get "expiresAt"]]];
	[_reports, EOT_maxVehicles, "expiresAt"] call EOT_fnc_limitMap;
	private _position = _alert get "position";
	private _category = _alert getOrDefault ["category", "LAND"];
	private _scope = [_category, time < (_headquarters getOrDefault ["escalatedUntil", -1])] call EOT_fnc_pursuitScope;
	private _kinds = [_category, _alert getOrDefault ["isArmed", false], _count, _scope != "PATROL"] call EOT_fnc_choosePursuit;
	if ("INTERCEPT" in _kinds && {([_headquarters] call EOT_fnc_interceptorTypes) isEqualTo []}) then {
		_kinds = ["AIRCRAFT"];
	};
	private _quarter = format ["%1_%2", floor (2 * (_position # 0) / worldSize), floor (2 * (_position # 1) / worldSize)];
	{
		private _kind = _x;
		if (_kind == "AIRCRAFT") then {
			// The main support list tracks availability, active aircraft and loss cooldowns.
			[_position, _headquarters, _alert get "heading"] call EOT_fnc_sendHelicopter;
			continue;
		};
		(EOT_pursuitLimits get _kind) params ["_capacity", "_cooldown"];
		private _tokens = EOT_pursuit get "tokens";
		private _key = [_kind, _kind + _quarter] select (_kind in ["SPIKES", "LAUNCHERS"]);
		_capacity = [_capacity, DUO_maxSupport] call EOT_fnc_pursuitCapacity;
		if (_kind == "LAUNCHERS" && {!([_key] call EOT_fnc_launcherSectorFree)}) then {
			_capacity = 0;
		};
		if (_kind == "INTERCEPT" && {!([_headquarters] call EOT_fnc_canIntercept)}) then {
			_capacity = 0;
		};
		([_tokens getOrDefault [_key, []], time, _cooldown, _capacity] call EOT_fnc_takeToken) params ["_isGranted", "_busyUntil"];
		_tokens set [_key, _busyUntil];
		if (_isGranted) then {
			[_kind, _alert, _headquarters, [_key, _busyUntil # (count _busyUntil - 1)]] call EOT_fnc_announcePursuit;
		};
	} forEach _kinds;
};

EOT_fnc_announcePursuit = {
	params ["_kind", "_alert", "_headquarters", "_reservation"];
	private _order = switch (_kind) do {
		case "SPIKES": {"Put wire across the road"};
		case "RAMMER": {"Send a pursuit car"};
		case "LAUNCHERS": {"Send an anti-tank team"};
		case "BOAT": {"Send a patrol boat"};
		case "INTERCEPT": {"Scramble an intercept jet"};
	};
	private _text = format ["%1. %2. Last heading %3.", [_headquarters] call EOT_fnc_suspectOf, _order, [_alert get "heading"] call EOT_fnc_compassName];
	private _call = ["SECTOR", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["side", (_headquarters get "sides") # 0],
		["order", [_kind, _alert get "position", _alert get "heading", _headquarters, _alert get "vehicleKey", _reservation]],
		["reservation", _reservation],
		["onCancelled", {
			params ["_transmission"];
			[_transmission get "reservation"] call EOT_fnc_cancelPursuitOrder;
		}],
		["deadline", (_alert get "createdAt") + DUO_sightingLifetime],
		["onSent", {
			params ["_transmission"];
			if (time < (_transmission get "deadline")) then {
				(_transmission get "order") spawn EOT_fnc_sendPursuit;
			} else {
				[_transmission get "reservation"] call EOT_fnc_cancelPursuitOrder;
			};
		}]
	]] call EOT_fnc_transmit;
	if ((_call get "status") == "DROPPED") then {
		[_reservation] call EOT_fnc_cancelPursuitOrder;
	};
};

EOT_fnc_interceptorTypes = {
	params ["_headquarters"];
	([_headquarters, a3e_arr_CASplane] call DUO_fnc_ownVehicleTypes) select {
		_x isKindOf ["Plane", configFile >> "CfgVehicles"]
	}
};

EOT_fnc_canIntercept = {
	params ["_headquarters"];
	private _occupied = DUO_support select {
		!(_x get "isFinished") && {!(_x get "isRoutine")} && {(_x get "state") != "LEAVING"}
		&& {!((_x get "type") in ["SEARCH_HELICOPTER", "PATROL"] && {((_x get "headquarters") get "id") == (_headquarters get "id")})}
	};
	time >= ((_headquarters get "supportAvailableAt") getOrDefault ["INTERCEPT", 0])
	&& {count _occupied < DUO_maxSupport}
	&& {DUO_support findIf {(_x get "type") == "INTERCEPT" && {!(_x get "isFinished")}} < 0}
};

// Make one pass ahead of the reported heading. The pilot has to find the aircraft himself.
EOT_fnc_sendInterceptor = {
	params ["_position", "_heading", "_headquarters"];
	if !([_headquarters] call EOT_fnc_canIntercept) exitWith {false};
	private _types = [_headquarters] call EOT_fnc_interceptorTypes;
	if (_types isEqualTo []) exitWith {false};
	{
		if ((_x get "type") == "SEARCH_HELICOPTER" && {((_x get "headquarters") get "id") == (_headquarters get "id")} && {(_x get "state") != "LEAVING"}) then {
			[_x] call DUO_fnc_sendHome;
		};
	} forEach DUO_support;
	private _destination = _position getPos [EOT_interceptLead, _heading];
	private _flight = [_headquarters, "INTERCEPT", _destination] call EOT_fnc_divertFlight;
	if (count _flight == 0) then {
		private _base = [_position, _heading] call EOT_fnc_airResponseBase;
		([selectRandom _types, _headquarters get "sides", _base] call DUO_fnc_createAircraft) params ["_jet", "_group"];
		_flight = ["INTERCEPT", _jet, _group, EOT_fnc_updateInterceptor] call DUO_fnc_addSupport;
	};
	private _jet = _flight get "vehicle";
	private _group = _flight get "group";
	_flight set ["update", EOT_fnc_updateInterceptor];
	_flight set ["searchUntil", time + DUO_sightingLifetime];
	_group setVariable ["DUO_exempt", true];
	_jet flyInHeight EOT_interceptHeight;
	[_group, _destination, "SAD", "AWARE"] call DUO_fnc_giveOrder;
	true
};

EOT_fnc_updateInterceptor = {
	params ["_support"];
	if ([_support get "vehicle"] call DUO_fnc_isAircraftLost) exitWith {
		[_support] call DUO_fnc_writeOff;
	};
	if ((_support get "state") == "LEAVING") exitWith {
		[_support] call DUO_fnc_removeWhenFar;
	};
	if (time > (_support get "searchUntil")) then {
		[_support] call DUO_fnc_sendHome;
	};
};

EOT_fnc_sendPursuit = {
	params ["_kind", "_position", "_heading", "_headquarters", "_vehicleKey", "_reservation"];
	private _side = (_headquarters get "sides") # 0;
	if (A3E_VAR_Side_Ind in (_headquarters get "sides")) then {
		_side = A3E_VAR_Side_Ind;
	};
	private _deployed = switch (_kind) do {
		case "SPIKES": {[_position, _heading, _side] call EOT_fnc_closeRoad};
		case "RAMMER": {[_position, _side, _headquarters, _vehicleKey, _heading] call EOT_fnc_sendRammer};
		case "LAUNCHERS": {[_position, _heading, _side, _reservation # 0] call EOT_fnc_sendLaunchers};
		case "BOAT": {[_position, _heading, _side, _headquarters] call EOT_fnc_sendPatrolBoat};
		case "INTERCEPT": {[_position, _heading, _headquarters] call EOT_fnc_sendInterceptor};
		default {false};
	};
	if (!_deployed) then {
		[_reservation] call EOT_fnc_cancelPursuitOrder;
	};
	diag_log format ["EOT_PURSUIT|%1|%2", _kind, ["UNAVAILABLE", "DEPLOYED"] select _deployed];
};

// Nothing may appear before the eyes of a player
EOT_fnc_isOutOfView = {
	params ["_position", "_distance"];
	(call A3E_fnc_GetPlayers) findIf {(_x distance2D _position) < _distance} < 0
};

// A road ahead of the last report, far enough from everybody, or []
EOT_fnc_findRoadAhead = {
	params ["_position", "_heading", ["_extra", 0]];
	private _found = [];
	{
		private _road = [_position getPos [_x + _extra, _heading], 350] call EOT_fnc_findRoad;
		if (_road isNotEqualTo [] && {[_road # 0, 450] call EOT_fnc_isOutOfView}) exitWith {
			_found = _road;
		};
	} forEach [900, 1300, 1700];
	_found
};

EOT_fnc_cleanUpLater = {
	params ["_things", "_lifetime"];
	private _position = getPosATL (_things # 0);
	sleep _lifetime;
	waitUntil {
		sleep 10;
		[_position, 600] call EOT_fnc_isOutOfView
	};
	{
		if (!isPlayer _x && {[getPosATL _x, 600] call EOT_fnc_isOutOfView}) then {
			deleteVehicle _x;
		};
	} forEach _things;
};

// --- Wire across the road ---
EOT_fnc_closeRoad = {
	params ["_position", "_heading", "_side"];
	private _road = [_position, _heading] call EOT_fnc_findRoadAhead;
	if (_road isEqualTo []) exitWith {false};
	_road params ["_roadPosition", "_roadDirection"];
	private _wire = createVehicle ["Land_Razorwire_F", _roadPosition, [], 0, "CAN_COLLIDE"];
	_wire setDir _roadDirection;
	private _things = [_wire];
	private _pad = [_roadPosition, 7, 40, 1] call EOT_fnc_findPad;
	if (_pad isNotEqualTo []) then {
		private _squad = [_pad # 0, _side, 3] call A3E_fnc_spawnPatrol;
		[_squad] call A3E_fnc_Guard;
		_things append (units _squad);
	};
	[_wire] spawn EOT_fnc_watchWire;
	[_things, 600] spawn EOT_fnc_cleanUpLater;
	true
};

// It can be seen, driven around and shot away. Who drives over it loses his tyres
EOT_fnc_watchWire = {
	params ["_wire"];
	while {!isNull _wire && {alive _wire}} do {
		sleep 0.2;
		{
			private _isOwn = side group driver _x in DUO_enemySides;
			if (!_isOwn && {abs speed _x > 8} && {!(_x getVariable ["EOT_hasFlatTyres", false])}) then {
				_x setVariable ["EOT_hasFlatTyres", true];
				[_x] remoteExec ["EOT_fnc_burstTyres", _x];
			};
		} forEach (_wire nearEntities [["Car", "Motorcycle"], 5]);
	};
};

// Runs where the vehicle is local. Every mod names its wheels differently, but always with "wheel"
EOT_fnc_burstTyres = {
	params ["_vehicle"];
	{
		if ("wheel" in toLowerANSI _x) then {
			_vehicle setHitPointDamage [_x, 1];
		};
	} forEach ((getAllHitPointsDamage _vehicle) param [0, []]);
};

// --- Cars that try to stop it ---
EOT_fnc_ramPoint = {
	params ["_observed", "_velocity", "_distance"];
	_observed vectorAdd (_velocity vectorMultiply ((_distance / 30) min 2))
};

EOT_fnc_sendRammer = {
	params ["_position", "_side", "_headquarters", "_vehicleKey", "_heading"];
	private _traffic = [_headquarters, "RAMMER", _position] call EOT_fnc_takeTraffic;
	if (!isNull _traffic) exitWith {
		_traffic setBehaviour "CARELESS";
		_traffic setSpeedMode "FULL";
		[_traffic getVariable "A3E_groupVehicle", _traffic, _position, _headquarters, _vehicleKey] spawn EOT_fnc_driveRammer;
		true
	};
	private _types = [_headquarters] call EOT_fnc_patrolTypes;
	private _road = [_position, _heading, 550] call EOT_fnc_findRoadAhead;
	if (_types isEqualTo [] || {_road isEqualTo []}) exitWith {false};
	_road params ["_start", "_direction"];
	if (cos (_direction - _heading) > 0) then {
		_direction = _direction + 180;
	};
	([_start, _direction, selectRandom _types, _side] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_group"];
	{
		[_x] call A3E_fnc_onEnemySoldierSpawn;
	} forEach _crew;
	[_group] call A3E_fnc_onEnemyGroupSpawn;
	_group setVariable ["DUO_exempt", true];
	_group setBehaviour "CARELESS";
	_group setSpeedMode "FULL";

	[_vehicle, _group, _position, _headquarters, _vehicleKey] spawn EOT_fnc_driveRammer;
	true
};

EOT_fnc_driveRammer = {
	params ["_vehicle", "_group", "_position", "_headquarters", "_vehicleKey"];
	_vehicle setVariable ["EOT_chasing", _vehicleKey];
	private _driver = driver _vehicle;
	private _lastSeenAt = time;
	private _lastKnown = _position;
	private _giveUpAt = time + 420;
	while {alive _driver && {canMove _vehicle} && {time < _giveUpAt} && {time < _lastSeenAt + 180}} do {
		([_vehicle, _headquarters get "id", _vehicleKey] call EOT_fnc_findFugitive) params ["_decision", "_target"];
		if (_decision == "ABORT") exitWith {
			doStop _driver;
		};
		private _delay = 2;
		if (!isNull _target) then {
			// He follows what he sees, and calls it in now and then
			_lastSeenAt = time;
			private _ride = vehicle _target;
			private _distance = _vehicle distance2D _ride;
			_lastKnown = [getPosATL _ride, velocity _ride, _distance] call EOT_fnc_ramPoint;
			_delay = [0.9, 0.25] select (_distance < 80);
			if (time > (_group getVariable ["EOT_nextCall", 0])) then {
				_group setVariable ["EOT_nextCall", time + 45];
				[_driver, _target, "still fleeing"] call EOT_fnc_reportVehicle;
			};
		};
		_driver doMove _lastKnown;
		sleep _delay;
	};
	_vehicle setVariable ["EOT_chasing", nil];
	if (isNull _group) exitWith {};
	_group setBehaviour "AWARE";
	if ([_group, _vehicle] call EOT_fnc_resumeTraffic) exitWith {};
	_group setVariable ["DUO_exempt", false];
	[[_vehicle] + units _group, 120] spawn EOT_fnc_cleanUpLater;
};

EOT_fnc_judgeDriver = {
	params ["_visible", "_down", "_captive", "_wanted"];
	switch (true) do {
		case (!_visible): {"LOST"};
		case (_down): {"ABORT"};
		case (_captive && !_wanted): {"LOST"};
		default {"CHASE"};
	}
};

// The driver may be out of sight or visibly down. Only the latter ends the pursuit immediately.
EOT_fnc_findFugitive = {
	params ["_vehicle", "_headquarters", "_vehicleKey"];
	private _decision = "LOST";
	private _target = objNull;
	{
		private _ride = objectParent _x;
		if (!isNull _ride && {driver _ride == _x} && {(_ride distance _vehicle) < 400} && {([_ride] call EOT_fnc_vehicleKey) == _vehicleKey}) exitWith {
			private _visible = [driver _vehicle, _x] call EOT_fnc_hasSightline;
			private _wanted = [_headquarters, _vehicleKey, time] call EOT_fnc_isVehicleWanted;
			_decision = [_visible, [_x] call EOT_fnc_isDown, captive _x, _wanted] call EOT_fnc_judgeDriver;
			if (_decision == "CHASE") then {
				_target = _x;
			};
		};
	} forEach (call A3E_fnc_GetPlayers);
	[_decision, _target]
};

// --- Soldiers with launchers ---
EOT_fnc_mayPostLaunchers = {
	params ["_stillPosted", "_availableAt", "_now"];
	!_stillPosted && {_now >= _availableAt}
};

EOT_fnc_launcherSectorFree = {
	params ["_key"];
	private _team = (EOT_pursuit get "launcherTeams") getOrDefault [_key, createHashMap];
	private _alive = (_team getOrDefault ["members", []]) findIf {alive _x} >= 0;
	[_alive, _team getOrDefault ["availableAt", -1], time] call EOT_fnc_mayPostLaunchers
};

EOT_fnc_sendLaunchers = {
	params ["_position", "_heading", "_side", "_key"];
	if !([_key] call EOT_fnc_launcherSectorFree) exitWith {false};
	private _types = [_side] call EOT_fnc_launcherTypes;
	private _road = [_position, _heading] call EOT_fnc_findRoadAhead;
	if (_types isEqualTo [] || {_road isEqualTo []}) exitWith {false};
	private _pad = [_road # 0, 15, 70, 1] call EOT_fnc_findPad;
	if (_pad isEqualTo []) exitWith {false};
	private _squad = createGroup [_side, true];
	[_squad] call A3E_fnc_onEnemyGroupSpawn;
	private _team = createHashMapFromArray [["members", []]];
	(EOT_pursuit get "launcherTeams") set [_key, _team];
	for "_number" from 1 to 3 do {
		private _soldier = _squad createUnit [selectRandom _types, _pad # 0, [], 3, "FORM"];
		[_soldier] call DUO_fnc_setSoldierSkill;
		(_team get "members") pushBack _soldier;
		_soldier setVariable ["EOT_launcherSector", _key];
		_soldier addEventHandler ["Killed", {
			params ["_casualty"];
			private _team = (EOT_pursuit get "launcherTeams") get (_casualty getVariable "EOT_launcherSector");
			if ((_team get "members") findIf {alive _x && {_x != _casualty}} < 0) then {
				_team set ["availableAt", time + DUO_supportLossCooldown];
			};
		}];
	};
	[_squad] call A3E_fnc_Guard;
	[units _squad, 900] spawn EOT_fnc_cleanUpLater;
	count units _squad > 0
};

// --- At sea and in the air ---
EOT_fnc_sendPatrolBoat = {
	params ["_position", "_heading", "_side", "_headquarters"];
	private _types = [_headquarters, a3e_arr_AquaticPatrols] call DUO_fnc_ownVehicleTypes;
	private _start = [];
	{
		private _candidate = _position getPos [1400, _heading + _x];
		if ([_candidate, EOT_harbourDepth] call EOT_fnc_isDeepWater && {[_candidate, 900] call EOT_fnc_isOutOfView}) exitWith {
			_start = _candidate;
		};
	} forEach [0, 45, -45, 90, -90, 135, -135, 180];
	if (_types isEqualTo [] || {_start isEqualTo []}) exitWith {false};
	([_start, _start getDir _position, selectRandom _types, _side] call BIS_fnc_spawnVehicle) params ["_boat", "_crew", "_group"];
	{
		[_x] call DUO_fnc_setSoldierSkill;
	} forEach _crew;
	[_group] call A3E_fnc_onEnemyGroupSpawn;
	_group setVariable ["DUO_exempt", true];
	// First to the place of the report, and then along its heading
	{
		private _waypoint = _group addWaypoint [_x, 0];
		_waypoint setWaypointType "SAD";
		_waypoint setWaypointCompletionRadius 100;
	} forEach [_position, _position getPos [1000, _heading]];
	[[_boat] + _crew, 480] spawn EOT_fnc_cleanUpLater;
	true
};

// Only the reported grid and heading guide an approach. Real positions exclude visible spawns.
EOT_fnc_airResponseBase = {
	params ["_position", "_heading"];
	private _start = [];
	{
		private _candidate = _position getPos [DUO_aircraftSpawnDistance + 900, _heading + _x];
		if ([_candidate, DUO_aircraftSpawnDistance] call EOT_fnc_isOutOfView) exitWith {
			_start = [_candidate # 0, _candidate # 1, 0];
		};
	} forEach [25, -25, 60, -60, 90, -90, 180];
	_start
};

EOT_fnc_airSearchPoint = {
	params ["_headquarters"];
	private _trail = _headquarters getOrDefault ["airTrail", []];
	if (_trail isEqualTo []) exitWith {[]};
	_trail params ["_place", "_heading", "_seenAt", "_moving"];
	if (time - _seenAt > EOT_airTrailTime) exitWith {[]};
	_place getPos [[0, EOT_airLead] select _moving, _heading]
};

EOT_fnc_sendHelicopter = {
	params ["_position", "_headquarters", "_heading"];
	if !([_headquarters] call EOT_fnc_canLaunchSearch) exitWith {};
	private _sighting = [_headquarters] call DUO_fnc_findLatestSighting;
	if (count _sighting > 0 && {[_headquarters, "SEARCH_HELICOPTER", _sighting] call DUO_fnc_isSupportPossible}) then {
		[_headquarters, "SEARCH_HELICOPTER"] call DUO_fnc_callSupport;
	};
};
