/* The drop aircraft's turn: fly in, drop the squad, wait until it has landed, go home. */
params ["_support"];

private _aircraft = _support get "vehicle";
private _passengers = _support get "passengers";
if ([_aircraft] call DUO_fnc_isAircraftLost) exitWith {
	[_support] call DUO_fnc_writeOff;
};

switch (_support get "state") do {
	case "INBOUND": {
		private _distanceToGo = _aircraft distance2D (_support get "destination");
		if (_distanceToGo < 300) then {
			_support set ["state", "DROPPING"];
			_support set ["landedBy", time + 90];
			[_aircraft, _passengers] spawn DUO_fnc_dropSquad;
		};
	};
	case "DROPPING": {
		private _stillInTheAir = (units _passengers) findIf {
			alive _x && {!isNull objectParent _x || {!isTouchingGround _x}}
		};
		if (_stillInTheAir < 0 || {time > (_support get "landedBy")}) then {
			[_passengers, "CUTOFF", _support get "contactId"] call DUO_fnc_releaseToCommander;
			_support set ["passengers", grpNull];
			[_support] call DUO_fnc_sendHome;
		};
	};
	case "LEAVING": {
		[_support] call DUO_fnc_removeWhenFar;
	};
};
