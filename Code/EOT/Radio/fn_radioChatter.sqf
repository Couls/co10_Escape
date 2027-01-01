/* What squads tell each other in a fight, on Local Watch. Every call comes from a decision that was really
   made or from something a soldier has really seen, so a player who listens can follow the plan of the
   enemy. The calls tell headquarters nothing. Server only. */

EOT_callSigns = ["Kilo", "Echo", "Delta", "Sierra", "Tango", "Victor", "Zulu", "Romeo", "Hotel", "Bravo"];

// Event: [priority, sentences]. %1 is a direction or a place. A higher priority may interrupt the pause
EOT_combatCalls = createHashMapFromArray [
	["CONTACT", [3, ["Contact, %1 of us!", "Enemy in sight, %1!", "We have them, %1 of us!"]]],
	["CLOSING", [1, ["Too far. Moving closer.", "Closing in on them."]]],
	["PIN", [1, ["Laying down fire. Keep their heads down!", "Suppressing! Nobody lets them move!"]]],
	["FLANK", [3, ["Moving to flank, coming in from the %1!", "Cover us, we go round to the %1 of them!", "Flanking! We come from the %1!"]]],
	["FLANK_SET", [2, ["Flank team in position.", "We are round the side. Ready."]]],
	["FLANK_LOST", [3, ["The flank team is gone!", "We lost the men on the flank!"]]],
	["OWN_SMOKE", [2, ["Throwing smoke!", "Smoke out, move behind it!"]]],
	["FALL_BACK", [4, ["Too many down! Falling back!", "We cannot hold. Pulling back!"]]],
	["FALL_BACK_JOIN", [4, ["Falling back to the next squad, %1!", "We are done here. Coming to you, %1!"]]],
	["FALL_BACK_ARMOUR", [4, ["Armour! We have nothing for that. Pull back!"]]],
	["REGROUPED", [2, ["We have joined up. Let's go again.", "Back with friends. Ready."]]],
	["MAN_DOWN", [3, ["Man down!", "They got one of us!"]]],
	["LOST", [2, ["Lost sight of them. Keep your eyes open!", "Where did they go? I see nobody."]]],
	["TRACK", [2, ["We follow the trail.", "On their trail now."]]],
	["CUTOFF", [2, ["We get ahead of them and wait.", "Cutting them off. We lie in wait."]]],
	["SWEEP", [2, ["We take the other side and search.", "Sweeping the other side."]]],
	["CLEARING", [3, ["Going into the house from the %1! Cover the windows!", "We clear the house, entering from the %1!"]]],
	["CHECK_HOUSE", [2, ["We check the house here.", "Searching this house. Stay sharp."]]],
	["FOUND", [4, ["He's in here!", "Contact inside the house!"]]],
	["HOUSE_CLEAR", [2, ["House is clear. Nobody here.", "All rooms checked. Empty."]]],
	["ASSAULT_LOST", [3, ["We lost the men in the house!", "Nobody came out of the house!"]]],
	["BOUND", [2, ["Cover us, we move up!", "Your turn to shoot, we go!", "Moving up! Keep firing!"]]],
	["PINNED", [2, ["We are pinned down!", "Heavy fire! We cannot move!"]]],
	["GUN", [2, ["Get on that gun!", "Manning the gun!"]]],
	["IN_HOUSE", [3, ["He's taking cover in the house!", "He went inside! Watch the windows!", "He's in the building!"]]],
	["IN_COVER", [1, ["He's behind cover. I have no shot!", "He's keeping his head down."]]],
	["RUNNING", [2, ["He's running, heading %1!", "He's on the move, going %1!"]]],
	["IN_VEHICLE", [3, ["He's in a vehicle!", "They have a vehicle, %1 of us!"]]],
	["SMOKE", [3, ["They're throwing smoke!", "Smoke! They are hiding something!"]]],
	["GRENADE", [4, ["Grenade! Get away!", "Grenade!"]]],
	["ENEMY_DOWN", [3, ["He's down!", "Got one of them!"]]]
];

// --- Rule without side effects ---
/* A squad repeats the same call only after a while, and pauses between two different ones unless the new
   one matters more than the last. Returns "NOW", "WAIT" for the end of the pause, or "NEVER" */
