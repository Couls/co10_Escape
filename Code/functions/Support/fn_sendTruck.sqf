/* Drives a squad towards the place where the enemy thinks the players are. Armoured vehicles stay
   and search along with their squad, trucks go home. Returns false if there is no road to start from. */
params ["_headquarters", "_type", "_vehicleType", "_contact", ["_side", sideUnknown], ["_passengerCount", DUO_reinforcementSize]];

if (_side == sideUnknown) then {
	_side = (_headquarters get "sides") # 0;
};
// Escape Duo: dispatch on a through road near the report, even if the players have since split up.
if (EOT_isActive && {[_headquarters, _type, _contact] call EOT_fnc_divertTraffic}) exitWith {true};
private _road = if (EOT_isActive) then {
	[_contact get "position"] call EOT_fnc_dispatchRoad
} else {
	[] call A3E_fnc_FindSpawnRoad
};
if (isNull _road) exitWith {false};

([getPosATL _road, _road getDir (_contact get "position"), _vehicleType, _side] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_crewGroup"];
[_vehicle] call A3E_fnc_onVehicleSpawn;
{
	[_x] call A3E_fnc_onEnemySoldierSpawn;
} forEach _crew;
[_crewGroup] call A3E_fnc_onEnemyGroupSpawn;

private _passengers = [_vehicle, _side, [_side] call DUO_fnc_soldierTypes, _passengerCount] call DUO_fnc_createPassengers;
[_type, _vehicle, _crewGroup, DUO_fnc_updateTruck, [
	["contactId", _contact get "id"],
	["passengers", _passengers],
	["state", "INBOUND"],
	["unloadAt", time + DUO_longestDrive],
	["staysToSearch", _type == "ARMOUR"]
]] call DUO_fnc_addSupport;
true
