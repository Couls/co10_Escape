/* Throws a smoke grenade between a soldier and the enemy. Two per group at most. */
params ["_soldier", "_enemyPosition"];

private _group = group _soldier;
// Escape 2.0: whoever is on the radio has no hand free, such as a leader who has just called the retreat
if ([_soldier] call EOT_fnc_isSpeaking) then {
	private _others = ([_group] call DUO_fnc_ableSoldiers) select {
		isNull objectParent _x && {!([_x] call EOT_fnc_isSpeaking)}
	};
	_soldier = ([_others, [], {_x distance _soldier}, "ASCEND"] call BIS_fnc_sortBy) param [0, objNull];
};
if (isNull _soldier) exitWith {};
private _grenadesLeft = _group getVariable ["DUO_smokeGrenades", 2];
if (_grenadesLeft <= 0) exitWith {};
_group setVariable ["DUO_smokeGrenades", _grenadesLeft - 1];

_soldier playActionNow "ThrowGrenade";
// Escape 2.0: his hands are full, so one of the others calls it
private _callers = ([_group] call DUO_fnc_ableSoldiers) - [_soldier];
if (_callers isNotEqualTo []) then {
	[_group, "OWN_SMOKE", "", _callers # 0] call EOT_fnc_callOut;
};
[_soldier, _enemyPosition] spawn {
	params ["_soldier", "_enemyPosition"];
	sleep 0.8;
	if (!alive _soldier) exitWith {};

	private _direction = _soldier getDir _enemyPosition;
	private _handPosition = (getPosATL _soldier) vectorAdd [0, 0, 1.8];
	private _grenade = createVehicle ["SmokeShell", _handPosition, [], 0, "CAN_COLLIDE"];
	_grenade setVelocity [13 * sin _direction, 13 * cos _direction, 8];
};
