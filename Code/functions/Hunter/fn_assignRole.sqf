/* Puts a group on the trail of a contact: "TRACK", "CUTOFF" or "SWEEP". */
params ["_group", "_role", "_contactId"];

_group setVariable ["DUO_role", _role];
_group setVariable ["DUO_contact", _contactId];
_group setVariable ["DUO_arrived", 0];
_group setVariable ["DUO_moveUntil", 0];
[_group, "HUNT"] call A3E_fnc_SetTaskState;
[_group, _role] call EOT_fnc_callOut;
