/* Creates a crewed aircraft in the air, away from the players: [aircraft, group]. */
params ["_aircraftType"];

private _startPosition = call DUO_fnc_findAircraftBase;
private _aircraft = createVehicle [_aircraftType, _startPosition vectorAdd [0, 0, 150], [], 0, "FLY"];
private _group = createVehicleCrew _aircraft;
if !(side _group in DUO_enemySides) then {
	private _enemyGroup = createGroup [A3E_VAR_Side_Opfor, true];
	(units _group) joinSilent _enemyGroup;
	_group = _enemyGroup;
};

if (!unitIsUAV _aircraft) then {
	{
		[_x] call A3E_fnc_onEnemySoldierSpawn;
	} forEach units _group;
};

[_aircraft] call A3E_fnc_onVehicleSpawn;
[_group] call A3E_fnc_onEnemyGroupSpawn;
_aircraft setVehicleAmmo 1;
[_aircraft, _group]
