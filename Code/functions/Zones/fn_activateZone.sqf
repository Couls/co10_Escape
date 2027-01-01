/* Players are near: fills the zone on the first visit and brings its groups back on later ones. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;
if (_zone get "active") exitWith {};

["Activating zone " + str _zoneIndex, ["Zones", "Spawning"]] call A3E_fnc_log;
private _marker = _zone get "marker";
_marker setMarkerColor "ColorYellow";
_marker setMarkerAlpha ([0, 0.5] select A3E_Debug);

if (_zone get "initialized") then {
	[_zoneIndex] call A3E_fnc_DeserializeZoneGroups;
} else {
	[_zoneIndex] call (missionNamespace getVariable (_zone get "oninit"));
	_zone set ["initialized", true];
};
_zone set ["active", true];
