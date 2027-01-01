/* Enemy squad guarding a place such as a depot. It is indoors more often than a patrol. */
params ["_group", ["_homeMarker", "noMarker"]];

[_group, "GUARD", _homeMarker] call A3E_fnc_followRoutine;
