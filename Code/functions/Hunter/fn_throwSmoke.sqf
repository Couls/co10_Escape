/* Throws a smoke grenade between a soldier and the enemy. Two per group at most. */
params ["_unit", "_enemyPos"];
private _grp = group _unit;
private _left = _grp getVariable ["DUO_smokes", 2];
if (_left <= 0) exitWith {};
_grp setVariable ["DUO_smokes", _left - 1];
_unit playActionNow "ThrowGrenade";
[_unit, _enemyPos] spawn {
	params ["_unit", "_enemyPos"];
	sleep 0.8;
	if (!alive _unit) exitWith {};
	private _dir = _unit getDir _enemyPos;
	private _shell = createVehicle ["SmokeShell", (getPosATL _unit) vectorAdd [0, 0, 1.8], [], 0, "CAN_COLLIDE"];
	_shell setVelocity [13 * sin _dir, 13 * cos _dir, 8];
};
