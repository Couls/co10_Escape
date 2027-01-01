/* Where aircraft come from and go back to: the main airfield, or the edge of the map
   when players are too close to it. */
private _airfield = getMarkerPos "drn_searchChopperStartPosMarker";
private _players = call A3E_fnc_GetPlayers;
private _isFarFromPlayers = {
	params ["_position"];
	(_players findIf {(_x distance2D _position) < DUO_aircraftSpawnDistance}) < 0
};
if ([_airfield] call _isFarFromPlayers) exitWith {_airfield};

private _edgePositions = [
	[0, 0, 0],
	[worldSize, 0, 0],
	[0, worldSize, 0],
	[worldSize, worldSize, 0]
] select {
	[_x] call _isFarFromPlayers
};
selectRandom _edgePositions
