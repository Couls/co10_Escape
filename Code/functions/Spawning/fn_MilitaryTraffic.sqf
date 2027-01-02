/* Military vehicles that drive around near the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxMilitaryTrafficGroups", 3];
private _spawnVehicle = {
	params ["_position"];
	private _traffic = missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []];
	private _side = [_traffic] call DUO_fnc_chooseSide;
	private _preferred = "";
	// Escape Duo: keep a car and armour on the road for the commander to call on.
	if (EOT_isActive) then {
		private _choice = [_traffic, _side] call EOT_fnc_trafficChoice;
		_side = _choice # 0;
		_preferred = _choice # 1;
	};
	private _crew = [_position, _side, _preferred] call A3E_fnc_SpawnMilitaryVehicle;
	if (isNull _crew) exitWith {
		grpNull
	};
	_crew setVariable ["DUO_exempt", false];
	_crew setVariable ["A3E_groupVehicle", objectParent leader _crew];
	[_crew] spawn A3E_fnc_MilitaryTrafficPatrol;
	_crew
};
["A3E_MilitaryTrafficGroups", _maximum, "ROAD", DUO_fnc_canSpawnPatrol, _spawnVehicle] call A3E_fnc_maintainRoamingGroups;
