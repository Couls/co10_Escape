/* The commander can divert a free crew from its route. The normal patrol and traffic
   schedulers keep running. A post, a group already fighting or a player's vehicle stays put. */
EOT_fnc_canDivert = {
	params ["_request", "_kind", "_armed", "_busy", "_friendly"];
	if (_busy || !_friendly) exitWith {false};
	switch (_request) do {
		case "RAMMER";
		case "PATROL": {_kind == "CAR" && !_armed};
		case "ARMOUR": {_kind == "ARMOUR" && _armed};
		// The normal reinforcement dispatch loads infantry. An ambient truck has only a driver.
		case "TRUCK": {false};
		case "SEARCH_HELICOPTER": {_kind == "HELICOPTER"};
		case "INTERCEPT": {_kind == "JET"};
		case "DRONE": {_kind == "DRONE"};
		default {false};
	}
};

EOT_fnc_trafficKind = {
	params ["_vehicle"];
	switch (true) do {
		case (unitIsUAV _vehicle): {"DRONE"};
		case (_vehicle isKindOf "Helicopter"): {"HELICOPTER"};
		case (_vehicle isKindOf "Plane"): {"JET"};
		case (_vehicle isKindOf "Tank" || {_vehicle isKindOf "Wheeled_APC_F"}): {"ARMOUR"};
		case (_vehicle isKindOf "Truck_F"): {"TRUCK"};
		case (_vehicle isKindOf "Car" && {!(_vehicle isKindOf "Quadbike_01_base_F")}): {"CAR"};
		default {""};
	}
};

EOT_fnc_availableCrew = {
	params ["_headquarters", "_request", "_group", "_vehicle"];
	if (isNull _group || {!alive _vehicle} || {!canMove _vehicle} || {fuel _vehicle < 0.2} || {damage _vehicle > 0.5}) exitWith {false};
	if (!alive driver _vehicle || {group driver _vehicle != _group} || {(crew _vehicle) findIf {isPlayer _x} >= 0}) exitWith {false};
	private _busy = behaviour leader _group == "COMBAT" || {(_group getVariable ["DUO_role", ""]) != ""}
		|| {(_group getVariable ["a3e_homeMarker", ""]) != ""} || {[_group] call EOT_fnc_isFighting};
	private _kind = [_vehicle] call EOT_fnc_trafficKind;
	[_request, _kind, [typeOf _vehicle] call EOT_fnc_isArmedType, _busy, side _group in (_headquarters get "sides")] call EOT_fnc_canDivert
};

// Remove a loan from the roaming list before the next cleanup can delete it.
EOT_fnc_takeTraffic = {
	params ["_headquarters", "_request", "_grid"];
	private _traffic = missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []];
	private _best = grpNull;
	private _range = EOT_trafficReach;
	{
		private _vehicle = _x getVariable ["A3E_groupVehicle", objNull];
		if (!(_x getVariable ["DUO_exempt", false]) && {(_vehicle distance2D _grid) < _range}
			&& {[_headquarters, _request, _x, _vehicle] call EOT_fnc_availableCrew}) then {
			_best = _x;
			_range = _vehicle distance2D _grid;
		};
	} forEach _traffic;
	private _index = _traffic find _best;
	if (isNull _best || {_index < 0}) exitWith {grpNull};
	_traffic deleteAt _index;
	_best setVariable ["DUO_exempt", true];
	_best setVariable ["EOT_diverted", true];
	_best setVariable ["A3E_orderNumber", (_best getVariable ["A3E_orderNumber", 0]) + 1];
	[_best, _grid, "MOVE", "AWARE"] call DUO_fnc_giveOrder;
	diag_log format ["EOT_DISPATCH|%1|TRAFFIC|%2", _request, typeOf vehicle leader _best];
	_best
};

EOT_fnc_divertTraffic = {
	params ["_headquarters", "_request", "_contact"];
	private _group = [_headquarters, _request, _contact get "position"] call EOT_fnc_takeTraffic;
	if (isNull _group) exitWith {false};
	private _vehicle = _group getVariable "A3E_groupVehicle";
	[_request, _vehicle, _group, DUO_fnc_updateTruck, [
		["contactId", _contact get "id"],
		["state", "INBOUND"],
		["unloadAt", time + DUO_longestDrive],
		["staysToSearch", _request == "ARMOUR"],
		["fromTraffic", true]
	]] call DUO_fnc_addSupport;
	true
};

