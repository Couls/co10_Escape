/* Military vehicles that drive around near the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxMilitaryTrafficGroups", 3];
private _spawnVehicle = {
	params ["_position"];
	private _side = [missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []]] call DUO_fnc_chooseSide;
	private _crew = [_position, _side] call A3E_fnc_SpawnMilitaryVehicle;
	_crew setVariable ["A3E_groupVehicle", objectParent leader _crew];
	[_crew] spawn A3E_fnc_MilitaryTrafficPatrol;
	_crew
};
["A3E_MilitaryTrafficGroups", _maximum, "ROAD", DUO_fnc_canSpawnPatrol, _spawnVehicle] call A3E_fnc_maintainRoamingGroups;
