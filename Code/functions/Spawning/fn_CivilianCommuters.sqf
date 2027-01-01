/* Civilian cars that drive around near the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxCivilianCommutersGroups", 4];
private _vehicleTypes = missionNamespace getVariable ["a3e_arr_Escape_MilitaryTraffic_CivilianVehicleClasses", []];
if (_vehicleTypes isEqualTo []) then {
	_maximum = 0;
};
private _spawnVehicle = {
	params ["_position"];
	private _crew = [_position] call A3E_fnc_SpawnCivilianVehicle;
	_crew setVariable ["A3E_groupVehicle", objectParent leader _crew];
	[_crew] spawn A3E_fnc_CivilianCommuter;
	_crew
};
["A3E_CivilianCommuterGroups", _maximum, "ROAD", {true}, _spawnVehicle] call A3E_fnc_maintainRoamingGroups;
