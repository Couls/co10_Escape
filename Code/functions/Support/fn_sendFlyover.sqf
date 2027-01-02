/* A routine flight that crosses the area once. It passes somewhere near the players, not over them,
   and its crew can report what it sees like anybody else. */
// Escape Duo: routine flights link known places on the island, independently of player tracks.
private _passingPoint = [];
private _aircraftType = selectRandom (a3e_arr_searchdrone + a3e_arr_searchChopper);
if (EOT_isActive) then {
	private _towns = (values EOT_hubs) select {!(_x get "isStation")};
	if (_towns isNotEqualTo []) then {
		_passingPoint = (selectRandom _towns) get "position";
	};
	_aircraftType = [a3e_arr_searchdrone + a3e_arr_CASplane] call EOT_fnc_pickClass;
} else {
	private _player = selectRandom (call A3E_fnc_GetPlayers);
	_passingPoint = (getPosATL _player) getPos [random [300, 900, 1800], random 360];
};
if (_passingPoint isEqualTo [] || {_aircraftType == ""}) exitWith {};
([_aircraftType] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
[_aircraft, _group] call DUO_fnc_fillDoorSeats;
_aircraft flyInHeight 150;
[_group, _passingPoint, "MOVE", "SAFE"] call DUO_fnc_giveOrder;

["FLYOVER", _aircraft, _group, DUO_fnc_updateFlyover, [
	["isRoutine", true],
	["destination", _passingPoint]
]] call DUO_fnc_addSupport;
