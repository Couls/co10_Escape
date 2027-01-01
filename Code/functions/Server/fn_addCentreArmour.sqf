/* Armoured vehicles that guard a communication centre. The lobby setting "Enemy Groupsize" picks light
   armour, heavy armour or both. Returns their crews. */
params ["_position"];

private _types = [];
if (A3E_Param_EnemyFrequency != 2) then {
	_types pushBack (selectRandom a3e_arr_ComCenDefence_lightArmorClasses);
};
if (A3E_Param_EnemyFrequency >= 2) then {
	_types pushBack (selectRandom a3e_arr_ComCenDefence_heavyArmorClasses);
};

private _roads = [];
{
	if (_roads isEqualTo []) then {
		_roads = _position nearRoads _x;
	};
} forEach [250, 500, 1000];
if (_roads isEqualTo []) exitWith {
	[]
};

_types apply {
	([getPosATL selectRandom _roads, 0, _x, A3E_VAR_Side_Opfor] call BIS_fnc_spawnVehicle) params ["_vehicle", "_crew", "_group"];
	[_vehicle] call A3E_fnc_onVehicleSpawn;
	{
		[_x] call A3E_fnc_onEnemySoldierSpawn;
	} forEach _crew;
	[_group] call A3E_fnc_onEnemyGroupSpawn;
	[_group, _position] call A3E_fnc_guardWithVehicle;
	_group
}
