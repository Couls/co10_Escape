/* The closest player this group has just seen, and where: [player or vehicle, position].
   Returns [objNull, []] if it has not. */
params ["_group", "_leader", "_ableSoldiers"];

private _knownPlayers = (call A3E_fnc_GetPlayers) select {
	!captive _x && {(_group knowsAbout (vehicle _x)) > 1.5}
};
private _targets = _knownPlayers apply {
	vehicle _x
};
[_targets arrayIntersect _targets, _leader, _ableSoldiers] call DUO_fnc_findClosestSeen
