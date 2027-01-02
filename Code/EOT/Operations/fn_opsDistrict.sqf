/* What the army does with the lessons of a district, for three kinds of trouble. loudCiv: robbers in civilian
   clothes, so guards keep away from people and search them. loudMil: fights and stolen vehicles, so there are
   more soldiers in the towns and at the roadblocks. fuel: closed stations, later ones with a guard. Every
   change is heard on the radio. Each effect reads the level at the moment it needs it, and the soldiers sent
   here leave again when it falls. Server only. */

EOT_districtCalls = createHashMapFromArray [
	["contactHeat", [
		"Courier evidence recovered %1. Verify serials, check vehicles and sweep the waterfront.",
		"More courier evidence %1. Keep the waterfront covered.",
		"End the extra courier checks %1."
	]],
	["loudCiv", [
		"All posts %1: the robbers there are dressed like civilians. Keep your distance, and search everybody with a bag, a vest or a covered head.",
		"All posts %1: more robberies by people in civilian clothes. Stop everybody who comes close, and search them all.",
		"All posts %1: no more robberies. You can let civilians pass again."
	]],
	["loudMil", [
		"All posts %1: two men to the shops, and another squad to every roadblock. Write down every plate.",
		"All posts %1: double the guards at the shops, and put a machine gun at every roadblock.",
		"All posts %1: it has been quiet. The extra guards come back."
	]],
	["fuel", [
		"All posts %1: trouble about fuel. The stations there stay shut for now. No fuel for stolen vehicles, or for strangers in one of ours.",
		"All posts %1: trouble about fuel again. A guard for every station. Search the vehicles, and lock the money away.",
		"All posts %1: the fuel stations are quiet. Nobody has to guard them any more."
	]]
];

// --- Rules without side effects ---
// What is said on the radio when a level has changed: its text number, or -1 for nothing
EOT_fnc_districtCallOf = {
	params ["_announced", "_level"];
	if (_level > _announced) exitWith {
		_level - 1
	};
	[-1, 2] select (_announced > 0 && {_level == 0})
};

// How many squads are added to a place
EOT_fnc_extraSquads = {
	params ["_isRoadblock", "_hasPumps", "_loudMil", "_fuel"];
	if (_isRoadblock) exitWith {
		_loudMil
	};
	if (_hasPumps && {_fuel >= 2}) exitWith {
		_loudMil max 1
	};
	_loudMil
};

/* SPAWN, REMOVE, LEAVE or WAIT. Nothing appears or vanishes before the eyes of a player. Who has to go and is
   seen walks away first */
EOT_fnc_judgeSquad = {
	params ["_isThere", "_isPlaceAwake", "_isWanted", "_strength", "_isUnseen", "_isBusy"];
	if (!_isThere) exitWith {
		["WAIT", "SPAWN"] select (_isPlaceAwake && {_isWanted} && {_strength > 0} && {_isUnseen})
	};
	switch (true) do {
		case (_isBusy || {_isPlaceAwake && _isWanted}): {"WAIT"};
		case (_isUnseen): {"REMOVE"};
		case (_isPlaceAwake): {"LEAVE"};
		default {"WAIT"};
	}
};

// Is this a place where a guard has a closer look at everybody
EOT_fnc_judgeWariness = {
	params ["_loudCiv", "_isNearPost", "_distance", "_fuel", "_isAtPumps"];
	switch (true) do {
		case (_loudCiv >= 2): {_isNearPost || {_distance < EOT_waryDistance}};
		case (_loudCiv == 1 && _isNearPost): {true};
		default {_fuel >= 2 && _isAtPumps};
	}
};

// Is somebody searched at a check. At first only those who could hide something big
EOT_fnc_judgePatDown = {
	params ["_isAlert", "_loudCiv", "_couldHideGun", "_fuel", "_isAtPumps"];
	_isAlert || {_loudCiv >= 1 && _couldHideGun} || {_fuel >= 2 && _isAtPumps}
};

