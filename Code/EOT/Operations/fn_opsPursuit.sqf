/* What headquarters does about a vehicle that is reported again and again: wire across the road ahead, cars
   that try to ram it, soldiers with launchers, patrol boats, a helicopter. All of it goes to the place and
   the heading of the last report. Who has broken the line of sight is looked for where he was. Server only. */

EOT_fnc_createPursuit = {
	// Kind and quarter of the map: when each of its tokens is free again. And how often a vehicle was reported
	EOT_pursuit = createHashMapFromArray [["tokens", createHashMap], ["reports", createHashMap]];
};

// --- Rule without side effects ---
EOT_fnc_choosePursuit = {
	params ["_category", "_isArmed", "_reportCount"];
	switch (_category) do {
		case "SEA": {["BOAT"]};
		case "AIR": {["AIRCRAFT"]};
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

// --- Vehicles of whatever mod, by what they can do ---
EOT_fnc_isArmedType = {
	params ["_className"];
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

// --- Deciding ---
// A report about a vehicle has reached headquarters
EOT_fnc_considerPursuit = {
	params ["_alert", "_headquarters"];
	private _vehicleKey = _alert get "vehicleKey";
	private _reports = EOT_pursuit get "reports";
	private _count = (_reports getOrDefault [_vehicleKey, 0]) + 1;
	_reports set [_vehicleKey, _count];
	private _position = _alert get "position";
	private _quarter = format ["%1_%2", floor (2 * (_position # 0) / worldSize), floor (2 * (_position # 1) / worldSize)];
	{
		private _kind = _x;
		(EOT_pursuitLimits get _kind) params ["_capacity", "_cooldown"];
		private _tokens = EOT_pursuit get "tokens";
		private _key = _kind + _quarter;
		([_tokens getOrDefault [_key, []], time, _cooldown, _capacity] call EOT_fnc_takeToken) params ["_isGranted", "_busyUntil"];
		_tokens set [_key, _busyUntil];
		if (_isGranted) then {
			[_kind, _position, _alert get "heading", _headquarters] spawn EOT_fnc_sendPursuit;
		};
	} forEach ([_alert getOrDefault ["category", "LAND"], _alert getOrDefault ["isArmed", false], _count] call EOT_fnc_choosePursuit);
};

EOT_fnc_sendPursuit = {
	params ["_kind", "_position", "_heading", "_headquarters"];
	private _side = (_headquarters get "sides") # 0;
	if (A3E_VAR_Side_Ind in (_headquarters get "sides")) then {
		_side = A3E_VAR_Side_Ind;
	};
	switch (_kind) do {
		case "SPIKES": {[_position, _heading, _side] call EOT_fnc_closeRoad};
		case "RAMMER": {[_position, _side, _headquarters] call EOT_fnc_sendRammer};
		case "LAUNCHERS": {[_position, _heading, _side] call EOT_fnc_sendLaunchers};
		case "BOAT": {[_position, _heading, _side, _headquarters] call EOT_fnc_sendPatrolBoat};
		case "AIRCRAFT": {[_position, _headquarters] call EOT_fnc_sendHelicopter};
	};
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
	if (_road isEqualTo []) exitWith {};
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
	private _types = [_headquarters] call EOT_fnc_patrolTypes;
	private _road = [_position, _heading, 550] call EOT_fnc_findRoadAhead;
	if (_types isEqualTo [] || {_road isEqualTo []}) exitWith {};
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

	private _driver = driver _vehicle;
	private _lastSeenAt = time;
	private _lastKnown = _position;
	private _giveUpAt = time + 420;
	while {alive _driver && {canMove _vehicle} && {time < _giveUpAt} && {time < _lastSeenAt + 180}} do {
		private _target = [_vehicle, _headquarters get "id", _vehicleKey] call EOT_fnc_findFugitive;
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
	if (isNull _group) exitWith {};
	_group setBehaviour "AWARE";
	_group setVariable ["DUO_exempt", false];
	[[_vehicle] + units _group, 120] spawn EOT_fnc_cleanUpLater;
};

// A player in a vehicle whom the crew can really see. Who looks harmless is only chased in a wanted vehicle
EOT_fnc_findFugitive = {
	params ["_vehicle", "_headquarters", "_vehicleKey"];
	private _players = (call A3E_fnc_GetPlayers) select {
		private _ride = objectParent _x;
		!isNull _ride && {driver _ride == _x} && {(_ride distance _vehicle) < 400}
		&& {([_ride] call EOT_fnc_vehicleKey) == _vehicleKey}
		&& {!captive _x || {[_headquarters, _vehicleKey, time] call EOT_fnc_isVehicleWanted}}
		&& {[driver _vehicle, _x] call EOT_fnc_hasSightline}
	};
	_players param [0, objNull]
};

// --- Soldiers with launchers ---
EOT_fnc_sendLaunchers = {
	params ["_position", "_heading", "_side"];
	private _types = [_side] call EOT_fnc_launcherTypes;
	private _road = [_position, _heading] call EOT_fnc_findRoadAhead;
	if (_types isEqualTo [] || {_road isEqualTo []}) exitWith {};
	private _pad = [_road # 0, 15, 70, 1] call EOT_fnc_findPad;
	if (_pad isEqualTo []) exitWith {};
	private _squad = createGroup [_side, true];
	[_squad] call A3E_fnc_onEnemyGroupSpawn;
	for "_number" from 1 to 3 do {
		private _soldier = _squad createUnit [selectRandom _types, _pad # 0, [], 3, "FORM"];
		[_soldier] call DUO_fnc_setSoldierSkill;
	};
	[_squad] call A3E_fnc_Guard;
	[units _squad, 900] spawn EOT_fnc_cleanUpLater;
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
	if (_types isEqualTo [] || {_start isEqualTo []}) exitWith {};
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