EOT_fnc_resumeTraffic = {
	params ["_group", "_vehicle"];
	if (isNull _group || {!(_group getVariable ["EOT_diverted", false])}) exitWith {false};
	if (!alive driver _vehicle || {group driver _vehicle != _group} || {!canMove _vehicle}) exitWith {false};
	if (count A3E_MilitaryTrafficGroups >= A3E_MaxMilitaryTrafficGroups) exitWith {false};
	_group setVariable ["EOT_diverted", false];
	_group setVariable ["EOT_postId", nil];
	_group setVariable ["EOT_callSign", nil];
	{
		_x setVariable ["EOT_postId", nil];
	} forEach units _group;
	_group setVariable ["DUO_exempt", false];
	_group setVariable ["A3E_groupVehicle", _vehicle];
	A3E_MilitaryTrafficGroups pushBackUnique _group;
	[_group] spawn A3E_fnc_MilitaryTrafficPatrol;
	true
};

// An existing flight changes orders in place. It never has two support records.
EOT_fnc_divertFlight = {
	params ["_headquarters", "_type", "_destination"];
	private _selected = createHashMap;
	private _distance = 1e9;
	{
		private _vehicle = _x get "vehicle";
		if ((_x get "isRoutine") && {!(_x get "isFinished")} && {(_x get "state") != "LEAVING"}
			&& {(_x get "type") in ["FLYOVER", "AIR_PATROL"]} && {(_vehicle distance2D _destination) < _distance}
			&& {[_headquarters, _type, _x get "group", _vehicle] call EOT_fnc_availableCrew}) then {
			_selected = _x;
			_distance = _vehicle distance2D _destination;
		};
	} forEach DUO_support;
	if (count _selected == 0) exitWith {_selected};
	_selected set ["type", _type];
	_selected set ["isRoutine", false];
	_selected set ["state", "SEARCHING"];
	_selected set ["update", DUO_fnc_updateAircraft];
	_selected set ["destination", _destination];
	_selected set ["searchUntil", time + DUO_longestJourney];
	_selected set ["nextOrderAt", 0];
	_selected set ["orderedAt", -1];
	_selected set ["hasArrived", false];
	diag_log format ["EOT_DISPATCH|%1|AIR_PATROL|%2", _type, typeOf (_selected get "vehicle")];
	_selected
};

EOT_fnc_retaskAircraft = {
	params ["_headquarters", "_type", "_contact"];
	private _flight = [_headquarters, _type, _contact get "position"] call EOT_fnc_divertFlight;
	if (count _flight == 0) exitWith {false};
	_flight set ["contactId", _contact get "id"];
	[_flight] call DUO_fnc_searchArea;
	true
};

// Like co10, keep a search helicopter over its home field before anyone has a lead.
// The existing three-second support loop owns both this orbit and any subsequent search.
EOT_fnc_standbyFlight = {
	if (time < (missionNamespace getVariable ["EOT_nextAirPatrol", 0])) exitWith {};
	if (DUO_support findIf {(_x get "type") in ["AIR_PATROL", "SEARCH_HELICOPTER", "INTERCEPT"]} >= 0) exitWith {};
	private _headquarters = [A3E_VAR_Side_Opfor] call DUO_fnc_findHeadquarters;
	if (time < ((_headquarters get "supportAvailableAt") getOrDefault ["SEARCH_HELICOPTER", 0])) exitWith {};
	EOT_nextAirPatrol = time + 60;
	private _types = [_headquarters, a3e_arr_searchChopper] call DUO_fnc_ownVehicleTypes;
	private _type = [_types] call EOT_fnc_pickClass;
	if (_type == "") exitWith {};
	private _base = getMarkerPos "drn_searchChopperStartPosMarker";
	if (_base isEqualTo [0, 0, 0]) then {
		_base = getMarkerPos "drn_insurgentAirfieldMarker";
	};
	private _start = _base;
	if !([_base, DUO_aircraftSpawnDistance] call EOT_fnc_isOutOfView) then {
		_start = [_base, random 360] call EOT_fnc_airResponseBase;
	};
	([_type, _headquarters get "sides", _start] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
	[_aircraft, _group] call DUO_fnc_fillDoorSeats;
	[_aircraft, _group, _base] call DUO_fnc_circleOver;
	["AIR_PATROL", _aircraft, _group, EOT_fnc_updateStandby, [
		["isRoutine", true], ["destination", _base], ["searchUntil", time + (EOT_airDuty call EOT_fnc_randomBetween)]
	]] call DUO_fnc_addSupport;
};

EOT_fnc_updateStandby = {
	params ["_support"];
	private _aircraft = _support get "vehicle";
	if ([_aircraft] call DUO_fnc_isAircraftLost) exitWith {
		_support set ["type", "SEARCH_HELICOPTER"];
		[_support] call DUO_fnc_writeOff;
	};
	if ((_support get "state") == "LEAVING") exitWith {
		[_support] call DUO_fnc_removeWhenFar;
	};
	[_aircraft, _support get "group"] call DUO_fnc_lookForPlayers;
	if (time > (_support get "searchUntil") || {fuel _aircraft < 0.2} || {damage _aircraft > 0.5}) then {
		EOT_nextAirPatrol = time + (EOT_airDuty call EOT_fnc_randomBetween);
		[_support] call DUO_fnc_sendHome;
	};
};
