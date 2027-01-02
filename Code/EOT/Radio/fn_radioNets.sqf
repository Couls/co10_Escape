/* The radio of the army, how far it reaches, and how it changes its channel. Server only.
   Everybody speaks on one channel, so whoever listens hears all of it. The three nets only say how a call
   travels: LOCAL from man to man, for a few kilometres and without a mast, SECTOR and OPS through the masts of the
   communications centres. */

EOT_fnc_createNets = {
	private _channel = 10 + floor random 80;
	private _nets = createHashMap;
	{
		_nets set [_x, createHashMapFromArray [
			["id", _x],
			["name", "Army net"],
			["channel", _channel],
			["lastShiftAt", -1e6],
			["shiftAt", -1],
			["nextChannel", -1],
			["warnings", 0]
		]];
	} forEach ["LOCAL", "SECTOR", "OPS"];
	_nets
};

// The one that everybody uses now
EOT_fnc_armyChannel = {
	((EOT_radio get "nets") get "SECTOR") get "channel"
};

// The mast closest to a position, intact or not, or an empty map before there are any
EOT_fnc_findMast = {
	params ["_position"];
	private _closestMast = createHashMap;
	private _closestDistance = 1e9;
	{
		private _distance = (_x get "position") distance2D _position;
		if (_distance < _closestDistance) then {
			_closestDistance = _distance;
			_closestMast = _x;
		};
	} forEach (EOT_radio get "masts");
	_closestMast
};

EOT_fnc_isSectorDegraded = {
	params ["_position"];
	private _mast = [_position] call EOT_fnc_findMast;
	!(_mast getOrDefault ["isIntact", true])
};

EOT_fnc_hasUplink = {
	params ["_netId", "_position"];
	if (_netId == "LOCAL") exitWith {
		true
	};
	private _mast = [_position] call EOT_fnc_findMast;
	(_mast getOrDefault ["isIntact", true]) || {((_mast get "position") distance2D _position) > EOT_blindRadius}
};

// Somebody blew up a mast. Its sector goes weak at once, and the nets that used it change channel later
EOT_fnc_loseMast = {
	params ["_mast"];
	if !(_mast get "isIntact") exitWith {};
	_mast set ["isIntact", false];
	[] spawn {
		sleep ([240, 360] call EOT_fnc_randomBetween);
		[false] call EOT_fnc_requestShift;
	};
};

// "in Kavala", "north of Kavala", or a grid where there is no name near
EOT_fnc_describePlace = {
	params ["_position"];
	private _types = ["NameCityCapital", "NameCity", "NameVillage", "NameLocal", "Airport", "NameMarine"];
	private _named = (nearestLocations [_position, _types, 2000]) select {
		text _x != ""
	};
	if (_named isEqualTo []) exitWith {
		"at grid " + mapGridPosition _position
	};
	private _location = _named # 0;
	private _distance = (locationPosition _location) distance2D _position;
	if (_distance < 300) exitWith {
		"in " + text _location
	};
	private _direction = [(locationPosition _location) getDir _position] call EOT_fnc_compassName;
	format ["%1 of %2", _direction, text _location]
};

// Posts and patrols have a name on the radio, and it is always the same for the same one
EOT_fnc_callsignOfPost = {
	params ["_postId"];
	private _sum = 0;
	{
		_sum = (_sum * 31 + _x) mod 10007;
	} forEach (toArray _postId);
	format ["%1-%2", ["Alpha", "Bravo", "Delta", "Echo", "Foxtrot", "Kilo", "Lima", "Sierra", "Tango", "Victor"] select (_sum mod 10), 1 + floor (_sum / 10) mod 9]
};

EOT_fnc_callsignOf = {
	params ["_guard"];
	[[_guard] call EOT_fnc_postOf] call EOT_fnc_callsignOfPost
};

// Reusing a number would wake up every old radio left in a body or a locker.
EOT_fnc_nextArmyChannel = {
	params ["_usedChannels"];
	private _available = [];
	for "_channel" from 10 to (89 max (10 + count _usedChannels)) do {
		if !(_channel in _usedChannels) then {
			_available pushBack _channel;
		};
	};
	selectRandom _available
};

EOT_fnc_requestShift = {
	params ["_isCompromised"];
	// The masts carry the warning, so this net keeps the time for all of them
	private _net = (EOT_radio get "nets") get "SECTOR";
	private _isShifting = (_net get "shiftAt") > 0;
	if (_isShifting || {!([time, _net get "lastShiftAt", _isCompromised] call EOT_fnc_mayShift)}) exitWith {
		false
	};
	private _usedChannels = _net getOrDefault ["usedChannels", [], true];
	_usedChannels pushBackUnique (_net get "channel");
	_net set ["nextChannel", [_usedChannels] call EOT_fnc_nextArmyChannel];
	_net set ["warnings", 0];
	_net set ["shiftAt", time + EOT_shiftWarning];
	true
};

// Warns twice on the old channel, and then everybody changes it together
EOT_fnc_updateNets = {
	private _net = (EOT_radio get "nets") get "SECTOR";
	private _shiftAt = _net get "shiftAt";
	if (_shiftAt <= 0) exitWith {};
	private _warningsDue = [1, 2] select (time >= _shiftAt - EOT_shiftWarning / 2);
	if ((_net get "warnings") < _warningsDue) then {
		_net set ["warnings", _warningsDue];
		[_net] call EOT_fnc_sendShiftWarning;
	};
	if (time < _shiftAt) exitWith {};
	[EOT_radio get "nets", values EOT_players, _net get "nextChannel"] call EOT_fnc_changeChannel;
	_net set ["lastShiftAt", time];
	_net set ["shiftAt", -1];
	EOT_radio set ["spoofs", createHashMap];
};

