/* One search aircraft's turn: search, go home, or be written off. */
params ["_support"];

private _aircraft = _support get "vehicle";
if ([_aircraft] call DUO_fnc_isAircraftLost) exitWith {
	[_support] call DUO_fnc_writeOff;
};
if ((_support get "state") == "LEAVING") exitWith {
	[_support] call DUO_fnc_removeWhenFar;
};

[_aircraft, _support get "group"] call DUO_fnc_lookForPlayers;
if ([_support] call DUO_fnc_isSearchOver) then {
	[_support] call DUO_fnc_sendHome;
} else {
	[_support] call DUO_fnc_searchArea;
};
