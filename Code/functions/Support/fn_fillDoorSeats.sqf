/* Puts soldiers in the open doors and on the benches of a helicopter, where they can look out and shoot. */
params ["_aircraft", "_group"];

if (unitIsUAV _aircraft) exitWith {};
private _soldierTypes = a3e_arr_Escape_InfantryTypes;
if (side _group == A3E_VAR_Side_Ind) then {
	_soldierTypes = a3e_arr_Escape_InfantryTypes_Ind;
};
{
	_x params ["_occupant", "_seatType", "_cargoIndex", "_turretPath", "_isPersonTurret"];
	if (isNull _occupant && {_isPersonTurret} && {!(_aircraft lockedTurret _turretPath)}) then {
		private _soldier = _group createUnit [selectRandom _soldierTypes, [0, 0, 0], [], 0, "NONE"];
		_soldier moveInTurret [_aircraft, _turretPath];
		[_soldier] call A3E_fnc_onEnemySoldierSpawn;
	};
} forEach (fullCrew [_aircraft, "turret", true]);
