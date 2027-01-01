/* Builds the mortar sites that answer fire missions. The lobby setting for artillery scales their number. */
if (!isServer) exitWith {};

private _minimum = (missionNamespace getVariable ["A3E_MortarSiteCountMin", 4]) * A3E_Param_Artillery;
private _maximum = (missionNamespace getVariable ["A3E_MortarSiteCountMax", 6]) * A3E_Param_Artillery;
private _siteCount = ceil (_minimum + random (_maximum - _minimum));
private _templates = missionNamespace getVariable ["A3E_MortarSiteTemplates", ["A3E_fnc_MortarSite", "A3E_fnc_MortarSite2"]];
{
	// Each army gets its share, because in the war-torn mode it can only call its own mortars
	private _side = [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind] select (_forEachIndex mod 2);
	[[_x, _side], _templates] call A3E_fnc_callRandomFunction;
	[_x, 40, _side, "MORTAR"] call A3E_fnc_initLocationZone;
} forEach ([_siteCount] call A3E_fnc_findDispersedPositions);
