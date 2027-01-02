/* What squads tell each other in a fight, from man to man. Every call comes from a decision that was really
   made or from something a soldier has really seen, so a player who listens can follow the plan of the
   enemy. They are no reports, but whoever of their side hears a call with a place in it knows roughly where
   the enemy is, see EOT_fnc_hearCall. Server only. */

EOT_callSigns = ["Kilo", "Echo", "Delta", "Sierra", "Tango", "Victor", "Zulu", "Romeo", "Hotel", "Bravo"];

/* Event: [priority, about one man, about one of several, about several]. Without the last two there is one way
   to say it. %1 is a direction or a place, %2 and %3 the number of men it is about ("three", "Three"), and %4
   the number of the others. A higher priority may interrupt the pause */
EOT_combatCalls = createHashMapFromArray [
	["CONTACT", [3,
		["Contact, one man, %1 of us!", "Enemy in sight, %1! Just one.", "We have him, %1 of us!"],
		[],
		["Contact, %2 of them, %1 of us!", "%3 enemies in sight, %1!", "We have them, %2 men, %1 of us!"]
	]],
	["SPLIT", [3, ["They have split up: %1!", "Watch out, they are in different places: %1!"]]],
	["CLOSING", [1, ["Too far. Moving closer.", "Closing in on him."], [], ["Too far. Moving closer.", "Closing in on them."]]],
	["PIN", [1,
		["Laying down fire. Keep his head down!", "Suppressing! He stays where he is!"],
		[],
		["Laying down fire. Keep their heads down!", "Suppressing %2 of them! Nobody lets them move!"]
	]],
	["FLANK", [3,
		["Moving to flank, coming in from the %1!", "Cover us, we go round to the %1 of him!"],
		[],
		["Moving to flank, coming in from the %1!", "Cover us, we go round to the %1 of them!"]
	]],
	["FLANK_SET", [2, ["Flank team in position.", "We are round the side. Ready."]]],
	["FLANK_LOST", [3, ["The flank team is gone!", "We lost the men on the flank!"]]],
	["OWN_SMOKE", [2, ["Throwing smoke!", "Smoke out, move behind it!"]]],
	["FALL_BACK", [4, ["Too many down! Falling back!", "We cannot hold. Pulling back!"]]],
	["FALL_BACK_JOIN", [4, ["Falling back to the next squad, %1!", "We are done here. Coming to you, %1!"]]],
	["FALL_BACK_ARMOUR", [4, ["Armour! We have nothing for that. Pull back!"]]],
	["REGROUPED", [2, ["We have joined up. Let's go again.", "Back with friends. Ready."]]],
	["MAN_DOWN", [3, ["Man down!", "They got one of us!"]]],
	["LOST", [2,
		["Lost sight of him. Keep your eyes open!", "Where did he go?"],
		[],
		["Lost sight of them. Keep your eyes open!", "Where did they go? I see nobody."]
	]],
	["TRACK", [2, ["We follow the trail.", "On the trail now."]]],
	["CUTOFF", [2, ["We get ahead and wait.", "Cutting off the way. We lie in wait."]]],
	["SWEEP", [2, ["We take the other side and search.", "Sweeping the other side."]]],
	["CLEARING", [3, ["Going into the house from the %1! Cover the windows!", "We clear the house, entering from the %1!"]]],
	["CHECK_HOUSE", [2, ["We check the house here.", "Searching this house. Stay sharp."]]],
	["AT_DOOR", [3, ["We are at the door. Going in!", "Breaching! Hold your fire on the door!", "Inside! Going room by room!"]]],
	["NEXT_FLOOR", [2, ["Going upstairs!", "Moving up to the next floor!", "On the stairs, going up!"]]],
	["FOUND", [4, ["He's in here!", "Contact inside the house!"], ["Found one of them in here!", "One of them is in the house!"]]],
	["HOUSE_CLEAR", [2, ["House is clear. Nobody here.", "All rooms checked. Empty."]]],
	["HOUSE_LEFT", [2, ["This takes too long. We come out!", "Breaking off, coming out of the house!"]]],
	["ASSAULT_LOST", [3, ["We lost the men in the house!", "Nobody came out of the house!"]]],
	["BOUND", [2, ["Cover us, we move up!", "Your turn to shoot, we go!", "Moving up! Keep firing!"]]],
	["BOUND_SET", [2, ["We are in position! Your turn!", "Down and ready! Now you move!", "Set! Come up to us, we cover you!"]]],
	["BOUND_CLOSE", [3,
		["We are close to him! Finish it!", "Nearly there! He's right in front of us!"],
		[],
		["We are close to them! Finish it!", "Nearly there! They're right in front of us!"]
	]],
	["BOUND_STOPPED", [2, ["We get no further. Holding here!", "That's as far as we go. Dig in!"]]],
	["FLANK_CORNER", [2, ["Half way round. Keep firing!", "We are past the corner, turning in now!"]]],
	["TAKE_COVER", [1, ["Taking fire! Get behind something!", "Shots close by! Into cover!"]]],
	["CHECK_FIRE", [1, ["Watch your fire, our men are in front!", "Careful! Friends in the line of fire!"]]],
	["PINNED", [2, ["We are pinned down!", "Heavy fire! We cannot move!"]]],
	["GUN", [2, ["Get on that gun!", "That gun is empty. Man it!"]]],
	["GUN_READY", [3, ["The gun is manned, aiming %1!", "On the gun! Covering the %1!"]]],
	["GUN_LOST", [3, ["Our gunner is down!", "We lost the man on the gun!"]]],
	// These three only happen with LAMBS Danger
	["PANIC", [2, ["One of ours is panicking! Pull yourself together!", "He's lost his nerve! Somebody grab him!"]]],
	["FLEEING", [3, ["Somebody is running away! Get back here!", "They're breaking! Stay and fight!"]]],
	["CHECK_BODY", [2, ["Checking the body here.", "I look at the body. Cover me."]]],
	["IN_HOUSE", [3,
		["He's taking cover in the house!", "He went inside! Watch the windows!", "He's in the building!"],
		["One of them is in the house, %1 of us!", "One went inside, %1! Watch the windows!"],
		["%3 of them are taking cover in the house, %1 of us!", "%3 in the building, %1! Watch the windows!"]
	]],
	["RUNNING", [2,
		["He's running, heading %1!", "He's on the move, going %1!"],
		["One of them is running, heading %1!", "One breaks away, going %1!"],
		["%3 of them are running, heading %1!", "They're on the move, %2 men going %1!"]
	]],
	["IN_VEHICLE", [3,
		["He's in a vehicle, %1 of us!", "He has a vehicle, %1!"],
		["One of them has a vehicle, %1 of us!"],
		["%3 of them in a vehicle, %1 of us!", "They have a vehicle, %1! %3 men on board!"]
	]],
	["SMOKE", [3, ["He's throwing smoke!", "Smoke! He's hiding something!"], ["They're throwing smoke!", "Smoke! They are hiding something!"]]],
	["GRENADE", [4, ["Grenade! Get away!", "Grenade!"]]],
	["EMPTY", [4,
		["He's empty! Get him, now!", "Click! He's out of ammunition! Go, go!"],
		["One of them is empty, %1 of us! Get him!", "One is out of ammunition, %1! Go!"]
	]],
	["CLICK", [3, ["Did you hear that? A click, %1 of us. I go and look.", "That was a gun, %1! An empty one. Checking it."]]],
	["ENEMY_DOWN", [3, ["He's down!", "Got him!"], ["One of them is down, %4 left!", "Got one! %4 more to go!"]]],
	["CAPTURE", [3, ["He's still alive. I'll take him in!", "This one's breathing. Cover me, I get him!"]]],
	["HANDS_UP", [4,
		["He's giving up! Hold your fire!", "Hands up over there! Don't shoot, he surrenders!"],
		["One of them gives up! Watch the other %4!", "One has his hands up! Keep an eye on the other %4!"]
	]],
	["HANDS_DOWN", [4, ["He's taken his hands down! Watch him!"], ["One of them has taken his hands down! Watch out!"]]]
];
// Nobody says these while the last enemy in sight stands there with raised hands
EOT_fightCalls = ["CONTACT", "CLOSING", "PIN", "FLANK", "FLANK_SET", "FLANK_CORNER", "BOUND", "BOUND_SET", "BOUND_CLOSE", "CLEARING", "GUN_READY", "LOST", "EMPTY"];

