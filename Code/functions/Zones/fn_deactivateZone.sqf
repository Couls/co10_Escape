/* The last player has left: puts the zone to sleep. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;
if !((_zone get "active") && {_zone get "initialized"}) exitWith {};

private _marker = _zone get "marker";
_marker setMarkerColor "ColorRed";
_marker setMarkerAlpha ([0, 0.5] select A3E_Debug);

[_zoneIndex] call A3E_fnc_SerializeZoneGroups;
_zone set ["active", false];
