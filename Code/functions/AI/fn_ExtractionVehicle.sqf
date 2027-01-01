/* Drives or flies one extraction vehicle: to the players, waiting for them, and out again.
   A3E_fnc_RunExtraction sets its state to "Evac" when everybody is on board. */
params ["_vehicle", "_pickUpPosition", "_wayOut", "_isAircraft"];

private _addWaypoint = {
	params ["_position", "_radius", "_onArrival"];
	private _waypoint = (group driver _vehicle) addWaypoint [_position, _radius];
	_waypoint setWaypointSpeed "FULL";
	_waypoint setWaypointBehaviour "CARELESS";
	_waypoint setWaypointFormation "WEDGE";
	_waypoint setWaypointStatements ["true", _onArrival];
};
private _changeState = {
	params ["_newState"];
	if ((_vehicle getVariable ["State", ""]) != "Evac") then {
		_vehicle setVariable ["State", _newState];
	};
};

private _slowDistances = [[100, 30], [300, 60]] select _isAircraft;
_slowDistances params ["_slowDistance", "_crawlDistance"];
private _arrivalRadius = [0, 30] select _isAircraft;
["Approach"] call _changeState;
[_pickUpPosition, _arrivalRadius, "(vehicle this) setVariable [""State"", ""Land""];"] call _addWaypoint;

private _hasLeft = false;
while {alive _vehicle && !_hasLeft} do {
	private _distance = _vehicle distance _pickUpPosition;
	switch (_vehicle getVariable ["State", ""]) do {
		case "Approach": {
			if (_distance < _slowDistance) then {
				_vehicle setSpeedMode "NORMAL";
				if (_isAircraft) then {
					_vehicle flyInHeight 30;
				};
			};
			if (_distance < _crawlDistance) then {
				_vehicle setSpeedMode "LIMITED";
				if (_isAircraft) then {
					_vehicle flyInHeight 20;
				};
			};
		};
		case "Land": {
			_vehicle land "LAND";
			sleep 10;
			if (isTouchingGround _vehicle || !_isAircraft) then {
				["WaitForPlayers"] call _changeState;
			};
		};
		case "Evac": {
			sleep (1 + random 4);
			_vehicle land "NONE";
			_vehicle setSpeedMode "FULL";
			[_pickUpPosition vectorAdd _wayOut, 0, ""] call _addWaypoint;
			_hasLeft = true;
		};
	};
	sleep 2;
};
