/* One truck's or armoured vehicle's turn: drive in, unload, then search or go home. */
params ["_support"];

private _vehicle = _support get "vehicle";
if (!alive _vehicle) exitWith {
	[_support] call DUO_fnc_writeOff;
};

switch (_support get "state") do {
	case "INBOUND": {
		[_support] call DUO_fnc_driveToUnloading;
	};
	case "UNLOADING": {
		if ([_support] call DUO_fnc_hasUnloaded) then {
			if (_support get "staysToSearch") then {
				_support set ["state", "SEARCHING"];
			} else {
				[_support] call DUO_fnc_sendHome;
			};
		};
	};
	case "SEARCHING": {
		if ([_support] call DUO_fnc_isSearchOver) then {
			[_support] call DUO_fnc_sendHome;
		} else {
			[_support] call DUO_fnc_searchArea;
		};
	};
	case "LEAVING": {
		[_support] call DUO_fnc_removeWhenFar;
	};
};
