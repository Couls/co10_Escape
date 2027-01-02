/* Checks one likely hiding place after the other. A new report sends the crew there at once. */
params ["_support"];

// The search time starts on arrival, so slow or distant vehicles get just as long to look around
private _vehicle = _support get "vehicle";
private _distanceToGo = _vehicle distance2D (_support getOrDefault ["destination", [0, 0, 0]]);
if (!(_support get "hasArrived") && {_distanceToGo < 600}) then {
	_support set ["hasArrived", true];
	_support set ["searchUntil", time + DUO_supportSearchTime];
};

private _contact = [_support] call DUO_fnc_chooseSupportContact;
_support set ["contactId", _contact get "id"];

private _hasNewReport = (_contact get "time") > (_support get "orderedAt");
private _isBusy = time < (_support get "nextOrderAt");
if (_isBusy && {!_hasNewReport}) exitWith {};

private _group = _support get "group";
([_contact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre", "_searchRadius"];
private _searchPosition = [_contact, _searchCentre, _searchRadius, "TRACK", leader _group] call DUO_fnc_chooseSearchPosition;
if (_searchPosition isEqualTo []) then {
	_searchPosition = _searchCentre;
};

private _metresPerSecond = 50;
if (_vehicle isKindOf "Air") then {
	// Escape Duo: a moving aircraft is unlikely to be hiding in a building at the report grid.
	if (EOT_isActive && {(_support get "type") == "SEARCH_HELICOPTER"}) then {
		private _flight = [_support get "headquarters"] call EOT_fnc_airSearchPoint;
		if (_flight isNotEqualTo []) then {
			_searchPosition = _flight;
		};
	};
	[_vehicle, _group, _searchPosition] call DUO_fnc_circleOver;
} else {
	_metresPerSecond = 8;
	private _waypoint = [_group, _searchPosition, "SAD"] call DUO_fnc_giveOrder;
	_waypoint setWaypointSpeed "NORMAL";
};

private _travelTime = (_vehicle distance2D _searchPosition) / _metresPerSecond;
_support set ["orderedAt", time];
_support set ["nextOrderAt", time + _travelTime + DUO_searchTimePerPlace];
_support set ["destination", _searchPosition];
