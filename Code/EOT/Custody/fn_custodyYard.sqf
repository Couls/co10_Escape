/* Life in a jailhouse: a prisoner is booked, questioned, and on quiet days sent out into the yard, where the
   cuffs come off and other prisoners sit around. Some of them help, and one of them may talk to the guards.
   A guard whose back is turned can be knocked out. Server only, except where marked. */

// --- Rules without side effects ---
EOT_fnc_mayUseYard = {
	params ["_isDay", "_isAlert", "_isStrict"];
	_isDay && {!_isAlert} && {!_isStrict}
};

EOT_fnc_yardHours = {
	params ["_level", "_now", "_sunset"];
	_level == 0 || {_level == 1 && {_now < _sunset - EOT_yardEarlyClose}}
};

EOT_fnc_hasYardTool = {
	params ["_level", "_willing"];
	_level == 0 && {_willing}
};

EOT_fnc_yardOpen = {
	params ["_jail", "_custody"];
	private _position = _jail get "position";
	private _side = _custody getOrDefault ["arrestingSide", A3E_VAR_Side_Ind];
	private _level = ["jailhouse", _position, _side] call EOT_fnc_adaptationLevel;
	private _sunset = (date call BIS_fnc_sunriseSunsetTime) # 1;
	[_level, dayTime, _sunset] call EOT_fnc_yardHours
	&& {[[] call EOT_fnc_isDaylight, [_position, "jailhouse", _side] call EOT_fnc_isPostAlert, _custody getOrDefault ["isStrict", false]] call EOT_fnc_mayUseYard}
};

EOT_fnc_canQuestion = {
	params ["_player", "_custody"];
	private _jail = _custody get "jail";
	!(_jail getOrDefault ["handingOver", false])
	&& {[_custody get "guard", _player] call EOT_fnc_isGuardPresent}
	&& {!([_player] call EOT_fnc_isFightNear)}
};

// Lying only matters when they know better
EOT_fnc_judgeStory = {
	params ["_answer", "_hasFact"];
	["HOLDS", "CAUGHT"] select (_answer == "DENY" && _hasFact)
};

/* The fence around a yard: [[what, length, metres right, metres ahead, direction], ...] seen from its middle.
   Gaps are smaller than a man. Lengths are those that the camps of co10 use for the same pieces */
EOT_fnc_layFence = {
	private _half = EOT_yardHalf;
	private _quarter = _half / 2;
	[
		["WIRE", _half, -_quarter, _half, 0],
		["WIRE", _half, _quarter, _half, 0],
		["WIRE", _half, _half, _quarter, 90],
		["WIRE", _half, _half, -_quarter, 90],
		["WIRE", _half, _quarter, -_half, 180],
		["WIRE", _half, -_quarter, -_half, 180],
		["WIRE", _half, -_half, -_quarter, 270],
		// The stock gate has an open centre in GEOM even with both door actions disabled.
		["LEAF", _half, 0.35 - _half, _quarter, 270],
		["GATE", 10, -_half, 2.5, 270]
	]
};

