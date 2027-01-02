/* What the army makes of a call from a squad in a fight, and what the patrol car does about it. Who hears a
   call knows roughly where the enemy is. Only a completed patrol relay tells headquarters. Server only.

   States of the patrol: INBOUND, GETTING_OUT (all of them, also where the trail is cold), ON_FOOT (the commander
   leads them like any other squad), MOUNTING (back to the car) and LEAVING. */

// --- Rules without side effects ---
// Metres by which the place in a call may be wrong: more when the enemy is further away
EOT_fnc_callErrorAt = {
	params ["_distance"];
	EOT_callError params ["_least", "_perMetre", "_most"];
	(_least + _distance * _perMetre) min _most
};

/* What a patrol does about news of the enemy. GO there, ANSWER because it is on its way already, or STAY with
   what it does. _isBusy is true while it fights, or others do where it is now or going to */
EOT_fnc_judgeNews = {
	params ["_state", "_isSameFight", "_isAnswered", "_isBusy"];
	switch (true) do {
		case (_state == "GETTING_OUT"): {"STAY"};
		case !(_state in ["INBOUND", "ON_FOOT"]): {"GO"};
		case (_isSameFight): {["ANSWER", "STAY"] select _isAnswered};
		default {["GO", "STAY"] select _isBusy};
	}
};

// What it says when headquarters asks
EOT_fnc_patrolReport = {
	params ["_state", "_isFighting", "_isNewsFresh", "_place"];
	switch (_state) do {
		case "INBOUND": {format ["On our way, %1.", _place]};
		case "GETTING_OUT": {"We are there. Everybody out, we go in on foot."};
		case "ON_FOOT": {
			private _sentence = switch (true) do {
				case (_isFighting): {"We are on foot with the others %1. Still fighting."};
				case (_isNewsFresh): {"We are on foot %1, looking for them."};
				default {"We are on foot %1, looking around. Nothing so far."};
			};
			format [_sentence, _place]
		};
		case "MOUNTING": {"It is quiet here. We are going back to the car."};
		default {"Nothing more here. We are on our way home."};
	}
};

// --- Who hears a call ---
/* Where a squad believes the enemy is, rounded and not exact, or []. _near is the place the call is about, and
   in the war-torn mode nobody is there when the squad fights the other army. */
