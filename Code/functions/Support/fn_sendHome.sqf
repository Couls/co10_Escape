/* The job is done: leave, and disappear once nobody is near. */
params ["_support"];

private _vehicle = _support get "vehicle";
// Escape Duo: a borrowed crew can resume its route if the traffic slot is still free.
if (EOT_isActive && {_support getOrDefault ["fromTraffic", false]} && {[_support get "group", _vehicle] call EOT_fnc_resumeTraffic}) exitWith {
	_support set ["state", "LEAVING"];
	_support set ["isFinished", true];
};
private _home = _support get "home";
private _behaviour = "SAFE";
if (_vehicle isKindOf "Air") then {
	_home = call DUO_fnc_findAircraftBase;
	_behaviour = "AWARE";
	_vehicle flyInHeight 120;
};

_support set ["state", "LEAVING"];
_support set ["destination", _home];
[_support get "group", _home, "MOVE", _behaviour] call DUO_fnc_giveOrder;