// These say where somebody is, and others act on them
EOT_placeCalls = ["CONTACT", "SPLIT", "IN_HOUSE", "IN_VEHICLE", "RUNNING", "FOUND"];

// --- Rules without side effects ---
/* A squad repeats the same call only after a while, and pauses between two different ones unless the new
   one matters more than the last. Returns "NOW", "WAIT" for the end of the pause, or "NEVER" */
EOT_fnc_mayCallOut = {
	params ["_sinceSameCall", "_sinceAnyCall", "_priority", "_lastPriority", ["_repeatTime", EOT_callRepeatTime]];
	switch (true) do {
		case (_sinceSameCall < _repeatTime): {"NEVER"};
		case (_sinceAnyCall >= EOT_callPause): {"NOW"};
		case (_sinceAnyCall >= EOT_callTime && {_priority > _lastPriority}): {"NOW"};
		case (_priority >= 2): {"WAIT"};
		default {"NEVER"};
	}
};

// Which way to say it: 0 for the only man, 1 for one of several, 2 for several
EOT_fnc_callForm = {
	params ["_count", "_known"];
	switch (true) do {
		case (_known <= 1): {0};
		case (_count == 1): {1};
		default {2};
	}
};

EOT_fnc_numberWord = {
	params ["_number"];
	["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"] param [_number, "many"]
};

