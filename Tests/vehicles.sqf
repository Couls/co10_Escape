// Trucks, airdrops, armour and the rules for gunships. Each kind is sent directly.
// The player stays hidden (captive) 600 m from the reported position. Time runs faster.
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
A3E_EscapeHasStarted = true;
// The mission makes everybody visible half a second after the escape starts
sleep 2;
player allowDamage false;
player setCaptive true;
private _playerPosition = [[11000, 13000, 0], 0, 800, 5, 0, 0.3] call BIS_fnc_findSafePos;
_playerPosition = [_playerPosition # 0, _playerPosition # 1, 0];
player setPosATL _playerPosition;
private _reportedPosition = _playerPosition getPos [600, 90];
DUO_test_headquarters set ["nextSupport", time + 10000];
DUO_nextFlyover = time + 10000;
DUO_nextCivilianCar = time + 10000;

// --- Who may meet a gunship ---
private _gunshipAnswers = [];
{
	_x params ["_lobbySetting", "_playerCount", "_earliest"];
	A3E_Param_Gunships = _lobbySetting;
	DUO_test_playerCount = _playerCount;
	DUO_gunshipEarliest = _earliest;
	private _countPlayers = DUO_fnc_countPlayers;
	DUO_fnc_countPlayers = {DUO_test_playerCount};
	_gunshipAnswers pushBack (call DUO_fnc_isGunshipAllowed);
	DUO_fnc_countPlayers = _countPlayers;
} forEach [[2, 2, 1800], [2, 2, 0], [1, 2, 0], [1, 4, 0], [0, 10, 0]];
(format ["gunship allowed: too early=%1, everyone=%2, teams of 4 with 2 players=%3, with 4 players=%4, never=%5", _gunshipAnswers # 0, _gunshipAnswers # 1, _gunshipAnswers # 2, _gunshipAnswers # 3, _gunshipAnswers # 4]) call DUO_test_note;

// --- Every type that brings soldiers must have room for them ---
private _transportTypes = a3e_arr_O_transport_heli + a3e_arr_I_transport_heli + a3e_arr_Escape_ReinforcementTruck_vehicleClasses;
_transportTypes = _transportTypes arrayIntersect _transportTypes;
private _seatedCounts = _transportTypes apply {
	private _vehicle = objNull;
	if (_x isKindOf "Air") then {
		_vehicle = ([_x] call DUO_fnc_createAircraft) # 0;
	} else {
		_vehicle = createVehicle [_x, [1000, 1000, 0], [], 0, "NONE"];
	};
	private _squad = [_vehicle, A3E_VAR_Side_Opfor, a3e_arr_Escape_InfantryTypes, DUO_reinforcementSize] call DUO_fnc_createPassengers;
	private _seated = {objectParent _x == _vehicle} count units _squad;
	deleteVehicleCrew _vehicle;
	deleteVehicle _vehicle;
	format ["%1 %2", _seated, _x]
};
(format ["soldiers seated, out of %1: %2", DUO_reinforcementSize, _seatedCounts]) call DUO_test_note;

setAccTime 4;
// Seen twice, moving east, so that there is a heading to get ahead of
DUO_test_headquarters set ["contacts", []];
[DUO_test_headquarters, _reportedPosition, 30, "SIGHT"] call DUO_fnc_reportContact;
((DUO_test_headquarters get "contacts") # 0) set ["velocity", [1.5, 0, 0]];
private _sendAndNote = {
	params ["_type"];
	DUO_test_headquarters set ["alert", 100];
	private _countBefore = count DUO_support;
	[DUO_test_headquarters, _type, true] call DUO_fnc_callSupport;
	DUO_test_headquarters set ["nextSupport", time + 10000];
	private _sent = DUO_support select [_countBefore, 10];
	(format ["%1 sent: %2", _type, _sent apply {format ["%1 with %2 passengers, %3 m away", typeOf (_x get "vehicle"), count units (_x get "passengers"), round ((_x get "vehicle") distance2D _reportedPosition)]}]) call DUO_test_note;
	_sent param [0, createHashMap]
};
private _followSquad = {
	params ["_support", "_squad", "_seconds"];
	private _type = _support getOrDefault ["type", "nothing"];
	private _giveUpAt = time + _seconds;
	waitUntil {sleep 1; !(_squad getVariable ["DUO_exempt", true]) || {time > _giveUpAt}};
	private _arrivedAfter = round (time - (_giveUpAt - _seconds));
	sleep 15;
	private _survivors = {alive _x && {isNull objectParent _x}} count units _squad;
	(format ["%1 squad: on the ground=%2 after %3 s, %4 on foot, %5 m from the report, role=%6, vehicle state=%7", _type, !(_squad getVariable ["DUO_exempt", true]), _arrivedAfter, _survivors, round ((leader _squad) distance2D _reportedPosition), _squad getVariable ["DUO_role", ""], _support getOrDefault ["state", "-"]]) call DUO_test_note;
};

private _truck = ["TRUCK"] call _sendAndNote;
private _truckSquad = _truck getOrDefault ["passengers", grpNull];
private _truckVehicle = _truck getOrDefault ["vehicle", objNull];
for "_step" from 1 to 4 do {
	sleep 4;
	(format ["truck: state=%1 canMove=%2 driver=%3 damage=%4 speed=%5 to go=%6 m", _truck getOrDefault ["state", "-"], canMove _truckVehicle, alive driver _truckVehicle, damage _truckVehicle, round speed _truckVehicle, round (_truckVehicle distance2D (_truck getOrDefault ["destination", [0, 0, 0]]))]) call DUO_test_note;
};
private _airdrop = ["AIRDROP"] call _sendAndNote;
private _airdropSquad = _airdrop getOrDefault ["passengers", grpNull];
private _armour = ["ARMOUR"] call _sendAndNote;
private _armourSquad = _armour getOrDefault ["passengers", grpNull];
[_airdrop, _airdropSquad, 240] call _followSquad;
[_truck, _truckSquad, 300] call _followSquad;
[_armour, _armourSquad, 200] call _followSquad;

// --- The trail goes cold: everything leaves ---
DUO_test_headquarters set ["contacts", []];
DUO_test_headquarters set ["alert", 0];
private _coldAt = time;
waitUntil {sleep 1; DUO_support isEqualTo [] || {time - _coldAt > 200}};
(format ["trail cold: still there after %1 s: %2", round (time - _coldAt), DUO_support apply {format ["%1 %2", _x get "type", _x get "state"]}]) call DUO_test_note;

"scenario finished" call DUO_test_note;
