/* Remembers where a headquarters saw players. Reports close together update the same place, so that
   A3E_fnc_SearchLeader can tell how long they have stayed there. */
params ["_headquarters", "_position", "_accuracy"];

private _headquartersId = _headquarters get "id";
private _mergeDistance = missionNamespace getVariable ["a3e_var_knownPositionMinDistance", 100];
private _knownPositions = missionNamespace getVariable ["A3E_KnownPositions", []];
private _index = _knownPositions findIf {
	(_x getVariable "DUO_headquartersId") == _headquartersId && {(_x distance _position) <= _mergeDistance}
};

private _knownPosition = objNull;
if (_index < 0) then {
	private _markerType = missionNamespace getVariable ["a3e_var_knownPositionHelperObject", "Land_HelipadEmpty_F"];
	_knownPosition = createVehicle [_markerType, _position, [], 0, "CAN_COLLIDE"];
	_knownPosition setVariable ["DUO_headquartersId", _headquartersId];
	_knownPosition setVariable ["A3E_FirstSight", diag_tickTime, true];
} else {
	_knownPosition = _knownPositions # _index;
	_knownPosition setPos _position;
};
_knownPosition setVariable ["A3E_LastUpdated", diag_tickTime, true];
_knownPosition setVariable ["A3E_Accuracy", _accuracy, true];
_knownPosition setVariable ["A3E_NumOfReports", (_knownPosition getVariable ["A3E_NumOfReports", 0]) + 1, true];
if (_index < 0) then {
	[_knownPosition] spawn A3E_fnc_watchKnownPosition;
};
