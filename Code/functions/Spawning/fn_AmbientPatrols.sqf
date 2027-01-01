/* Squads on foot that roam around the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxAmbientAIGroups", 15];
private _spawnSquad = {
	params ["_position"];
	private _side = [A3E_AmbientAIGroups] call DUO_fnc_chooseSide;
	private _squad = [_position, _side, [] call A3E_fnc_getDynamicSquadSize] call A3E_fnc_SpawnPatrol;
	[_squad] spawn A3E_fnc_Patrol;
	_squad
};
["A3E_AmbientAIGroups", _maximum, "NONE", DUO_fnc_canSpawnPatrol, _spawnSquad] call A3E_fnc_maintainRoamingGroups;
