/* A squad runs somewhere and goes back to its patrol afterwards. */
params ["_group", "_position"];

[_group, "FLEE"] call A3E_fnc_SetTaskState;
[_group, _position, "MOVE", "LINE", "FULL", "AWARE", "[group this] spawn A3E_fnc_Patrol"] call A3E_fnc_move;
