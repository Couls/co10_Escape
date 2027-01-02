/* Civilian ferries: up to four ports, a timetable, an inspector with a line in front of him, and a boat that
   leaves on time. Some sail away from the island for good, and the others only along the coast. Server only. */

// --- Rule without side effects ---
// The boat waits a little for somebody who has been let through and is still ashore
EOT_fnc_shouldCastOff = {
	params ["_sailAt", "_currentTime", "_isSomebodyMissing"];
	if (_isSomebodyMissing) exitWith {
		_currentTime >= _sailAt + EOT_boardingGrace
	};
	_currentTime >= _sailAt
};

EOT_fnc_departureFare = {
	params ["_passed", "_hasTicket", "_cash", "_kind"];
	private _price = EOT_farePrices get _kind;
	[0, _price] select (_passed && _hasTicket && _cash >= _price)
};

EOT_fnc_refundFerry = {
	params ["_port"];
	{
		_x params ["_pocket", "_fare"];
		_pocket set ["cash", (_pocket get "cash") + _fare];
	} forEach (_port getOrDefault ["receipts", []]);
	_port set ["receipts", []];
};

// --- Ports ---
// Ports lie near the harbours of Escape 2.0, and up to two more are looked for along the coast
EOT_fnc_createPorts = {
	EOT_ports = createHashMap;
	private _harbours = ((values (EOT_ops get "opportunities")) select {(_x get "kind") == "SEA"}) apply {
		[_x get "position", _x get "corridor"]
	};
	private _others = [EOT_portCount - count _harbours] call EOT_fnc_findHarbours;
	{
		_x params ["_mooring", "_lane"];
		(EOT_ops get "corridors") pushBack [_mooring, _lane];
	} forEach _others;
	{
		_x params ["_harbour", "_lane"];
		// Not on top of the boat that lies there already
		private _mooring = _harbour getPos [45, _lane + 25];
		if !([_mooring, EOT_harbourDepth] call EOT_fnc_isDeepWater) then {
			_mooring = _harbour getPos [45, _lane];
		};
		private _shore = [_harbour] call EOT_fnc_findShore;
		private _id = format ["PORT%1", _forEachIndex + 1];
		private _port = createHashMapFromArray [
			["id", _id],
			["place", [_harbour] call EOT_fnc_describePlace],
			["mooring", _mooring],
			["lane", _lane],
			["shore", _shore],
			["plan", []],
			["isAwake", false],
			["objects", []],
			["line", []],
			["lineMovesAt", -1],
			["inspector", objNull],
			["boat", objNull],
			["pilot", objNull],
			["state", "CLOSED"],
			["passengers", []],
			["unpaid", []]
		];
		EOT_ports set [_id, _port];
		// The ports do not all sail at the same time, and every other one starts with a boat off the island
		[_port, ["EXIT", "HOP"] select (_forEachIndex mod 2 == 1)] call EOT_fnc_scheduleSailing;
	} forEach (_harbours + _others);
	diag_log format ["Escape 2.0: %1 ferry ports.", count EOT_ports];
};

EOT_fnc_scheduleSailing = {
	params ["_port", "_kind"];
	private _wait = [EOT_hopWindow, EOT_sailingWindow] select (_kind == "EXIT");
	_port set ["kind", _kind];
	_port set ["sailAt", time + (_wait call EOT_fnc_randomBetween)];
	_port set ["passengers", []];
	_port set ["unpaid", []];
	_port set ["receipts", []];
	_port set ["state", "MOORED"];
	private _otherPorts = (keys EOT_ports) - [_port get "id"];
	_port set ["destination", ""];
	if (_kind == "HOP" && {_otherPorts isNotEqualTo []}) then {
		_port set ["destination", selectRandom _otherPorts];
	};
	if (_port get "isAwake") then {
		[_port] call EOT_fnc_moorFerry;
	};
};

