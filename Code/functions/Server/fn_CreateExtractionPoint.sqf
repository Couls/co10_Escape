/* Places an invisible target that waits for the players' smoke, and two landing spots. */
params ["_markerNumber", "_extractionType"];

private _markerPrefixes = createHashMapFromArray [
	["air", "A3E_HeliExtractionPos"],
	["sea", "A3E_BoatExtractionPos"],
	["land", "A3E_CarExtractionPos"],
	["old", "A3E_ExtractionPos"]
];
private _markerName = (_markerPrefixes get _extractionType) + str _markerNumber;
"Land_HelipadEmpty_F" createVehicle (getMarkerPos _markerName);
"Land_HelipadEmpty_F" createVehicle (getMarkerPos (_markerName + "_1"));

private _smokeTarget = "Land_TacticalBacon_F" createVehicle (getMarkerPos _markerName);
_smokeTarget addEventHandler ["FiredNear", compile format ["[%1, ""%2"", _this] call A3E_fnc_firedNearExtraction;", _markerNumber, _extractionType]];
diag_log format ["fn_CreateExtractionPoint: %1 is ready for smoke", _markerName];