// --- What guards do ---
EOT_fnc_isAtPumps = {
	params ["_position"];
	(values EOT_hubs) findIf {
		private _pumps = _x get "pumps";
		_pumps isNotEqualTo [] && {((_pumps # 0) distance2D _position) < EOT_pumpGuardRange}
	} >= 0
};

// Only what everybody can see
EOT_fnc_couldHideGun = {
	params ["_player"];
	backpack _player != "" || {vest _player != ""} || {headgear _player != ""}
};

EOT_fnc_isWary = {
	params ["_guard", "_player"];
	private _side = side group _guard;
	private _position = getPosATL _player;
	private _loudCiv = ["loudCiv", _position, _side] call EOT_fnc_adaptationLevel;
	private _fuel = ["fuel", _position, _side] call EOT_fnc_adaptationLevel;
	if (_loudCiv == 0 && {_fuel < 2}) exitWith {
		false
	};
	private _isNearPost = (([_position, EOT_waryDistance] call EOT_fnc_findPost) # 0) != "";
	[_loudCiv, _isNearPost, _guard distance _player, _fuel, [_position] call EOT_fnc_isAtPumps] call EOT_fnc_judgeWariness
};

// Metres from which he stops somebody
EOT_fnc_challengeRange = {
	params ["_guard", "_player"];
	EOT_challengeDistances select (["loudCiv", getPosATL _player, side group _guard] call EOT_fnc_adaptationLevel)
};

// He stays where he is for a moment before he comes closer. Returns true while that goes on
EOT_fnc_keepDistance = {
	params ["_guard", "_player", "_challenge"];
	if !("closeInAt" in _challenge) then {
		private _isCareful = (["loudCiv", getPosATL _player, side group _guard] call EOT_fnc_adaptationLevel) > 0;
		_challenge set ["closeInAt", time + ([0, EOT_standOffTime] select _isCareful)];
		if (_isCareful) then {
			[_player, _guard, "Stay right there! Keep them up. I'm coming over."] call EOT_fnc_sayToPlayer;
		};
	};
	time < (_challenge get "closeInAt")
};

// Seconds that somebody has for an answer
EOT_fnc_answerTime = {
	params ["_player", "_guard"];
	[EOT_answerPatience, EOT_answerPatience / 2] select ((["loudCiv", getPosATL _player, side group _guard] call EOT_fnc_adaptationLevel) > 0)
};

EOT_fnc_needsPatDown = {
	params ["_player", "_guard"];
	private _position = getPosATL _player;
	private _side = side group _guard;
	if ((["underworld", _position, _side] call EOT_fnc_adaptationLevel) > 0) exitWith {
		true
	};
	if ((["contactHeat", _position, _side] call EOT_fnc_adaptationLevel) > 0 && {!isNull ([_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear)}) exitWith {
		true
	};
	[
		[_position, "loudCiv", _side] call EOT_fnc_isPostAlert,
		["loudCiv", _position, _side] call EOT_fnc_adaptationLevel,
		[_player] call EOT_fnc_couldHideGun,
		["fuel", _position, _side] call EOT_fnc_adaptationLevel,
		[_position] call EOT_fnc_isAtPumps
	] call EOT_fnc_judgePatDown
};

// At a guarded station he also looks into the vehicle next to the suspect, after he has searched him
EOT_fnc_searchVehicle = {
	params ["_player", "_custody"];
	private _guard = _custody get "guard";
	private _position = getPosATL _player;
	if (_custody getOrDefault ["isVehicleSearched", false]) exitWith {};
	private _stationCheck = (["fuel", _position, side group _guard] call EOT_fnc_adaptationLevel) >= 2 && {[_position] call EOT_fnc_isAtPumps};
	if (!_stationCheck && {(["contactHeat", _position, side group _guard] call EOT_fnc_adaptationLevel) == 0}) exitWith {};
	_custody set ["isVehicleSearched", true];
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	if (isNull _vehicle) exitWith {};
	private _hasWeapon = (weaponCargo _vehicle) findIf {
		!(_x isKindOf ["Binocular", configFile >> "CfgWeapons"])
	} >= 0;
	[_player, _guard, ["Nothing in the vehicle. Good.", "And what is this in your vehicle?"] select _hasWeapon] call EOT_fnc_sayToPlayer;
	if (_hasWeapon) then {
		(_custody get "evidence") pushBack "has a weapon in the vehicle";
	};
};

// Altis checks everyone in one pass. A MEMBER trigger bound to the first group misses a
// separate team or replacement group and cannot be attached before a player group exists.
EOT_fnc_zoneArea = {
	params ["_shape", "_range", "_active"];
	_shape params ["_position", "_angle", "_kind", "_size"];
	private _margin = _range + ([0, 100] select _active);
	[_position, (_size # 0) + _margin, (_size # 1) + _margin, _angle, _kind == "RECTANGLE"]
};

EOT_fnc_updateZones = {
	private _players = (call A3E_fnc_GetPlayers) apply {vehicle _x};
	if (_players isEqualTo []) exitWith {};
	{
		if (!isNil "_x" && {"bounds" in _x}) then {
			private _active = _x get "active";
			private _area = (_x get "bounds") select _active;
			private _occupied = (_players inAreaArray _area) isNotEqualTo [];
			if (_occupied != _active) then {
				if (_occupied) then {
					[_forEachIndex] call A3E_fnc_activateZone;
				} else {
					[_forEachIndex] call A3E_fnc_deactivateZone;
				};
				if (canSuspend) then {
					uiSleep 0.001;
				};
			};
		};
	} forEach (missionNamespace getVariable ["A3E_Zones", []]);
};

EOT_fnc_roadblockScore = {
	params ["_kind", "_width", "_approaches", "_footpath", "_bridge"];
	if (_approaches != 2 || {_footpath} || {_bridge}) exitWith {
		0
	};
	switch (_kind) do {
		case "MAIN ROAD": {30 + _width};
		case "ROAD": {15 + _width};
		case "TRACK": {_width};
		default {0};
	}
};

// Keep the random sector of co10, but put the checkpoint on the best through road there.
EOT_fnc_roadblockRoads = {
	params ["_centre", "_existing", "_spacing", "_minimumDistance", "_maximumDistance"];
	private _best = [];
	private _bestScore = 0;
	private _players = call A3E_fnc_GetPlayers;
	{
		private _road = _x;
		private _info = getRoadInfo _road;
		private _score = [_info # 0, _info # 1, count roadsConnectedTo _road, _info # 2, _info # 8] call EOT_fnc_roadblockScore;
		if (_score > _bestScore
			&& {_players findIf {(_road distance2D _x) <= _maximumDistance} >= 0}
			&& {_existing findIf {(_road distance2D _x) < _spacing} < 0}
			&& {[getPosATL _road, _minimumDistance] call EOT_fnc_isUnseen}) then {
			_best = [_road];
			_bestScore = _score;
		};
	} forEach (_centre nearRoads EOT_roadblockSearch);
	_best
};

EOT_fnc_roamingDelay = {
	params ["_groups", "_fps"];
	[0, EOT_roamingDelay] select (_groups >= 2 && {_fps < EOT_roamingFps})
};

EOT_fnc_needsArmourPatrol = {
	params ["_allowed", "_hasArmour"];
	_allowed && {!_hasArmour}
};

EOT_fnc_trafficNeed = {
	params ["_hasCar", "_hasArmour", "_canFieldArmour"];
	if (!_hasCar) exitWith {
		"CAR"
	};
	["", "ARMOUR"] select ([_canFieldArmour, _hasArmour] call EOT_fnc_needsArmourPatrol)
};

// Keep a light patrol and an armoured crew in ordinary traffic. The rest use co10's weighted lists.
EOT_fnc_trafficChoice = {
	params ["_traffic", "_side"];
	private _headquarters = [_side] call DUO_fnc_findHeadquarters;
	private _patrolSide = [_headquarters] call EOT_fnc_patrolSide;
	private _cars = [_headquarters] call EOT_fnc_patrolTypes;
	private _vehicles = (_traffic select {
		(side _x) in (_headquarters get "sides") && {!(_x getVariable ["DUO_exempt", false])}
	}) apply {_x getVariable ["A3E_groupVehicle", objNull]};
	_vehicles = _vehicles select {canMove _x && {alive driver _x}};
	private _hasCar = _cars isEqualTo [] || {_vehicles findIf {(typeOf _x) in _cars} >= 0};
	private _hasArmour = _vehicles findIf {_x isKindOf "Tank" || {_x isKindOf "Wheeled_APC_F"}} >= 0;
	private _canFieldArmour = A3E_VAR_Side_Opfor in (_headquarters get "sides") && {call DUO_fnc_isArmourAllowed};
	private _need = [_hasCar, _hasArmour, _canFieldArmour] call EOT_fnc_trafficNeed;
	if (_need == "CAR" && {_cars isNotEqualTo []}) exitWith {
		[_patrolSide, selectRandom _cars]
	};
	if (_need == "ARMOUR") then {
		private _types = ["APC"] call EOT_fnc_armourClasses;
		if (A3E_Param_EnemyFrequency >= 2) then {
			_types append (["TANK"] call EOT_fnc_armourClasses);
		};
		private _class = [_types] call EOT_fnc_pickClass;
		if (_class != "") exitWith {
			[A3E_VAR_Side_Opfor, _class]
		};
		[_side, ""]
	} else {
		[_side, ""]
	}
};

EOT_fnc_airfieldDefence = {
	params ["_kind", "_frequency"];
	if (_kind != "AIRFIELD") exitWith {
		[]
	};
	[["APC"], ["APC", "TANK"]] select (_frequency >= 2)
};

// The centre lists also include MRAPs and flak vehicles. Use the actual fighting vehicles for these posts.
EOT_fnc_armourClasses = {
	params ["_kind"];
	if (_kind == "APC") exitWith {
		a3e_arr_ComCenDefence_lightArmorClasses select {
			_x isKindOf "Tank" || {_x isKindOf "Wheeled_APC_F"}
		}
	};
	a3e_arr_ComCenDefence_heavyArmorClasses select {
		_x isKindOf "Tank" && {!("_aa_" in toLowerANSI _x)}
	}
};

// These crews hold the apron like checkpoint crews. Save their surviving vehicles with the zone.
EOT_fnc_postArmour = {
	params ["_zone", "_kind"];
	private _class = [[_kind] call EOT_fnc_armourClasses] call EOT_fnc_pickClass;
	if (_class == "") exitWith {
		[]
	};
	private _marker = _zone get "marker";
	private _centre = getMarkerPos _marker;
	private _pad = [_centre, 50, 110, 6] call EOT_fnc_findPad;
	if (_pad isEqualTo []) exitWith {
		[]
	};
	private _spot = _pad # 0;
	([_spot, _centre getDir _spot, _class, _zone get "side"] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_group"];
	[_vehicle] call A3E_fnc_onVehicleSpawn;
	_group setVariable ["a3e_homeMarker", _marker];
	[_group] call A3E_fnc_onEnemyGroupSpawn;
	{
		[_x] call A3E_fnc_onEnemySoldierSpawn;
	} forEach _crew;
	[_group]
};

// --- Extra soldiers at shops, stations and roadblocks ---
EOT_fnc_isUnseen = {
	params ["_position", ["_distance", EOT_unseenDistance]];
	private _height = (ATLToASL [_position # 0, _position # 1, 0]) vectorAdd [0, 0, 1.5];
	(call A3E_fnc_GetPlayers) findIf {
		private _playerDistance = _x distance2D _position;
		_playerDistance < _distance
		|| {_playerDistance < 800 && {([vehicle _x, "VIEW"] checkVisibility [eyePos _x, _height]) > 0.05}}
	} < 0
};

// The investigator is a physical guard. Once he leaves earshot the officer can take money again.
EOT_fnc_updateInspectionPair = {
	params ["_key", "_desk", "_centre", "_side"];
	private _post = "PAIR_" + _key;
	private _guard = _desk getOrDefault ["inspector", objNull];
	private _original = _desk getOrDefault ["originalInspector", _guard];
	private _staffed = alive _original;
	private _level = ["underworld", _centre, _side] call EOT_fnc_adaptationLevel;
	if (!_staffed && {!(_post in EOT_extraGuards)}) exitWith {};
	if (_staffed) then {
		_centre = getPosATL _original;
	};
	private _busy = _staffed && {behaviour _guard == "COMBAT" || {_guard getVariable ["EOT_isHeld", false]}};
	private _action = [_level, _original getVariable ["EOT_isCorrupt", false], _busy, _staffed] call EOT_fnc_inspectorAction;
	private _needsPair = _action != "NONE";
	if (_needsPair || {_post in EOT_extraGuards}) then {
		[_post, _centre, _side, _staffed, [0, 1] select _needsPair, false, []] call EOT_fnc_updateSquads;
	};
	if (!_staffed || {_busy}) exitWith {};
	private _next = _original;
	if (_action == "ROTATE") then {
		private _squad = (EOT_extraGuards getOrDefault [_post, []]) param [0, createHashMap];
		private _partner = leader (_squad getOrDefault ["group", grpNull]);
		if (alive _partner && {(_partner distance _original) <= EOT_overhearDistance} && {behaviour _partner != "COMBAT"}) then {
			_next = _partner;
			_next setVariable ["EOT_isCorrupt", false];
		};
	};
	if (_next isEqualTo _guard) exitWith {};
	if (!isNull _guard) then {
		[_guard] call EOT_fnc_removeService;
	};
	_desk set ["originalInspector", _original];
	_desk set ["inspector", _next];
	[_next, "INSPECTOR", "Inspector", createHashMapFromArray [["port", _desk]]] call EOT_fnc_addService;
};

EOT_fnc_updateExtraGuards = {
	// Only the harbour in the reporting district gets a sweep. Its patrol sleeps like the town guards.
	{
		private _shore = _y get "shore";
		[_x, _y, _shore, A3E_VAR_Side_Ind] call EOT_fnc_updateInspectionPair;
		private _post = format ["COAST_%1", _x];
		private _wanted = (["contactHeat", _shore] call EOT_fnc_adaptationLevel) min 1;
		if (_wanted > 0 || {_post in EOT_extraGuards}) then {
			[_post, _shore, A3E_VAR_Side_Ind, _y get "isAwake", _wanted, false, []] call EOT_fnc_updateSquads;
		};
	} forEach EOT_ports;
	{
		private _hub = _y;
		private _position = _hub get "position";
		private _wanted = [
			false,
			(_hub get "pumps") isNotEqualTo [],
			["loudMil", _position] call EOT_fnc_adaptationLevel,
			["fuel", _position] call EOT_fnc_adaptationLevel
		] call EOT_fnc_extraSquads;
		if (_wanted > 0 || {_x in EOT_extraGuards}) then {
			private _plan = _hub get "plan";
			private _centre = (_plan getOrDefault ["COUNTER", [_position]]) # 0;
			private _taken = (values _plan) select {count _x == 2 && {(_x # 0) isEqualType []}};
			[_x, _centre, A3E_VAR_Side_Ind, _hub get "hasPeople", _wanted, false, _taken] call EOT_fnc_updateSquads;
		};
	} forEach EOT_hubs;
	{
		if (!isNil "_x" && {(_x get "type") == "ROADBLOCK"}) then {
			private _marker = _x get "marker";
			private _side = _x getOrDefault ["side", A3E_VAR_Side_Ind];
			[_marker, _x get "active", _side] call EOT_fnc_updateRoadLine;
			[_marker, EOT_roadLines getOrDefault [_marker, createHashMap], getMarkerPos _marker, _side] call EOT_fnc_updateInspectionPair;
			private _wanted = [true, false, ["loudMil", getMarkerPos _marker, _side] call EOT_fnc_adaptationLevel, 0] call EOT_fnc_extraSquads;
			if (_wanted > 0 || {_marker in EOT_extraGuards}) then {
				[_marker, getMarkerPos _marker, _side, _x get "active", _wanted, true, []] call EOT_fnc_updateSquads;
			};
		};
	} forEach (missionNamespace getVariable ["A3E_Zones", []]);
};

/* One record for each squad. It outlives the soldiers while the place sleeps, so those who have fallen do not
   come back, and it is dropped once the district has calmed down and they are gone. */
EOT_fnc_updateSquads = {
	params ["_placeId", "_centre", "_side", "_isPlaceAwake", "_wanted", "_isRoadblock", "_taken"];
	private _squads = EOT_extraGuards getOrDefault [_placeId, [], true];
	while {count _squads < _wanted} do {
		private _strength = [EOT_shopGuards, EOT_roadblockGuards] select _isRoadblock;
		if ((_placeId find "PAIR_") == 0) then {
			_strength = 1;
		};
		_squads pushBack createHashMapFromArray [
			["group", grpNull],
			["gun", objNull],
			["strength", _strength],
			["hasGun", _isRoadblock && {count _squads == 1}],
			["pad", []],
			["witnesses", []],
			["isPosted", false],
			["isLeaving", false],
			["silentAt", -1]
		];
	};
	{
		[_x, _placeId, _centre, _side, _isPlaceAwake, _forEachIndex < _wanted, _isRoadblock, _taken + ((_squads apply {_x get "pad"}) select {_x isNotEqualTo []})] call EOT_fnc_updateSquad;
	} forEach _squads;
	private _isGone = true;
	while {_isGone && {count _squads > _wanted}} do {
		private _last = _squads # (count _squads - 1);
		_isGone = isNull (_last get "group") && {[_last] call EOT_fnc_removeGun};
		if (_isGone) then {
			_squads deleteAt (count _squads - 1);
		};
	};
	if (_squads isEqualTo []) then {
		EOT_extraGuards deleteAt _placeId;
	};
};

EOT_fnc_updateSquad = {
	params ["_squad", "_placeId", "_centre", "_side", "_isPlaceAwake", "_isWanted", "_isRoadblock", "_taken"];
	private _group = _squad get "group";
	private _soldiers = (units _group) select {alive _x};
	if (_squad get "isPosted" && {_soldiers isEqualTo []}) then {
		if (!isNull _group) then {
			_group deleteGroupWhenEmpty true;
		};
		_group = grpNull;
		_squad set ["isPosted", false];
		_squad set ["group", grpNull];
		_squad set ["strength", 0];
		_squad set ["silentAt", time + (EOT_checkInDelay call EOT_fnc_randomBetween)];
	};
	private _isHolding = _soldiers findIf {_x getVariable ["EOT_isHeld", false]} >= 0;
	private _isSentAway = !isNull _group && {
		(_group getVariable ["DUO_role", ""]) != ""
		|| {!_isHolding && {!(_squad get "isLeaving")} && {_group getVariable ["DUO_exempt", false]}}
	};
	// The commander has sent them after somebody. When the place falls asleep they stay with him, as those of other posts do
	if (_isSentAway && {!_isPlaceAwake}) exitWith {
		_group setVariable ["a3e_homeMarker", "noMarker"];
		A3E_AmbientAIGroups pushBack _group;
		_squad set ["isPosted", false];
		_squad set ["group", grpNull];
		_squad set ["strength", 0];
	};
	// A roadblock is missed by itself, see EOT_fnc_updateCheckIns
	if ((_squad get "silentAt") > 0 && {time > (_squad get "silentAt")}) then {
		_squad set ["silentAt", -1];
		if (!_isRoadblock) then {
			[_centre, "GUARD", _side] call EOT_fnc_reportSilence;
		};
	};

	private _isFighting = _isPlaceAwake && {!isNull _group} && {behaviour leader _group == "COMBAT"};
	private _places = _soldiers apply {getPosATL _x};
	if (isNull _group) then {
		_places = [_centre];
	};
	private _isUnseen = _places findIf {!([_x] call EOT_fnc_isUnseen)} < 0;
	private _isStaying = _isWanted && {!(_squad get "isLeaving")};
	private _isBusy = _isHolding || _isFighting || _isSentAway;
	if (!isNull _group && {_isPlaceAwake} && {_isStaying} && {!_isBusy}) then {
		[_group, _soldiers] call EOT_fnc_returnToSpots;
	};
	switch ([!isNull _group, _isPlaceAwake, _isStaying, _squad get "strength", _isUnseen, _isBusy] call EOT_fnc_judgeSquad) do {
		case "SPAWN": {
			[_squad, _placeId, _centre, _side, _taken] call EOT_fnc_postSquad;
		};
		case "REMOVE": {
			[_squad, _soldiers] call EOT_fnc_withdrawSquad;
		};
		case "LEAVE": {
			if !(_squad get "isLeaving") then {
				[_squad, _centre] call EOT_fnc_sendAway;
			};
		};
	};
};

// After a check they go back to where they stood. After a fight they have orders of their own, to guard the area
EOT_fnc_returnToSpots = {
	params ["_group", "_soldiers"];
	if ((_group getVariable ["A3E_orderNumber", 0]) > 0) exitWith {};
	{
		private _spot = _x getVariable ["EOT_guardSpot", getPosATL _x];
		if (isNull objectParent _x && {(_x distance2D _spot) > 3} && {unitReady _x}) then {
			_x doMove _spot;
		};
	} forEach _soldiers;
};

// The area they belong to. The last squad of an area never leaves it to hunt, see fn_findHunterCandidates.sqf
EOT_fnc_guardArea = {
	params ["_placeId", "_centre"];
	if (getMarkerPos _placeId isNotEqualTo [0, 0, 0]) exitWith {
		_placeId
	};
	private _name = "EOT_guards_" + _placeId;
	if (markerShape _name == "") then {
		createMarkerLocal [_name, _centre];
		_name setMarkerShapeLocal "ELLIPSE";
		_name setMarkerSizeLocal [15, 15];
		_name setMarkerAlphaLocal 0;
	};
	_name
};

// They stand on free ground beside the road, and each looks another way
EOT_fnc_postSquad = {
	params ["_squad", "_placeId", "_centre", "_side", "_taken"];
	private _pair = (_placeId find "PAIR_") == 0;
	private _limit = [50, EOT_overhearDistance] select _pair;
	if ((_squad get "pad") isEqualTo []) then {
		// Things on the ground may be asleep, so their pads are kept free as well
		_squad set ["pad", [_centre, [6, 10] select _pair, _limit, EOT_guardPadRadius, _taken apply {[_x # 0, _x # 1, 2 * EOT_guardPadRadius]}] call EOT_fnc_findPad];
	};
	private _pad = _squad get "pad";
	if (_pad isEqualTo []) exitWith {
		_squad set ["strength", 0];
	};
	private _position = _pad # 0;
	private _outward = _centre getDir _position;
	private _group = [_position, _side, _squad get "strength"] call A3E_fnc_spawnPatrol;
	_group setVariable ["EOT_postId", "GUARDS " + _placeId];
	_group setVariable ["a3e_homeMarker", [_placeId, _centre] call EOT_fnc_guardArea];
	[_group, "GUARD"] call A3E_fnc_SetTaskState;
	_group setBehaviour "SAFE";
	private _isCoastal = (_placeId find "COAST_") == 0;
	private _step = 360 / count units _group;
	{
		private _direction = _outward + 180 + _forEachIndex * _step;
		private _spot = _position getPos [[EOT_guardPadRadius - 0.5, 0] select _pair, _direction];
		_spot set [2, 0];
		_x setVariable ["EOT_guardSpot", _spot];
		_x setPosATL _spot;
		_x setDir _direction;
		if (!_isCoastal) then {
			doStop _x;
		};
	} forEach units _group;
	if (_isCoastal) then {
		(_group getVariable "a3e_homeMarker") setMarkerSizeLocal [EOT_coastSweepRadius, EOT_coastSweepRadius];
		[_group] call A3E_fnc_Patrol;
	};
	{
		if (_forEachIndex < count units _group) then {
			[units _group # _forEachIndex, _x] call EOT_fnc_restoreWitness;
		};
	} forEach (_squad get "witnesses");
	_squad set ["group", _group];
	_squad set ["isPosted", true];
	_squad set ["isLeaving", false];
	if (_squad get "hasGun" && {isNull (_squad get "gun")}) then {
		// It covers the road
		private _road = [_centre, 60] call EOT_fnc_findRoad;
		[_squad, _position, _road param [1, _outward], _group] call EOT_fnc_placeGun;
	};
};

EOT_fnc_placeGun = {
	params ["_squad", "_position", "_direction", "_group"];
	if (a3e_arr_ComCenStaticWeapons isEqualTo []) exitWith {};
	private _gun = createVehicle [selectRandom a3e_arr_ComCenStaticWeapons, _position, [], 0, "CAN_COLLIDE"];
	_gun setDir _direction;
	_gun setPosATL [_position # 0, _position # 1, 0];
	[_gun] call A3E_fnc_onVehicleSpawn;
	private _gunner = units _group # (count units _group - 1);
	_gunner assignAsGunner _gun;
	_gunner moveInGunner _gun;
	_squad set ["gun", _gun];
};

// Returns true when there is none any more. A player may have taken it
EOT_fnc_removeGun = {
	params ["_squad"];
	private _gun = _squad get "gun";
	if (isNull _gun) exitWith {
		true
	};
	if (crew _gun isNotEqualTo [] || {!([getPosATL _gun] call EOT_fnc_isUnseen)}) exitWith {
		false
	};
	deleteVehicle _gun;
	_squad set ["gun", objNull];
	true
};

EOT_fnc_withdrawSquad = {
	params ["_squad", "_soldiers"];
	_squad set ["strength", count _soldiers];
	_squad set ["witnesses", (_soldiers apply {_x getVariable ["EOT_witnessId", ""]}) - [""]];
	_squad set ["isLeaving", false];
	private _group = _squad get "group";
	{
		deleteVehicle _x;
	} forEach units _group;
	deleteGroup _group;
	_squad set ["group", grpNull];
	_squad set ["isPosted", false];
	[_squad] call EOT_fnc_removeGun;
};

// Somebody is watching, so they walk off. They are gone once nobody sees them
EOT_fnc_sendAway = {
	params ["_squad", "_centre"];
	private _group = _squad get "group";
	_squad set ["isLeaving", true];
	_group setVariable ["DUO_exempt", true];
	private _gun = _squad get "gun";
	if (!isNull _gun) then {
		private _gunner = gunner _gun;
		if (_gunner in units _group) then {
			unassignVehicle _gunner;
			moveOut _gunner;
		};
	};
	private _players = [call A3E_fnc_GetPlayers, [], {_x distance2D _centre}, "ASCEND"] call BIS_fnc_sortBy;
	private _away = random 360;
	if (_players isNotEqualTo []) then {
		_away = (_players # 0) getDir _centre;
	};
	private _goal = _centre getPos [500, _away];
	private _road = [_goal, 250] call EOT_fnc_findRoad;
	[_group, _road param [0, _goal], "MOVE", "COLUMN", "NORMAL", "SAFE"] call A3E_fnc_move;
};

// --- On the radio ---
EOT_fnc_createDistricts = {
	// The squads at each place, and what each headquarters has said about each district
	EOT_extraGuards = createHashMap;
	EOT_districtNews = createHashMap;
};

EOT_fnc_callPosts = {
	params ["_text", "_side", ["_options", createHashMap]];
	_options set ["isBase", true];
	_options set ["side", _side];
	["SECTOR", objNull, _text, _options] call EOT_fnc_transmit;
};

// Headquarters says what has changed in a district, also when it calms down
EOT_fnc_announceDistricts = {
	private _keys = keys (EOT_memory get "districtAdaptation");
	{
		_keys pushBackUnique _x;
	} forEach (keys EOT_districtNews);
	{
		(_x splitString "/") params ["_headquartersId", "_district"];
		private _side = ((DUO_headquarters # (parseNumber _headquartersId)) get "sides") # 0;
		private _centre = ((_district splitString "_") apply {((parseNumber _x) + 0.5) * EOT_districtSize}) + [0];
		private _news = EOT_districtNews getOrDefault [_x, createHashMapFromArray [["nextLookout", time + EOT_lookoutPause # 0]], true];
		private _isQuiet = true;
		{
			private _level = [_x, _centre, _side] call EOT_fnc_adaptationLevel;
			private _text = [_news getOrDefault [_x, 0], _level] call EOT_fnc_districtCallOf;
			_news set [_x, _level];
			if (_level > 0) then {
				_isQuiet = false;
			};
			if (_text >= 0) then {
				[format [(_y # _text), [_district, _centre] call EOT_fnc_districtPlace], _side] call EOT_fnc_callPosts;
			};
		} forEach EOT_districtCalls;
		if ((_news get "loudMil") > 0 && {time > (_news get "nextLookout")}) then {
			_news set ["nextLookout", time + (EOT_lookoutPause call EOT_fnc_randomBetween)];
			[_headquartersId, _district, _centre, _side] call EOT_fnc_askForVehicle;
		};
		if (_isQuiet) then {
			EOT_districtNews deleteAt _x;
		};
	} forEach _keys;
};

// The town that gives a district its name
EOT_fnc_districtPlace = {
	params ["_district", "_centre"];
	if (_district in EOT_hubs) exitWith {
		(EOT_hubs get _district) get "place"
	};
	[_centre] call EOT_fnc_describePlace
};

// Repeats what a witness has said about a vehicle. While the posts are reminded of it, they do not forget it
EOT_fnc_askForVehicle = {
	params ["_headquartersId", "_district", "_centre", "_side"];
	private _vehicles = EOT_memory get "vehicles";
	private _wanted = (keys _vehicles) select {
		private _entry = _vehicles get _x;
		((_x splitString "/") # 0) == _headquartersId
		&& {(_entry get "expiresAt") > time}
		&& {([_entry get "position"] call EOT_fnc_districtName) == _district}
	};
	if (_wanted isEqualTo []) exitWith {};
	private _key = selectRandom _wanted;
	private _entry = _vehicles get _key;
	private _place = [_entry get "position"] call EOT_fnc_describePlace;
	[format ["All posts, stop this vehicle: %1. Last seen %2.", _entry get "description", _place], _side, createHashMapFromArray [
		["wantedKey", _key],
		["onSent", {
			params ["_transmission"];
			private _entry = (EOT_memory get "vehicles") getOrDefault [_transmission get "wantedKey", createHashMap];
			if (count _entry > 0) then {
				_entry set ["expiresAt", (_entry get "expiresAt") max (time + EOT_lookoutPause # 1 + 60)];
			};
		}]
	]] call EOT_fnc_callPosts;
};

// More talk about stations where something has happened. Their guard speaks for himself, as long as he can
EOT_fnc_checkStations = {
	{
		private _hub = _y;
		private _isDue = _hub get "hasPeople"
			&& {(_hub get "pumps") isNotEqualTo []}
			&& {time > (_hub getOrDefault ["nextCheckIn", -1])}
			&& {(["fuel", _hub get "position"] call EOT_fnc_adaptationLevel) > 0};
		if (_isDue) then {
			_hub set ["nextCheckIn", time + (EOT_stationCallPause call EOT_fnc_randomBetween)];
			private _guards = [];
			{
				_guards append ((units (_x get "group")) select {
					alive _x && {lifeState _x != "INCAPACITATED"} && {behaviour _x != "COMBAT"}
				});
			} forEach (EOT_extraGuards getOrDefault [_x, []]);
			if (_guards isEqualTo []) then {
				[format ["All patrols, keep an eye on the fuel station %1. There was trouble.", _hub get "place"], A3E_VAR_Side_Ind] call EOT_fnc_callPosts;
			} else {
				["LOCAL", _guards # 0, format ["This is the guard of the fuel station %1. All quiet here.", _hub get "place"]] call EOT_fnc_transmit;
			};
		};
	} forEach EOT_hubs;
};
