/* The players called for extraction: two vehicles pick them up while a third one covers them. The
   mission ends once everybody is on board. Types: "air", "sea", "land", and "old" for older maps. */
params ["_markerNumber", "_type"];
if (!isServer) exitWith {};

// Some unit lists have no boats
if (_type == "sea" && {(missionNamespace getVariable ["a3e_arr_extraction_boat", []]) isEqualTo []}) then {
	private _boat = ["O_T_Boat_Armed_01_hmg_F", "B_Boat_Armed_01_minigun_F"] select (A3E_VAR_Side_Blufor == west);
	a3e_arr_extraction_boat = [_boat];
	a3e_arr_extraction_boat_escort = [_boat];
};

private _isAircraft = _type in ["air", "old"];
private _settings = switch (_type) do {
	case "sea": {
		[
			"A3E_BoatExtraction", a3e_arr_extraction_boat, a3e_arr_extraction_boat_escort,
			["Dolphin One", "Dolphin Two", "Hammerhead"],
			"%1 is down!", "Both boats are sunk!",
			["We are sinking!", "I thought the extraction zone was safe!", "I thought the coast was clear!"]
		]
	};
	case "land": {
		[
			"A3E_CarExtraction", a3e_arr_extraction_car, a3e_arr_extraction_car_escort,
			["Angel One", "Angel Two", "Shepherd"],
			"%1 is down!", "Both vehicles are down!",
			["I thought the extraction zone was safe!"]
		]
	};
	default {
		[
			["A3E_HeliExtraction", "A3E_Extraction"] select (_type == "old"), a3e_arr_extraction_chopper, a3e_arr_extraction_chopper_escort,
			["Angel One", "Angel Two", "Archangel"],
			"%1 is going down!", "Both birds are down!",
			["I thought the landing zone was safe!"]
		]
	};
};
_settings params ["_markerPrefix", "_pickUpTypes", "_escortTypes", "_callSigns", "_lossMessage", "_allLostMessage", "_damageMessages"];

private _pickUpPosition = getMarkerPos format ["%1Pos%2", _markerPrefix, _markerNumber];
private _secondPosition = getMarkerPos format ["%1Pos%2_1", _markerPrefix, _markerNumber];
private _startPosition = getMarkerPos format ["%1SpawnPos%2", _markerPrefix, _markerNumber];
private _approach = _startPosition vectorDiff _pickUpPosition;

