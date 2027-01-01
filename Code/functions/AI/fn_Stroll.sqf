/* Civilians walking around their village. */
params ["_group", ["_homeMarker", "noMarker"]];

[_group, "STROLL", _homeMarker] call A3E_fnc_followRoutine;
