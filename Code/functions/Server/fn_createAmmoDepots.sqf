/* Builds the ammo depots. */
if (!isServer) exitWith {};

private _depotCount = missionNamespace getVariable ["A3E_AmmoDepotCount", 8];
private _positions = [_depotCount] call A3E_fnc_findDispersedPositions;
private _templates = missionNamespace getVariable ["A3E_AmmoDepotTemplates", ["A3E_fnc_AmmoDepot", "A3E_fnc_AmmoDepot2", "A3E_fnc_AmmoDepot3", "A3E_fnc_AmmoDepot4", "A3E_fnc_AmmoDepot5"]];
{
	[[_x, a3e_arr_Escape_AmmoDepot_StaticWeaponClasses, a3e_arr_Escape_AmmoDepot_ParkedVehicleClasses], _templates] call A3E_fnc_callRandomFunction;
	[_x, 60, A3E_VAR_Side_Opfor, "AMMODEPOT"] call A3E_fnc_initLocationZone;
} forEach _positions;

missionNamespace setVariable ["a3e_var_Escape_AmmoDepotPositions", _positions, true];
