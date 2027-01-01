/* Sends a hunting group back to its old routine. */
params ["_group"];

_group setVariable ["DUO_role", ""];
_group setVariable ["DUO_contact", -1];
_group setVariable ["DUO_resume", false];
_group setVariable ["DUO_holding", false];

private _ableSoldiers = [_group] call DUO_fnc_ableSoldiers;
[_group, _ableSoldiers] call DUO_fnc_restoreNormalBehaviour;
{
	_x doFollow leader _group;
} forEach _ableSoldiers;

_group enableGunLights "AUTO";
[_group] call A3E_fnc_Patrol;
