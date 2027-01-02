// Escape Duo: a patrol may request a specific vehicle from its own army.
params ["_pos", "_side", ["_preferred", ""]];

private _possibleVehicles = [];


  if(_side == A3E_VAR_Side_Opfor) then {
	_possibleVehicles = a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses;
};
if (_side == A3E_VAR_Side_Ind ) then {
	_possibleVehicles = a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses_Ind;
};

// Escape Duo: Altis can request a specific crewed vehicle. Other maps keep the early grace period.
if !(call DUO_fnc_isArmourAllowed) then {
	private _unarmouredVehicles = _possibleVehicles select {
		!(_x isKindOf "Tank") && {!(_x isKindOf "Wheeled_APC_F")}
	};
	if (_unarmouredVehicles isNotEqualTo []) then {
		_possibleVehicles = _unarmouredVehicles;
	};
} else {
	if (_preferred != "") then {
		_possibleVehicles = [_preferred];
	};
};
private _vehicleType = if (EOT_isActive) then {
	[_possibleVehicles] call EOT_fnc_pickClass
} else {
	selectRandom _possibleVehicles
};
if (_vehicleType == "") exitWith {
	grpNull
};

private _road = roadAt _pos;
private _direction = 0;
if(!isNull _road) then {
	_direction = getdir _road;
	private _links = roadsConnectedTo _road;
	if (_links isNotEqualTo []) then {
		_direction = _road getDir (_links # 0);
	};
};

["Spawning vehicle.",["Spawning","MilitaryTraffic"],[_pos, _direction, _vehicleType, _side]] call a3e_fnc_log;
private _result = [_pos, _direction, _vehicleType, _side] call BIS_fnc_spawnVehicle;

private _vehicle = _result select 0;

[_vehicle] call a3e_fnc_onVehicleSpawn;

private _vehiclesCrew = _result select 1;
private _group = _result select 2;

[_group] call A3E_fnc_onEnemyGroupSpawn;

{[_x] call A3E_fnc_onEnemySoldierSpawn;} foreach units _group;

["Creating group.",["Spawning","MilitaryTraffic"]] call a3e_fnc_log;

_group
