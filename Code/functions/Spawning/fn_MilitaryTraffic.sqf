/* Military vehicles that drive around near the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxMilitaryTrafficGroups", 3];
private _spawnVehicle = {
	params ["_position"];
	private _side = selectRandom [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind, A3E_VAR_Side_Ind, A3E_VAR_Side_Ind];
	private _crew = [_position, _side] call A3E_fnc_SpawnMilitaryVehicle;
	_crew setVariable ["A3E_groupVehicle", objectParent leader _crew];
	[_crew] spawn A3E_fnc_MilitaryTrafficPatrol;
	_crew
};
["A3E_MilitaryTrafficGroups", _maximum, "ROAD", DUO_fnc_canSpawnPatrol, _spawnVehicle] call A3E_fnc_maintainRoamingGroups;
