/* Reinforcements for places without roads: a squad that walks in from out of sight. */
params ["_headquarters", "_contact"];

private _startPosition = [1000, 1400] call A3E_fnc_GetCircularSpawnPos;
if (count _startPosition != 3) exitWith {false};

private _squad = [_startPosition, (_headquarters get "sides") # 0, DUO_reinforcementSize] call A3E_fnc_spawnPatrol;
[_squad, "TRACK", _contact get "id"] call DUO_fnc_releaseToCommander;
true