EOT_fnc_placeOfCall = {
	params ["_group", "_speaker", ["_near", []]];
	private _places = (([_group] call EOT_fnc_seenPlayers) apply {_x # 1}) select {
		_near isEqualTo [] || {(_x distance2D _near) < 60}
	};
	if (_places isEqualTo []) exitWith {
		[]
	};
	private _place = ([_places, [], {_x distance2D _speaker}, "ASCEND"] call BIS_fnc_sortBy) # 0;
	private _error = [_speaker distance2D _place] call EOT_fnc_callErrorAt;
	[_place getPos [random _error, random 360]] call EOT_fnc_quantizePosition
};

// A call with a place in it is through
EOT_fnc_hearCall = {
	params ["_transmission"];
	private _place = _transmission get "position";
	private _speaker = _transmission get "speaker";
	private _headquarters = [_transmission get "side"] call DUO_fnc_findHeadquarters;
	private _localCalls = EOT_radio getOrDefault ["localCalls", createHashMap, true];
	(_localCalls getOrDefault [_headquarters get "id", [-1e6, [0, 0, 0]]]) params ["_lastTime", "_lastPlace"];
	// Squads in a fight say the same thing again and again
	if ((time - _lastTime) < EOT_callHearPause && {(_lastPlace distance2D _place) < EOT_sameFight}) exitWith {};
	_localCalls set [_headquarters get "id", [time, _place]];
	private _patrols = DUO_support select {
		(_x get "type") == "PATROL"
		&& {!(_x getOrDefault ["stoodDown", false])}
		&& {!(_x get "isFinished")}
		&& {((_x get "headquarters") get "id") == (_headquarters get "id")}
		&& {([_x] call EOT_fnc_ableMembers) findIf {(_x distance2D _speaker) < EOT_localRange} >= 0}
	};
	{
		_x set ["heard", [_place, time]];
		// They need not tell anybody that they have heard themselves
		if (_speaker in (_x get "members")) then {
			_x set ["isAnswered", true];
		};
	} forEach _patrols;
	// The patrol passes it on to headquarters. Without either, only those who have heard it can help
	if (_patrols isEqualTo []) then {
		[_headquarters, _place, _speaker] call EOT_fnc_askNeighbours;
	};
};

// Enough for the commander to send a squad or two, and no sighting that brings support
EOT_fnc_noteCall = {
	params ["_headquarters", "_place"];
	[_headquarters, _place, EOT_callError # 2, "CALL"] call DUO_fnc_reportContact;
	_headquarters set ["alert", (_headquarters get "alert") max EOT_callAlert];
};

// One squad that has nothing to do goes to help, and the commander keeps it
EOT_fnc_askNeighbours = {
	params ["_headquarters", "_place", "_speaker"];
	if (time < (_headquarters getOrDefault ["nextNeighbours", 0])) exitWith {};
	private _squads = ([[_headquarters get "sides"] call DUO_fnc_enemyGroups, _place] call DUO_fnc_findHunterCandidates) select {
		!([_x] call EOT_fnc_isFighting) && {_x != group _speaker} && {(leader _x) distance2D _speaker < EOT_localRange}
	};
	if (_squads isEqualTo []) exitWith {};
	_headquarters set ["nextNeighbours", time + EOT_patrolFreshTime];
	[_squads # 0, _place] call EOT_fnc_sendTowards;
};

EOT_fnc_isFighting = {
	params ["_group"];
	(time - (_group getVariable ["DUO_tacticTime", -1e6])) < EOT_fightTime
};

EOT_fnc_areFriendsFighting = {
	params ["_sides", "_place"];
	([_sides] call DUO_fnc_enemyGroups) findIf {
		[_x] call EOT_fnc_isFighting && {((leader _x) distance2D _place) < EOT_sameFight}
	} >= 0
};

/* On foot towards the enemy. The commander leads the squad if he knows of this place. Otherwise it goes there
   like any squad on its way, and back to its routine after that. */
EOT_fnc_sendTowards = {
	params ["_group", "_place"];
	private _headquarters = [side _group] call DUO_fnc_findHeadquarters;
	private _contacts = (_headquarters get "contacts") select {
		((_x get "position") distance2D _place) < EOT_sameFight
	};
	if (_contacts isNotEqualTo []) exitWith {
		_contacts = [_contacts, [], {_x get "time"}, "DESCEND"] call BIS_fnc_sortBy;
		[_group, "TRACK", (_contacts # 0) get "id"] call DUO_fnc_assignRole;
	};
	[_group, _place, "SAD", "WEDGE", "NORMAL", "AWARE", "[group this] spawn A3E_fnc_Patrol"] call A3E_fnc_move;
};

// --- The patrol ---
// Headquarters counts on it from now on, and calls it now and then
EOT_fnc_registerPatrol = {
	params ["_support"];
	(_support get "headquarters") set ["patrol", createHashMapFromArray [
		["support", _support],
		["postId", _support get "postId"],
		["name", [_support get "postId"] call EOT_fnc_callsignOfPost],
		["members", _support get "members"],
		["sentAt", time],
		["nextCallAt", time + (EOT_patrolCallTime call EOT_fnc_randomBetween)],
		["missed", 0],
		["isWaiting", false]
	]];
};

// The entry of this patrol at headquarters, or an empty map when it is on its way home or given up
EOT_fnc_entryOfPatrol = {
	params ["_support"];
	private _entry = (_support get "headquarters") getOrDefault ["patrol", createHashMap];
	[createHashMap, _entry] select ((_entry getOrDefault ["postId", ""]) == (_support get "postId"))
};

EOT_fnc_hasLostCar = {
	params ["_support"];
	!alive (_support get "vehicle") || {_support getOrDefault ["isCarTaken", false]}
};

// Every three seconds, in place of DUO_fnc_updateTruck
EOT_fnc_updatePatrolCar = {
	params ["_support"];
	if (!alive (_support get "vehicle")) exitWith {
		[_support] call EOT_fnc_losePatrolCar;
	};
	if (([_support] call EOT_fnc_ableMembers) isEqualTo []) exitWith {
		[_support] call EOT_fnc_endPatrol;
	};
	[_support] call EOT_fnc_noticeTheft;
	if (_support getOrDefault ["isCarTaken", false] && {(_support get "state") != "ON_FOOT"}) exitWith {
		[_support] call EOT_fnc_leaveCar;
	};
	if !(_support getOrDefault ["stoodDown", false]) then {
		[_support] call EOT_fnc_directPatrol;
	};

	switch (_support get "state") do {
		case "INBOUND": {
			[_support] call EOT_fnc_drivePatrol;
			if ((_support get "state") == "UNLOADING") then {
				[_support] call EOT_fnc_getOut;
			};
		};
		case "GETTING_OUT": {
			[_support] call EOT_fnc_finishGettingOut;
		};
		case "ON_FOOT": {
			[_support] call EOT_fnc_fightOnFoot;
		};
		case "MOUNTING": {
			[_support] call EOT_fnc_finishMounting;
		};
		default {
			[_support] call DUO_fnc_updateTruck;
		};
	};
};

/* The latest it knows about the enemy: [place, time, has it heard that itself], or []. What the whole army knows
   reaches it through the masts. */
EOT_fnc_newsForPatrol = {
	params ["_support"];
	private _news = [];
	private _latest = (_support getOrDefault ["newsAt", -1]) max (time - EOT_patrolFreshTime);
	(_support getOrDefault ["heard", [[0, 0, 0], -1]]) params ["_place", "_heardAt"];
	if (_heardAt > _latest) then {
		_latest = _heardAt;
		_news = [_place, _heardAt, true];
	};
	if (["SECTOR", getPosATL (_support get "vehicle")] call EOT_fnc_hasUplink) then {
		{
			if ((_x get "source") in ["SIGHT", "CALL"] && {(_x get "time") > _latest}) then {
				_latest = _x get "time";
				_news = [_x get "position", _latest, false];
			};
		} forEach ((_support get "headquarters") get "contacts");
	};
	_news
};

EOT_fnc_directPatrol = {
	params ["_support"];
	private _entry = [_support] call EOT_fnc_entryOfPatrol;
	// Headquarters has given it up, or another one is out already
	private _isFree = !(_support get "isRoutine") && {count _entry > 0 || {count ((_support get "headquarters") getOrDefault ["patrol", createHashMap]) == 0}};
	if (!_isFree || {_support getOrDefault ["isOrdered", false]} || {(_support get "state") == "GETTING_OUT"}) exitWith {};
	private _news = [_support] call EOT_fnc_newsForPatrol;
	if (_news isEqualTo []) exitWith {};
	_news params ["_place", "_newsAt", "_isHeard"];
	_support set ["newsAt", _newsAt];

	private _state = _support get "state";
	private _isSameFight = ((_support get "target") distance2D _place) < EOT_sameFight;
	private _isAnswered = _isSameFight && {_support getOrDefault ["isAnswered", false]};
	private _isBusy = [_support] call EOT_fnc_isPatrolFighting || {[(_support get "headquarters") get "sides", _support get "target"] call EOT_fnc_areFriendsFighting};
	private _verdict = [_state, _isSameFight, _isAnswered || !_isHeard, _isBusy] call EOT_fnc_judgeNews;
	if (_isSameFight) then {
		_support set ["target", _place];
		_support set ["targetAt", _newsAt];
	};
	if (_verdict == "STAY") exitWith {};
	// Headquarters sends it, unless it has heard the call itself or is there already
	if (!_isHeard && {!_isSameFight || {_state == "LEAVING"}}) exitWith {
		[_support, _place, _newsAt] call EOT_fnc_orderPatrol;
	};
	if (_verdict == "GO") then {
		[_support, _place, _newsAt] call EOT_fnc_sendPatrolTo;
	};
	if (_isHeard && {!_isAnswered}) then {
		[_support, _place] call EOT_fnc_acknowledgeCall;
	};
};

// One of them tells headquarters that they have heard it, once for each fight. Stop him, and nobody is told
EOT_fnc_acknowledgeCall = {
	params ["_support", "_place"];
	private _speakers = ([_support] call EOT_fnc_ableMembers) select {
		!([_x] call EOT_fnc_isSpeaking)
	};
	if (_speakers isEqualTo []) exitWith {};
	_support set ["isAnswered", true];
	private _speaker = [_speakers] call EOT_fnc_chooseSpeaker;
	private _net = ["LOCAL", "SECTOR"] select (["SECTOR", getPosATL _speaker] call EOT_fnc_hasUplink);
	[_net, _speaker, format ["We hear them, contact %1. Going there now.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
		["position", _place],
		["support", _support],
		["onSent", {
			params ["_transmission"];
			if ((_transmission get "net") != "SECTOR") exitWith {};
			private _support = _transmission get "support";
			[_support get "headquarters", _transmission get "position"] call EOT_fnc_noteCall;
			// Who talks does not have to be asked
			private _entry = [_support] call EOT_fnc_entryOfPatrol;
			if (count _entry > 0) then {
				_entry set ["missed", 0];
				_entry set ["nextCallAt", time + (EOT_patrolCallTime call EOT_fnc_randomBetween)];
			};
		}],
		["onCancelled", {
			params ["_transmission"];
			(_transmission get "support") set ["isAnswered", false];
		}]
	]] call EOT_fnc_transmit;
};

EOT_fnc_mayRedirectPatrol = {
	params ["_stoodDown", "_finished", "_routine", "_state"];
	!_stoodDown && {!_finished} && {!_routine} && {_state != "GETTING_OUT"}
};

// Headquarters has news that the patrol has not heard itself
EOT_fnc_orderPatrol = {
	params ["_support", "_place", "_newsAt"];
	_support set ["isOrdered", true];
	private _text = format ["%1, contact %2. Go there and help them.", [_support get "postId"] call EOT_fnc_callsignOfPost, [[_place] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace];
	private _order = ["SECTOR", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["duration", 4],
		["side", ((_support get "headquarters") get "sides") # 0],
		["support", _support],
		["place", _place],
		["newsAt", _newsAt],
		["onSent", {
			params ["_transmission"];
			private _support = _transmission get "support";
			_support set ["isOrdered", false];
			// Meanwhile they may have got into a fight, lost the car or been given up
			private _isStillFree = [_support getOrDefault ["stoodDown", false], _support get "isFinished", _support get "isRoutine", _support get "state"] call EOT_fnc_mayRedirectPatrol;
			if (!_isStillFree || {([_support] call EOT_fnc_ableMembers) isEqualTo []} || {[_support] call EOT_fnc_isPatrolFighting}) exitWith {};
			[_support, _transmission get "place", _transmission get "newsAt"] call EOT_fnc_sendPatrolTo;
			_support set ["isAnswered", true];
			["SECTOR", [[_support] call EOT_fnc_ableMembers] call EOT_fnc_chooseSpeaker, "Understood. On our way.", createHashMapFromArray [["duration", 3]]] call EOT_fnc_transmit;
		}]
	]] call EOT_fnc_transmit;
	if ((_order get "status") == "DROPPED") then {
		_support set ["isOrdered", false];
	};
};

// Everybody who can gets in and drives there. Close to the place they walk
EOT_fnc_sendPatrolTo = {
	params ["_support", "_place", "_newsAt"];
	if (_support getOrDefault ["stoodDown", false] || {_support get "isFinished"}) exitWith {};
	if (count ([_support] call EOT_fnc_entryOfPatrol) == 0) then {
		[_support] call EOT_fnc_registerPatrol;
	};
	if (((_support get "target") distance2D _place) >= EOT_sameFight) then {
		_support set ["isAnswered", false];
	};
	_support set ["target", _place];
	_support set ["targetAt", _newsAt];
	private _vehicle = _support get "vehicle";
	private _isFar = (_vehicle distance2D _place) >= EOT_patrolStop # 1;
	if (_isFar && {(_support get "state") == "MOUNTING"}) exitWith {
		_support set ["next", "INBOUND"];
	};
	if ((_support get "state") == "ON_FOOT") exitWith {
		if (_isFar && {!(_support getOrDefault ["isCarTaken", false])}) then {
			[_support] call EOT_fnc_mountPatrol;
			_support set ["next", "INBOUND"];
		} else {
			[_support] call EOT_fnc_startLooking;
		};
	};
	private _driver = driver _vehicle;
	private _canDrive = alive _driver && {_driver in (_support get "members")} && {canMove _vehicle};
	if (!_canDrive && {(_support get "state") == "LEAVING"}) exitWith {};
	if (!_canDrive || {!_isFar}) exitWith {
		[_support] call EOT_fnc_getOut;
	};
	[_support] call EOT_fnc_startDrive;
};

EOT_fnc_startDrive = {
	params ["_support"];
	(_support get "vehicle") forceSpeed -1;
	_support set ["state", "INBOUND"];
	_support set ["isWalking", false];
	_support set ["unloadAt", time + DUO_longestDrive];
	_support set ["hasArrived", false];
	_support set ["searchUntil", time + DUO_longestJourney];
	_support set ["routeTo", []];
	_support deleteAt "destination";
};

// DUO_fnc_driveToUnloading knows when they have arrived. The way there is this one
EOT_fnc_drivePatrol = {
	params ["_support"];
	private _target = _support get "target";
	private _vehicle = _support get "vehicle";
	private _routeTo = _support getOrDefault ["routeTo", []];
	if (alive driver _vehicle && {_routeTo isEqualTo [] || {(_routeTo distance2D _target) > 100}}) then {
		private _destination = [_target, _vehicle] call EOT_fnc_findPatrolStop;
		_support set ["routeTo", _target];
		_support set ["destination", _destination];
		[_support get "group", _destination, "MOVE", "SAFE"] call DUO_fnc_giveOrder;
	};
	// Or it would take a route of its own to the latest contact
	_support set ["orderedAt", time];
	[_support] call DUO_fnc_driveToUnloading;
};

/* Somewhere on the road short of the place, out of sight of it if possible, and never right at the door. Where the
   enemy cannot look, neither side shoots along. */
EOT_fnc_findPatrolStop = {
	params ["_place", "_vehicle"];
	EOT_patrolStop params ["_closest", "_farthest"];
	private _ideal = _place getPos [(_closest + _farthest) / 2, _place getDir _vehicle];
	private _spots = ((_ideal nearRoads _farthest) apply {getPosATL _x}) select {
		private _distance = _x distance2D _place;
		_distance > _closest && {_distance < _farthest}
	};
	if (_spots isEqualTo []) exitWith {
		[_ideal # 0, _ideal # 1, 0]
	};
	_spots = ([_spots, [], {_x distance2D _ideal}, "ASCEND"] call BIS_fnc_sortBy) select [0, 25];
	private _threat = AGLToASL [_place # 0, _place # 1, 0];
	private _hidden = _spots select {
		[_x, _threat, 1.5] call EOT_fnc_isSpotHidden
	};
	_hidden param [0, _spots # 0]
};

// A fight or fresh news where it was sent, or somebody in the car sees the enemy
EOT_fnc_isPatrolNeeded = {
	params ["_support"];
	if (_support getOrDefault ["stoodDown", false]) exitWith {false};
	private _vehicle = _support get "vehicle";
	(time - (_support get "targetAt")) < EOT_patrolFreshTime
	|| {[(_support get "headquarters") get "sides", _support get "target"] call EOT_fnc_areFriendsFighting}
	|| {[([_support] call EOT_fnc_ableMembers) select {objectParent _x == _vehicle}, _vehicle] call DUO_fnc_canSeePlayers}
};

// --- Out of the car ---
// A car without weapons is no use with its driver inside, so he comes along
EOT_fnc_getOut = {
	params ["_support"];
	_support set ["state", "GETTING_OUT"];
	_support set ["unloadAt", time + 15];
	{
		[_support get "vehicle", _x] call DUO_fnc_unload;
	} forEach [_support get "group", _support get "passengers"];
};

EOT_fnc_finishGettingOut = {
	params ["_support"];
	private _vehicle = _support get "vehicle";
	private _stillInside = ([_support] call EOT_fnc_ableMembers) select {
		objectParent _x == _vehicle
	};
	if (_stillInside isNotEqualTo [] && {time < (_support get "unloadAt")}) exitWith {};
	{
		moveOut _x;
	} forEach _stillInside;
	_vehicle forceSpeed -1;
	// When it was gone, they only know where they had left it
	if !(_support getOrDefault ["isWalking", false]) then {
		_support set ["parkedAt", getPosATL _vehicle];
	};
	private _group = [_support, _support get "passengers", _support get "parkedAt"] call EOT_fnc_gatherPatrol;
	_support set ["passengers", grpNull];
	if (isNull _group) exitWith {
		[_support] call EOT_fnc_endPatrol;
	};
	_support set ["state", "ON_FOOT"];
	_support set ["destination", _support get "target"];
	_support set ["hotAt", time];
	_group setVariable ["DUO_exempt", false];
	[_support] call EOT_fnc_startLooking;
};

// Towards the place, with time to walk there and to look around
EOT_fnc_startLooking = {
	params ["_support"];
	private _group = _support get "group";
	private _target = _support get "target";
	_support set ["nextPush", time + EOT_patrolPushPause];
	_support set ["nextLook", time + EOT_patrolPushPause];
	_support set ["housesChecked", 0];
	if (isNull _group) exitWith {};
	private _walk = (leader _group) distance2D _target;
	_support set ["nextLook", time + _walk / 2];
	_support set ["lookUntil", time + EOT_patrolLookTime + ((_walk / 2) min 300)];
	[_group, _target] call EOT_fnc_sendTowards;
};

/* Puts everybody who is not lost into one squad with the name of the patrol. Without a group to use it gets a new one,
   so nobody else's orders or scripts still hold for it. Returns grpNull when nobody is there. */
EOT_fnc_gatherPatrol = {
	params ["_support", "_group", "_place"];
	private _nearby = ([_support] call EOT_fnc_ableMembers) select {
		(_x distance2D _place) < EOT_patrolReturn
	};
	if (_nearby isEqualTo []) exitWith {
		grpNull
	};
	if (isNull _group || {(units _group) findIf {alive _x} < 0}) then {
		_group = createGroup [side group (_nearby # 0), true];
		[_group] call A3E_fnc_onEnemyGroupSpawn;
	};
	private _oldGroups = [];
	{
		_oldGroups pushBackUnique group _x;
	} forEach _nearby;
	_oldGroups = _oldGroups - [_group];
	{
		[_x] call EOT_fnc_newTactic;
	} forEach _oldGroups;
	_nearby joinSilent _group;
	// Stragglers stay under the commander, and are removed like other roaming squads
	{
		// A beaten patrol may have joined another squad, which keeps its own place
		if (!isNull _x && {(_x getVariable ["EOT_postId", ""]) != ""} && {(units _x) findIf {alive _x} >= 0}) then {
			_x setVariable ["DUO_exempt", false];
			A3E_AmbientAIGroups pushBackUnique _x;
		};
	} forEach _oldGroups;
	[_group, _nearby] call DUO_fnc_restoreNormalBehaviour;
	_group setVariable ["EOT_postId", _support get "postId"];
	_group setVariable ["EOT_diverted", _support getOrDefault ["fromTraffic", false]];
	_group setVariable ["EOT_callSign", [_support get "postId"] call EOT_fnc_callsignOfPost];
	_group setVariable ["DUO_strength", count _nearby];
	_group setVariable ["DUO_exempt", true];
	_support set ["group", _group];
	_group
};

// The commander leads them. This only watches whether it is over, and keeps them from wandering off before
EOT_fnc_fightOnFoot = {
	params ["_support"];
	private _group = _support get "group";
	private _isFighting = [_support] call EOT_fnc_isPatrolFighting;
	private _isNeeded = [_support] call EOT_fnc_isPatrolNeeded;
	if (_isFighting || {_isNeeded}) then {
		_support set ["hotAt", time];
	};
	if (_isFighting) then {
		// They have found what they were looking for
		_support set ["lookUntil", 0];
	};
	private _isIdle = !isNull _group
		&& {!_isFighting}
		&& {(_group getVariable ["DUO_role", ""]) == ""}
		&& {(_group getVariable ["DUO_fallBackUntil", 0]) <= 0};
	if (_isNeeded && {_isIdle} && {time > (_support get "nextPush")}) then {
		_support set ["nextPush", time + EOT_patrolPushPause];
		[_group, _support get "target"] call EOT_fnc_sendTowards;
	};
	if (!_isNeeded && {_isIdle} && {!(_group getVariable ["DUO_resume", false])}) then {
		[_support] call EOT_fnc_lookAround;
	};
	if (time < (_support getOrDefault ["lookUntil", 0]) || {(time - (_support get "hotAt")) <= EOT_patrolCalmTime}) exitWith {};
	if (_support getOrDefault ["isCarTaken", false]) then {
		[_support] call EOT_fnc_endPatrol;
	} else {
		[_support] call EOT_fnc_mountPatrol;
	};
};

EOT_fnc_isPatrolFighting = {
	params ["_support"];
	([_support] call EOT_fnc_ableMembers) findIf {[group _x] call EOT_fnc_isFighting} >= 0
};

/* The trail is cold, and the commander has nothing for them. They check a house or two around the place, and
   places to hide. */
EOT_fnc_lookAround = {
	params ["_support"];
	private _group = _support get "group";
	private _target = _support get "target";
	if (time < (_group getVariable ["EOT_searchUntil", 0])) exitWith {};
	private _housesLeft = EOT_patrolHouses - (_support get "housesChecked");
	private _isThere = ((leader _group) distance2D _target) < EOT_patrolLookRange + EOT_searchDistance;
	if (_isThere && {_housesLeft > 0} && {[_group, [_group] call DUO_fnc_ableSoldiers] call EOT_fnc_searchHouse}) exitWith {
		_support set ["housesChecked", (_support get "housesChecked") + 1];
		_support set ["nextLook", 0];
	};
	if (time < (_support get "nextLook")) exitWith {};
	private _houses = (nearestObjects [_target, ["House"], EOT_patrolLookRange]) select {
		_housesLeft > 0 && {[_x] call EOT_fnc_canBeCleared} && {time > (_x getVariable ["EOT_searchedAt", -1e6]) + EOT_searchedTime}
	};
	private _spot = [_target getPos [random EOT_patrolLookRange, random 360], 30] call DUO_fnc_findCover;
	if (_houses isNotEqualTo []) then {
		private _house = _houses # 0;
		_spot = _house getPos [12, _house getDir (leader _group)];
	};
	if (surfaceIsWater _spot) exitWith {};
	_support set ["nextLook", time + 15 + ((leader _group) distance2D _spot) / 1.2];
	[_group, _spot, "MOVE", "WEDGE", "NORMAL", "AWARE"] call A3E_fnc_move;
};

// --- Back into the car ---
// Then they drive home, unless news sends them somewhere else meanwhile
EOT_fnc_mountPatrol = {
	params ["_support"];
	private _vehicle = _support get "vehicle";
	private _driver = driver _vehicle;
	private _parkedAt = _support get "parkedAt";
	private _group = [_support, grpNull, _parkedAt] call EOT_fnc_gatherPatrol;
	_support set ["passengers", grpNull];
	if (isNull _group) exitWith {
		[_support] call EOT_fnc_endPatrol;
	};
	private _soldiers = units _group;
	_support set ["state", "MOUNTING"];
	_support set ["next", "HOME"];
	_support set ["isWalking", false];
	private _farthest = selectMax (_soldiers apply {_x distance2D _parkedAt});
	_support set ["mountBy", time + 45 + _farthest / 2];
	if ([_support] call EOT_fnc_isCarGone) exitWith {
		[_support] call EOT_fnc_walkToCar;
	};
	if !(_driver in _soldiers) then {
		_driver = _soldiers # 0;
	};
	_vehicle forceSpeed 0;
	_group setBehaviour "AWARE";
	_group setSpeedMode "FULL";
	_soldiers allowGetIn true;
	_driver assignAsDriver _vehicle;
	{
		if (isNull objectParent _x) then {
			_x assignAsCargo _vehicle;
		};
	} forEach (_soldiers - [_driver]);
	_soldiers orderGetIn true;
};

EOT_fnc_isCarGone = {
	params ["_support"];
	((_support get "vehicle") distance2D (_support get "parkedAt")) > 100
};

// Somebody has driven it away, which they only find out where they left it. An order to get in would lead them to the thief
EOT_fnc_walkToCar = {
	params ["_support"];
	private _group = _support get "group";
	[_support get "vehicle", _group] call DUO_fnc_unload;
	[_group, _support get "parkedAt", "MOVE", "WEDGE", "FULL", "AWARE"] call A3E_fnc_move;
	_support set ["isWalking", true];
};

EOT_fnc_finishMounting = {
	params ["_support"];
	private _vehicle = _support get "vehicle";
	private _soldiers = [_support get "group"] call DUO_fnc_ableSoldiers;
	if (_soldiers isEqualTo []) exitWith {
		[_support] call EOT_fnc_endPatrol;
	};
	if ([_support] call EOT_fnc_isCarGone && {!(_support getOrDefault ["isWalking", false])}) exitWith {
		[_support] call EOT_fnc_walkToCar;
	};
	// The commander does not lead them now, so they would not fight back
	if ([_soldiers, _vehicle] call DUO_fnc_canSeePlayers) exitWith {
		[_support] call EOT_fnc_getOut;
	};
	private _isReady = (driver _vehicle) in _soldiers && {_soldiers findIf {objectParent _x != _vehicle} < 0};
	if (!canMove _vehicle || {!_isReady && {time > (_support get "mountBy")}}) exitWith {
		[_support] call EOT_fnc_leaveCar;
	};
	if (!_isReady) exitWith {};
	[_support] call EOT_fnc_startDrive;
	if (_support getOrDefault ["stoodDown", false] || {(_support get "next") == "HOME"}) then {
		[_support] call DUO_fnc_sendHome;
	};
};

// --- When something goes wrong with the car ---
// They notice it when somebody else sits in it near them, or when they come back and it is gone
EOT_fnc_noticeTheft = {
	params ["_support"];
	if (_support getOrDefault ["isCarTaken", false]) exitWith {};
	private _vehicle = _support get "vehicle";
	private _ownSides = (_support get "headquarters") get "sides";
	private _onFoot = ([_support] call EOT_fnc_ableMembers) select {
		isNull objectParent _x
	};
	private _hasStranger = (crew _vehicle) findIf {alive _x && {!((side group _x) in _ownSides)}} >= 0;
	private _parkedAt = _support getOrDefault ["parkedAt", []];
	private _isGone = (_support get "state") in ["ON_FOOT", "MOUNTING"] && {[_support] call EOT_fnc_isCarGone};
	private _isNoticed = (_hasStranger && {_onFoot findIf {(_x distance2D _vehicle) < 60} >= 0})
		|| {_isGone && {_onFoot findIf {(_x distance2D _parkedAt) < 60} >= 0}};
	if (!_isNoticed) exitWith {};
	_support set ["isCarTaken", true];
	private _entry = [_support] call EOT_fnc_entryOfPatrol;
	if (count _entry > 0) then {
		_entry set ["nextCallAt", 0];
	};
};

// The car is no use any more. They go on as a squad on foot
EOT_fnc_leaveCar = {
	params ["_support"];
	{
		if (!isNull _x) then {
			[_support get "vehicle", _x] call DUO_fnc_unload;
			[_x, "TRACK", _support get "contactId"] call DUO_fnc_releaseToCommander;
		};
	} forEach [_support get "group", _support get "passengers"];
	(_support get "vehicle") forceSpeed -1;
	[_support] call EOT_fnc_endPatrol;
};

EOT_fnc_losePatrolCar = {
	params ["_support"];
	private _group = _support get "group";
	private _state = _support get "state";
	[_support] call DUO_fnc_writeOff;
	if (_state == "ON_FOOT" && {!isNull _group}) then {
		A3E_AmbientAIGroups pushBackUnique _group;
	};
	if (_state in ["GETTING_OUT", "MOUNTING"] && {!isNull _group}) then {
		[_group, "TRACK", _support get "contactId"] call DUO_fnc_releaseToCommander;
	};
};

/* Nothing is left to control. Headquarters goes on calling those who have lost their car or do not answer, and
   forgets about those who only walk home. */
EOT_fnc_endPatrol = {
	params ["_support"];
	_support set ["isFinished", true];
	private _group = _support get "group";
	if (!isNull _group && {(units _group) findIf {alive _x} >= 0}) then {
		_group setVariable ["DUO_exempt", false];
		A3E_AmbientAIGroups pushBackUnique _group;
	};
	private _isLost = [_support] call EOT_fnc_hasLostCar || {([_support] call EOT_fnc_ableMembers) isEqualTo []};
	if (!_isLost && {count ([_support] call EOT_fnc_entryOfPatrol) > 0}) then {
		(_support get "headquarters") set ["patrol", createHashMap];
	};
};
