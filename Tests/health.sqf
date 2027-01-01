// Does anything pile up during a long game? Visits one town after another, shoots, and counts.
call compile preprocessFileLineNumbers "Tests\prepare_player.sqf";
waitUntil {sleep 1; !isNil "A3E_Zones" && {count A3E_Zones > 290}};

private _rifle = ["arifle_Mk20_F", "rhs_weap_m4a1"] select (isClass (configFile >> "CfgWeapons" >> "rhs_weap_m4a1"));
private _magazine = (compatibleMagazines _rifle) # 0;
player addMagazines [_magazine, 5];
player addWeapon _rifle;
player selectWeapon _rifle;

private _measure = {
	params ["_moment"];
	private _framesPerSecond = [];
	for "_sample" from 1 to 8 do {
		uiSleep 0.5;
		_framesPerSecond pushBack diag_fps;
	};
	private _scriptCounts = createHashMap;
	{
		private _fileName = (_x # 1) splitString "\/" param [((count ((_x # 1) splitString "\/")) - 1) max 0, _x # 0];
		_scriptCounts set [_fileName, (_scriptCounts getOrDefault [_fileName, 0]) + 1];
	} forEach diag_activeSQFScripts;
	private _sorted = (keys _scriptCounts) apply {
		[_scriptCounts get _x, _x]
	};
	_sorted sort false;
	(format ["%1: scripts=%2 triggers=%3 groups=%4 empty groups=%5 units=%6 vehicles=%7 fps=%8", _moment, count diag_activeSQFScripts, count allMissionObjects "EmptyDetector", count allGroups, {units _x isEqualTo []} count allGroups, count allUnits, count vehicles, round (_framesPerSecond call BIS_fnc_arithmeticMean)]) call DUO_test_note;
	(format ["   most common scripts: %1", (_sorted select [0, 6]) apply {format ["%1x %2", _x # 0, _x # 1]}]) call DUO_test_note;
};

["start"] call _measure;
private _towns = [[3684, 11760, 0], [7643, 10984, 0], [15099, 17237, 0], [25650, 21304, 0], [4744, 10161, 0]];
{
	player setPosATL _x;
	setAccTime 4;
	sleep 20;
	for "_shot" from 1 to 4 do {
		player forceWeaponFire [currentMuzzle player, currentWeaponMode player];
		sleep 25;
	};
	setAccTime 1;
	[format ["after town %1", _forEachIndex + 1]] call _measure;
} forEach _towns;
player setPosATL [11000, 13000, 0];
setAccTime 4;
sleep 60;
setAccTime 1;
["back in the open"] call _measure;
"scenario finished" call DUO_test_note;
