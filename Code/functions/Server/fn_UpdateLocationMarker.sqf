/* Shows more of a place on the map: first a question mark near it, then its exact position and type.
   _isSeen skips the question mark, because players are standing there. Returns what is shown now. */
params ["_markerName", ["_isSeen", false]];

private _places = missionNamespace getVariable ["A3E_POIs", []];
private _index = _places findIf {(_x # 0) == _markerName};
if (_index < 0) exitWith {
	diag_log ("Escape warning: Unknown marker " + _markerName);
	"unknown"
};
private _place = _places # _index;
_place params ["_marker", "_markerType", "_color", "_position", "_isHidden", "_isUnknown"];

_place set [4, false];
_marker setMarkerAlpha 1;
if (_isHidden && !_isSeen) exitWith {
	_marker setMarkerType "hd_unknown";
	_marker setMarkerColor "ColorRed";
	_marker setMarkerPos (_position vectorAdd [random 250 - 125, random 250 - 125]);
	"hd_unknown"
};

_place set [5, false];
_marker setMarkerPos _position;
_marker setMarkerType _markerType;
_marker setMarkerColor _color;
if (_markerType == "o_hq") then {
	missionNamespace setVariable ["A3E_Task_LocateComcenter_Complete", true, true];
};
_markerType