// What is printed on a ticket. It stays good for the next boat of the same kind
EOT_fnc_ticketKey = {
	params ["_port"];
	format ["%1/%2", _port get "id", _port get "kind"]
};

EOT_fnc_describeSailing = {
	params ["_port"];
	if ((_port get "kind") == "EXIT") exitWith {
		"OFF-ISLAND EXIT"
	};
	private _destination = EOT_ports getOrDefault [_port get "destination", _port];
	format ["COASTAL HOP to the port %1", _destination get "place"]
};

// --- Waking and sleeping ---
EOT_fnc_updatePorts = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _port = _y;
		private _distance = 1e9;
		{
			_distance = _distance min (_x distance2D (_port get "shore"));
		} forEach _players;
		if (_port get "isAwake") then {
			if (_distance > EOT_peopleRange # 1 && {(_port get "state") != "SAILING"}) then {
				[_port] call EOT_fnc_sleepPort;
			};
		} else {
			if (_distance < EOT_peopleRange # 0) then {
				[_port] call EOT_fnc_wakePort;
			};
		};
		[_port, _players] call EOT_fnc_noticePort;
		[_port, _players] call EOT_fnc_updateSailing;
	} forEach EOT_ports;
};

EOT_fnc_placePortThing = {
	params ["_port", "_types", "_pad"];
	private _type = [_types] call EOT_fnc_pickClass;
	if (_pad isEqualTo [] || {_type == ""}) exitWith {
		objNull
	};
	_pad params ["_position", "_stand"];
	private _object = createVehicle [_type, _position, [], 0, "CAN_COLLIDE"];
	_object setDir (_position getDir _stand);
	_object setPosATL [_position # 0, _position # 1, 0];
	(_port get "objects") pushBack _object;
	_object
};

EOT_fnc_wakePort = {
	params ["_port"];
	_port set ["isAwake", true];
	private _plan = _port get "plan";
	if (_plan isEqualTo []) then {
		private _desk = [_port get "shore", 0, 40, 1.5] call EOT_fnc_findPad;
		if (_desk isEqualTo []) exitWith {};
		_desk params ["_position", "_stand"];
		_plan = [_desk, [_position, 4, 20, 0.8, [[_position, _stand, 4]]] call EOT_fnc_findPad];
		_port set ["plan", _plan];
	};
	if (_plan isEqualTo []) exitWith {
		diag_log format ["Escape 2.0: no ground for the desk of %1.", _port get "id"];
	};
	_plan params ["_deskPad", "_boardPad"];
	private _details = createHashMapFromArray [["port", _port]];
	[_port, ["Land_CampingTable_small_F", "Land_CampingTable_F"], _deskPad] call EOT_fnc_placePortThing;
	private _board = [_port, ["Land_Noticeboard_F", "Land_InfoStand_V1_F"], _boardPad] call EOT_fnc_placePortThing;
	_port set ["board", _board];
	if (!isNull _board) then {
		[_board, "TIMETABLE", "Timetable", _details] call EOT_fnc_addService;
	};
	[_port] call EOT_fnc_createInspector;
	[_port] call EOT_fnc_fillLine;
	if ((_port get "state") == "MOORED") then {
		[_port] call EOT_fnc_moorFerry;
	};
};

// Who sees the board at the shore knows that a ferry sails from here
EOT_fnc_noticePort = {
	params ["_port", "_players"];
	private _board = _port getOrDefault ["board", objNull];
	if (isNull _board || {_port getOrDefault ["isSeen", false]}) exitWith {};
	if ([_board, _players] call EOT_fnc_isSeenByPlayers) then {
		_port set ["isSeen", true];
		_port set ["isHeard", true];
		["FERRY", "Own eyes", _port get "place", format ["A ferry sails from here: %1. The timetable is on the board.", [_port] call EOT_fnc_describeSailing], "observed", [_port] call EOT_fnc_markOfPort] call EOT_fnc_addLead;
	};
};

// He is a soldier of the port, stays at his desk and can become a witness like any other
EOT_fnc_createInspector = {
	params ["_port"];
	((_port get "plan") # 0) params ["_position", "_stand"];
	private _behindDesk = _position getPos [1.2, _stand getDir _position];
	private _squad = [_behindDesk, A3E_VAR_Side_Ind, 1] call A3E_fnc_spawnPatrol;
	_squad setVariable ["DUO_exempt", true];
	private _inspector = leader _squad;
	_inspector setPosATL [_behindDesk # 0, _behindDesk # 1, 0];
	_inspector setDir (_position getDir _stand);
	_inspector disableAI "PATH";
	_squad setBehaviour "SAFE";
	_port set ["inspector", _inspector];
	(_port get "objects") pushBack _inspector;
	[_inspector, "INSPECTOR", "Inspector", createHashMapFromArray [["port", _port]]] call EOT_fnc_addService;
};

EOT_fnc_sleepPort = {
	params ["_port"];
	private _inspector = _port get "inspector";
	if (!isNull _inspector) then {
		[_inspector] call EOT_fnc_removeService;
	};
	_port deleteAt "originalInspector";
	_port set ["isAwake", false];
	{
		[_x] call EOT_fnc_removeService;
		deleteVehicle _x;
	} forEach ((_port get "objects") + ((_port get "line") select {_x isEqualType objNull}));
	_port set ["objects", []];
	_port set ["line", []];
	_port set ["inspector", objNull];
	[_port] call EOT_fnc_clearFerry;
};

// --- The boat ---
EOT_fnc_moorFerry = {
	params ["_port"];
	[_port] call EOT_fnc_clearFerry;
	private _mooring = _port get "mooring";
	private _boat = createVehicle [[EOT_vesselTypes] call EOT_fnc_pickClass, _mooring, [], 0, "NONE"];
	_boat setDir (_port get "lane");
	private _pilot = [_mooring, 0] call EOT_fnc_createCivilian;
	_pilot moveInDriver _boat;
	(group _pilot) enableDynamicSimulation false;
	_port set ["boat", _boat];
	_port set ["pilot", _pilot];
};

// A boat with players on board is theirs, whatever happens to the port
EOT_fnc_clearFerry = {
	params ["_port"];
	private _boat = _port get "boat";
	if (isNull _boat || {(crew _boat) findIf {isPlayer _x} >= 0}) exitWith {};
	deleteVehicle (_port get "pilot");
	deleteVehicle _boat;
	_port set ["boat", objNull];
	_port set ["pilot", objNull];
};

EOT_fnc_updateSailing = {
	params ["_port", "_players"];
	private _nextKind = ["EXIT", "HOP"] select ((_port get "kind") == "EXIT");
	private _boat = _port get "boat";
	if !(_port get "isAwake") exitWith {
		if (isNull _boat && {time > _port get "sailAt"}) then {
			[_port, _nextKind] call EOT_fnc_scheduleSailing;
		};
	};
	private _isLost = isNull _boat || {!alive _boat} || {!alive (_port get "pilot")};
	if ((_port get "state") in ["MOORED", "SAILING"] && {_isLost}) exitWith {
		[_port] call EOT_fnc_refundFerry;
		_port set ["state", "LOST"];
		_port set ["sailAt", time + (EOT_sailingWindow # 0)];
		// The port stays on the map, because there will be another ferry
		if (_port getOrDefault ["isHeard", false]) then {
			["FERRY", "Harbour talk", _port get "place", "The ferry was lost. Fares have been returned. Unused tickets stay good for the next trip of that kind here.", "closed"] call EOT_fnc_addLead;
		};
	};
	switch (_port get "state") do {
		case "MOORED": {
			private _robber = _players findIf {
				(_x distance _boat) < 10 && {[_x] call EOT_fnc_hasVisibleWeapon} && {[_port get "pilot", _x] call EOT_fnc_hasSightline}
			};
			if (_robber >= 0) exitWith {
				[_port, _port get "pilot", _boat] call EOT_fnc_robVessel;
				[_port get "inspector", _players # _robber, "hijacked"] call EOT_fnc_reportVehicle;
				// The boat is not the port's any more, and the next one takes its time
				_port set ["boat", objNull];
				_port set ["pilot", objNull];
				_port set ["sailAt", time + (EOT_sailingWindow # 0)];
			};
			private _isSomebodyMissing = _players findIf {
				(([_x] call EOT_fnc_playerState) get "id") in (_port get "passengers") && {!(_x in _boat)} && {(_x distance2D (_port get "shore")) < 200}
			} >= 0;
			if ([_port get "sailAt", time, _isSomebodyMissing] call EOT_fnc_shouldCastOff) then {
				[_port, _players select {_x in _boat}] call EOT_fnc_castOff;
			};
		};
		case "SAILING": {
			private _isFarOut = (_boat distance2D (_port get "mooring")) > 3500;
			if (_isFarOut && {_players findIf {_x in _boat} < 0}) then {
				[_port] call EOT_fnc_clearFerry;
				[_port, _nextKind] call EOT_fnc_scheduleSailing;
			};
		};
		default {
			if (time > (_port get "sailAt")) then {
				[_port, _nextKind] call EOT_fnc_scheduleSailing;
			};
		};
	};
};

// Reservations cost nothing until cast-off. A bribe at the desk cannot buy the onboard check.
EOT_fnc_castOff = {
	params ["_port", "_aboard"];
	if ((_port get "state") != "MOORED") exitWith {};
	private _ticketKey = [_port] call EOT_fnc_ticketKey;
	private _inspector = _port get "inspector";
	private _riders = [];
	private _needs = [["ID", "TICKET"], ["ID", "PASS", "TICKET"]] select ((_port get "kind") == "EXIT");
	{
		private _playerId = ([_x] call EOT_fnc_playerState) get "id";
		private _hasPassed = _playerId in (_port get "passengers");
		private _hasGap = _playerId in (_port get "unpaid");
		private _tickets = ([_x] call EOT_fnc_pouchOf) select {
			(_x get "kind") == "TICKET" && {(_x get "port") == _ticketKey}
		};
		if (!_hasPassed) then {
			[_port, _x] call EOT_fnc_noticeStowaway;
			_riders pushBack _x;
			continue;
		};
		private _pocket = [_x] call EOT_fnc_pocketOf;
		private _papers = [_x] call EOT_fnc_shownPapers;
		private _known = alive _inspector && {[_inspector, _x] call EOT_fnc_isFaceKnown};
		private _verdict = [_papers, _needs, _known, _hasGap, time, _ticketKey] call EOT_fnc_judgePapers;
		private _valid = (_verdict # 0) in ["PASS", "SERIAL"] && {[_x] call EOT_fnc_isDisguised};
		if (_hasGap && {_papers findIf {!([_x, time] call EOT_fnc_isSerialGood)} >= 0}) then {
			_valid = false;
		};
		private _fare = [_valid, _tickets isNotEqualTo [], _pocket get "cash", _port get "kind"] call EOT_fnc_departureFare;
		if (_fare == 0) then {
			[_x] remoteExec ["moveOut", _x];
			[_x, _port get "shore"] remoteExec ["setPosATL", _x];
			[_x, "The crew turned you back. Check your papers, disguise and fare."] call EOT_fnc_informPlayer;
			continue;
		};
		[_x, -_fare] call EOT_fnc_changeCash;
		(_port get "receipts") pushBack [_pocket, _fare];
		[_x, _tickets # 0] call EOT_fnc_takePaper;
		_riders pushBack _x;
	} forEach _aboard;

	_port set ["state", "SAILING"];
	private _boat = _port get "boat";
	private _pilot = _port get "pilot";
	private _text = format ["The ferry %1 has cast off.", _port get "place"];
	["OPS", objNull, _text, createHashMapFromArray [["isBase", true]]] call EOT_fnc_transmit;
	if ((_port get "kind") == "HOP") exitWith {
		[_port, _riders] spawn EOT_fnc_sailAlongCoast;
	};
	_pilot enableAI "MOVE";
	_boat setFuel 1;
	_pilot doMove ((_port get "mooring") getPos [6000, _port get "lane"]);
};

// The inspector only raises the alarm about somebody he can see
EOT_fnc_noticeStowaway = {
	params ["_port", "_player"];
	private _inspector = _port get "inspector";
	if (!alive _inspector || {!([_inspector, _player] call EOT_fnc_hasSightline)}) exitWith {};
	[_player, _inspector, "You there! You are not on my list!", true] call EOT_fnc_sayToPlayer;
	[_inspector, _player, "with a stowaway"] call EOT_fnc_reportVehicle;
};

// Nothing happens on the way, so it is cut short like the ride to a jailhouse
EOT_fnc_sailAlongCoast = {
	params ["_port", "_aboard"];
	private _destination = EOT_ports getOrDefault [_port get "destination", _port];
	{
		[_x, "EOT_fnc_playCut", [format ["Some time later, at the port %1", _destination get "place"]]] call EOT_fnc_sendToPlayer;
	} forEach _aboard;
	sleep 2;
	private _boat = _port get "boat";
	if (!alive _boat || {!alive (_port get "pilot")}) exitWith {};
	{
		if !(_x in _boat) then {
			continue;
		};
		[_x] remoteExec ["moveOut", _x];
		[_x, (_destination get "shore") getPos [3 + 2 * _forEachIndex, 90 * _forEachIndex]] remoteExec ["setPosATL", _x];
	} forEach _aboard;
	sleep 1;
	[_port] call EOT_fnc_clearFerry;
	[_port, "EXIT"] call EOT_fnc_scheduleSailing;
};

// --- Timetable and tickets ---
EOT_fnc_listSailings = {
	(values EOT_ports) apply {
		private _minutes = ceil (((_x get "sailAt") - time) / 60) max 0;
		private _when = [format ["in about %1 minutes", _minutes], "does not sail at the moment"] select ((_x get "state") in ["LOST", "OVER"]);
		if ((_x get "state") == "SAILING") then {
			_when = "has just left";
		};
		format ["Port %1: %2, %3.", _x get "place", [_x] call EOT_fnc_describeSailing, _when]
	}
};

EOT_fnc_viewTimetable = {
	params ["_player", "_service"];
	private _port = _service get "port";
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _price = EOT_farePrices get (_port get "kind");
	private _isSailing = (_port get "state") == "MOORED";
	private _lines = (call EOT_fnc_listSailings) + ["Off the island you need an identity card, a travel pass and a ticket. Along the coast a card and a ticket will do."];
	private _key = [_port] call EOT_fnc_ticketKey;
	private _reserved = ([_player] call EOT_fnc_pouchOf) findIf {(_x get "kind") == "TICKET" && {(_x get "port") == _key}} >= 0;
	_lines pushBack format ["Pay %1 euros on departure. Keep the fare in your wallet.", _price];
	private _rows = [["TICKET", format ["Reserve: %1", [_port] call EOT_fnc_describeSailing], ["", "reserved"] select _reserved, _isSailing && {!_reserved} && {_cash >= _price}]];
	["Ferries", _lines, _rows]
};

EOT_fnc_useTimetable = {
	params ["_player", "_service", "_row"];
	if (_row != "TICKET") exitWith {};
	private _port = _service get "port";
	private _details = createHashMapFromArray [["port", [_port] call EOT_fnc_ticketKey]];
	[_player, ["TICKET", format ["%1, port %2", [_port] call EOT_fnc_describeSailing, _port get "place"], "legit", "", _details] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
};

// --- The line and the desk ---
EOT_fnc_fillLine = {
	params ["_port"];
	((_port get "plan") # 0) params ["_position", "_stand"];
	private _direction = _position getDir _stand;
	private _line = [];
	for "_number" from 1 to (2 + floor random 3) do {
		private _civilian = [_stand getPos [1.3 * _number, _direction], _direction + 180] call EOT_fnc_createCivilian;
		_line pushBack _civilian;
	};
	_port set ["line", _line];
	_port set ["lineMovesAt", time + (EOT_lineTime call EOT_fnc_randomBetween)];
};

// Once a second at every port that is awake
EOT_fnc_updateLines = {
	{
		if ((_y get "line") isNotEqualTo [] && {alive (_y get "inspector")}) then {
			[_y] call EOT_fnc_updateLine;
		};
	} forEach EOT_roadLines;
	{
		if (_y get "isAwake" && {(_y get "line") isNotEqualTo []}) then {
			[_y] call EOT_fnc_updateLine;
		};
	} forEach EOT_ports;
};

EOT_fnc_updateLine = {
	params ["_port"];
	private _inspector = _port get "inspector";
	if (!alive _inspector || {(_port get "line") findIf {_x isEqualType ""} < 0 && {(call A3E_fnc_GetPlayers) findIf {(_x distance _inspector) < 35} < 0}}) exitWith {};
	private _line = (_port get "line") select {
		if (_x isEqualType objNull) then {
			alive _x && {!(_x getVariable ["A3E_IsScared", false])}
		} else {
			private _player = [_x] call EOT_fnc_playerById;
			// Stepping out of the line is free
			!isNull _player && {(_player distance2D (_port get "shore")) < 60} && {(_player distance (_port get "inspector")) < 15}
		}
	};
	if (count _line < count (_port get "line")) then {
		_port set ["lineMovesAt", time + (EOT_lineTime call EOT_fnc_randomBetween)];
	};
	_port set ["line", _line];
	private _first = _line param [0, ""];
	if (time < (_port get "lineMovesAt") || {_first isEqualType ""}) exitWith {};
	// A traveller is through, or is sent away. Both can be watched from behind
	private _isTurnedAway = random 1 < 0.2;
	{
		private _isNear = (_x distance _inspector) < 20;
		if (_isNear) then {
			[_x, _inspector, ["Next!", "No pass. Go home."] select _isTurnedAway] call EOT_fnc_sayToPlayer;
		};
	} forEach (call A3E_fnc_GetPlayers);
	_port set ["line", [_line, _first] call EOT_fnc_leaveLine];
	_port set ["lineMovesAt", time + (EOT_lineTime call EOT_fnc_randomBetween)];
	_first enableAI "MOVE";
	_first doMove ((getPosATL _first) getPos [60, random 360]);
	(_port get "objects") pushBack _first;
};

EOT_fnc_viewInspector = {
	params ["_player", "_service"];
	private _port = _service get "port";
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _line = _port get "line";
	private _place = _line find _playerId;
	private _checkpoint = _port getOrDefault ["isCheckpoint", false];
	private _isSailing = _checkpoint || {(_port get "state") == "MOORED"};
	private _lines = ["Wait your turn. Have your identity card ready."];
	if (!_checkpoint) then {
		_lines = [format ["%1, in about %2 minutes.", [_port] call EOT_fnc_describeSailing, ceil (((_port get "sailAt") - time) / 60) max 0]];
	};
	private _rows = [];
	switch (true) do {
		case (!_isSailing): {
			_lines = ["No boat at the moment."];
		};
		case (_playerId in (_port getOrDefault ["passengers", []])): {
			_lines pushBack "You are on the list. Go aboard.";
			_rows pushBack ["BOARD", "Go aboard", "", true];
		};
		case (_place == 0): {
			_lines pushBack "Papers, please.";
			_rows pushBack ["PRESENT", "Show your papers", "", count (([_player] call EOT_fnc_playerState) get "serialCheck") == 0];
			_rows append ([_player, _port get "inspector"] call EOT_fnc_officerRows);
			if (!_checkpoint) then {
				_rows pushBack ["BRIBE", "Slip him some money", "", true];
			};
			_rows pushBack ["LEAVE", "Step out of the line", "", true];
		};
		case (_place > 0): {
			_lines pushBack format ["%1 before you.", _place];
			_rows pushBack ["PUSH", "Push in", "", true];
			_rows pushBack ["LEAVE", "Step out of the line", "", true];
		};
		default {
			_lines pushBack format ["%1 people are waiting.", count _line];
			_rows pushBack ["JOIN", "Get in line", "", true];
			_rows pushBack ["PUSH", "Push in", "", _line isNotEqualTo []];
		};
	};
	[["Inspector", "Checkpoint"] select _checkpoint, _lines, _rows]
};

EOT_fnc_useInspector = {
	params ["_player", "_service", "_row"];
	private _port = _service get "port";
	private _inspector = _port get "inspector";
	private _state = [_player] call EOT_fnc_playerState;
	private _playerId = _state get "id";
	if ((_row select [0, 4]) == "TIP:") exitWith {
		[_player, _inspector, _row] call EOT_fnc_askOfficer;
	};
	switch (_row) do {
		case "JOIN": {
			(_port get "line") pushBackUnique _playerId;
		};
		case "LEAVE": {
			_port set ["line", [_port get "line", _playerId] call EOT_fnc_leaveLine];
		};
		case "PUSH": {
			private _count = (_state getOrDefault ["timesPushed", 0]) + 1;
			_state set ["timesPushed", _count];
			_port set ["line", [_port get "line", _playerId] call EOT_fnc_pushIn];
			if (_count > 1 || {(["covertCiv", getPosATL _inspector, side group _inspector] call EOT_fnc_adaptationLevel) > 0}) then {
				[_inspector, _player] call EOT_fnc_startChallenge;
			} else {
				[_player, _inspector, "Hey! There is a line here. Don't try that again."] call EOT_fnc_sayToPlayer;
			};
		};
		case "PRESENT": {
			if (_port getOrDefault ["isCheckpoint", false]) then {
				if (!(_inspector getVariable ["EOT_isHeld", false]) && {count (_state get "challenge") == 0} && {[_inspector, _player] call EOT_fnc_hasSightline}) then {
					_port set ["line", [_port get "line", _playerId] call EOT_fnc_leaveLine];
					[_inspector, true] call EOT_fnc_holdGuard;
					[_player, _inspector] call EOT_fnc_startIdCheck;
				};
			} else {
				[_player, _port] call EOT_fnc_inspectPassenger;
			};
		};
		case "BRIBE": {
			// It gets him past this desk. Nobody has written him on the list
			switch ([_player, _inspector, "MAJOR", [_inspector, _player] call EOT_fnc_isFaceKnown] call EOT_fnc_offerBribe) do {
				case "TAKEN": {
					[_player, _port, true] call EOT_fnc_letAboard;
				};
				case "REPORTED": {
					[_inspector, _player] call EOT_fnc_startChallenge;
				};
			};
		};
		case "BOARD": {
			[_player, _port get "boat"] remoteExec ["moveInCargo", _player];
		};
	};
};

EOT_fnc_inspectPassenger = {
	params ["_player", "_port", ["_searched", false]];
	private _inspector = _port get "inspector";
	private _position = getPosATL _player;
	private _isAlert = [_position, "covertCiv", side group _inspector] call EOT_fnc_isPostAlert
		|| {(["covertCiv", _position, side group _inspector] call EOT_fnc_adaptationLevel) > 0}
		|| {(["contactHeat", _position, side group _inspector] call EOT_fnc_adaptationLevel) > 0};
	private _isSearching = [_player, _inspector] call EOT_fnc_needsPatDown;
	private _isKnown = [_inspector, _player] call EOT_fnc_isFaceKnown || {!([_player] call EOT_fnc_isDisguised)};
	// On alert he also searches people
	if (!_isKnown && _isSearching && !_searched) exitWith {
		[_player, _inspector, "Step beside me. Hold still for a search."] call EOT_fnc_sayToPlayer;
		[_player, "Stand for a search", "search", EOT_patDownTime, _inspector, {
			params ["_player", "_task", "_share"];
			private _port = _task get "port";
			private _inspector = _task get "anchor";
			if (_share < 1 || {!alive _inspector} || {!([_player, _task] call EOT_fnc_isTaskPossible)}) exitWith {};
			if !([_inspector distance _player, [_inspector, _player] call EOT_fnc_hasSightline] call EOT_fnc_canSearchHere) exitWith {};
			if ((_port get "state") != "MOORED" || {((_port get "line") param [0, ""]) isNotEqualTo getPlayerUID _player}) exitWith {};
			[_player, _port, true] call EOT_fnc_inspectPassenger;
		}, createHashMapFromArray [["port", _port], ["reach", EOT_patDownReach], ["patDown", true]]] call EOT_fnc_offerTask;
	};
	if (!_isKnown && _isSearching && {([_player] call EOT_fnc_findContraband) isNotEqualTo []}) exitWith {
		[_player, _inspector, "What is this? Hands up!", true] call EOT_fnc_sayToPlayer;
		[_inspector, _player] call EOT_fnc_startChallenge;
	};
	private _needs = [["ID", "TICKET"], ["ID", "PASS", "TICKET"]] select ((_port get "kind") == "EXIT");
	private _papers = [_player] call EOT_fnc_shownPapers;
	([_papers, _needs, _isKnown, _isAlert, time, [_port] call EOT_fnc_ticketKey] call EOT_fnc_judgePapers) params ["_verdict", "_detail"];
	switch (_verdict) do {
		case "PASS": {
			[_player, _port] call EOT_fnc_letAboard;
		};
		case "MISSING": {
			[_player, _inspector, format ["%1? No? Then you don't sail.", EOT_paperNames get _detail]] call EOT_fnc_sayToPlayer;
		};
		case "SERIAL": {
			[_player, _inspector, "One moment. I have to ask for this number."] call EOT_fnc_sayToPlayer;
			([_player] call EOT_fnc_playerState) set ["portAtDesk", _port];
			[_inspector, _player, _papers # (_papers findIf {(_x get "kind") == "ID"}), {
				params ["_player", "_isGood"];
				private _port = ([_player] call EOT_fnc_playerState) get "portAtDesk";
				if ((_port get "state") != "MOORED" || {((_port get "line") param [0, ""]) isNotEqualTo getPlayerUID _player} || {!alive (_port get "inspector")} || {(_player distance (_port get "inspector")) > EOT_serviceReach}) exitWith {};
				if (_isGood) then {
					[_player, _port] call EOT_fnc_letAboard;
				} else {
					[_port get "inspector", _player] call EOT_fnc_startChallenge;
				};
			}] call EOT_fnc_askSerial;
		};
		default {
			[_inspector, _player] call EOT_fnc_startChallenge;
		};
	};
};

EOT_fnc_letAboard = {
	params ["_player", "_port", ["_hasGap", false]];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	(_port get "passengers") pushBackUnique _playerId;
	if (_hasGap) then {
		(_port get "unpaid") pushBackUnique _playerId;
	};
	_port set ["line", [_port get "line", _playerId] call EOT_fnc_leaveLine];
	[_player, _port get "inspector", "In order. Go aboard."] call EOT_fnc_sayToPlayer;
};
