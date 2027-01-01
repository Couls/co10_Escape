/* Drives a squad towards the place where the enemy thinks the players are. Armoured vehicles stay
   and search along with their squad, trucks go home. Returns false if there is no road to start from. */
params ["_type", "_vehicleType", "_contact"];

private _road = call A3E_fnc_FindSpawnRoad;
if (isNull _road) exitWith {false};

([getPosATL _road, random 360, _vehicleType, A3E_VAR_Side_Opfor] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_crewGroup"];
[_vehicle] call A3E_fnc_onVehicleSpawn;
{
	[_x] call A3E_fnc_onEnemySoldierSpawn;
} forEach _crew;
[_crewGroup] call A3E_fnc_onEnemyGroupSpawn;

private _passengers = [_vehicle, A3E_VAR_Side_Opfor, a3e_arr_Escape_InfantryTypes, DUO_reinforcementSize] call DUO_fnc_createPassengers;
[_type, _vehicle, _crewGroup, DUO_fnc_updateTruck, [
	["contactId", _contact get "id"],
	["passengers", _passengers],
	["state", "INBOUND"],
	["unloadAt", time + DUO_longestDrive],
	["staysToSearch", _type == "ARMOUR"]
]] call DUO_fnc_addSupport;
true
