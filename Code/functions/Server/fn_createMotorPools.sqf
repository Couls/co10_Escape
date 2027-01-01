/* Builds motor pools on places that could also have held a communication centre. Larger maps get more. */
if (!isServer) exitWith {};

if (isNil "A3E_MotorPoolCount") then {
	private _mapDiagonal = (getPosATL NorthEast) distance2D (getPosATL SouthWest);
	private _sizeBonus = (floor (_mapDiagonal / 5000)) min 5;
	A3E_MotorPoolCount = floor (random _sizeBonus) + A3E_Param_EnemyFrequency;
};

private _sites = [];
{
	private _position = _x # 0;
	private _isFarFromOthers = (A3E_Var_ClearedPositions findIf {(_x distance _position) < A3E_ClearedPositionDistance}) < 0;
	if (count _sites < A3E_MotorPoolCount && _isFarFromOthers) then {
		_sites pushBack _x;
		A3E_Var_ClearedPositions pushBack _position;
	};
} forEach (a3e_communicationCenterMarkers call BIS_fnc_arrayShuffle);
if (count _sites < A3E_MotorPoolCount) then {
	diag_log "Escape Warning: Not enough sites left to place all motorpools.";
};

private _templates = missionNamespace getVariable ["A3E_MotorPoolTemplates", ["A3E_fnc_BuildMotorPool"]];
private _armour = a3e_arr_ComCenDefence_lightArmorClasses + a3e_arr_ComCenDefence_heavyArmorClasses;
{
	_x params ["_position", "_direction"];
	private _side = selectRandom [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind];
	[[_position, _direction - 180, a3e_arr_ComCenStaticWeapons, a3e_arr_ComCenParkedVehicles, _armour, [], _side], _templates] call A3E_fnc_callRandomFunction;
	[_position, 70, _side, "MOTORPOOL"] call A3E_fnc_initLocationZone;
} forEach _sites;

missionNamespace setVariable ["a3e_var_Escape_MotorPoolPositions", _sites apply {_x # 0}, true];