private _spawnVehicle = {
	params ["_vehicleTypes", "_position", "_height", "_callSign"];
	_position = _position vectorAdd [0, 0, _height];
	private _direction = _startPosition getDir _pickUpPosition;
	([_position, _direction, selectRandom _vehicleTypes, A3E_VAR_Side_Blufor] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_group"];
	_group setGroupIdGlobal [_callSign];
	if (_isAircraft) then {
		_vehicle flyInHeight _height;
	};
	_vehicle
};
private _heights = [[0, 0], [40, 60]] select _isAircraft;
_heights params ["_pickUpHeight", "_escortHeight"];
private _firstVehicle = [_pickUpTypes, _startPosition, _pickUpHeight, _callSigns # 0] call _spawnVehicle;
private _secondVehicle = [_pickUpTypes, _secondPosition vectorAdd (_approach vectorMultiply 1.2), _pickUpHeight, _callSigns # 1] call _spawnVehicle;
private _escort = [_escortTypes, _pickUpPosition vectorAdd (_approach vectorMultiply 0.8), _escortHeight, _callSigns # 2] call _spawnVehicle;
private _vehicles = [_firstVehicle, _secondVehicle, _escort];
diag_log format ["fn_RunExtraction: %1 extraction started: %2", _type, _vehicles];

missionNamespace setVariable ["A3E_EvacHeli1", _firstVehicle, true];
missionNamespace setVariable ["A3E_EvacHeli2", _secondVehicle, true];
missionNamespace setVariable ["A3E_EvacHeli3", _escort, true];

private _wayOut = _approach vectorMultiply 5;
[_firstVehicle, _pickUpPosition, _wayOut, _isAircraft] spawn A3E_fnc_ExtractionVehicle;
[_secondVehicle, _secondPosition, _wayOut, _isAircraft] spawn A3E_fnc_ExtractionVehicle;

private _escortWaypoint = (group driver _escort) addWaypoint [_pickUpPosition, 0];
_escortWaypoint setWaypointSpeed "FULL";
_escortWaypoint setWaypointBehaviour "COMBAT";
_escortWaypoint setWaypointFormation "WEDGE";
if (_isAircraft) then {
	_escortWaypoint setWaypointType "LOITER";
	_escortWaypoint setWaypointLoiterRadius 500;
} else {
	_escortWaypoint setWaypointType "SAD";
};

// --- Radio messages ---
private _say = {
	params ["_vehicle", "_message"];
	if (alive driver _vehicle) then {
		[driver _vehicle, _message] remoteExec ["sideChat", 0];
	};
};
private _sayAsHQ = {
	params ["_message"];
	[[A3E_VAR_Side_Blufor, "HQ"], _message] remoteExec ["sideChat", 0];
};
[_firstVehicle, _callSigns # 2, _say] spawn {
	params ["_vehicle", "_escortName", "_say"];
	sleep 5;
	[_vehicle, format ["We are here to get you out. %1 is providing cover.", _escortName]] call _say;
};
_damageMessages append ["We are taking damage!", "Under fire!", "We are under fire!", "Taking damage!"];
{
	[_x, _callSigns # _forEachIndex, _damageMessages, _lossMessage, _say, _sayAsHQ] spawn {
		params ["_vehicle", "_callSign", "_damageMessages", "_lossMessage", "_say", "_sayAsHQ"];
		sleep 6;
		waitUntil {
			sleep 0.5;
			damage _vehicle > 0.1 || {!alive _vehicle}
		};
		[_vehicle, selectRandom _damageMessages] call _say;
		waitUntil {
			sleep 0.5;
			!alive _vehicle
		};
		if (!isNull _vehicle) then {
			[format [_lossMessage, _callSign]] call _sayAsHQ;
		};
	};
} forEach _vehicles;

// --- Boarding ---
private _pickUpVehicles = [_firstVehicle, _secondVehicle];
private _boardedVehicles = [_vehicles, _pickUpVehicles] select _isAircraft;
private _isEverybodyOnBoard = {
	if (EOT_isActive) exitWith {
		[_boardedVehicles, _pickUpPosition] call EOT_fnc_isPickupReady
	};
	(call A3E_fnc_GetPlayers) findIf {
		!((objectParent _x) in _boardedVehicles)
	} < 0
};
private _isLost = {
	_pickUpVehicles findIf {alive _x} < 0
};
waitUntil {
	sleep 1;
	call _isEverybodyOnBoard || {call _isLost}
};
if (call _isLost) exitWith {
	[_allLostMessage] call _sayAsHQ;
	if (EOT_isActive) then {
		call EOT_fnc_losePickup;
	};
	private _zoneIndex = A3E_ExtractionPositions findIf {(_x # 0) == _markerNumber && {(_x # 5) == _type}};
	if (_zoneIndex >= 0) then {
		private _mapMarker = (A3E_ExtractionPositions # _zoneIndex) # 4;
		_mapMarker setMarkerType "hd_objective";
		_mapMarker setMarkerColor "ColorRed";
		_mapMarker setMarkerText "";
	};
};

private _speakerIndex = _pickUpVehicles findIf {alive driver _x};
if (_speakerIndex >= 0) then {
	[_pickUpVehicles # _speakerIndex, "Everybody on board? Okay, let's get the hell out of here!"] call _say;
};
{
	_x setVariable ["State", "Evac"];
} forEach _pickUpVehicles;

if (EOT_isActive) exitWith {
	// Everybody on board escapes, but the mission goes on for the others
	sleep 45;
	if (call _isLost) then {
		call EOT_fnc_losePickup;
	} else {
		[_boardedVehicles] call EOT_fnc_departPickup;
	};
};

sleep 10;
["Task complete: Rendezvous with allied forces.", "PLAIN"] remoteExec ["titleText", 0];
missionNamespace setVariable ["A3E_Task_Exfil_Complete", true, true];
sleep 35;
if (call _isEverybodyOnBoard) then {
	missionNamespace setVariable ["a3e_var_Escape_MissionComplete", true, true];
} else {
	missionNamespace setVariable ["a3e_var_Escape_MissionFailed_LeftBehind", true, true];
};