// "two north, one east" for directions in degrees, or "" when everybody is in the same one
EOT_fnc_describeSpread = {
	params ["_directions"];
	// Two men next to each other can have different names for their direction
	private _isApart = _directions findIf {
		private _first = _x;
		_directions findIf {cos (_first - _x) < 0.7} >= 0
	} >= 0;
	if (!_isApart) exitWith {
		""
	};
	private _names = _directions apply {
		[_x] call EOT_fnc_directionName
	};
	private _places = _names arrayIntersect _names;
	(_places apply {
		private _place = _x;
		format ["%1 %2", [{_x == _place} count _names] call EOT_fnc_numberWord, _place]
	}) joinString ", "
};

EOT_fnc_callSignOf = {
	params ["_group"];
	private _callSign = _group getVariable ["EOT_callSign", ""];
	if (_callSign == "") then {
		EOT_lastCallSign = (missionNamespace getVariable ["EOT_lastCallSign", -1]) + 1;
		private _name = EOT_callSigns select (EOT_lastCallSign mod (count EOT_callSigns));
		_callSign = format ["%1 %2", _name, 1 + (floor (EOT_lastCallSign / (count EOT_callSigns))) mod 9];
		_group setVariable ["EOT_callSign", _callSign];
	};
	_callSign
};

/* Players whom the squad has seen or been shot at by just now, each with the place where: [[player, place], ...].
   Players who have surrendered, are down or pass for civilians are no targets and do not count. */
EOT_fnc_seenPlayers = {
	params ["_group", ["_visualOnly", false]];
	private _observers = ([_group] call DUO_fnc_ableSoldiers) select [0, 6];
	private _seen = [];
	{
		private _player = _x;
		private _latest = -1;
		private _place = [];
		{
			(_x targetKnowledge vehicle _player) params ["", "", "_lastSeen", "_lastThreatened", "", "", "_position"];
			private _noticedAt = [_lastSeen max _lastThreatened, _lastSeen] select _visualOnly;
			if (_noticedAt > _latest) then {
				_latest = _noticedAt;
				_place = ASLToAGL _position;
			};
		} forEach _observers;
		if (_latest > 0 && {(time - _latest) < ([EOT_callMemory, EOT_callSightAge] select _visualOnly)}) then {
			_seen pushBack [_player, _place];
		};
	} forEach ((call A3E_fnc_GetPlayers) select {!captive _x});
	_seen
};

/* [group, event, direction or place, speaker, how many it is about, how many there are, where]. Without a speaker
   the leader talks, and without numbers it is about everybody the squad has seen.
   Killing him cuts the call short, but being shot at does not: these are shouts and not reports. */
