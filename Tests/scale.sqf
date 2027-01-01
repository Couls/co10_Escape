// Does the enemy grow with the team? Different team sizes are faked, since only one player is here
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
player allowDamage false;
call compile preprocessFileLineNumbers "Tests\class_names.sqf";
(format ["player slots=%1", playableSlotsNumber west]) call DUO_test_note;

DUO_test_playerCount = 2;
DUO_fnc_countPlayers = {DUO_test_playerCount};
A3E_fnc_GetPlayers = {
	private _players = [];
	_players resize [DUO_test_playerCount, player];
	_players
};
private _setTeamSize = {
	params ["_playerCount"];
	DUO_test_playerCount = _playerCount;
	call DUO_fnc_scaleToPlayers;
};

// --- Limits and squad sizes ---
{
	[_x] call _setTeamSize;
	private _limits = DUO_scaledSettings apply {
		_x params ["_settingName"];
		format ["%1=%2", _settingName select [4], missionNamespace getVariable _settingName]
	};
	private _squadSizes = [];
	for "_sample" from 1 to 40 do {
		_squadSizes pushBack (call A3E_fnc_getDynamicSquadSize);
	};
	(format ["%1 players: %2, squad size %3 on average, %4 at most", _x, _limits joinString " ", (_squadSizes call BIS_fnc_arithmeticMean) toFixed 1, selectMax _squadSizes]) call DUO_test_note;
} forEach [1, 2, 4, 6, 10];

// --- Room for everybody at the extraction. Two vehicles come to pick the team up ---
{
	_x params ["_label", "_vehicleTypes"];
	private _seats = _vehicleTypes apply {
		([_x, true] call BIS_fnc_crewCount) - ([_x, false] call BIS_fnc_crewCount)
	};
	(format ["extraction %1: %2 passenger seats in the smallest, so %3 in two", _label, selectMin _seats, 2 * selectMin _seats]) call DUO_test_note;
} forEach [
	["helicopter", a3e_arr_extraction_chopper],
	["boat", a3e_arr_extraction_boat],
	["car", a3e_arr_extraction_car]
];

// --- Hunting a team that has split up ---
A3E_EscapeHasStarted = true;
private _openGround = [getPosATL player, 600, 1500, 5, 0, 0.2] call BIS_fnc_findSafePos;
player setPosATL [_openGround # 0, _openGround # 1, 0];
sleep 1;
private _squads = [];
for "_index" from 0 to 8 do {
	private _position = [_openGround getPos [500 + random 300, _index * 40], 0, 100, 3, 0, 0.5] call BIS_fnc_findSafePos;
	_squads pushBack ([[_position # 0, _position # 1, 0], A3E_VAR_Side_Opfor, 3] call A3E_fnc_spawnPatrol);
};
private _releaseEverybody = {
	{
		_x setVariable ["DUO_role", ""];
		_x setVariable ["DUO_contact", -1];
	} forEach ([] call DUO_fnc_enemyGroups);
};
{
	[_x] call _setTeamSize;
	call _releaseEverybody;
	DUO_test_headquarters set ["contacts", []];
	DUO_test_headquarters set ["nextSupport", time + 1000];
	[DUO_test_headquarters, _openGround getPos [450, 90], 40, "SOUND"] call DUO_fnc_reportContact;
	[DUO_test_headquarters, _openGround getPos [450, 270], 40, "SOUND"] call DUO_fnc_reportContact;
	[DUO_test_headquarters, _openGround getPos [450, 0], 40, "SOUND"] call DUO_fnc_reportContact;
	{
		_x set ["time", time - 20 * _forEachIndex];
	} forEach (DUO_test_headquarters get "contacts");
	DUO_test_headquarters set ["alert", 100];
	for "_step" from 1 to 10 do {
		[DUO_test_headquarters] call DUO_fnc_updateCommander;
	};

	private _trails = (DUO_test_headquarters get "contacts") apply {
		private _contactId = _x get "id";
		private _hunters = ([] call DUO_fnc_enemyGroups) select {
			(_x getVariable ["DUO_contact", -1]) == _contactId && {(_x getVariable ["DUO_role", ""]) != ""}
		};
		(_hunters apply {_x getVariable "DUO_role"}) joinString "+"
	};
	(format ["%1 players, 3 places reported, latest first: %2", _x, _trails joinString " | "]) call DUO_test_note;
} forEach [2, 6, 10];

// --- What a full team meets, and how the game runs with it ---
call _releaseEverybody;
DUO_test_headquarters set ["contacts", []];
DUO_test_headquarters set ["alert", 0];
private _frameRates = [];
for "_step" from 1 to 8 do {
	sleep 6;
	_frameRates pushBack diag_fps;
};
private _enemyCount = {alive _x && {(side group _x) in DUO_enemySides}} count allUnits;
(format ["10 players after 48 s: %1 enemies near, %2 on the map, %3 roaming squads, fps lowest=%4 average=%5", call DUO_fnc_countNearbyEnemies, _enemyCount, count A3E_AmbientAIGroups, round selectMin _frameRates, round (_frameRates call BIS_fnc_arithmeticMean)]) call DUO_test_note;
"scenario finished" call DUO_test_note;