EOT_fnc_mayCallOut = {
	params ["_sinceSameCall", "_sinceAnyCall", "_priority", "_lastPriority"];
	switch (true) do {
		case (_sinceSameCall < EOT_callRepeatTime): {"NEVER"};
		case (_sinceAnyCall >= EOT_callPause): {"NOW"};
		case (_sinceAnyCall >= EOT_callTime && {_priority > _lastPriority}): {"NOW"};
		case (_priority >= 2): {"WAIT"};
		default {"NEVER"};
	}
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

/* [group, event, direction or place, speaker] call EOT_fnc_callOut. Without a speaker the leader talks.
   Killing him cuts the call short, but being shot at does not: these are shouts and not reports. */
EOT_fnc_callOut = {
	params ["_group", "_event", ["_detail", ""], ["_speaker", objNull]];
	if (!isServer || {!EOT_isActive} || {isNil "EOT_radio"} || {isNull _group}) exitWith {};
	if (isNull _speaker) then {
		_speaker = leader _group;
	};
	// Reports to headquarters always find room
	private _isNetFull = count (EOT_radio get "transmitting") >= EOT_maxTransmitting / 2;
	if (!alive _speaker || {isPlayer _speaker} || {_isNetFull}) exitWith {};

	(EOT_combatCalls get _event) params ["_priority", "_sentences"];
	private _lastCalls = _group getVariable "EOT_lastCalls";
	if (isNil "_lastCalls") then {
		_lastCalls = createHashMapFromArray [["any", [-1e6, 0]]];
		_group setVariable ["EOT_lastCalls", _lastCalls];
	};
	(_lastCalls get "any") params ["_lastTime", "_lastPriority"];
	private _sinceSameCall = time - ((_lastCalls getOrDefault [_event, [-1e6]]) # 0);
	private _answer = [_sinceSameCall, time - _lastTime, _priority, _lastPriority] call EOT_fnc_mayCallOut;
	if (_answer == "WAIT" && {!(_group getVariable ["EOT_isCallWaiting", false])}) exitWith {
		// A squad often sees the enemy and sends out its flankers in the same moment. Both are worth a call
		_group setVariable ["EOT_isCallWaiting", true];
		[_lastTime + EOT_callPause - time, _this] spawn {
			params ["_delay", "_call"];
			_call params ["_group"];
			sleep _delay;
			if (!isNull _group) then {
				_group setVariable ["EOT_isCallWaiting", false];
				_call call EOT_fnc_callOut;
			};
		};
	};
	if (_answer != "NOW") exitWith {};
	_lastCalls set ["any", [time, _priority]];
	_lastCalls set [_event, [time]];

	private _text = format ["%1: %2", [_group] call EOT_fnc_callSignOf, format [selectRandom _sentences, _detail]];
	["LOCAL", _speaker, _text, createHashMapFromArray [
		["duration", EOT_callTime],
		["isShout", true]
	]] call EOT_fnc_transmit;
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
	[_group, "CONTACT", [(leader _group) getDir _enemyPosition] call EOT_fnc_directionName] call EOT_fnc_callOut;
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

/* What a squad in a fight sees the player do. It has seen him within the last seconds, or it would not be
   fighting him, and he must still be close to the place where it did. Called at every turn of the squad. */
EOT_fnc_callOutEnemy = {
	params ["_group", "_ableSoldiers", "_enemy", "_knownPosition"];
	if (!EOT_isActive) exitWith {};
	private _player = ((crew _enemy) select {isPlayer _x}) param [0, objNull];
	if (isNull _player || {(_player distance2D _knownPosition) > 15}) exitWith {};
	private _spotters = _ableSoldiers select {
		[_x, _player] call EOT_fnc_hasSightline
	};
	private _spotter = _spotters param [0, _ableSoldiers # 0];
	private _direction = [getDir vehicle _player] call EOT_fnc_directionName;
	private _bearing = [_spotter getDir _player] call EOT_fnc_directionName;

	private _event = switch (true) do {
		case (!isNull objectParent _player): {"IN_VEHICLE"};
		case ([_player] call EOT_fnc_isInHouse): {"IN_HOUSE"};
		case (_spotters isEqualTo []): {"IN_COVER"};
		case (speed _player > 12): {"RUNNING"};
		default {""};
	};
	if (_event != "") then {
		[_group, _event, [_direction, _bearing] select (_event == "IN_VEHICLE"), _spotter] call EOT_fnc_callOut;
	};
};

// A roof over the head that belongs to a building
EOT_fnc_isInHouse = {
	params ["_player"];
	private _head = eyePos _player;
	private _above = lineIntersectsSurfaces [_head, _head vectorAdd [0, 0, 20], _player, objNull, true, 1, "GEOM", "NONE"];
	_above isNotEqualTo [] && {((_above # 0) # 2) isKindOf "House"}
};

// Somebody who sees it calls out what a player has done: thrown something, or gone down
EOT_fnc_callOutSeen = {
	params ["_player", "_event"];
	private _spotters = ([_player, EOT_callSightDistance] call EOT_fnc_findGuards) select {
		behaviour _x == "COMBAT" && {[_x, _player] call EOT_fnc_hasSightline}
	};
	if (_spotters isNotEqualTo []) then {
		private _spotter = _spotters # 0;
		[group _spotter, _event, "", _spotter] call EOT_fnc_callOut;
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
