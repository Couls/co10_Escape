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
	// Soldiers in the open doors
	private _soldierTypes = a3e_arr_Escape_InfantryTypes;
	if (side _group == A3E_VAR_Side_Ind) then {
		_soldierTypes = a3e_arr_Escape_InfantryTypes_Ind;
	};
	private _doorSeats = (fullCrew [_aircraft, "turret", true]) select {
		_x params ["_occupant", "", "", "_turretPath", "_isPersonTurret"];
		isNull _occupant && {_isPersonTurret} && {!(_aircraft lockedTurret _turretPath)}
	};
	{
		private _soldier = _group createUnit [selectRandom _soldierTypes, [0, 0, 0], [], 0, "NONE"];
		_soldier moveInTurret [_aircraft, _x # 3];
	} forEach _doorSeats;
	{
		[_x] call A3E_fnc_onEnemySoldierSpawn;
	} forEach units _group;
};

[_aircraft] call A3E_fnc_onVehicleSpawn;
[_group] call A3E_fnc_onEnemyGroupSpawn;
_aircraft setVehicleAmmo 1;
[_aircraft, _group]
