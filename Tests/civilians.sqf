// How civilians react to shots, whose kills count as war crimes, and whether they report players.
call compile preprocessFileLineNumbers "Tests\prepare_player.sqf";

private _rifle = ["arifle_Mk20_F", "rhs_weap_m4a1"] select (isClass (configFile >> "CfgWeapons" >> "rhs_weap_m4a1"));
player addMagazines [(compatibleMagazines _rifle) # 0, 3];
player addWeapon _rifle;
player selectWeapon _rifle;

private _spawnCivilians = {
	params ["_centre", "_distance"];
	private _civilians = [];
	{
		private _group = [_centre getPos [_distance, _x], 1] call A3E_fnc_spawnCivilianStroller;
		private _civilian = (units _group) # 0;
		_civilian setPosATL (_centre getPos [_distance, _x]);
		_civilians pushBack _civilian;
	} forEach [0, 90, 180, 270];
	_civilians
};
private _shootAndWatch = {
	params ["_place", "_civilians"];
	sleep 2;
	private _startPositions = _civilians apply {
		getPosATL _x
	};
	private _ammoBefore = player ammo currentMuzzle player;
	for "_shot" from 1 to 3 do {
		player forceWeaponFire [currentMuzzle player, currentWeaponMode player];
		sleep 1;
	};
	sleep 12;
	private _reactions = [];
	{
		private _start = _startPositions # _forEachIndex;
		private _directionAway = player getDir _start;
		private _directionRun = _start getDir _x;
		private _angleOff = abs (((_directionRun - _directionAway + 540) % 360) - 180);
		_reactions pushBack format ["moved %1 m, %2 degrees off the way out", round (_x distance2D _start), round _angleOff];
	} forEach _civilians;
	(format ["%1 (%5 houses within 60 m): %2 shots, %3 scared, %4", _place, _ammoBefore - (player ammo currentMuzzle player), {_x getVariable ["A3E_IsScared", false]} count _civilians, _reactions joinString " | ", {(_x buildingPos -1) isNotEqualTo []} count (nearestObjects [player, ["House", "Building"], 60])]) call DUO_test_note;
};

// --- In the open ---
private _openGround = [[11000, 13000, 0], 0, 800, 5, 0, 0.3] call BIS_fnc_findSafePos;
_openGround = [_openGround # 0, _openGround # 1, 0];
player setPosATL _openGround;
private _civiliansOutside = [_openGround, 15] call _spawnCivilians;
["shot in the open", _civiliansOutside] call _shootAndWatch;
{
	deleteVehicle _x;
} forEach _civiliansOutside;
_civiliansOutside = [_openGround, 15] call _spawnCivilians;
["another shot in the open", _civiliansOutside] call _shootAndWatch;

// --- Whose kills count ---
private _enemySquad = [_openGround getPos [300, 0], A3E_VAR_Side_Opfor, 2] call A3E_fnc_spawnPatrol;
private _enemySoldier = leader _enemySquad;
A3E_Warcrime_Score = 0;
(_civiliansOutside # 0) setDamage [1, true, _enemySoldier, _enemySoldier];
sleep 1;
(format ["civilian killed by the enemy: war crime score=%1", A3E_Warcrime_Score]) call DUO_test_note;
A3E_Warcrime_Score = 0;
(_civiliansOutside # 1) setDamage [1, true, player, player];
sleep 1;
(format ["civilian killed by the player: war crime score=%1", A3E_Warcrime_Score]) call DUO_test_note;
{
	deleteVehicle _x;
} forEach (units _enemySquad + _civiliansOutside);

// --- Next to a house ---
private _houses = (nearestObjects [[3684, 11760, 0], ["House"], 250]) select {
	count (_x buildingPos -1) > 4
};
private _house = _houses # 0;
private _besideHouse = [getPosATL _house, 0, 25, 2, 0, 0.5] call BIS_fnc_findSafePos;
player setPosATL [_besideHouse # 0, _besideHouse # 1, 0];
private _civiliansInTown = [getPosATL player, 6] call _spawnCivilians;
["shot next to a house", _civiliansInTown] call _shootAndWatch;
{
	deleteVehicle _x;
} forEach _civiliansInTown;

// --- Reporting a war criminal ---
DUO_test_reporters = [];
private _recordSighting = A3E_fnc_recordSighting;
A3E_fnc_recordSighting = {
	params ["_reporter", "_reported"];
	DUO_test_reporters pushBack (format ["%1 about %2", side group _reporter, name _reported]);
};
player setPosATL _openGround;
player setCaptive false;
A3E_Warcrime_Score = 2500;
private _witnesses = [_openGround getPos [140, 0], 1] call A3E_fnc_spawnCivilianStroller;
sleep 2;
_witnesses reveal [player, 4];
private _revealedAt = time;
waitUntil {sleep 1; DUO_test_reporters isNotEqualTo [] || {time - _revealedAt > 30}};
(format ["a witness saw the war criminal: knows=%1, reports=%2 after %3 s", _witnesses knowsAbout player, DUO_test_reporters, round (time - _revealedAt)]) call DUO_test_note;
"scenario finished" call DUO_test_note;
