/* Enemies who look like civilians until they get out. */
private _road = call A3E_fnc_FindSpawnRoad;
if (isNull _road) exitWith {};

private _car = createVehicle [selectRandom a3e_arr_Escape_EnemyCivilianCarTypes, getPosATL _road, [], 0, "NONE"];
private _squad = createGroup [A3E_VAR_Side_Opfor, true];
_squad setVariable ["DUO_exempt", true];
private _soldierCount = 2 + floor random 3;
for "_index" from 1 to _soldierCount do {
	private _soldier = _squad createUnit [selectRandom a3e_arr_recon_InfantryTypes, [0, 0, 0], [], 0, "NONE"];
	if (_soldier moveInAny _car) then {
		[_soldier] call A3E_fnc_onEnemySoldierSpawn;
	} else {
		deleteVehicle _soldier;
	};
};
[_squad] call A3E_fnc_onEnemyGroupSpawn;

["CIVILIAN_CAR", _car, _squad, DUO_fnc_updateCivilianCar, [
	["isRoutine", true],
	["state", "DRIVING"],
	["searchUntil", time + DUO_civilianCarTime]
]] call DUO_fnc_addSupport;
