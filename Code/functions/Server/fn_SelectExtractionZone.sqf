/* A terminal was hacked: chooses where the players are picked up and shows it on the map.
   _wantedNumber forces a marker number and is meant for testing. */
params [["_hackPosition", [0, 0, 0]], ["_wantedNumber", -1]];

// Each zone: [marker number, position, is away from camps, is used, map marker, type]
private _findZones = {
	params ["_markerPrefix", "_type"];
	private _zones = [];
	{
		if (_markerPrefix in _x && {!("_1" in _x)}) then {
			private _position = getMarkerPos _x;
			private _isAwayFromCamps = (A3E_Var_ClearedPositions findIf {(_x distance _position) < 250}) < 0;
			_zones pushBack [parseNumber (_x select [count _markerPrefix]), _position, _isAwayFromCamps, false, "", _type];
			if (!A3E_Debug) then {
				_x setMarkerAlpha 0;
			};
		};
	} forEach allMapMarkers;
	_zones
};
if (isNil "A3E_ExtractionPositions") then {
	A3E_ExtractionPositions = [];
	private _supportedTypes = missionNamespace getVariable ["a3e_arr_extractiontypes", ["air"]];
	{
		_x params ["_type", "_markerPrefix"];
		if (_type in _supportedTypes) then {
			A3E_ExtractionPositions append ([_markerPrefix, _type] call _findZones);
		};
	} forEach [["air", "A3E_HeliExtractionPos"], ["land", "A3E_CarExtractionPos"], ["sea", "A3E_BoatExtractionPos"]];

	// Older maps only have markers without a type
	if (count A3E_ExtractionPositions < 6) then {
		A3E_ExtractionPositions append (["A3E_ExtractionPos", "old"] call _findZones);
	};
};

private _candidates = A3E_ExtractionPositions select {
	(_x # 2) && !(_x # 3)
};
if (_candidates isEqualTo []) then {
	_candidates = A3E_ExtractionPositions;
};
private _preferred = _candidates;
if (_wantedNumber > 0) then {
	_preferred = A3E_ExtractionPositions select {
		(_x # 0) == _wantedNumber
	};
} else {
	private _nearDistance = 2 * A3E_MinComCenterDistance;
	switch (A3E_Param_ExtractionSelection) do {
		case 1: {
			_preferred = _candidates select {((_x # 1) distance _hackPosition) < _nearDistance};
		};
		case 2: {
			_preferred = _candidates select {((_x # 1) distance _hackPosition) > _nearDistance};
		};
	};
};
if (_preferred isEqualTo []) then {
	_preferred = _candidates;
};

private _zone = selectRandom _preferred;
_zone params ["_markerNumber", "_position", "_isAwayFromCamps", "_isUsed", "_mapMarker", "_type"];
_zone set [3, true];
missionNamespace setVariable ["a3e_var_Escape_ExtractionMarkerPos", _position, true];
diag_log format ["fn_SelectExtractionZone: %1 of type %2 selected, at %3", _markerNumber, _type, _position];

if (_mapMarker == "") then {
	_mapMarker = createMarker [format ["a3e_extractionGoalMarker_%1_%2", _type, _markerNumber], _position];
	_zone set [4, _mapMarker];
};
_mapMarker setMarkerType "hd_pickup";
_mapMarker setMarkerColor "ColorGreen";
_mapMarker setMarkerText "Evac";

[_markerNumber, _type] call A3E_fnc_CreateExtractionPoint;
missionNamespace setVariable ["A3E_Task_ComCenter_Complete", true, true];
[[A3E_VAR_Side_Blufor, "HQ"], "Glad you are still there! We prepared an evacuation point. You should have received the coordinates. Good luck!"] remoteExec ["sideChat", 0];
