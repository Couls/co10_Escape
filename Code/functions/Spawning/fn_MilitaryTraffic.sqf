/* Military vehicles that drive around near the players. */
private _maximum = missionNamespace getVariable ["A3E_MaxMilitaryTrafficGroups", 3];
private _spawnVehicle = {
	params ["_position"];
	private _traffic = missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []];
	private _side = [_traffic] call DUO_fnc_chooseSide;
	private _preferred = "";
	// Escape Duo: the local army can have only trucks. Use a vacant slot for a regular army patrol after grace.
	if (EOT_isActive && {!DUO_isWarTorn || {_side == A3E_VAR_Side_Opfor}}) then {
		private _hasArmour = _traffic findIf {
			private _vehicle = vehicle leader _x;
			_vehicle isKindOf "Tank" || {_vehicle isKindOf "Wheeled_APC_F"}
		} >= 0;
		if ([call DUO_fnc_isArmourAllowed, _hasArmour] call EOT_fnc_needsArmourPatrol) then {
			private _types = ["APC"] call EOT_fnc_armourClasses;
			if (A3E_Param_EnemyFrequency >= 2) then {
				_types append (["TANK"] call EOT_fnc_armourClasses);
			};
			_preferred = [_types] call EOT_fnc_pickClass;
			if (_preferred != "") then {
				_side = A3E_VAR_Side_Opfor;
			};
		};
	};
	private _crew = [_position, _side, _preferred] call A3E_fnc_SpawnMilitaryVehicle;
	_crew setVariable ["A3E_groupVehicle", objectParent leader _crew];
	[_crew] spawn A3E_fnc_MilitaryTrafficPatrol;
	_crew
};
["A3E_MilitaryTrafficGroups", _maximum, "ROAD", DUO_fnc_canSpawnPatrol, _spawnVehicle] call A3E_fnc_maintainRoamingGroups;
