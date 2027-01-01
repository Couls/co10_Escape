/* Flies a squad to a place ahead of the players and drops it there by parachute. */
params ["_contact"];

private _aircraftType = selectRandom (a3e_arr_O_transport_heli + a3e_arr_I_transport_heli);
([_aircraftType] call DUO_fnc_createAircraft) params ["_aircraft", "_group"];
private _soldierTypes = a3e_arr_recon_InfantryTypes;
if (side _group == A3E_VAR_Side_Ind) then {
	_soldierTypes = a3e_arr_recon_I_InfantryTypes;
};
private _passengers = [_aircraft, side _group, _soldierTypes, DUO_reinforcementSize] call DUO_fnc_createPassengers;
// The squad sits down first, because some helicopters only have open seats
[_aircraft, _group] call DUO_fnc_fillDoorSeats;

([_contact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre", "_searchRadius"];
private _dropPosition = [_contact, _searchCentre, _searchRadius, _aircraft getDir _searchCentre] call DUO_fnc_findPositionAhead;
_aircraft flyInHeight DUO_dropHeight;
[_group, _dropPosition, "MOVE"] call DUO_fnc_giveOrder;

["AIRDROP", _aircraft, _group, DUO_fnc_updateAirdrop, [
	["contactId", _contact get "id"],
	["passengers", _passengers],
	["state", "INBOUND"],
	["destination", _dropPosition]
]] call DUO_fnc_addSupport;
true
