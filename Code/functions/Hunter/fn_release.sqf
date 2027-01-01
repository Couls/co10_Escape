/* Sends a hunting group back to its old routine. */
params ["_grp"];
_grp setVariable ["DUO_role", ""];
_grp setVariable ["DUO_contact", -1];
_grp setVariable ["DUO_resume", false];
_grp setVariable ["DUO_holding", false];
private _fit = [_grp] call DUO_fnc_fit;
[_grp, _fit] call DUO_fnc_rally;
{ _x doFollow leader _grp } forEach _fit;
_grp enableGunLights "AUTO";
[_grp] call A3E_fnc_Patrol;
