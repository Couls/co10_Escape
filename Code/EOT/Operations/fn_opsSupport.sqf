/* Support that headquarters calls for. Somebody is sent to look first: a car without weapons and a few
   soldiers. Headquarters calls them now and then, and only when they do not answer does the heavy support
   come. Every call goes over the radio with what the witness said about the suspect. Server only. */

// --- Rule without side effects ---
// Which of the possible types of support may come now: [[type, alert it needs], ...]
EOT_fnc_supportStep = {
	params ["_types", "_isPatrolOut", "_isEscalated"];
	if (_isEscalated) exitWith {
		_types select {(_x # 0) != "PATROL"}
	};
	if (_isPatrolOut) exitWith {
		[]
	};
	_types select {(_x # 0) == "PATROL"}
};

// A car cannot follow a boat or an aircraft. A ground pursuit needs a later report showing the gap.
EOT_fnc_needsPursuit = {
	params ["_category", "_hasPatrol", "_elapsed", "_gap"];
	_category in ["AIR", "SEA"] || {_hasPatrol && {_elapsed >= EOT_patrolChanceTime} && {_gap >= EOT_patrolGap}}
};

EOT_fnc_pursuitScope = {
	params ["_category", "_groundEscalated"];
	if (_category in ["AIR", "SEA"]) exitWith {
		"VEHICLE"
	};
	["PATROL", "GROUND"] select _groundEscalated
};

EOT_fnc_assessPatrol = {
	params ["_headquarters", "_alert"];
	private _category = _alert getOrDefault ["category", "LAND"];
	if (_category == "LAND") then {
		_headquarters deleteAt "offRoadUntil";
	};
	private _patrol = _headquarters getOrDefault ["patrol", createHashMap];
	private _hasPatrol = count _patrol > 0;
	private _elapsed = time - (_patrol getOrDefault ["sentAt", time]);
	private _gap = 0;
	if (_hasPatrol) then {
		_gap = ((_patrol get "support") get "vehicle") distance2D (_alert get "position");
	};
	if !([_category, _hasPatrol, _elapsed, _gap] call EOT_fnc_needsPursuit) exitWith {};
	if (([_category, false] call EOT_fnc_pursuitScope) == "VEHICLE") then {
		_headquarters set ["offRoadUntil", time + EOT_airTrailTime];
	} else {
		_headquarters set ["escalatedUntil", time + EOT_escalationTime];
	};
	if (!_hasPatrol) exitWith {};
	private _support = _patrol get "support";
	_headquarters set ["patrol", createHashMap];
	_support set ["isRoutine", true];
	_support set ["stoodDown", true];
	_support set ["next", "HOME"];
	if ((_support get "state") == "INBOUND") then {
		[_support] call DUO_fnc_sendHome;
	};
	_headquarters set ["nextSupport", time + EOT_transmitTime];
};

EOT_fnc_canLaunchSearch = {
	params ["_headquarters"];
	private _active = DUO_support select {
		!(_x get "isFinished") && {!(_x get "isRoutine")} && {(_x get "state") != "LEAVING"}
	};
	count _active < DUO_maxSupport
	&& {time >= ((_headquarters get "supportAvailableAt") getOrDefault ["SEARCH_HELICOPTER", 0])}
	&& {([_headquarters, a3e_arr_searchChopper] call DUO_fnc_ownVehicleTypes) findIf {isClass (configFile >> "CfgVehicles" >> _x)} >= 0}
	&& {DUO_support findIf {
		(_x get "type") in ["SEARCH_HELICOPTER", "INTERCEPT"]
		&& {!(_x get "isFinished")} && {(_x get "state") != "LEAVING"}
		&& {((_x get "headquarters") get "id") == (_headquarters get "id")}
	} < 0}
};

// --- Choosing ---
EOT_fnc_limitSupport = {
	params ["_headquarters", "_types"];
	if (!EOT_isActive) exitWith {
		_types select {(_x # 0) != "PATROL"}
	};
	private _isPatrolOut = count (_headquarters getOrDefault ["patrol", createHashMap]) > 0;
	if (time < (_headquarters getOrDefault ["offRoadUntil", -1])) exitWith {
		[]
	};
	private _isEscalated = time < (_headquarters getOrDefault ["escalatedUntil", -1]) || {([_headquarters] call EOT_fnc_patrolTypes) isEqualTo []};
	if !([_headquarters] call EOT_fnc_canLaunchSearch) then {
		_types = _types select {(_x # 0) != "SEARCH_HELICOPTER"};
	};
	[_types, _isPatrolOut, _isEscalated] call EOT_fnc_supportStep
};

// Cars without weapons from the traffic of the loaded version, so that RHS sends an UAZ or a Tigr
EOT_fnc_patrolTypes = {
	params ["_headquarters"];
	if ("patrolTypes" in _headquarters) exitWith {
		_headquarters get "patrolTypes"
	};
	private _traffic = a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses;
	if (([_headquarters] call EOT_fnc_patrolSide) == A3E_VAR_Side_Ind) then {
		_traffic = a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses_IND;
	};
	private _vehicles = configFile >> "CfgVehicles";
	private _cars = _traffic select {
		_x isKindOf ["Car", _vehicles]
		&& {!(_x isKindOf ["Quadbike_01_base_F", _vehicles])}
		&& {getNumber (_vehicles >> _x >> "isUav") == 0}
		&& {!([_x] call EOT_fnc_isArmedType)}
	};
	private _lightCars = _cars select {
		!(_x isKindOf ["Truck_F", _vehicles])
	};
	private _types = [_lightCars, _cars] select (_lightCars isEqualTo []);
	_headquarters set ["patrolTypes", _types];
	_types
};

// The local army knows the roads. In the war-torn mode each army sends its own
EOT_fnc_patrolSide = {
	params ["_headquarters"];
	private _sides = _headquarters get "sides";
	[_sides # 0, A3E_VAR_Side_Ind] select (A3E_VAR_Side_Ind in _sides)
};

// --- Calling ---
EOT_supportTexts = createHashMapFromArray [
	["PATROL", "Send a patrol car to have a look."],
	["DRONE", "Send a drone."],
	["TRUCK", "Send a truck with more men."],
	["SEARCH_HELICOPTER", "Send the helicopter."],
	["AIRDROP", "Drop a squad ahead of them."],
	["ARMOUR", "Send armour."],
	["GUNSHIP", "Send the gunship."]
];

EOT_fnc_suspectOf = {
	params ["_headquarters"];
	_headquarters getOrDefault ["suspect", "Escaped prisoners, no description"]
};

// The support only sets out when the call is through
EOT_fnc_announceSupport = {
	params ["_headquarters", "_type"];
	if (_type == "SEARCH_HELICOPTER" && {!([_headquarters] call EOT_fnc_canLaunchSearch)}) exitWith {};
	private _sighting = [_headquarters] call DUO_fnc_findLatestSighting;
	_headquarters set ["nextSupport", time + 30];
	if (count _sighting == 0) exitWith {};
	private _place = [[_sighting get "position"] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["%1. Last seen %2. %3", [_headquarters] call EOT_fnc_suspectOf, _place, EOT_supportTexts getOrDefault [_type, "Send support."]];
	["SECTOR", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["side", (_headquarters get "sides") # 0],
		["headquarters", _headquarters],
		["supportType", _type],
		["onSent", {
			params ["_transmission"];
			private _headquarters = _transmission get "headquarters";
			private _type = _transmission get "supportType";
			if (_type == "SEARCH_HELICOPTER" && {!([_headquarters] call EOT_fnc_canLaunchSearch)}) exitWith {};
			if (_type != "SEARCH_HELICOPTER" && {time < (_headquarters getOrDefault ["offRoadUntil", -1])}) exitWith {};
			[_headquarters, _type, true] call DUO_fnc_callSupport;
		}]
	]] call EOT_fnc_transmit;
};

EOT_fnc_dispatchRoad = {
	params ["_reported"];
	private _minimum = missionNamespace getVariable ["MinSpawnDistance", 1500];
	private _distance = missionNamespace getVariable ["MaxSpawnDistance", 2000];
	private _start = random 360;
	private _road = objNull;
	for "_offset" from 0 to 330 step 30 do {
		private _centre = _reported getPos [_distance, _start + _offset];
		private _choices = [_centre, [], 0, _minimum, 1e9] call EOT_fnc_roadblockRoads;
		if (_choices isNotEqualTo [] && {((_choices # 0) nearEntities ["LandVehicle", 12]) isEqualTo []}) exitWith {
			_road = _choices # 0;
		};
	};
	_road
};

// --- The patrol car, as headquarters sees it. What the patrol does is in fn_opsPatrol.sqf ---
EOT_fnc_sendPatrol = {
	params ["_headquarters", "_sighting"];
	private _types = [_headquarters] call EOT_fnc_patrolTypes;
	private _wasSent = _types isNotEqualTo [] && {
		[_headquarters, "PATROL", selectRandom _types, _sighting, [_headquarters] call EOT_fnc_patrolSide, EOT_patrolSize] call DUO_fnc_sendTruck
	};
	if (!_wasSent) exitWith {
		// No road leads there, so there is no point in waiting for a car
		_headquarters set ["escalatedUntil", time + EOT_escalationTime];
		false
	};
	private _support = DUO_support # (count DUO_support - 1);
	private _number = (EOT_radio getOrDefault ["patrolNumber", 0]) + 1;
	EOT_radio set ["patrolNumber", _number];
	private _postId = format ["PATROL%1", _number];
	private _members = crew (_support get "vehicle");
	{
		(group _x) setVariable ["EOT_postId", _postId];
		// Also when they have joined another squad
		_x setVariable ["EOT_postId", _postId];
	} forEach _members;
	_support set ["postId", _postId];
	_support set ["members", _members];
	_support set ["target", _sighting get "position"];
	_support set ["targetAt", _sighting get "time"];
	_support set ["newsAt", _sighting get "time"];
	_support set ["update", EOT_fnc_updatePatrolCar];
	[_support] call EOT_fnc_registerPatrol;
	true
};

// Of the entry at headquarters, or of the support itself
EOT_fnc_ableMembers = {
	params ["_patrol"];
	(_patrol get "members") select {
		alive _x && {lifeState _x != "INCAPACITATED"} && {!(_x getVariable ["ACE_isUnconscious", false])}
	}
};

// Every five seconds
EOT_fnc_updatePatrols = {
	{
		private _patrol = _x getOrDefault ["patrol", createHashMap];
		if (count _patrol > 0) then {
			[_x, _patrol] call EOT_fnc_updatePatrol;
		};
	} forEach DUO_headquarters;
};

EOT_fnc_updatePatrol = {
	params ["_headquarters", "_patrol"];
	private _support = _patrol get "support";
	private _isOnItsWayBack = !([_support] call EOT_fnc_hasLostCar) && {(_support get "state") == "LEAVING" || {_support get "isFinished" && {time > (_patrol get "sentAt") + 600}}};
	if (_isOnItsWayBack && {([_patrol] call EOT_fnc_ableMembers) isNotEqualTo []}) exitWith {
		// They have looked and come home. The next sighting sends another one
		_headquarters set ["patrol", createHashMap];
	};
	// It gets an order instead of a question
	private _isOrdered = _support getOrDefault ["isOrdered", false];
	if (_isOrdered || {_patrol get "isWaiting"} || {time < (_patrol get "nextCallAt")}) exitWith {};
	_patrol set ["isWaiting", true];
	private _isNewsFresh = (_headquarters get "contacts") findIf {
		(time - (_x get "time")) < EOT_patrolFreshTime && {((_x get "position") distance2D (_support get "target")) < EOT_sameFight}
	} >= 0;
	private _question = switch (true) do {
		case ((_patrol get "missed") > 0): {"%1, come in! Do you hear us?"};
		case (_isNewsFresh): {"%1, they are in contact %2. Are you with them?"};
		default {"%1, report."};
	};
	private _place = [[_support get "target"] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	["SECTOR", objNull, format [_question, _patrol get "name", _place], createHashMapFromArray [
		["isBase", true],
		["duration", 4],
		["side", (_headquarters get "sides") # 0],
		["headquarters", _headquarters],
		["patrol", _patrol],
		["onSent", {
			params ["_transmission"];
			[_transmission get "headquarters", _transmission get "patrol"] call EOT_fnc_answerCall;
		}]
	]] call EOT_fnc_transmit;
};

// Somebody from the patrol answers, if he can. Stopping him, or the mast that carries him, makes them silent
EOT_fnc_answerCall = {
	params ["_headquarters", "_patrol"];
	if ((_patrol get "support") getOrDefault ["stoodDown", false]) exitWith {};
	private _speakers = ([_patrol] call EOT_fnc_ableMembers) select {
		!([_x] call EOT_fnc_isSpeaking)
	};
	if (_speakers isEqualTo []) exitWith {
		[_headquarters, _patrol] call EOT_fnc_missAnswer;
	};
	// Whoever lies under fire does not get through
	private _calmSpeakers = _speakers select {
		getSuppression _x <= 0.5
	};
	if (_calmSpeakers isNotEqualTo []) then {
		_speakers = _calmSpeakers;
	};
	private _support = _patrol get "support";
	private _hasLostCar = [_support] call EOT_fnc_hasLostCar;
	private _place = [[_support get "target"] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _isFighting = [group (_speakers # 0)] call EOT_fnc_isFighting || {[(_headquarters get "sides"), _support get "target"] call EOT_fnc_areFriendsFighting};
	private _report = switch (true) do {
		case (!alive (_support get "vehicle")): {"They have destroyed our car! We need backup!"};
		case (_hasLostCar): {"Somebody has taken our car! We need backup!"};
		default {[_support get "state", _isFighting, (time - (_support get "targetAt")) < EOT_patrolFreshTime, _place] call EOT_fnc_patrolReport};
	};
	["SECTOR", [_speakers] call EOT_fnc_chooseSpeaker, _report, createHashMapFromArray [
		["duration", 4],
		["hasLostCar", _hasLostCar],
		["headquarters", _headquarters],
		["patrol", _patrol],
		["onSent", {
			params ["_transmission"];
			private _patrol = _transmission get "patrol";
			if (_transmission get "hasLostCar") exitWith {
				[_transmission get "headquarters", _patrol, "%1 is in trouble"] call EOT_fnc_losePatrol;
			};
			_patrol set ["missed", 0];
			_patrol set ["isWaiting", false];
			_patrol set ["nextCallAt", time + (EOT_patrolCallTime call EOT_fnc_randomBetween)];
		}],
		["onCancelled", {
			params ["_transmission"];
			[_transmission get "headquarters", _transmission get "patrol"] call EOT_fnc_missAnswer;
		}]
	]] call EOT_fnc_transmit;
};

EOT_fnc_missAnswer = {
	params ["_headquarters", "_patrol"];
	private _missed = (_patrol get "missed") + 1;
	_patrol set ["missed", _missed];
	_patrol set ["isWaiting", false];
	_patrol set ["nextCallAt", time + EOT_patrolRetryTime];
	if (_missed >= EOT_patrolMissedCalls) then {
		[_headquarters, _patrol, "No answer from %1"] call EOT_fnc_losePatrol;
	};
};

// Headquarters knows where it has sent them, and sends everything else there
EOT_fnc_losePatrol = {
	params ["_headquarters", "_patrol", "_reason"];
	private _support = _patrol get "support";
	if (_support getOrDefault ["stoodDown", false]) exitWith {};
	// Whatever is left of it must not take the place of the help
	_support set ["isRoutine", true];
	_headquarters set ["patrol", createHashMap];
	private _place = [_support getOrDefault ["destination", _support get "home"]] call EOT_fnc_quantizePosition;
	private _text = format ["%1 %2. %3. All units, send backup.", format [_reason, _patrol get "name"], [_place] call EOT_fnc_describePlace, [_headquarters] call EOT_fnc_suspectOf];
	["SECTOR", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["side", (_headquarters get "sides") # 0],
		["position", _place],
		["headquarters", _headquarters],
		["onSent", {
			params ["_transmission"];
			private _headquarters = _transmission get "headquarters";
			_headquarters set ["escalatedUntil", time + EOT_escalationTime];
			_headquarters set ["nextSupport", 0];
			(_headquarters get "supportAvailableAt") set ["PATROL", time + EOT_escalationTime];
			// A patrol that disappears is as good as somebody who has seen them
			[_headquarters, _transmission get "position", 200, "SIGHT"] call DUO_fnc_reportContact;
		}]
	]] call EOT_fnc_transmit;
};

// Somebody else speaks in the name of the patrol. Returns false when nobody waits for it
EOT_fnc_coverPatrol = {
	params ["_postId"];
	private _index = DUO_headquarters findIf {
		((_x getOrDefault ["patrol", createHashMap]) getOrDefault ["postId", ""]) == _postId
	};
	if (_index < 0) exitWith {
		false
	};
	private _patrol = (DUO_headquarters # _index) get "patrol";
	_patrol set ["missed", 0];
	_patrol set ["nextCallAt", time + EOT_checkInGain];
	true
};
