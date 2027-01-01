/* Lets Arma watch whether the sides of a headquarters detect players. Each trigger fires once, so this
   is called again after every report. */
params ["_headquarters"];

{
	deleteVehicle _x;
} forEach (_headquarters get "detectionTriggers");
_headquarters set ["isReporting", false];

private _mapCentre = worldSize / 2;
private _canReport = format ["this && {!((DUO_headquarters # %1) get 'isReporting')}", _headquarters get "id"];
private _triggers = (_headquarters get "sides") apply {
	private _trigger = createTrigger ["EmptyDetector", [_mapCentre, _mapCentre, 0], false];
	_trigger setTriggerInterval 5;
	_trigger setTriggerArea [_mapCentre, _mapCentre, 0, true];
	_trigger setTriggerActivation [A3E_VAR_Side_Blufor_Str, format ["%1 D", _x], false];
	_trigger setTriggerStatements [_canReport, format ["['%1'] spawn A3E_fnc_ReportToHQ", _x], ""];
	_trigger
};
_headquarters set ["detectionTriggers", _triggers];
