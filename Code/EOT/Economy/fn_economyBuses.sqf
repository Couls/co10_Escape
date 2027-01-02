/* Payphones and bus stops in the towns. A taxi comes to whoever calls one, and the bus comes by the clock: it
   only exists while somebody is at the stop to see it. What happens once it is there is in
   fn_economyRides.sqf. Server only. */

// --- Rules without side effects ---
EOT_fnc_busFleet = {
	params ["_allowLaws"];
	[EOT_busTypes, EOT_busTypesLaws] select (_allowLaws == 1)
};

// The next time by the clock of this stop
EOT_fnc_nextDeparture = {
	params ["_currentTime", "_interval", "_offset"];
	_offset + _interval * ceil ((_currentTime - _offset) / _interval)
};

// The next towns on a line that goes round and round
EOT_fnc_followLine = {
	params ["_line", "_from", "_count"];
	private _index = _line find _from;
	if (_index < 0) exitWith {
		[]
	};
	private _ahead = (_line select [_index + 1, count _line]) + (_line select [0, _index]);
	_ahead select [0, _count]
};

// --- The line ---
// All towns once round the island
EOT_fnc_busLine = {
	if (isNil "EOT_busTowns") then {
		private _middle = [worldSize / 2, worldSize / 2, 0];
		private _towns = (values EOT_hubs) select {
			!(_x get "isStation")
		};
		EOT_busTowns = ([_towns, [], {_middle getDir (_x get "position")}, "ASCEND"] call BIS_fnc_sortBy) apply {_x get "id"};
	};
	EOT_busTowns
};

EOT_fnc_townsOnLine = {
	params ["_hubId", "_count"];
	[call EOT_fnc_busLine, _hubId, _count] call EOT_fnc_followLine
};

EOT_fnc_busDueAt = {
	params ["_hub"];
	// Not everywhere at the same time
	private _offset = 97 * ((call EOT_fnc_busLine) find (_hub get "id"));
	[time, EOT_busInterval, _offset mod EOT_busInterval] call EOT_fnc_nextDeparture
};

// --- At the stop ---
EOT_fnc_viewBusStop = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	private _minutes = ceil ((([_hub] call EOT_fnc_busDueAt) - time) / 60);
	private _index = EOT_rides findIf {
		(_x get "kind") == "BUS" && {(_x get "hub") == (_hub get "id")} && {(_x get "phase") in ["COMING", "WAITING"]}
	};
	private _line = format ["Next bus in about %1 min. Wait by the shelter.", _minutes];
	if (_index >= 0) then {
		_line = ["The bus is on its way.", "The bus is here."] select (((EOT_rides # _index) get "phase") == "WAITING");
	};
	private _towns = ([_hub get "id", EOT_busStops] call EOT_fnc_townsOnLine) apply {(EOT_hubs get _x) get "place"};
	["Bus timetable", [_line, "Use Ctrl+E beside the bus to choose a stop and pay. Put away guns, armour and helmets.", "Stops: " + (_towns joinString ", ") + "."], []]
};

// Every five seconds
EOT_fnc_updateBuses = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _stop = _y getOrDefault ["busStop", objNull];
		private _isWatched = !isNull _stop && {_players findIf {(_x distance _stop) < 120} >= 0};
		if (_isWatched && {time > (_y getOrDefault ["nextBusAt", 0])}) then {
			private _dueAt = [_y] call EOT_fnc_busDueAt;
			// It needs about a minute and a half from where it appears
			if (_dueAt - time < 90) then {
				_y set ["nextBusAt", _dueAt + 30];
				private _fleet = [A3E_Param_UseDLCLaws] call EOT_fnc_busFleet;
				["BUS", _fleet, getPosATL _stop, _x] call EOT_fnc_sendRide;
			};
		};
	} forEach EOT_hubs;
};

// --- The payphone ---
EOT_fnc_viewPhone = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	private _hasLine = [_hub] call EOT_fnc_hasPhonePower;
	private _isComing = EOT_rides findIf {(_x get "kind") == "TAXI" && {(_x get "phase") in ["COMING", "WAITING"]}} >= 0;
	private _problem = switch (true) do {
		case (!_hasLine): {"the line is dead"};
		case (_isComing): {"one is on its way"};
		case (time < (_hub getOrDefault ["nextTaxiAt", 0])): {"nobody answers"};
		default {""};
	};
	["Payphone", ["A taxi card is stuck to the glass."], [["TAXI", "Call a taxi", _problem, _problem == ""]]]
};

EOT_fnc_usePhone = {
	params ["_player", "_service", "_row"];
	if (_row != "TAXI") exitWith {};
	private _hub = _service get "hub";
	private _ride = ["TAXI", EOT_taxiTypes, getPosATL (_service get "object")] call EOT_fnc_sendRide;
	_hub set ["nextTaxiAt", time + EOT_taxiPause];
	if (count _ride == 0) exitWith {
		[_player, "All our cars are out. Try again in a few minutes."] call EOT_fnc_informPlayer;
	};
	(_ride get "car") setObjectTextureGlobal [0, EOT_taxiColour];
	[_player, "A yellow car is on its way. Wait at the road, it comes in a minute or two."] call EOT_fnc_informPlayer;
};
