/* On the way in. The squad gets out on arrival, or earlier when something is wrong:
   they see the players, the vehicle is stopped, or the drive takes too long. */
params ["_support"];

private _vehicle = _support get "vehicle";
private _passengers = _support get "passengers";
private _lookouts = (crew _vehicle) select {
	alive _x
};
private _hasSeenPlayers = [_lookouts, _vehicle] call DUO_fnc_canSeePlayers;
private _isStopped = !canMove _vehicle || {!alive driver _vehicle};
private _isTooLate = time > (_support get "unloadAt");
private _hasArrived = (_vehicle distance2D (_support getOrDefault ["destination", [0, 0, 0]])) < 40;

if (_hasArrived || {_hasSeenPlayers} || {_isStopped} || {_isTooLate}) exitWith {
	_support set ["state", "UNLOADING"];
	_support set ["unloadAt", time + 25];
	[_vehicle, _passengers] call DUO_fnc_unload;
};

if (((_support get "headquarters") get "contacts") isEqualTo []) exitWith {};
private _contact = [_support] call DUO_fnc_chooseSupportContact;
private _hasNewReport = (_contact get "time") > (_support get "orderedAt");
if (!_hasNewReport) exitWith {};

([_contact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre"];
private _destination = [_searchCentre, getPosATL _vehicle] call DUO_fnc_findUnloadingPosition;
_support set ["contactId", _contact get "id"];
_support set ["orderedAt", time];
_support set ["destination", _destination];
[_support get "group", _destination, "MOVE", "SAFE"] call DUO_fnc_giveOrder;
