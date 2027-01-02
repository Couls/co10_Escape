/* Sends an aircraft to search where the enemy thinks the players are. */
params ["_headquarters", "_type", "_aircraftType", "_contact"];

// Escape Duo: approach a reported flight from ahead, outside the players' view.
if (EOT_isActive && {[_headquarters, _type, _contact] call EOT_fnc_retaskAircraft}) exitWith {true};
private _start = [];
if (EOT_isActive && {_type == "SEARCH_HELICOPTER"} && {([_headquarters] call EOT_fnc_airSearchPoint) isNotEqualTo []}) then {
	_start = (_headquarters get "airTrail") call EOT_fnc_airResponseBase;
};
([_aircraftType, _headquarters get "sides", _start] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
if (isNull _aircraft || {!alive driver _aircraft && {!unitIsUAV _aircraft}}) exitWith {
	if (!isNull _aircraft) then {
		deleteVehicleCrew _aircraft;
		deleteVehicle _aircraft;
	};
	false
};
[_aircraft, _group] call DUO_fnc_fillDoorSeats;
[_type, _aircraft, _group, DUO_fnc_updateAircraft, [["contactId", _contact get "id"]]] call DUO_fnc_addSupport;
true
