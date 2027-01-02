/* The ways off the island that are not a call for help: two airfields, two harbours, and a boat that
   sails on a schedule. Positions come from the map itself, and water is measured. Server only. */

EOT_fnc_createOperations = {
	EOT_ops = createHashMapFromArray [
		["opportunities", createHashMap],
		["leads", []],
		["corridors", []],
		["terminals", []],
		["hasRecovery", false],
		["nextAirfieldAlarm", 0],
		["nextChatter", time + 600],
		["pickup", createHashMapFromArray [
			["state", "IDLE"], ["zone", -1], ["offer", []], ["etaAt", -1],
			["cooldownUntil", -1], ["boardingSince", -1], ["attempts", 0]
		]]
	];
};

EOT_fnc_createSites = {
	call EOT_fnc_registerMasts;
	call EOT_fnc_createAirfields;
	call EOT_fnc_createHarbours;
	call EOT_fnc_seedLaundry;
	diag_log format ["Escape 2.0: %1 opportunities, %2 masts.", count (EOT_ops get "opportunities"), count (EOT_radio get "masts")];
};

// Each communications centre has one mast. Templates without one get a small tower
EOT_fnc_registerMasts = {
	private _mastTypes = ["Land_Communication_F", "Land_TTowerSmall_1_F", "Land_TTowerSmall_2_F", "Land_TTowerBig_1_F", "Land_TTowerBig_2_F"];
	{
		private _centre = _x;
		private _mast = (nearestObjects [_centre, _mastTypes, 60]) param [0, objNull];
		if (isNull _mast) then {
			_mast = createVehicle ["Land_TTowerSmall_1_F", _centre getPos [22, random 360], [], 5, "NONE"];
		};
		private _terminal = (nearestObjects [_centre, ["Land_DataTerminal_01_F"], 60]) param [0, objNull];
		(EOT_radio get "masts") pushBack createHashMapFromArray [
			["position", getPosATL _mast],
			["object", _mast],
			["terminal", _terminal],
			["supply", [_terminal, _forEachIndex] call EOT_fnc_createTerminalPower],
			["terminalUsed", false],
			["isIntact", true]
		];
	} forEach a3e_var_Escape_communicationCenterPositions;
};

EOT_fnc_addOpportunity = {
	params ["_id", "_kind", "_position", "_label", "_asset", "_seaDirection"];
	(EOT_ops get "corridors") pushBack [_position, _seaDirection];
	(EOT_ops get "opportunities") set [_id, createHashMapFromArray [
		["id", _id],
		["kind", _kind],
		["position", _position],
		["label", _label],
		["asset", _asset],
		["corridor", _seaDirection],
		["state", "OPEN"],
		["isObserved", false]
	]];
};