EOT_fnc_callOut = {
	params ["_group", "_event", ["_detail", ""], ["_speaker", objNull], ["_count", -1], ["_known", -1], ["_enemyPosition", []]];
	if (!isServer || {!EOT_isActive} || {isNil "EOT_radio"} || {isNull _group}) exitWith {};
	if (_event in EOT_fightCalls && {time < (_group getVariable ["EOT_standDownUntil", 0])}) exitWith {};
	if (isNull _speaker) then {
		_speaker = leader _group;
	};
	// Reports to headquarters always find room
	private _isNetFull = count (EOT_radio get "transmitting") >= EOT_maxTransmitting / 2;
	if (!alive _speaker || {lifeState _speaker == "INCAPACITATED"} || {isPlayer _speaker} || {_isNetFull}) exitWith {};

	(EOT_combatCalls get _event) params ["_priority", "_forOne", ["_forOneOfMany", []], ["_forMany", []]];
	private _lastCalls = _group getVariable "EOT_lastCalls";
	if (isNil "_lastCalls") then {
		_lastCalls = createHashMapFromArray [["any", [-1e6, 0]]];
		_group setVariable ["EOT_lastCalls", _lastCalls];
	};
	(_lastCalls get "any") params ["_lastTime", "_lastPriority"];
	private _sinceSameCall = time - ((_lastCalls getOrDefault [_event, [-1e6]]) # 0);
	// With several enemies the same thing happens more often, each time to somebody else
	private _repeatTime = [EOT_callRepeatTime, EOT_callRepeatTimeMany] select (_count > 0 && {_known > 1});
	private _answer = [_sinceSameCall, time - _lastTime, _priority, _lastPriority, _repeatTime] call EOT_fnc_mayCallOut;
	// A fleeting sight or a grenade warning is useless by the end of the pause.
	if (_answer == "WAIT" && {_event in ["FLANK", "CLEARING", "BOUND", "CHECK_HOUSE"]} && {!(_group getVariable ["EOT_isCallWaiting", false])}) exitWith {
		// A squad often sees the enemy and sends out its flankers in the same moment. Both are worth a call
		_group setVariable ["EOT_isCallWaiting", true];
		[_lastTime + EOT_callPause - time, _this, [_group, EOT_callPause + 1] call EOT_fnc_tacticTicket] spawn {
			params ["_delay", "_call", "_ticket"];
			_call params ["_group"];
			sleep _delay;
			if (!isNull _group) then {
				_group setVariable ["EOT_isCallWaiting", false];
				if !([_group, _ticket] call EOT_fnc_isTacticOver) then {
					_call call EOT_fnc_callOut;
				};
			};
		};
	};
	if (_answer != "NOW") exitWith {};
	_lastCalls set ["any", [time, _priority]];
	_lastCalls set [_event, [time]];

	if (_known < 0 && {_forOneOfMany isNotEqualTo [] || {_forMany isNotEqualTo []}}) then {
		_known = (count ([_group] call EOT_fnc_seenPlayers)) max _count;
		if (_known == 0 && {DUO_isWarTorn}) then {
			// It is about the other army. Nobody counts those
			_known = 99;
		};
	};
	if (_count < 0) then {
		_count = _known;
	};
	private _sentences = [_forOne, _forOneOfMany, _forMany] select ([_count, _known] call EOT_fnc_callForm);
	if (_sentences isEqualTo []) then {
		_sentences = _forOne;
	};
	private _number = [_count max 0] call EOT_fnc_numberWord;
	private _others = [(_known - _count) max 0] call EOT_fnc_numberWord;
	private _numberFirst = toUpperANSI (_number select [0, 1]) + (_number select [1]);
	private _sentence = format [selectRandom _sentences, _detail, _number, _numberFirst, _others];
	private _text = format ["%1: %2", [_group] call EOT_fnc_callSignOf, _sentence];
	private _options = createHashMapFromArray [
		["duration", EOT_callTime],
		["isShout", true]
	];
	private _place = [];
	if (_event in EOT_placeCalls) then {
		_place = [_group, _speaker, _enemyPosition] call EOT_fnc_placeOfCall;
	};
	if (_place isNotEqualTo []) then {
		_options set ["position", _place];
		_options set ["onSent", {
			params ["_transmission"];
			[_transmission] call EOT_fnc_hearCall;
		}];
	};
	["LOCAL", _speaker, _text, _options] call EOT_fnc_transmit;
};

EOT_fnc_directionName = {
	params ["_direction"];
	["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"] select ((round (_direction / 45)) mod 8)
};

// "Kilo is flanking from the west": the side is the one that the players have to look at
EOT_fnc_callOutFlank = {
	params ["_group", "_flankPosition", "_enemyPosition"];
	[_group, "FLANK", [_enemyPosition getDir _flankPosition] call EOT_fnc_directionName] call EOT_fnc_callOut;
};

EOT_fnc_callOutContact = {
	params ["_group", "_enemyPosition"];
	[_group, "CONTACT", [(leader _group) getDir _enemyPosition] call EOT_fnc_directionName, objNull, -1, -1, _enemyPosition] call EOT_fnc_callOut;
};

EOT_fnc_callOutRetreat = {
	params ["_group", "_groupToJoin", "_isFacingArmour"];
	private _event = "FALL_BACK";
	private _detail = "";
	if (_isFacingArmour) then {
		_event = "FALL_BACK_ARMOUR";
	} else {
		if (!isNull _groupToJoin) then {
			_event = "FALL_BACK_JOIN";
			_detail = [_groupToJoin] call EOT_fnc_callSignOf;
		};
	};
	[_group, _event, _detail] call EOT_fnc_callOut;
};

/* LAMBS tells other scripts what its soldiers do by themselves. Its events come as [soldier, group, ...] on the
   machine of the soldier. The leader shouts about those who lose their nerve. */
EOT_fnc_listenToLambs = {
	if (isNil "lambs_danger_fnc_brain" || {isNil "CBA_fnc_addEventHandler"}) exitWith {};
	["lambs_main_OnPanic", {
		[_this # 1, "PANIC"] call EOT_fnc_callOutLambs;
	}] call CBA_fnc_addEventHandler;
	["lambs_main_OnFleeing", {
		[_this # 1, "FLEEING"] call EOT_fnc_callOutLambs;
	}] call CBA_fnc_addEventHandler;
	["lambs_main_OnCheckBody", {
		[_this # 1, "CHECK_BODY", _this # 0] call EOT_fnc_callOutLambs;
	}] call CBA_fnc_addEventHandler;
};

EOT_fnc_callOutLambs = {
	params ["_group", "_event", ["_speaker", objNull]];
	if ((side _group) in DUO_enemySides) then {
		[_group, _event, "", _speaker] call EOT_fnc_callOut;
	};
};

// A comrade of a soldier who was killed reports it
EOT_fnc_callOutLoss = {
	params ["_victim"];
	private _group = group _victim;
	if !((side _group) in (missionNamespace getVariable ["DUO_enemySides", []])) exitWith {};
	private _survivors = (units _group) select {
		alive _x && {(_x distance _victim) < 100}
	};
	if (_survivors isNotEqualTo []) then {
		[_group, "MAN_DOWN", "", _survivors # 0] call EOT_fnc_callOut;
	};
};

/* What a squad in a fight sees the players do, not only the closest one. Players who do the same in the same
   direction share a call, and the one that matters most goes first. Called at every turn of the squad. */
EOT_fnc_callOutEnemy = {
	params ["_group", "_ableSoldiers"];
	if (!EOT_isActive) exitWith {};
	private _seen = [_group, true] call EOT_fnc_seenPlayers;
	if (_seen isEqualTo []) exitWith {};
	private _leader = leader _group;
	private _bearings = [];
	private _deeds = createHashMap;
	{
		_x params ["_player", "_place"];
		// Somebody who is not where he was seen does things that the squad knows nothing about
		if ((_player distance2D _place) < 15) then {
			([_player, _ableSoldiers] call EOT_fnc_deedOf) params ["_event", "_direction", "_spotter"];
			if (!isNull _spotter) then {
				_bearings pushBack (_leader getDir _place);
			};
			if (_event != "") then {
				private _deed = _deeds getOrDefault [_event + _direction, [0, _event, _direction, _spotter, _place], true];
				_deed set [0, (_deed # 0) + 1];
			};
		};
	} forEach _seen;

	if (count _bearings > 1) then {
		private _spread = [_bearings] call EOT_fnc_describeSpread;
		if (_spread != "") then {
			[_group, "SPLIT", _spread] call EOT_fnc_callOut;
		};
	};
	private _lastCalls = _group getVariable ["EOT_lastCalls", createHashMap];
	private _repeatTime = [EOT_callRepeatTime, EOT_callRepeatTimeMany] select (count _seen > 1);
	private _news = (values _deeds) select {
		(time - ((_lastCalls getOrDefault [_x # 1, [-1e6]]) # 0)) >= _repeatTime
	};
	if (_news isEqualTo []) exitWith {};
	_news = [_news, [], {((EOT_combatCalls get (_x # 1)) # 0) * 100 + (_x # 0)}, "DESCEND"] call BIS_fnc_sortBy;
	(_news # 0) params ["_count", "_event", "_direction", "_spotter", "_place"];
	[_group, _event, _direction, _spotter, _count, count _bearings, _place] call EOT_fnc_callOut;
};

EOT_fnc_observedDeed = {
	params ["_visible", "_inVehicle", "_inHouse", "_velocity", "_bearing"];
	if (!_visible) exitWith {
		["", ""]
	};
	_velocity params ["_east", "_north"];
	private _event = switch (true) do {
		case (_inVehicle): {"IN_VEHICLE"};
		case (_inHouse): {"IN_HOUSE"};
		case ((_east * _east + _north * _north) > (12 / 3.6)^2): {
			_bearing = (360 + (_east atan2 _north)) mod 360;
			"RUNNING"
		};
		default {""};
	};
	[_event, [_bearing] call EOT_fnc_directionName]
};

// What one player is doing: [event or "", direction, who sees it]
EOT_fnc_deedOf = {
	params ["_player", "_ableSoldiers"];
	private _spotters = _ableSoldiers select {
		[_x, _player] call EOT_fnc_hasSightline
	};
	private _spotter = _spotters param [0, objNull];
	if (isNull _spotter) exitWith {
		["", "", objNull]
	};
	private _deed = [true, !isNull objectParent _player, [_player] call EOT_fnc_isInHouse, velocity _player, _spotter getDir _player] call EOT_fnc_observedDeed;
	_deed + [_spotter]
};

/* The squad has nobody to fight any more. Somebody who stands there with raised hands or in cuffs is not lost,
   so the squad stops its tactics and says nothing. Neither is somebody who is down in front of it. */
EOT_fnc_callOutLost = {
	params ["_group", "_ableSoldiers"];
	if (!EOT_isActive) exitWith {};
	private _harmless = (call A3E_fnc_GetPlayers) select {
		private _player = _x;
		private _hasGivenUp = ([_player] call EOT_fnc_playerState) get "isSurrendering"
			|| {(_player getVariable ["EOT_custody", ""]) != ""}
			|| {[_player] call EOT_fnc_isDown};
		_hasGivenUp && {_ableSoldiers findIf {(_x distance _player) < EOT_callSightDistance && {[_x, _player] call EOT_fnc_hasSightline}} >= 0}
	};
	private _seenCount = count ([_group] call EOT_fnc_seenPlayers);
	if (_harmless isNotEqualTo [] && {_seenCount == 0}) exitWith {
		if (time >= (_group getVariable ["EOT_standDownUntil", 0])) then {
			[_group] call EOT_fnc_newTactic;
		};
		_group setVariable ["EOT_standDownUntil", time + 10];
	};
	if (_seenCount > 0) then {
		[_group, "LOST"] call EOT_fnc_callOut;
	};
};

// A roof over the head that belongs to a building
EOT_fnc_isInHouse = {
	params ["_player"];
	private _head = eyePos _player;
	private _above = lineIntersectsSurfaces [_head, _head vectorAdd [0, 0, 20], _player, objNull, true, 1, "GEOM", "NONE"];
	_above isNotEqualTo [] && {((_above # 0) # 2) isKindOf "House"}
};

// Somebody who sees it calls out what a player has done: thrown something, gone down, or raised his hands
EOT_fnc_callOutSeen = {
	params ["_player", "_event"];
	private _spotters = ([_player, EOT_callSightDistance] call EOT_fnc_findGuards) select {
		behaviour _x == "COMBAT" && {[_x, _player] call EOT_fnc_hasSightline}
	};
	if (_spotters isNotEqualTo []) then {
		private _spotter = _spotters # 0;
		// He may not count as a target any more, so he is added to the others
		private _others = ([group _spotter] call EOT_fnc_seenPlayers) select {
			(_x # 0) != _player
		};
		[group _spotter, _event, "", _spotter, 1, 1 + count _others] call EOT_fnc_callOut;
	};
};

// The machine of the player tells what he has thrown. Only the kind, which the guards see anyway
EOT_fnc_requestThrown = {
	params [["_player", objNull, [objNull]], ["_kind", "", [""]]];
	if !([_player, "thrown", 2] call EOT_fnc_acceptRequest) exitWith {};
	if (_kind in ["SMOKE", "GRENADE"]) then {
		[_player, _kind] call EOT_fnc_callOutSeen;
	};
};

// Client
EOT_fnc_watchThrow = {
	params ["_player", "_weapon", "", "", "_ammunition"];
	if (_weapon != "Throw") exitWith {};
	private _simulation = toLowerANSI getText (configFile >> "CfgAmmo" >> _ammunition >> "simulation");
	private _kind = switch (true) do {
		case ("smoke" in _simulation): {"SMOKE"};
		case ("grenade" in _simulation || {_simulation == "shotshell"}): {"GRENADE"};
		default {""};
	};
	if (_kind != "") then {
		[_player, _kind] remoteExecCall ["EOT_fnc_requestThrown", 2];
	};
};
