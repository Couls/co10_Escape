/* First visit to a village: adds enemy patrols and civilians. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;
private _marker = _zone get "marker";
private _area = _zone get "zonearea";

// Larger villages also get soldiers of the main army
private _sides = [A3E_VAR_Side_Ind, A3E_VAR_Side_Ind, A3E_VAR_Side_Ind];
if (_area > 5000) then {
	_sides pushBack A3E_VAR_Side_Opfor;
};
if (DUO_isWarTorn) then {
	// One army holds the village, or both are fighting over it
	_sides = [[[] call DUO_fnc_enemyGroups] call DUO_fnc_chooseSide];
	if (random 1 < DUO_contestedVillageChance) then {
		_sides append (DUO_enemySides - _sides);
	};
};

private _squadDensities = [0.01, 0.018, 0.029];
private _spawnCountSetting = missionNamespace getVariable ["A3E_Param_VillageSpawnCount", 1];
private _squadDensity = _squadDensities param [_spawnCountSetting - 1, 0.01];
(getMarkerSize _marker) params ["_width", "_height"];
private _villageSize = ceil (_squadDensity * sqrt _area) + round ((_width + _height) / 200);

// Escape Duo: normally honour co10's area and lobby density. Limit simultaneous village wakes under load.
private _squadCount = _villageSize;
if (!EOT_isActive || {diag_fps < EOT_roamingFps}) then {
	_squadCount = _villageSize min DUO_maxVillageSquads;
	private _nearbyEnemies = call DUO_fnc_countNearbyEnemies;
	if (_nearbyEnemies > DUO_maxInfantry * 0.6) then {
		_squadCount = 1;
	};
	if (!EOT_isActive && {_nearbyEnemies > DUO_maxInfantry}) then {
		_squadCount = selectRandom [0, 0, 1];
	};
};

private _groups = [];
for "_squadNumber" from 1 to _squadCount do {
	private _position = [_marker] call BIS_fnc_randomPosTrigger;
	private _side = selectRandom _sides;
	if (DUO_isWarTorn) then {
		_side = _sides # (_squadNumber mod count _sides);
	};
	private _squad = [_position, _side, [] call A3E_fnc_getDynamicSquadSize] call A3E_fnc_spawnPatrol;
	_groups pushBack _squad;
	[_squad, _marker] call A3E_fnc_Patrol;
	// Escape Duo: let the server process this squad before creating another one.
	if (EOT_isActive && {canSuspend}) then {
		uiSleep 0.001;
	};
};

// Civilians follow the size of the village, not the number of squads
if (_villageSize > 2) then {
	private _civilianCount = 0 max (_villageSize + selectRandom [-4, -3, -3, -2, -2, -2, -1, -1, 0, 0, 0, 0, 0, 1, 1, 1, 1]);
	for "_civilianNumber" from 1 to _civilianCount do {
		private _position = [_marker] call BIS_fnc_randomPosTrigger;
		private _civilians = [_position, selectRandom [1, 1, 1, 1, 1, 2]] call A3E_fnc_spawnCivilianStroller;
		_groups pushBack _civilians;
		[_civilians, _marker] call A3E_fnc_Stroll;
	};
};
_zone set ["groups", _groups];