// --- Airfields ---
EOT_fnc_createAirfields = {
	private _world = configFile >> "CfgWorlds" >> worldName;
	private _mainAirfield = getArray (_world >> "ilsPosition");
	if (count _mainAirfield < 2) exitWith {
		diag_log "Escape 2.0: this map has no airfield.";
	};
	_mainAirfield = [_mainAirfield # 0, _mainAirfield # 1, 0];
	[_mainAirfield, "AIRFIELD"] call EOT_fnc_createAirfield;

	private _airstrips = ("true" configClasses (_world >> "SecondaryAirports")) apply {
		private _position = getArray (_x >> "ilsPosition");
		[_position param [0, 0], _position param [1, 0], 0]
	};
	_airstrips = _airstrips select {
		(_x distance2D _mainAirfield) > EOT_airfieldSpacing
		&& {(_x distance2D A3E_StartPos) > EOT_airfieldSpacing / 2}
		&& {!surfaceIsWater _x}
	};
	if (_airstrips isNotEqualTo []) then {
		[selectRandom _airstrips, "AIRSTRIP"] call EOT_fnc_createAirfield;
	};
};

EOT_fnc_createAirfield = {
	params ["_position", "_type"];
	private _hangars = nearestObjects [_position, ["Land_Hangar_F", "Land_TentHangar_V1_F", "Land_Airport_Tower_F", "Land_i_Shed_Ind_F"], 1200];
	private _anchor = _position;
	if (_hangars isNotEqualTo []) then {
		_anchor = getPosATL (_hangars # 0);
	};
	private _ground = [_anchor, 200, 14] call EOT_fnc_findClearGround;
	private _aircraftType = [EOT_aircraftTypes] call EOT_fnc_pickClass;
	if (_ground isEqualTo [] || {_aircraftType == ""}) exitWith {
		diag_log format ["Escape 2.0: no place for an aircraft at %1.", _position];
	};
	_ground set [2, 0];
	private _aircraft = createVehicle [_aircraftType, _ground, [], 0, "NONE"];
	_aircraft setDir random 360;
	_aircraft setFuel (EOT_fuelShare call EOT_fnc_randomBetween);
	_aircraft setDamage random 0.2;

	[_ground, 120, A3E_VAR_Side_Opfor, _type] call A3E_fnc_initLocationZone;
	if (_type == "AIRFIELD") then {
		// A second garrison on the apron, and a launcher that makes flying off a matter of timing
		// The apron and its launcher belong to the same army even during a civil war.
		[_ground getPos [170, random 360], 80, A3E_VAR_Side_Opfor, "AIRSTRIP"] call A3E_fnc_initLocationZone;
		private _launcherPosition = [_ground getPos [120, random 360], 80, 6] call EOT_fnc_findClearGround;
		if (_launcherPosition isNotEqualTo []) then {
			private _launcher = createVehicle ["O_static_AA_F", _launcherPosition, [], 0, "NONE"];
			private _gunner = [_launcher, A3E_VAR_Side_Opfor] call A3E_fnc_AddStaticGunner;
			[_gunner] call DUO_fnc_setSoldierSkill;
			// Whoever takes his backpack radio can call for pickup away from a terminal
			if (isClass (configFile >> "CfgVehicles" >> "B_RadioBag_01_hex_F")) then {
				_gunner addBackpackGlobal "B_RadioBag_01_hex_F";
			};
		};
	};
	private _label = format ["The %1 %2", toLowerANSI (EOT_postNames get _type), [_ground] call EOT_fnc_describePlace];
	[_type, "AIR", _ground, _label, _aircraft, [_ground] call EOT_fnc_findSeaDirection] call EOT_fnc_addOpportunity;
};

// An alert at the main airfield weighs more with headquarters, so help comes sooner
EOT_fnc_alarmAirfield = {
	params ["_position", "_headquarters"];
	private _airfield = (EOT_ops get "opportunities") getOrDefault ["AIRFIELD", createHashMap];
	if (count _airfield == 0 || {time < (EOT_ops get "nextAirfieldAlarm")}) exitWith {};
	if (((_airfield get "position") distance2D _position) < 600) then {
		EOT_ops set ["nextAirfieldAlarm", time + 300];
		_headquarters set ["alert", ((_headquarters get "alert") + 30) min 100];
	};
};

// --- Harbours ---
// Piers in random order, and then the sea areas that the patrol boats use
EOT_fnc_findHarbours = {
	params ["_count"];
	private _mapCentre = [worldSize / 2, worldSize / 2, 0];
	private _piers = (nearestTerrainObjects [_mapCentre, ["QUAY"], worldSize * 0.75, false, true]) apply {
		getPosATL _x
	};
	private _candidates = ((_piers call BIS_fnc_arrayShuffle) select [0, 200]) + ((missionNamespace getVariable ["a3e_patrolBoatMarkers", []]) apply {_x # 0});
	private _harbours = [];
	{
		private _candidate = _x;
		private _taken = (_harbours apply {_x # 0}) + [A3E_StartPos] + ((values (EOT_ops get "opportunities")) select {(_x get "kind") == "SEA"} apply {_x get "position"});
		private _isFarEnough = _taken findIf {(_x distance2D _candidate) < EOT_harbourSpacing} < 0;
		if (_isFarEnough) then {
			private _mooring = [_candidate] call EOT_fnc_findMooring;
			if (_mooring isNotEqualTo []) then {
				_harbours pushBack _mooring;
			};
		};
		if (count _harbours >= _count) exitWith {};
	} forEach _candidates;
	_harbours
};

EOT_fnc_createHarbours = {
	{
		_x params ["_mooring", "_lane"];
		private _id = format ["HARBOUR%1", _forEachIndex + 1];
		[_id, _mooring, _lane, true] call EOT_fnc_createHarbour;
		if (_forEachIndex == 0) then {
			[_mooring, _lane] call EOT_fnc_createVessel;
		};
	} forEach ([2] call EOT_fnc_findHarbours);
};

EOT_fnc_createHarbour = {
	params ["_id", "_mooring", "_lane", "_isGuarded"];
	private _boatType = [EOT_boatTypes] call EOT_fnc_pickClass;
	private _boat = createVehicle [_boatType, _mooring, [], 0, "NONE"];
	_boat setDir _lane;
	_boat setFuel (EOT_fuelShare call EOT_fnc_randomBetween);
	if (_isGuarded) then {
		private _shore = [_mooring] call EOT_fnc_findShore;
		[_shore, 30, A3E_VAR_Side_Ind, "HARBOUR"] call A3E_fnc_initLocationZone;
	};
	private _label = format ["A boat at the shore %1", [_mooring] call EOT_fnc_describePlace];
	[_id, "SEA", _mooring, _label, _boat, _lane] call EOT_fnc_addOpportunity;
	_boat
};

// Dry ground near a mooring, with dry ground around it, so that no guard starts in the water
EOT_fnc_findShore = {
	params ["_mooring"];
	private _shore = _mooring;
	for "_distance" from 30 to 300 step 15 do {
		for "_direction" from 0 to 330 step 30 do {
			private _candidate = _mooring getPos [_distance, _direction];
			private _isDry = [0, 90, 180, 270] findIf {surfaceIsWater (_candidate getPos [30, _x])} < 0;
			if (_isDry && {!surfaceIsWater _candidate}) exitWith {
				_shore = _candidate;
			};
		};
		if (_shore isNotEqualTo _mooring) exitWith {};
	};
	_shore
};

// --- The boat that sails on a schedule ---
EOT_fnc_createVessel = {
	params ["_mooring", "_lane"];
	EOT_ops set ["vessel", createHashMapFromArray [
		["mooring", _mooring getPos [25, _lane]],
		["lane", _lane],
		["sailing", 1],
		["sailAt", time + (EOT_sailingWindow call EOT_fnc_randomBetween)],
		["state", "MOORED"]
	]];
	call EOT_fnc_moorVessel;
};

EOT_fnc_moorVessel = {
	private _vessel = EOT_ops get "vessel";
	private _mooring = _vessel get "mooring";
	private _boat = createVehicle [[EOT_vesselTypes] call EOT_fnc_pickClass, _mooring, [], 0, "NONE"];
	_boat setDir (_vessel get "lane");
	private _group = createGroup [civilian, true];
	private _pilot = _group createUnit ["C_man_1", _mooring, [], 0, "NONE"];
	_pilot moveInDriver _boat;
	_pilot disableAI "MOVE";
	_vessel set ["boat", _boat];
	_vessel set ["pilot", _pilot];
	_vessel set ["state", "MOORED"];
};

EOT_fnc_updateVessel = {
	private _vessel = EOT_ops getOrDefault ["vessel", createHashMap];
	if (count _vessel == 0 || {(_vessel get "state") == "OVER"}) exitWith {};
	private _boat = _vessel get "boat";
	private _pilot = _vessel get "pilot";
	private _players = call A3E_fnc_GetPlayers;
	private _place = [_vessel get "mooring"] call EOT_fnc_describePlace;
	if (!alive _boat || {!alive _pilot}) exitWith {
		_vessel set ["state", "OVER"];
		if (_vessel getOrDefault ["isHeard", false]) then {
			["SEA", "Harbour talk", _place, "The boat with the pilot will not sail. He is gone.", "closed", [_vessel] call EOT_fnc_markOfVessel] call EOT_fnc_addLead;
		};
	};
	private _isSeen = !(_vessel getOrDefault ["isHeard", false]) && {[_boat, _players] call EOT_fnc_isSeenByPlayers};
	if (_isSeen && {(_vessel get "state") == "MOORED"}) then {
		_vessel set ["isHeard", true];
		private _text = format ["A small boat with its pilot on board. He waits for the time to sail, heading %1.", [_vessel get "lane"] call EOT_fnc_compassName];
		["SEA", "Own eyes", _place, _text, "observed", [_vessel] call EOT_fnc_markOfVessel] call EOT_fnc_addLead;
	};

	if ((_vessel get "state") == "MOORED") exitWith {
		private _robberIndex = _players findIf {
			(_x distance _boat) < 10 && {[_x] call EOT_fnc_hasVisibleWeapon} && {[_pilot, _x] call EOT_fnc_hasSightline}
		};
		if (_robberIndex >= 0) exitWith {
			[_vessel, _pilot, _boat] call EOT_fnc_robVessel;
		};
		if (time >= (_vessel get "sailAt")) then {
			_vessel set ["state", "SAILING"];
			_vessel set ["hadPlayers", _players findIf {_x in _boat} >= 0];
			_pilot enableAI "MOVE";
			_boat setFuel 1;
			["VESSEL"] call EOT_fnc_removeMark;
			(group _pilot) setBehaviour "CARELESS";
			_pilot doMove ((_vessel get "mooring") getPos [6000, _vessel get "lane"]);
			private _text = format ["The boat %1 has cast off.", _place];
			["OPS", objNull, _text, createHashMapFromArray [
				["isBase", true],
				["place", _place],
				["onHeard", {
					params ["_transmission"];
					["SEA", "Radio", _transmission get "place", _transmission get "text", "departed"] call EOT_fnc_addLead;
				}]
			]] call EOT_fnc_transmit;
		};
	};

	// Out at sea. It is gone once nobody is on board any more
	private _isFarOut = (_boat distance2D (_vessel get "mooring")) > 3500;
	if (_isFarOut && {_players findIf {_x in _boat} < 0}) then {
		deleteVehicle _pilot;
		deleteVehicle _boat;
		if ((_vessel get "sailing") == 1 && {!(_vessel get "hadPlayers")}) then {
			_vessel set ["sailing", 2];
			_vessel set ["sailAt", time + (EOT_sailingWindow call EOT_fnc_randomBetween)];
			call EOT_fnc_moorVessel;
			if (_vessel getOrDefault ["isHeard", false]) then {
				["SEA", "Harbour talk", _place, "The boat is back. It sails once more in about an hour.", "unconfirmed", [_vessel] call EOT_fnc_markOfVessel] call EOT_fnc_addLead;
			};
		} else {
			_vessel set ["state", "OVER"];
		};
	};
};

// The pilot runs at once, or first tries to call for help
EOT_fnc_robVessel = {
	params ["_vessel", "_pilot", "_boat"];
	_vessel set ["state", "OVER"];
	if (_vessel isEqualTo (EOT_ops getOrDefault ["vessel", createHashMap])) then {
		["VESSEL"] call EOT_fnc_removeMark;
	};
	_pilot enableAI "MOVE";
	private _flee = {
		params ["_pilot"];
		unassignVehicle _pilot;
		moveOut _pilot;
		(group _pilot) setBehaviour "CARELESS";
		_pilot doMove ((getPosATL _pilot) getPos [300, random 360]);
	};
	if (random 1 < 0.5) exitWith {
		[_pilot] call _flee;
	};
	["LOCAL", _pilot, "Help! Somebody is taking my boat at gunpoint!", createHashMapFromArray [
		["position", [getPosATL _boat] call EOT_fnc_quantizePosition],
		["flee", _flee],
		["onSent", {
			params ["_transmission"];
			["SIGHTING", _transmission get "position", 0, 100, 600] call EOT_fnc_raiseAlert;
			[_transmission get "speaker"] call (_transmission get "flee");
		}],
		["onCancelled", {
			params ["_transmission"];
			[_transmission get "speaker"] call (_transmission get "flee");
		}]
	]] call EOT_fnc_transmit;
};

// Civilian clothes left out to dry in the villages, for those who take the trouble to look
EOT_fnc_seedLaundry = {
	private _villages = (+a3e_villageMarkers) call BIS_fnc_arrayShuffle;
	{
		private _position = (_x # 0) getPos [random 60, random 360];
		private _house = nearestBuilding _position;
		if (!isNull _house && {!surfaceIsWater _position}) then {
			private _pile = createVehicle ["GroundWeaponHolder", _house getPos [(boundingBoxReal _house) # 2 / 2 + 1, random 360], [], 3, "NONE"];
			for "_number" from 1 to 2 do {
				_pile addItemCargoGlobal [selectRandom EOT_civilianUniforms, 1];
			};
		};
	} forEach (_villages select [0, EOT_laundryCount]);
};

// --- Every ten seconds ---
EOT_fnc_updateSites = {
	{
		if (_x get "isIntact" && {!alive (_x get "object")}) then {
			[_x] call EOT_fnc_loseMast;
			[_x get "terminal", false] call EOT_fnc_setTerminal;
		};
	} forEach (EOT_radio get "masts");
	call EOT_fnc_updateVessel;
	{
		[_x] call EOT_fnc_updateOpportunity;
	} forEach (values (EOT_ops get "opportunities"));
	call EOT_fnc_sendChatter;
	call EOT_fnc_offerRecovery;
};

// Losing one aircraft or boat closes this way out, and no other
EOT_fnc_updateOpportunity = {
	params ["_opportunity"];
	if ((_opportunity get "state") != "OPEN") exitWith {};
	private _asset = _opportunity get "asset";
	private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
	if (!alive _asset) exitWith {
		_opportunity set ["state", "CLOSED"];
		if (_opportunity getOrDefault ["isHeard", false]) then {
			[_opportunity get "kind", "Talk in the street", _place, (_opportunity get "label") + " is no use any more. What was there is wrecked.", "closed", [_opportunity] call EOT_fnc_markOfOpportunity] call EOT_fnc_addLead;
		};
	};
	if (_opportunity get "isObserved") exitWith {};
	if ([_asset, call A3E_fnc_GetPlayers] call EOT_fnc_isSeenByPlayers) then {
		_opportunity set ["isObserved", true];
		_opportunity set ["isHeard", true];
		private _heading = [_opportunity get "corridor"] call EOT_fnc_compassName;
		private _text = format ["%1: %2, fuel for part of a tank. It is guarded. The open sea is closest to the %3.", _opportunity get "label", getText (configOf _asset >> "displayName"), _heading];
		[_opportunity get "kind", "Own eyes", _place, _text, "observed", [_opportunity] call EOT_fnc_markOfOpportunity] call EOT_fnc_addLead;
	};
};

EOT_fnc_isSeenByPlayers = {
	params ["_thing", "_players"];
	_players findIf {
		(_x distance _thing) < 250 && {[_x, _thing] call EOT_fnc_hasSightline}
	} >= 0
};

// Nothing flies, nothing floats, and nobody can call for help: one unguarded boat turns up as a rumour
EOT_fnc_offerRecovery = {
	if (EOT_ops get "hasRecovery") exitWith {};
	private _isAnyOpen = (values (EOT_ops get "opportunities")) findIf {(_x get "state") == "OPEN"} >= 0;
	private _hasMast = (EOT_radio get "masts") findIf {_x get "isIntact"} >= 0;
	private _isPickupRunning = ((EOT_ops get "pickup") get "state") != "IDLE";
	if (_isAnyOpen || {_hasMast} || {_isPickupRunning}) exitWith {};
	private _harbours = [1] call EOT_fnc_findHarbours;
	if (_harbours isEqualTo []) exitWith {};
	EOT_ops set ["hasRecovery", true];
	(_harbours # 0) params ["_mooring", "_lane"];
	["RECOVERY", _mooring, _lane, false] call EOT_fnc_createHarbour;
	private _place = [_mooring] call EOT_fnc_describePlace;
	private _opportunity = (EOT_ops get "opportunities") get "RECOVERY";
	_opportunity set ["isHeard", true];
	private _text = format ["A fisherman has left his boat at the shore %1. He does not want to know who takes it. Head %2.", _place, [_lane] call EOT_fnc_compassName];
	["SEA", "A note from the resistance", _place, _text, "unconfirmed", [_opportunity] call EOT_fnc_markOfOpportunity] call EOT_fnc_addLead;
};
