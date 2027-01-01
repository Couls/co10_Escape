/* A vehicle was lost. That buys the players a long time without that kind of support. */
params ["_support"];

private _supportAvailableAt = (_support get "headquarters") get "supportAvailableAt";
_supportAvailableAt set [_support get "type", time + DUO_supportLossCooldown];
_support set ["isFinished", true];

private _passengers = _support get "passengers";
if (!isNull _passengers) then {
	[_passengers, "TRACK", _support get "contactId"] call DUO_fnc_releaseToCommander;
};
