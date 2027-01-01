/* A routine flight that crosses the area once. It passes somewhere near the players, not over them,
   and its crew can report what it sees like anybody else. */
private _player = selectRandom (call A3E_fnc_GetPlayers);
private _passingPoint = (getPosATL _player) getPos [random [300, 900, 1800], random 360];

private _aircraftType = selectRandom (a3e_arr_searchdrone + a3e_arr_searchChopper);
([_aircraftType] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
[_aircraft, _group] call DUO_fnc_fillDoorSeats;
_aircraft flyInHeight 150;
[_group, _passingPoint, "MOVE", "SAFE"] call DUO_fnc_giveOrder;

["FLYOVER", _aircraft, _group, DUO_fnc_updateFlyover, [
	["isRoutine", true],
	["destination", _passingPoint]
]] call DUO_fnc_addSupport;
