/* Checks one likely hiding place after the other. A new report sends the crew there at once. */
params ["_support"];

private _contact = [_support] call DUO_fnc_chooseSupportContact;
_support set ["contactId", _contact get "id"];

private _hasNewReport = (_contact get "time") > (_support get "orderedAt");
private _isBusy = time < (_support get "nextOrderAt");
if (_isBusy && {!_hasNewReport}) exitWith {};

private _vehicle = _support get "vehicle";
private _group = _support get "group";
([_contact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre", "_searchRadius"];
private _searchPosition = [_contact, _searchCentre, _searchRadius, "TRACK", leader _group] call DUO_fnc_chooseSearchPosition;
if (_searchPosition isEqualTo []) then {
	_searchPosition = _searchCentre;
};

private _metresPerSecond = 50;
if (_vehicle isKindOf "Air") then {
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
