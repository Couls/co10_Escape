/* Enemy squad walking around its home, or around where it started. */
params ["_group", ["_homeMarker", "noMarker"]];

[_group, "PATROL", _homeMarker] call A3E_fnc_followRoutine;