// The radios of the players stay where they are, and hear nothing there any more
EOT_fnc_changeChannel = {
	params ["_nets", "_playerStates", "_newChannel"];
	private _oldChannel = (_nets get "SECTOR") get "channel";
	{
		_x set ["channel", _newChannel];
	} forEach (values _nets);
	{
		_x set ["knownChannels", (_x get "knownChannels") - [_oldChannel, _newChannel]];
		_x deleteAt "callback";
	} forEach _playerStates;
};

// The warning travels on a compromised channel. Never read out the replacement there.
EOT_fnc_sendShiftWarning = {
	params ["_net"];
	private _callIndex = (EOT_radio get "callIndex") + 1;
	EOT_radio set ["callIndex", _callIndex];
	private _warning = createHashMapFromArray [
		["net", _net get "id"],
		["speaker", objNull],
		["text", "All stations, this channel is compromised. Stand by for the change."]
	];
	[_warning, _callIndex] call EOT_fnc_deliverIntercept;
};

/* Gives a message to everybody who can hear it. The bearing is worked out here and sent as a word,
   so that no client ever learns where the speaker stands. */
EOT_fnc_deliverIntercept = {
	params ["_transmission", "_callIndex"];
	private _netId = _transmission get "net";
	private _net = (EOT_radio get "nets") get _netId;
	private _speakerPosition = [_transmission] call EOT_fnc_speakerPosition;
	private _players = call A3E_fnc_GetPlayers;
	// Reports begin with the name of the post. Calls in a fight are too short for that
	private _spokenText = _transmission get "text";
	private _speaker = _transmission get "speaker";
	private _isPost = !isNull _speaker && {!isPlayer _speaker} && {side group _speaker != civilian};
	if (_isPost && {!(_transmission getOrDefault ["isShout", false])}) then {
		_spokenText = format ["%1: %2", [_speaker] call EOT_fnc_callsignOf, _spokenText];
	};
	private _reached = [];
	{
		private _listener = _x;
		private _isListening = false;
		private _state = createHashMap;
		if ([_listener] call EOT_fnc_hasRadio) then {
			_state = [_listener] call EOT_fnc_prepareReceiver;
			_isListening = (_state get "channel") == (_net get "channel") && {(_state get "radioMode") != "OFF"};
		};
		if (_isListening) then {
			private _bars = [_listener, _netId, _speakerPosition] call EOT_fnc_measureSignal;
			private _hasFinder = "ItemGPS" in assignedItems _listener || {[_listener] call EOT_fnc_hasVehicleRadio};
			private _message = [_spokenText, _callIndex, _bars, _listener getDir _speakerPosition, _hasFinder] call EOT_fnc_projectMessage;
			_message params ["_text", "_origin", "_readability"];
			if (_readability != "NONE") then {
				private _packet = [_callIndex, _net get "name", _net get "channel", _text, _bars, _origin, _state get "radioMode", _transmission getOrDefault ["isShout", false]];
				[_listener, "EOT_fnc_receiveIntercept", _packet] call EOT_fnc_sendToPlayer;
				_reached pushBack _listener;
				if ("spoof" in _transmission && {((_transmission get "spoof") get "speaker") == _listener}) then {
					_transmission set ["questionHeard", true];
				};
				if (_readability == "CLEAR") then {
					[_state, _transmission] call EOT_fnc_learnCallsign;
				};
				if (_readability == "CLEAR" && {"onHeard" in _transmission}) then {
					[_transmission] call (_transmission get "onHeard");
				};
				if ((_state get "radioMode") == "SPEAKER") then {
					[_listener, _packet, _players, _reached] call EOT_fnc_playOnSpeaker;
				};
			};
		};
	} forEach _players;
};

// A speaker reaches teammates without a radio, each of them once, and guards who are close enough
EOT_fnc_playOnSpeaker = {
	params ["_listener", "_packet", "_players", "_reached"];
	private _sharedPacket = +_packet;
	_sharedPacket set [6, "OVERHEARD"];
	{
		private _canOverhear = !(_x in _reached) && {(_x distance _listener) <= EOT_speakerTeamRange} && {!([_x] call EOT_fnc_hasRadio)};
		if (_canOverhear) then {
			_reached pushBack _x;
			[_x, "EOT_fnc_receiveIntercept", _sharedPacket] call EOT_fnc_sendToPlayer;
		};
	} forEach _players;
	private _guards = [_listener, EOT_speakerGuardRange] call EOT_fnc_findGuards;
	if (_guards isNotEqualTo []) then {
		[_listener, EOT_suspicionLimit] call EOT_fnc_addSuspicion;
	};
};

EOT_fnc_measureSignal = {
	params ["_listener", "_netId", "_speakerPosition"];
	private _distance = _listener distance2D _speakerPosition;
	if (_netId == "LOCAL") exitWith {
		[_distance, EOT_localRange] call EOT_fnc_signalBars
	};
	{
		if (_x get "isIntact") then {
			_distance = _distance min (_listener distance2D (_x get "position"));
		};
	} forEach (EOT_radio get "masts");
	[_distance, EOT_uplinkRange, [getPosATL _listener] call EOT_fnc_isSectorDegraded] call EOT_fnc_signalBars
};
