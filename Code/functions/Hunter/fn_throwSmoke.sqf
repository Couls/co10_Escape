/* Throws a smoke grenade between a soldier and the enemy. Two per group at most. */
params ["_soldier", "_enemyPosition"];

private _group = group _soldier;
private _grenadesLeft = _group getVariable ["DUO_smokeGrenades", 2];
if (_grenadesLeft <= 0) exitWith {};
_group setVariable ["DUO_smokeGrenades", _grenadesLeft - 1];

_soldier playActionNow "ThrowGrenade";
[_group, "OWN_SMOKE", "", _soldier] call EOT_fnc_callOut;
[_soldier, _enemyPosition] spawn {
	params ["_soldier", "_enemyPosition"];
	sleep 0.8;
	if (!alive _soldier) exitWith {};

	private _direction = _soldier getDir _enemyPosition;
	private _handPosition = (getPosATL _soldier) vectorAdd [0, 0, 1.8];
	private _grenade = createVehicle ["SmokeShell", _handPosition, [], 0, "CAN_COLLIDE"];
	_grenade setVelocity [13 * sin _direction, 13 * cos _direction, 8];
};