EOT_fnc_isInYard = {
	params ["_position", "_centre", "_direction"];
	private _offsetX = (_position # 0) - (_centre # 0);
	private _offsetY = (_position # 1) - (_centre # 1);
	private _right = _offsetX * cos _direction - _offsetY * sin _direction;
	private _ahead = _offsetX * sin _direction + _offsetY * cos _direction;
	// One metre more than the wire, or leaning on it would count as leaving
	abs _right < EOT_yardHalf + 1 && {abs _ahead < EOT_yardHalf + 1}
};

// --- The stay ---
// Once a second for everybody in a jailhouse. Returns true while the guards are busy with him
EOT_fnc_updateStay = {
	params ["_player", "_custody"];
	// Somebody who is cuffed by the roadside has not been booked anywhere
	if !("jailedAt" in _custody) exitWith {
		false
	};
	private _guard = _custody get "guard";
	private _isWatched = [_player, _custody] call EOT_fnc_canQuestion;
	// Without a guard who looks at him the booking and the questions wait
	if (!_isWatched) exitWith {
		_custody deleteAt "yardSearchAt";
		if !("pausedAt" in _custody) then {
			_custody set ["pausedAt", time];
		};
		false
	};
	if ("pausedAt" in _custody) then {
		private _duration = time - (_custody deleteAt "pausedAt");
		if ((_custody getOrDefault ["beat", 0]) in [1, 2, 3]) then {
			_custody set ["beatUntil", (_custody get "beatUntil") + _duration];
			[_player, [_player, "QUESTIONS"] call EOT_fnc_personalService] call EOT_fnc_sendView;
		};
	};
	private _booked = _custody getOrDefault ["booked", 0];
	if (_booked < EOT_bookingTime) exitWith {
		if (_booked == 0) then {
			[_player, _guard, "Stand there. Name, and everything out of your pockets."] call EOT_fnc_sayToPlayer;
		};
		_custody set ["booked", _booked + 1];
		if (_booked + 1 >= EOT_bookingTime) then {
			[_custody get "jail", _player] call EOT_fnc_writeLog;
			[_player, _custody] call EOT_fnc_askNext;
		};
		true
	};
	if ((_custody getOrDefault ["beat", 0]) in [1, 2, 3]) exitWith {
		if (time > (_custody get "beatUntil")) then {
			[_player, _custody, "SILENT"] call EOT_fnc_answerQuestion;
		};
		true
	};
	private _jail = _custody get "jail";
	private _mayGoOut = [_jail, _custody] call EOT_fnc_yardOpen;
	if (_mayGoOut && {([_jail] call EOT_fnc_yardOf) isNotEqualTo []}) exitWith {
		private _side = _custody getOrDefault ["arrestingSide", A3E_VAR_Side_Ind];
		private _search = (["jailhouse", _jail get "position", _side] call EOT_fnc_adaptationLevel) > 0;
		if (_search && {(_guard distance _player) > EOT_patDownReach}) exitWith {
			if !(_custody getOrDefault ["askedToApproach", false]) then {
				_custody set ["askedToApproach", true];
				[_player, _guard, "Come within arm's reach for a search before yard time."] call EOT_fnc_sayToPlayer;
			};
			_custody deleteAt "yardSearchAt";
			false
		};
		if (_search && {!("yardSearchAt" in _custody)}) exitWith {
			_custody deleteAt "askedToApproach";
			[_player, _guard, "Hold still. A quick search before yard time."] call EOT_fnc_sayToPlayer;
			_custody set ["yardSearchAt", time];
			[_player, _guard, _custody, "YARD"] call EOT_fnc_animatePatDown;
			true
		};
		if (_search && {time < (_custody get "yardSearchAt") + EOT_patDownTime}) exitWith {
			true
		};
		_custody deleteAt "yardSearchAt";
		if (_search && {([_player] call EOT_fnc_findContraband) isNotEqualTo []}) exitWith {
			_custody set ["isStrict", true];
			[_player, _guard, "Where did you get that? Back inside."] call EOT_fnc_sayToPlayer;
			true
		};
		[_player, _custody] call EOT_fnc_goToYard;
		true
	};
	false
};

EOT_fnc_isDaylight = {
	(date call BIS_fnc_sunriseSunsetTime) params ["_sunrise", "_sunset"];
	dayTime > _sunrise && {dayTime < _sunset}
};

// --- Questions ---
EOT_fnc_askNext = {
	params ["_player", "_custody"];
	private _beat = (_custody getOrDefault ["beat", 0]) + 1;
	_custody set ["beat", _beat];
	if (_beat > 3) exitWith {};
	_custody set ["beatUntil", time + EOT_questionTime];
	[_player, [_player, "QUESTIONS"] call EOT_fnc_personalService] call EOT_fnc_sendView;
};

EOT_fnc_viewQuestions = {
	params ["_player"];
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	private _silence = ["SILENT", "Say nothing", "", true];
	switch (_custody getOrDefault ["beat", 0]) do {
		case 1: {
			["Questions", ["We have your papers here. Is that you?"], [["NAME", "That's me. They are genuine.", "", true], _silence]]
		};
		case 2: {
			["Questions", ["There was trouble in this area. What do you know about it?"], [["DENY", "Nothing. I was never near it.", "", true], ["ADMIT", "I was passing through and saw some of it.", "", true], _silence]]
		};
		case 3: {
			private _contacts = (values EOT_contacts) select {
				_x get "isRumoured" && {(_x get "state") != "BURNED"}
			};
			["Questions", ["Somebody helps you people. Give us a name, and we make it easier for you."], [["BETRAY", "Give them a name", ["you know nobody", ""] select (_contacts isNotEqualTo []), _contacts isNotEqualTo []], _silence]]
		};
		default {[]};
	}
};

EOT_fnc_useQuestions = {
	params ["_player", "", "_row"];
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	if !([_player, _custody] call EOT_fnc_canQuestion) exitWith {};
	[_player, _custody, _row] call EOT_fnc_answerQuestion;
};

// What they know is what was reported, and nothing else
EOT_fnc_answerQuestion = {
	params ["_player", "_custody", "_answer"];
	private _guard = _custody get "guard";
	private _jail = _custody get "jail";
	private _reply = "Have it your way.";
	switch (_custody get "beat") do {
		case 1: {
			if (_answer == "NAME" && {[_player, _custody] call EOT_fnc_arePapersClean}) exitWith {
				_custody set ["isCleared", true];
				_reply = "The registry knows that number. Strange.";
			};
			if (_answer == "NAME") then {
				_reply = "The registry has never heard of you.";
			};
		};
		case 2: {
			private _headquarters = [side group _guard] call EOT_fnc_headquartersOf;
			private _hasFact = [_headquarters, _custody get "look", _jail get "position", time] call EOT_fnc_isLookWanted || {(_custody get "reason") in EOT_provenReasons};
			if (([_answer, _hasFact] call EOT_fnc_judgeStory) == "CAUGHT") then {
				_custody set ["isStrict", true];
				_custody set ["isCleared", false];
				_reply = "You were seen there. No yard for liars.";
			} else {
				if (_hasFact) then {
					_custody set ["isCleared", false];
				};
			};
		};
		case 3: {
			if (_answer == "BETRAY") then {
				private _known = (values EOT_contacts) select {
					_x get "isRumoured" && {(_x get "state") != "BURNED"}
				};
				[selectRandom _known] call EOT_fnc_worsenContact;
				_custody set ["isStrict", false];
				_reply = "You see? That was not so hard.";
			};
		};
	};
	[_player, _guard, _reply] call EOT_fnc_sayToPlayer;
	[_player, _custody] call EOT_fnc_askNext;
	if ((_custody get "beat") <= 3) exitWith {};
	[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
	// Nothing against him, and good papers: they have to let him go. His things are still in the locker
	if (_custody getOrDefault ["isCleared", false]) then {
		[_player, _guard, "There is nothing against you. Take your things and get out.", false] call EOT_fnc_sayToPlayer;
		[[_guard] call EOT_fnc_postOf, ([_player] call EOT_fnc_playerState) get "id", time] call EOT_fnc_clearAtPost;
		[_player] call EOT_fnc_endCustody;
	};
};

EOT_fnc_arePapersClean = {
	params ["_player", "_custody"];
	private _envelopes = ((_custody get "jail") get "evidence") select {
		(_x get "owner") == name _player
	};
	_envelopes findIf {
		private _cards = (_x get "pouch") select {(_x get "kind") == "ID"};
		count _cards == 1 && {[_cards # 0, time] call EOT_fnc_isSerialGood} && {([_cards # 0, time] call EOT_fnc_paperTells) isEqualTo []}
	} >= 0
};

// --- The yard ---
// The middle of the yard near the building, or [] where there is no room. Its direction is in "yardDirection"
EOT_fnc_yardOf = {
	params ["_jail"];
	if !("yard" in _jail) then {
		([_jail get "position"] call EOT_fnc_findYard) params ["_yard", "_direction"];
		_jail set ["yard", _yard];
		_jail set ["yardDirection", _direction];
		if (_yard isEqualTo []) then {
			diag_log format ["Escape 2.0: no room for a yard at %1. Prisoners stay in the cell.", _jail get "position"];
		};
	};
	_jail get "yard"
};

/* Level ground for the whole fence, without roads, water, houses and walls. Trees and bushes are no
   obstacle, because they are cleared. Returns [position, direction], or [[], 0] */
EOT_fnc_findYard = {
	params ["_centre"];
	private _radius = EOT_yardHalf * 1.42;
	private _roads = [_centre, 150] call EOT_fnc_readRoads;
	private _found = [[], 0];
	{
		private _maximumSlope = _x;
		for "_distance" from (_radius + 8) to 110 step 6 do {
			for "_bearing" from 0 to 345 step 15 do {
				private _candidate = _centre getPos [_distance, _bearing];
				private _isUsable = [_candidate, _radius, _roads] call EOT_fnc_isClearOfRoads
					&& {[_candidate, _radius, _maximumSlope] call EOT_fnc_isYardGround};
				if (_isUsable) exitWith {
					_found = [_candidate, _bearing];
				};
			};
			if ((_found # 0) isNotEqualTo []) exitWith {};
		};
		if ((_found # 0) isNotEqualTo []) exitWith {};
	} forEach EOT_yardSlope;
	_found
};

EOT_fnc_isYardGround = {
	params ["_position", "_radius", "_maximumDifference"];
	private _points = [_position] + ([0, 45, 90, 135, 180, 225, 270, 315] apply {_position getPos [_radius, _x]});
	if (_points findIf {surfaceIsWater _x} >= 0) exitWith {
		false
	};
	private _heights = _points apply {getTerrainHeightASL _x};
	if ((selectMax _heights) - (selectMin _heights) > _maximumDifference) exitWith {
		false
	};
	private _walls = nearestTerrainObjects [_position, ["WALL", "FENCE", "POWER LINES", "RUIN", "STACK"], _radius + 1, false, true];
	private _buildings = (_position nearObjects ["Building", 45]) + (_position nearObjects ["ReammoBox_F", _radius + 1]);
	_walls isEqualTo [] && {_buildings findIf {[_x, _position, _radius] call EOT_fnc_isInFootprint} < 0}
};

EOT_fnc_isPersonInYard = {
	params ["_person", "_jail"];
	[getPosATL _person, [_jail] call EOT_fnc_yardOf, _jail get "yardDirection"] call EOT_fnc_isInYard
};

// --- The fence ---
EOT_fnc_raiseFence = {
	params ["_jail"];
	private _yard = [_jail] call EOT_fnc_yardOf;
	private _yardDirection = _jail get "yardDirection";
	{
		_x hideObjectGlobal true;
	} forEach (nearestTerrainObjects [_yard, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE"], EOT_yardHalf * 1.42 + 1, false, true]);
	private _pieces = [];
	{
		_x params ["_what", "", "_right", "_ahead", "_direction"];
		private _kind = [_what, "WIRE"] select (_what == "LEAF");
		private _type = [EOT_fenceTypes get _kind] call EOT_fnc_pickClass;
		if (_type == "") then {
			continue;
		};
		private _position = [
			(_yard # 0) + _right * cos _yardDirection + _ahead * sin _yardDirection,
			(_yard # 1) - _right * sin _yardDirection + _ahead * cos _yardDirection,
			0
		];
		private _piece = createVehicle [_type, _position, [], 0, "CAN_COLLIDE"];
		_piece setDir (_yardDirection + _direction);
		_piece setPosATL _position;
		_piece setVectorUp (surfaceNormal _position);
		private _isGate = _what in ["GATE", "LEAF"];
		private _label = ["Fence", "Gate"] select _isGate;
		[_piece, "WIRE", _label, createHashMapFromArray [["jail", _jail], ["isGate", _isGate]]] call EOT_fnc_addService;
		if (_what == "LEAF") then {
			_jail set ["gateLeaf", _piece];
		};
		if (_what == "GATE") then {
			_jail set ["gate", _piece];
			_jail set ["isGateOpen", false];
			[_piece, true] call EOT_fnc_lockGate;
		};
		_pieces pushBack _piece;
	} forEach (call EOT_fnc_layFence);
	_jail set ["fence", _pieces];
};

EOT_fnc_lowerFence = {
	params ["_jail"];
	{
		[_x] call EOT_fnc_removeService;
		deleteVehicle _x;
	} forEach (_jail getOrDefault ["fence", []]);
	_jail set ["fence", []];
};

// Arma's own door actions do not work while it is locked
EOT_fnc_lockGate = {
	params ["_gate", "_isLocked"];
	for "_door" from 1 to 2 do {
		_gate setVariable [format ["bis_disabled_Door_%1", _door], parseNumber _isLocked, true];
	};
};

EOT_fnc_openGate = {
	params ["_jail"];
	private _gate = _jail getOrDefault ["gate", objNull];
	if (isNull _gate) exitWith {};
	_jail set ["isGateOpen", true];
	private _leaf = _jail getOrDefault ["gateLeaf", objNull];
	if (!isNull _leaf) then {
		[_leaf] call EOT_fnc_removePiece;
		_jail deleteAt "gateLeaf";
	};
	[_gate, false] call EOT_fnc_lockGate;
	private _doors = (animationNames _gate) select {
		"door" in toLowerANSI _x && {"rot" in toLowerANSI _x || {"move" in toLowerANSI _x}}
	};
	// A gate that cannot swing open is taken away
	if (_doors isEqualTo []) exitWith {
		[_gate] call EOT_fnc_removePiece;
	};
	{
		_gate animate [_x, 1];
	} forEach _doors;
	[_gate] call EOT_fnc_removeService;
};

// Every guard of a jailhouse has the key of its gate
EOT_fnc_takeJailKey = {
	params ["_player", "_guard"];
	private _jails = EOT_jails select {
		((_x get "position") distance2D _guard) < 130
	};
	if (_jails isEqualTo []) exitWith {};
	([_player] call EOT_fnc_playerState) set ["jailKey", (_jails # 0) get "position"];
	[_player, "He has the key of the yard on his belt. Now you have it."] call EOT_fnc_informPlayer;
};

EOT_fnc_removePiece = {
	params ["_piece"];
	[_piece] call EOT_fnc_removeService;
	deleteVehicle _piece;
};

EOT_fnc_hasCutter = {
	params ["_player"];
	([_player] call EOT_fnc_playerState) getOrDefault ["hasTool", false]
	|| {[_player] call EOT_fnc_hasToolKit}
	|| {"ACE_wirecutter" in items _player}
};

EOT_fnc_viewWire = {
	params ["_player", "_service"];
	private _jail = _service get "jail";
	private _hasCutter = [_player] call EOT_fnc_hasCutter;
	private _duration = EOT_wireTimes select _hasCutter;
	private _lines = [["With your bare hands this takes a long time.", "With this tool it is quick work."] select _hasCutter, "Don't let a guard see it."];
	private _rows = [["CUT", "Make a hole in the wire", format ["%1 s", _duration], true]];
	if (_service get "isGate") then {
		private _key = ([_player] call EOT_fnc_playerState) getOrDefault ["jailKey", []];
		private _hasKey = _key isEqualTo (_jail get "position");
		_lines = ["A heavy lock. The guards carry the key."];
		_rows = [["OPEN", "Unlock it", ["you have no key", ""] select _hasKey, _hasKey]];
	};
	[["Fence of the yard", "Gate of the yard"] select (_service get "isGate"), _lines, _rows]
};

EOT_fnc_useWire = {
	params ["_player", "_service", "_row"];
	if (_row == "OPEN") exitWith {
		[_service get "jail"] call EOT_fnc_openGate;
	};
	private _duration = EOT_wireTimes select ([_player] call EOT_fnc_hasCutter);
	[_player, "Make a hole in the wire", "unbind", _duration, _service get "object", {
		params ["", "_task", "_share"];
		if (_share >= 1) then {
			[_task get "anchor"] call EOT_fnc_removePiece;
		};
	}, createHashMapFromArray [["isForbidden", true]]] call EOT_fnc_offerTask;
};

// A guard who sees somebody at the wire warns him once. The second time the yard is over for him
EOT_fnc_watchWork = {
	params ["_player", "_custody"];
	private _state = [_player] call EOT_fnc_playerState;
	private _task = _state get "task";
	if (!(_task getOrDefault ["isForbidden", false]) || {(_task get "startedAt") < 0}) exitWith {};
	private _jail = _custody get "jail";
	if (time < (_jail getOrDefault ["lookAwayUntil", -1])) exitWith {};
	private _witnesses = ([_player, 60] call EOT_fnc_findGuards) select {
		[_x, _player] call EOT_fnc_canSee
	};
	if (_witnesses isEqualTo []) exitWith {};
	[_player, _state] call EOT_fnc_endTask;
	if (_custody getOrDefault ["isWarned", false]) then {
		_custody set ["isStrict", true];
	};
	_custody set ["isWarned", true];
	[_player, _witnesses # 0, "Away from the fence!", true] call EOT_fnc_sayToPlayer;
};

EOT_fnc_goToYard = {
	params ["_player", "_custody"];
	private _yard = [_custody get "jail"] call EOT_fnc_yardOf;
	[_player, _custody get "guard", "Out into the yard with you. Stay where I can see you."] call EOT_fnc_sayToPlayer;
	_custody set ["phase", "YARD"];
	_custody set ["yardSince", time];
	_custody set ["isWorking", false];
	_player setVariable ["EOT_custody", "YARD", true];
	[_player, "EOT_fnc_setCuffed", [false]] call EOT_fnc_sendToPlayer;
	[_player, "EOT_fnc_playCut", ["In the yard"]] call EOT_fnc_sendToPlayer;
	[_player, _yard] remoteExec ["setPosATL", _player];
	private _guard = _custody get "guard";
	// He stands in the yard with them. That is where a prisoner can reach him, and his key
	_guard setPosATL (_yard getPos [4, random 360]);
	[_guard] remoteExec ["doStop", _guard];
	[_custody get "jail"] call EOT_fnc_mendFence;
};

// Nobody is let out into a yard with a hole in its fence
EOT_fnc_mendFence = {
	params ["_jail"];
	private _pieces = _jail getOrDefault ["fence", []];
	private _isWhole = count _pieces == count (call EOT_fnc_layFence) && {_pieces findIf {!alive _x} < 0};
	if (_isWhole && {!(_jail getOrDefault ["isGateOpen", false])}) exitWith {};
	[_jail] call EOT_fnc_lowerFence;
	[_jail] call EOT_fnc_raiseFence;
};

EOT_fnc_goToCell = {
	params ["_player", "_custody"];
	private _cell = (_custody get "jail") get "cell";
	[_player, _custody get "guard", "Everybody back inside!", true] call EOT_fnc_sayToPlayer;
	_custody set ["phase", "JAILED"];
	_player setVariable ["EOT_custody", "JAILED", true];
	[_player, "EOT_fnc_setCuffed", [true]] call EOT_fnc_sendToPlayer;
	_custody set ["loosened", 0];
	[_player, "EOT_fnc_playCut", ["Back in the cell"]] call EOT_fnc_sendToPlayer;
	[_player, _cell] remoteExec ["setPosATL", _player];
	(_custody get "guard") setPosATL (_cell getPos [3, random 360]);
};

// Once a second for everybody in a yard
EOT_fnc_updateYard = {
	params ["_player", "_custody"];
	// His own machine needs a moment to put him there
	if (time < (_custody get "yardSince") + 4) exitWith {};
	private _jail = _custody get "jail";
	private _isArmed = [_player] call EOT_fnc_hasVisibleWeapon;
	if (_isArmed || {!([_player, _jail] call EOT_fnc_isPersonInYard)}) exitWith {
		[_player, _custody, _isArmed] call EOT_fnc_leaveYard;
	};
	[_player, _custody] call EOT_fnc_watchWork;
	private _isStillAllowed = [_jail, _custody] call EOT_fnc_yardOpen;
	private _hasGuard = [_custody get "guard", _player] call EOT_fnc_isGuardPresent;
	if (!_isStillAllowed && _hasGuard) then {
		[_player, _custody] call EOT_fnc_goToCell;
	};
};

// Nobody reports what nobody has seen
EOT_fnc_leaveYard = {
	params ["_player", "_custody", "_isArmed"];
	private _jail = _custody get "jail";
	private _state = [_player] call EOT_fnc_playerState;
	private _isIgnored = time < (_jail getOrDefault ["lookAwayUntil", -1]);
	private _witnesses = [];
	if (!_isIgnored || _isArmed) then {
		_witnesses = ([_player, 80] call EOT_fnc_findGuards) select {
			[_x, _player] call EOT_fnc_canSee
		};
	};
	[_player] call EOT_fnc_endCustody;
	[_jail, _player, _witnesses isNotEqualTo []] call EOT_fnc_runTogether;
	if (_witnesses isEqualTo []) exitWith {
		_state set ["isSlipping", true];
		_state set ["slippedFrom", _jail get "position"];
		[_player, "Nobody has seen you go. They will miss you when somebody does."] call EOT_fnc_informPlayer;
	};
	[_player, _witnesses # 0] spawn EOT_fnc_startRunner;
	[_jail get "position", [_player] call EOT_fnc_readLook] call EOT_fnc_reportBreakout;
};

// --- Other prisoners ---
EOT_fnc_updateJails = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _jail = _x;
		private _position = _jail get "position";
		private _isNear = _players findIf {(_x distance2D _position) < 300} >= 0;
		private _isFar = _players findIf {(_x distance2D _position) < 450} < 0;
		private _inmates = _jail getOrDefault ["inmates", []];
		if (_isNear && {_inmates isEqualTo []} && {!(_jail getOrDefault ["isEmpty", false])}) then {
			[_jail] call EOT_fnc_wakeInmates;
		};
		if (_isFar && {_inmates isNotEqualTo []}) then {
			{
				[_x] call EOT_fnc_removeService;
				deleteVehicle _x;
			} forEach _inmates;
			_jail set ["inmates", []];
		};
		if (_isNear && {(_jail getOrDefault ["fence", []]) isEqualTo []} && {([_jail] call EOT_fnc_yardOf) isNotEqualTo []}) then {
			[_jail] call EOT_fnc_raiseFence;
		};
		if (_isFar) then {
			[_jail] call EOT_fnc_lowerFence;
		};
		if (_isNear) then {
			[_jail, _players] call EOT_fnc_strollInmates;
			[_jail] call EOT_fnc_updateShift;
		};
	} forEach EOT_jails;
};

// They walk up and down on their own, and stop when somebody comes to talk
EOT_fnc_strollInmates = {
	params ["_jail", "_players"];
	private _yard = [_jail] call EOT_fnc_yardOf;
	{
		private _inmate = _x;
		private _visitors = _players select {(_x distance _inmate) < 3};
		if (_visitors isNotEqualTo []) then {
			[_inmate] remoteExec ["doStop", _inmate];
			[_inmate, _visitors # 0] remoteExec ["doWatch", _inmate];
		} else {
			if (alive _inmate && {time > (_inmate getVariable ["EOT_nextStroll", 0])}) then {
				_inmate setVariable ["EOT_nextStroll", time + 10 + random 25];
				[_inmate, objNull] remoteExec ["doWatch", _inmate];
				[_inmate, _yard getPos [random (EOT_yardHalf - 2), random 360]] remoteExec ["doMove", _inmate];
			};
		};
	} forEach (_jail getOrDefault ["inmates", []]);
};

EOT_fnc_wakeInmates = {
	params ["_jail"];
	private _yard = [_jail] call EOT_fnc_yardOf;
	if (_yard isEqualTo []) exitWith {
		_jail set ["isEmpty", true];
	};
	private _inmates = [];
	private _lost = (values EOT_contacts) select {
		(_x get "state") == "BURNED" && {(_x get "kind") == "RESISTANCE"} && {!("freedBy" in _x)}
	};
	for "_number" from 1 to (2 + floor random 3) do {
		private _inmate = [_yard getPos [2 + random 5, random 360], random 360] call EOT_fnc_createCivilian;
		_inmate enableAI "MOVE";
		(group _inmate) setSpeedMode "LIMITED";
		// Shots are nothing new to them. Otherwise they would lie on the ground for minutes, like villagers
		_inmate setVariable ["A3E_IsScared", true];
		private _temper = selectRandomWeighted ["WILLING", 0.45, "OPPORTUNIST", 0.4, "INFORMANT", 0.15];
		private _details = createHashMapFromArray [["jail", _jail], ["temper", _temper], ["isEnlisted", false], ["name", selectRandom EOT_contactNames]];
		// Somebody from the resistance who was caught sits here with the others
		if (_number == 1 && {_lost isNotEqualTo []}) then {
			_details set ["temper", "WILLING"];
			_details set ["contact", _lost # 0];
			_details set ["name", (_lost # 0) get "name"];
		};
		[_inmate, "INMATE", _details get "name", _details] call EOT_fnc_addService;
		_inmates pushBack _inmate;
	};
	_jail set ["inmates", _inmates];
};

EOT_fnc_viewInmate = {
	params ["_player", "_service"];
	// The one who talks gives himself away, if one listens
	private _line = switch (_service get "temper") do {
		case "WILLING": {"I've been here too long. If you have a plan, I'm in."};
		case "OPPORTUNIST": {"Leave me out of it. But if the gate is open one day, I won't be the last."};
		default {"A plan? What plan? When? Tell me everything. I won't tell anybody, I swear. (He keeps looking at the guard.)"};
	};
	private _isEnlisted = _service get "isEnlisted";
	private _isInside = (_player getVariable ["EOT_custody", ""]) == "YARD";
	private _hasTalked = _service getOrDefault ["hasTalked", false];
	private _rows = [
		["NEWS", "What do people say outside?", ["", "he has told you"] select _hasTalked, !_hasTalked],
		["ENLIST", "Run with me when I go", ["", "he is in"] select _isEnlisted, !_isEnlisted],
		["DISTRACT", "Keep the guard busy for a moment", "", (_service get "temper") != "OPPORTUNIST"],
		["TOOL", "Do you have something heavy?", "", _isInside && {[["jailhouse", (_service get "jail") get "position"] call EOT_fnc_adaptationLevel, (_service get "temper") == "WILLING"] call EOT_fnc_hasYardTool}],
		["BRIBE", "Who of them takes money?", "", _isInside && {(_service get "temper") != "INFORMANT"}]
	];
	[_service get "name", [_line], _rows]
};

EOT_fnc_useInmate = {
	params ["_player", "_service", "_row"];
	private _jail = _service get "jail";
	private _inmate = _service get "object";
	private _isInformant = (_service get "temper") == "INFORMANT";
	switch (_row) do {
		case "NEWS": {
			_service set ["hasTalked", true];
			if !([getPosATL _player, "Talk in the yard"] call EOT_fnc_tellNews) then {
				[_player, "Nothing that you don't know already."] call EOT_fnc_informPlayer;
			};
		};
		case "ENLIST": {
			_service set ["isEnlisted", true];
			if (_isInformant) then {
				[_inmate, _player] spawn EOT_fnc_tellGuard;
			};
		};
		case "DISTRACT": {
			[_inmate, "Hey! You! Is that what you call food?", _isInformant] call EOT_fnc_drawAttention;
		};
		case "TOOL": {
			([_player] call EOT_fnc_playerState) set ["hasTool", true];
			[_player, "A wrench. It will keep a guard asleep for longer."] call EOT_fnc_informPlayer;
		};
		case "BRIBE": {
			[_player, _jail] call EOT_fnc_bribeJailer;
		};
	};
};

// He can only tell what he was told
EOT_fnc_tellGuard = {
	params ["_inmate", "_player"];
	sleep 20;
	private _guards = [_inmate, 40] call EOT_fnc_findGuards;
	if (!alive _inmate || {_guards isEqualTo []}) exitWith {};
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	if ((_custody getOrDefault ["phase", ""]) != "YARD") exitWith {};
	_custody set ["isStrict", true];
	[_player, _guards # 0, "I hear you want to leave us. Back to your cell.", true] call EOT_fnc_sayToPlayer;
};

// The guards really look at him, so what happens behind them goes unseen
EOT_fnc_drawAttention = {
	params ["_inmate", "_text", "_isHalfHearted"];
	private _guards = [_inmate, 40] call EOT_fnc_findGuards;
	{
		if ((_x distance _inmate) < 40) then {
			[_x, "EOT_fnc_showCaption", ["Prisoner", _text, false]] call EOT_fnc_sendToPlayer;
		};
	} forEach (call A3E_fnc_GetPlayers);
	if (_isHalfHearted) exitWith {};
	{
		[_x, _inmate] remoteExec ["doWatch", _x];
	} forEach _guards;
	[_guards] spawn {
		params ["_guards"];
		sleep EOT_distractionTime;
		{
			[_x, objNull] remoteExec ["doWatch", _x];
		} forEach _guards;
	};
};

// One of them looks the other way for a while, and brings the envelope from the locker
EOT_fnc_bribeJailer = {
	params ["_player", "_jail"];
	private _evidence = _jail get "evidence";
	private _index = _evidence findIf {(_x get "owner") == name _player};
	private _guards = [_player, 40] call EOT_fnc_findGuards;
	if (_index < 0 || {_guards isEqualTo []}) exitWith {
		[_player, "You have nothing to offer. Your money is in the locker, and there is no envelope with your name."] call EOT_fnc_informPlayer;
	};
	// He takes it out of the envelope, because the prisoner has nothing on him
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _envelope = (_evidence # _index) get "pocket";
	_pocket set ["cash", (_pocket get "cash") + (_envelope get "cash")];
	_envelope set ["cash", 0];
	private _result = [_player, _guards # 0, "HEAVY", false] call EOT_fnc_offerBribe;
	if (_result == "TAKEN") exitWith {
		_jail set ["lookAwayUntil", time + 120];
		[_jail] call EOT_fnc_openGate;
		[_player, "The gate is open. You have two minutes."] call EOT_fnc_informPlayer;
		[_player, _evidence, _index] call EOT_fnc_takeEvidence;
	};
	_envelope set ["cash", _pocket get "cash"];
	_pocket set ["cash", 0];
	if (_result == "REPORTED") then {
		(([_player] call EOT_fnc_playerState) get "custody") set ["isStrict", true];
	};
};

/* Everybody who wants to runs at the same time, each in his own direction. The guards have to choose whom
   they look at, and the report counts heads. */
EOT_fnc_runTogether = {
	params ["_jail", "_player", "_isSeen"];
	private _runners = (_jail getOrDefault ["inmates", []]) select {
		private _inmate = _x;
		private _service = ((values EOT_services) select {(_x get "object") isEqualTo _inmate}) param [0, createHashMap];
		private _joins = _service getOrDefault ["isEnlisted", false] && {(_service get "temper") != "INFORMANT"};
		alive _inmate && {_joins || {(_service getOrDefault ["temper", ""]) == "OPPORTUNIST"}}
	};
	if (_runners isEqualTo []) exitWith {};
	private _yard = [_jail] call EOT_fnc_yardOf;
	private _guards = [_player, 80] call EOT_fnc_findGuards;
	{
		private _inmate = _x;
		private _service = ((values EOT_services) select {(_x get "object") isEqualTo _inmate}) param [0, createHashMap];
		if ("contact" in _service) then {
			[_service get "contact", _player] call EOT_fnc_freeContact;
		};
		[_inmate] call EOT_fnc_removeService;
		(group _inmate) setSpeedMode "FULL";
		[_inmate, getPosATL _player, (_yard getDir _player) - 60 + 40 * _forEachIndex] spawn EOT_fnc_runThroughGap;
		private _guard = _guards param [_forEachIndex, objNull];
		if (!isNull _guard) then {
			[_guard, _inmate] remoteExec ["doWatch", _guard];
		};
	} forEach _runners;
	_jail set ["inmates", (_jail get "inmates") - _runners];
	_jail set ["isEmpty", true];
	[_runners, 120] spawn EOT_fnc_cleanUpLater;
	[_jail get "position", 1] call EOT_fnc_changeReputation;
	if (_isSeen && {_guards isNotEqualTo []}) then {
		["LOCAL", _guards # 0, format ["%1 prisoners run from the yard, in all directions!", 1 + count _runners]] call EOT_fnc_transmit;
	};
};

// The player has just come through the hole or the gate, so that is where the others get out as well
EOT_fnc_runThroughGap = {
	params ["_inmate", "_gap", "_direction"];
	[_inmate, _gap] remoteExec ["doMove", _inmate];
	private _giveUpAt = time + 20;
	waitUntil {
		sleep 0.5;
		!alive _inmate || {(_inmate distance2D _gap) < 3} || {time > _giveUpAt}
	};
	if (alive _inmate) then {
		[_inmate, _gap getPos [600, _direction]] remoteExec ["doMove", _inmate];
	};
};

EOT_fnc_freeContact = {
	params ["_contact", "_player"];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	_contact set ["freedBy", _playerId];
	_contact set ["state", "WATCHED"];
	_contact set ["goneAt", -1];
	_contact set ["isRumoured", true];
	[_contact, _playerId, 3] call EOT_fnc_changeTrust;
};

// --- Knocking somebody out ---
// Works on every machine: a guard within reach who looks the other way
EOT_fnc_takedownTarget = {
	params ["_player"];
	private _targets = (nearestObjects [_player, ["CAManBase"], 1.8]) select {
		private _angle = _x getRelDir _player;
		!isPlayer _x
		&& {alive _x}
		&& {lifeState _x != "INCAPACITATED"}
		&& {isNull objectParent _x}
		&& {((side group _player) getFriend (side group _x)) < 0.6}
		&& {_angle > 105 && _angle < 255}
	};
	_targets param [0, objNull]
};

EOT_fnc_requestTakedown = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "takedown", 1] call EOT_fnc_acceptRequest) exitWith {};
	private _mayAct = (_player getVariable ["EOT_custody", ""]) in ["", "YARD"] && {!([_player] call EOT_fnc_isDown)} && {isNull objectParent _player};
	private _guard = [_player] call EOT_fnc_takedownTarget;
	if (!_mayAct || {isNull _guard}) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	private _hasTool = _state getOrDefault ["hasTool", false] || {[_player] call EOT_fnc_hasToolKit};
	// Bare hands slip now and then
	if (!_hasTool && {random 1 < 0.15}) exitWith {
		[_player, _guard, "What the...!", true] call EOT_fnc_sayToPlayer;
		_state set ["hostileUntil", time + EOT_hostileTime];
		[_guard, _player, "was attacked by you"] call EOT_fnc_promoteWitness;
	};
	[_guard, (EOT_knockoutTimes select _hasTool) call EOT_fnc_randomBetween] call EOT_fnc_knockOut;

	// Another guard who sees it does not wait for an explanation
	private _isSeen = (([_player, 60] call EOT_fnc_findGuards) - [_guard]) findIf {
		[_x, _player] call EOT_fnc_canSee
	} >= 0;
	if (!_isSeen) exitWith {};
	_state set ["hostileUntil", time + EOT_hostileTime];
	private _custody = _state get "custody";
	if ((_custody getOrDefault ["phase", ""]) == "YARD") then {
		[_player, _custody, true] call EOT_fnc_leaveYard;
	};
};

/* ACE has its own unconsciousness. This mission switches it off for soldiers, because wounded ones would lie
   around for ever, and then ACE kills whoever is knocked out. The same switch on a single soldier allows
   it for him, and ACE wakes him up by itself. */
EOT_fnc_knockOut = {
	params ["_guard", "_duration", ["_onWake", EOT_fnc_reportKnockout], ["_details", createHashMap]];
	if (ACE_MedicalServer) then {
		_guard setVariable ["ace_medical_statemachine_AIUnconsciousness", true, true];
		[_guard, true, _duration, true] call ace_medical_fnc_setUnconscious;
	} else {
		[_guard, true] remoteExec ["setUnconscious", _guard];
	};
	[_guard, time + _duration, _onWake, _details] spawn EOT_fnc_watchSleeper;
};

// He comes round in time, or as soon as another guard finds him. Then he tells what has happened
EOT_fnc_watchSleeper = {
	params ["_guard", "_wakeAt", "_onWake", "_details"];
	private _isFound = false;
	waitUntil {
		sleep 2;
		_isFound = (([_guard, 30] call EOT_fnc_findGuards) - [_guard]) findIf {
			[_x, _guard] call EOT_fnc_canSee
		} >= 0;
		!alive _guard || {_isFound} || {time > _wakeAt}
	};
	if (!alive _guard) exitWith {};
	if (_isFound) then {
		sleep 6;
	};
	if (ACE_MedicalServer) then {
		if (_guard getVariable ["ACE_isUnconscious", false]) then {
			[_guard, false] call ace_medical_fnc_setUnconscious;
		};
		sleep 2;
		_guard setVariable ["ace_medical_statemachine_AIUnconsciousness", nil, true];
	} else {
		[_guard, false] remoteExec ["setUnconscious", _guard];
	};
	sleep 3;
	if (!alive _guard) exitWith {};
	[_guard, _details] call _onWake;
};

EOT_fnc_reportKnockout = {
	params ["_guard"];
	private _position = [getPosATL _guard] call EOT_fnc_quantizePosition;
	["LOCAL", _guard, format ["Somebody knocked me out %1. He may still be near.", [_position] call EOT_fnc_describePlace], createHashMapFromArray [
		["position", _position],
		["onSent", {
			params ["_transmission"];
			// At a jailhouse it makes that one careful, and anywhere else the patrols
			private _jail = [_transmission get "position"] call EOT_fnc_jailNear;
			if (count _jail > 0) then {
				["jailhouse", _transmission, _jail get "position"] call EOT_fnc_adaptDistrict;
			} else {
				["covertMil", _transmission] call EOT_fnc_adaptDistrict;
			};
			["MISSED", _transmission get "position", 0, 200, 600, createHashMapFromArray [["side", _transmission get "side"]]] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};
