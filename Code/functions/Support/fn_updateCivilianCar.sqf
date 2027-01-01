/* The civilian car's turn: drive around until somebody inside spots a player, then get out. */
params ["_support"];

private _car = _support get "vehicle";
private _squad = _support get "group";
if ((_support get "state") == "LEAVING") exitWith {
	[_support] call DUO_fnc_removeWhenFar;
};

private _isStopped = !canMove _car || {!alive driver _car};
if (_isStopped || {[units _squad, _car] call DUO_fnc_canSeePlayers}) exitWith {
	[_car, _squad] call DUO_fnc_unload;
	[_squad, "TRACK", -1] call DUO_fnc_releaseToCommander;
	_support set ["isFinished", true];
};
if (time > (_support get "searchUntil")) exitWith {
	[_support] call DUO_fnc_sendHome;
};

private _hasArrived = (_car distance2D (_support getOrDefault ["destination", getPosATL _car])) < 40;
if (!_hasArrived && {time < (_support get "nextOrderAt")}) exitWith {};

// Towards the last report if there is one, otherwise anywhere along the local roads
private _areaCentre = getPosATL _car;
private _areaRadius = 1500;
private _contacts = (_support get "headquarters") get "contacts";
if (_contacts isNotEqualTo []) then {
	([_contacts # 0] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre", "_searchRadius"];
	_areaCentre = _searchCentre;
	_areaRadius = _searchRadius max 200;
};
private _roads = _areaCentre nearRoads _areaRadius;
if (_roads isEqualTo []) exitWith {};

private _destination = getPosATL selectRandom _roads;
_support set ["destination", _destination];
_support set ["nextOrderAt", time + 180];
private _waypoint = [_squad, _destination, "MOVE", "SAFE"] call DUO_fnc_giveOrder;
_waypoint setWaypointSpeed "NORMAL";
