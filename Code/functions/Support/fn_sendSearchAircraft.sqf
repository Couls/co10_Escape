/* Sends an aircraft to search where the enemy thinks the players are. */
params ["_type", "_aircraftType", "_contact"];

([_aircraftType] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
[_aircraft, _group] call DUO_fnc_fillDoorSeats;
[_type, _aircraft, _group, DUO_fnc_updateAircraft, [["contactId", _contact get "id"]]] call DUO_fnc_addSupport;
true
