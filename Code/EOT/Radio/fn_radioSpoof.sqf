/* Players speak on the nets of the enemy: as a post that has gone silent, as somebody who has seen them
   elsewhere, or as headquarters. What the others believe follows from what they know, and never from chance.
   Who is found out is asked for a code word, or located roughly by the masts. Server only. */

EOT_spoofActions = [["CHECKIN", "All quiet at this post"], ["DECOY", "Report us somewhere else"], ["HOLDOFF", "Call off a check"], ["BAIT", "Ask for help there"]];

// --- Rules without side effects ---
// Ops / Transit moves boats and aircraft. Nobody gets a passage or a patrol by asking there
EOT_fnc_isInScope = {
	params ["_netId", "_action"];
	_netId != "OPS" || {_action == "DECOY"}
};

/* KNOWN, STALE or UNKNOWN is the name that is used. Returns BELIEVED, CALLBACK or BLOWN. A post that hears
   its own name, somebody who sees the players right now, and orders beyond the rank all give it away */
EOT_fnc_judgeSpoof = {
	params ["_identity", "_isOwnerListening", "_isContradicted", "_isInScope", "_isDoubted", "_earlierCalls"];
	switch (true) do {
		case (_identity != "UNKNOWN" && _isOwnerListening): {"BLOWN"};
		case (_isContradicted || !_isInScope): {"BLOWN"};
		case (_identity != "KNOWN" || _isDoubted || _earlierCalls >= EOT_spoofsPerName): {"CALLBACK"};
		default {"BELIEVED"};
	}
};

// Degrees to either side. Less than 0 when there is no mast to take a bearing
EOT_fnc_bearingError = {
	params ["_mastCount"];
	switch (true) do {
		case (_mastCount <= 0): {-1};
		case (_mastCount == 1): {40};
		default {22};
	}
};

// --- Names on the radio ---
// Whoever hears a post clearly knows its name from then on
EOT_fnc_learnCallsign = {
	params ["_state", "_transmission"];
	private _speaker = _transmission get "speaker";
	if (isNull _speaker || {side group _speaker == civilian} || {isPlayer _speaker}) exitWith {};
	private _postId = [_speaker] call EOT_fnc_postOf;
	private _channel = ((EOT_radio get "nets") get (_transmission get "net")) get "channel";
	(_state getOrDefault ["callsigns", createHashMap, true]) set [_postId, [[_postId] call EOT_fnc_callsignOfPost, _channel]];
};

// Is there still somebody at this post who would protest? Sleeping places are manned as long as nobody was there
EOT_fnc_isPostManned = {
	params ["_postId"];
	private _index = A3E_Zones findIf {
		(_x get "marker") == _postId
	};
	if (_index < 0) exitWith {
		allGroups findIf {[leader _x] call EOT_fnc_postOf == _postId && {(units _x) findIf {alive _x && {lifeState _x != "INCAPACITATED"}} >= 0}} >= 0
	};
	private _zone = A3E_Zones # _index;
	if !(_zone get "active") exitWith {
		!(_zone get "initialized") || {(_zone getOrDefault ["serializedgroups", []]) isNotEqualTo []}
	};
	(_zone getOrDefault ["groups", []]) findIf {
		(units _x) findIf {alive _x && {lifeState _x != "INCAPACITATED"}} >= 0
	} >= 0
};

// --- The page ---
// Places with a name around the player, closest first: [[name, position], ...]
EOT_fnc_spoofTargets = {
	params ["_player"];
	private _locations = nearestLocations [getPosATL _player, ["NameCityCapital", "NameCity", "NameVillage", "NameLocal"], 5000];
	((_locations select {text _x != ""}) select [0, 8]) apply {
		[text _x, locationPosition _x]
	}
};

EOT_fnc_draftOf = {
	params ["_state"];
	_state getOrDefault ["draft", createHashMapFromArray [["ACTION", 0], ["NAME", 0], ["TARGET", 0]], true]
};

// What the draft says: [action, post or "", KNOWN | STALE | UNKNOWN, target, net]
EOT_fnc_readDraft = {
	params ["_player", "_state"];
	private _draft = [_state] call EOT_fnc_draftOf;
	private _channel = _state get "channel";
	private _net = [_channel] call EOT_fnc_netOnChannel;
	private _callsigns = _state getOrDefault ["callsigns", createHashMap, true];
	private _posts = [""] + keys _callsigns;
	private _postId = _posts select ((_draft get "NAME") mod count _posts);
	private _identity = "UNKNOWN";
	if (_postId != "") then {
		// Names are given out again when a net changes its channel
		_identity = ["STALE", "KNOWN"] select (((_callsigns get _postId) # 1) == _channel);
	};
	private _targets = [_player] call EOT_fnc_spoofTargets;
	private _target = _targets param [(_draft get "TARGET") mod ((count _targets) max 1), ["here", getPosATL _player]];
	[(EOT_spoofActions select ((_draft get "ACTION") mod count EOT_spoofActions)) # 0, _postId, _identity, _target, _net getOrDefault ["id", ""]]
};

EOT_fnc_viewSpoof = {
	params ["_player"];
	if !([_player] call EOT_fnc_hasRadio) exitWith {
		[]
	};
	private _state = [_player] call EOT_fnc_prepareReceiver;
	if ("callback" in _state) exitWith {
		[_player, _state] call EOT_fnc_viewCallback
	};
	([_player, _state] call EOT_fnc_readDraft) params ["_action", "_postId", "_identity", "_target", "_netId"];
	private _name = "Unknown station";
	if (_postId != "") then {
		_name = ((_state get "callsigns") get _postId) # 0;
		if (_identity == "STALE") then {
			_name = _name + " [stale?]";
		};
	};
	private _bars = 0;
	if (_netId != "") then {
		_bars = [_player, _netId, getPosATL _player] call EOT_fnc_measureSignal;
	};
	private _wait = ceil ((_state getOrDefault ["nextSpoof", 0]) - time) max 0;
	private _isOff = (_state get "radioMode") == "OFF";
	private _hasBook = count ([_player, _netId] call EOT_fnc_validCodebook) > 0;
	private _lines = [
		format ["On %1. Uplink: %2.", ([_state get "channel"] call EOT_fnc_netOnChannel) getOrDefault ["name", "a dead channel"], [_bars] call EOT_fnc_signalWord],
		format ["You have to speak aloud. It can be heard %1 m away.", EOT_speakerGuardRange],
		["No codebook: you can't answer if they ask you back.", "You have the codebook of this net."] select _hasBook
	];
	if (_isOff) then {
		_lines = ["The radio is off."];
	};
	if (_netId == "OPS") then {
		_lines pushBack "Nobody gets a boat or an aircraft by asking here.";
	};
	private _actionIndex = EOT_spoofActions findIf {(_x # 0) == _action};
	["Speak on the radio", _lines, [
		["ACTION", "What", (EOT_spoofActions # _actionIndex) # 1, true],
		["NAME", "As whom", _name, true],
		["TARGET", "Where", _target # 0, true],
		["SEND", "Press and speak", ["8 s", format ["wait %1 s", _wait]] select (_wait > 0), _wait == 0 && {_netId != ""} && {!_isOff}]
	]]
};

EOT_fnc_useSpoof = {
	params ["_player", "", "_row"];
	private _state = [_player] call EOT_fnc_playerState;
	switch (_row) do {
		case "WORD";
		case "STALL";
		case "CUT": {
			[_player, _state, _row] call EOT_fnc_answerCallback;
		};
		case "SEND": {
			[_player, _state] call EOT_fnc_sendSpoof;
		};
		default {
			private _draft = [_state] call EOT_fnc_draftOf;
			_draft set [_row, (_draft get _row) + 1];
		};
	};
};

// --- On the air ---
EOT_fnc_sendSpoof = {
	params ["_player", "_state"];
	([_player, _state] call EOT_fnc_readDraft) params ["_action", "_postId", "_identity", "_target", "_netId"];
	_target params ["_targetName", "_targetPosition"];
	_state set ["nextSpoof", time + EOT_spoofCooldown # 0];
	// Speaking aloud is heard by whoever is near, whatever the mode of the radio
	if (([_player, EOT_speakerGuardRange] call EOT_fnc_findGuards) isNotEqualTo []) then {
		[_player, EOT_suspicionLimit] call EOT_fnc_addSuspicion;
	};
	private _name = "Station here";
	if (_postId != "") then {
		_name = [_postId] call EOT_fnc_callsignOfPost;
	};
	private _text = switch (_action) do {
		case "CHECKIN": {"%1. All quiet here, nothing to report."};
		case "DECOY": {"%1. We see them at %2, on foot. Moving away from us."};
		case "HOLDOFF": {"%1. The number is good, the check is done. Stand down."};
		default {"%1. We need help at %2. Send whoever is close."};
	};
	[_player, "Speaking. Don't run until it is through."] call EOT_fnc_informPlayer;
	[_netId, _player, format [_text, _name, _targetName], createHashMapFromArray [
		["side", A3E_VAR_Side_Ind],
		["action", _action],
		["postId", _postId],
		["identity", _identity],
		["position", [_targetPosition] call EOT_fnc_quantizePosition],
		["targetName", _targetName],
		["isBroken", {
			params ["_transmission"];
			private _player = _transmission get "speaker";
			!([_player] call EOT_fnc_hasRadio) || {isNull objectParent _player && {abs speed _player > 9}}
		}],
		["onSent", {
			params ["_transmission"];
			[_transmission] call EOT_fnc_hearSpoof;
		}],
		["onCancelled", {
			params ["_transmission"];
			private _player = _transmission get "speaker";
			if (isNull _player) exitWith {};
			([_player] call EOT_fnc_playerState) set ["nextSpoof", time + EOT_spoofCooldown # 1];
			[_player, "You have broken off. Nobody has understood you."] call EOT_fnc_informPlayer;
		}]
	]] call EOT_fnc_transmit;
};

/* What the others think is only heard on their net, like everything else they say. Who has switched his receiver
   off or stands in a blind spot does not get an answer. */
EOT_fnc_replyOnNet = {
	params ["_netId", "_text", ["_options", createHashMap]];
	private _reply = createHashMapFromArray [["isBase", true], ["duration", EOT_replyTime]];
	_reply merge [_options, true];
	[_netId, objNull, _text, _reply] call EOT_fnc_transmit;
};

// The others make up their minds
EOT_fnc_hearSpoof = {
	params ["_transmission"];
	private _player = _transmission get "speaker";
	private _state = [_player] call EOT_fnc_playerState;
	private _netId = _transmission get "net";
	private _postId = _transmission get "postId";
	private _position = getPosATL _player;
	// Nobody answers somebody whom no mast carries. Silence is all he gets
	private _bars = [_player, _netId, _position] call EOT_fnc_measureSignal;
	if (_bars <= 0) exitWith {};
	private _spoofs = EOT_radio getOrDefault ["spoofs", createHashMap, true];
	private _isOwnerListening = _postId != "" && {[_postId] call EOT_fnc_isPostManned};
	// Somebody has them in sight at this very moment
	private _isSeen = (values EOT_players) findIf {
		(_x get "hostileUntil") > time + EOT_hostileTime - 20
	} >= 0;
	private _action = _transmission get "action";
	private _isContradicted = _isSeen && {_action in ["DECOY", "HOLDOFF"]};
	private _isDoubted = _bars <= 2 || {([_position] call EOT_fnc_districtHeat) >= 2};
	private _verdict = [_transmission get "identity", _isOwnerListening, _isContradicted, [_netId, _action] call EOT_fnc_isInScope, _isDoubted, _spoofs getOrDefault [_postId, 0]] call EOT_fnc_judgeSpoof;
	// Twice from the same area within a few minutes is enough for a bearing, believed or not
	private _sentAt = (_state getOrDefault ["spoofedAt", []]) select {
		time - _x < EOT_bearingMemory
	};
	_sentAt pushBack time;
	_state set ["spoofedAt", _sentAt];
	switch (_verdict) do {
		case "BELIEVED": {
			[_transmission] call EOT_fnc_believeSpoof;
			if (count _sentAt >= 2) then {
				[_player, _netId] call EOT_fnc_takeBearing;
			};
		};
		case "CALLBACK": {
			// The time to answer starts when the question has been asked
			[_netId, "Control here. Say again, who is this? Give me today's word.", createHashMapFromArray [
				["spoof", _transmission],
				["onSent", {
					params ["_question"];
					private _transmission = _question get "spoof";
					private _player = _transmission get "speaker";
					if (isNull _player) exitWith {};
					([_player] call EOT_fnc_playerState) set ["callback", createHashMapFromArray [["transmission", _transmission], ["until", time + EOT_callbackTime]]];
					[_player, [_player, "SPOOF"] call EOT_fnc_personalService] call EOT_fnc_sendView;
				}]
			]] call EOT_fnc_replyOnNet;
		};
		default {
			private _answer = ["Negative. We see them here.", format ["This is %1. Who is using our name?", [_postId] call EOT_fnc_callsignOfPost]] select _isOwnerListening;
			[_netId, _answer] call EOT_fnc_replyOnNet;
			[_player, _transmission] call EOT_fnc_blowSpoof;
		};
	};
};

// --- When they believe it ---
EOT_fnc_believeSpoof = {
	params ["_transmission"];
	private _postId = _transmission get "postId";
	private _position = _transmission get "position";
	private _spoofs = EOT_radio get "spoofs";
	_spoofs set [_postId, (_spoofs getOrDefault [_postId, 0]) + 1];
	private _details = createHashMapFromArray [["side", _transmission get "side"]];
	private _isOfUse = true;
	switch (_transmission get "action") do {
		case "CHECKIN": {
			_isOfUse = [_postId] call EOT_fnc_delayCheckIn;
		};
		case "DECOY": {
			private _alert = ["SIGHTING", _position, 0, 200, EOT_decoyTime, _details] call EOT_fnc_raiseAlert;
			[_alert] call EOT_fnc_sendSearch;
		};
		case "HOLDOFF": {
			_isOfUse = call EOT_fnc_callOffCheck;
		};
		default {
			["MISSED", _position, 0, 200, EOT_decoyTime, _details] call EOT_fnc_raiseAlert;
		};
	};
	private _name = "station";
	if (_postId != "") then {
		_name = [_postId] call EOT_fnc_callsignOfPost;
	};
	private _answer = switch (_transmission get "action") do {
		case "CHECKIN": {["Understood, %1. We were not waiting for you.", "Good to hear you, %1. Carry on."] select _isOfUse};
		case "DECOY": {"Understood, %1. All units near %2, have a look there."};
		case "HOLDOFF": {["%1, there is no check open. Keep the net free.", "Understood, %1. The check is off."] select _isOfUse};
		default {"Hold on, %1. Help is on its way to %2."};
	};
	[_transmission get "net", "Control: " + format [_answer, _name, _transmission get "targetName"]] call EOT_fnc_replyOnNet;
};

// A post that is silent counts as manned for a while longer
EOT_fnc_delayCheckIn = {
	params ["_postId"];
	if ([_postId] call EOT_fnc_coverPatrol) exitWith {
		true
	};
	private _index = A3E_Zones findIf {
		(_x get "marker") == _postId
	};
	private _post = (EOT_radio get "posts") getOrDefault [_index, createHashMap];
	if ((_post getOrDefault ["silentUntil", -1]) < 0) exitWith {
		false
	};
	_post set ["silentUntil", (_post get "silentUntil") + EOT_checkInGain];
	true
};

/* Answers for the registry when a guard waits for a number, which helps a teammate at the desk. Otherwise the
   search for missing prisoners pauses. What somebody has seen himself stays seen. */
EOT_fnc_callOffCheck = {
	private _asked = (call A3E_fnc_GetPlayers) select {
		count (([_x] call EOT_fnc_playerState) get "serialCheck") > 0
	};
	if (_asked isNotEqualTo []) exitWith {
		private _check = ([_asked # 0] call EOT_fnc_playerState) get "serialCheck";
		[_asked # 0, _check get "number", true, true] call EOT_fnc_answerSerial
	};
	private _checks = (EOT_memory get "alerts") select {
		(_x get "kind") == "BREAKOUT" && {!("heldUntil" in _x)}
	};
	{
		_x set ["heldUntil", time + EOT_holdOffTime];
	} forEach _checks;
	_checks isNotEqualTo []
};

// --- When they ask back ---
// The codebook for the channel that this net uses now, or an empty map
EOT_fnc_validCodebook = {
	params ["_player", "_netId"];
	private _channel = ((EOT_radio get "nets") getOrDefault [_netId, createHashMap]) getOrDefault ["channel", -1];
	private _books = ([_player] call EOT_fnc_pouchOf) select {
		(_x get "kind") == "CODEBOOK" && {(_x get "net") == _netId} && {(_x get "channel") == _channel}
	};
	_books param [0, createHashMap]
};

EOT_fnc_viewCallback = {
	params ["_player", "_state"];
	private _callback = _state get "callback";
	private _book = [_player, (_callback get "transmission") get "net"] call EOT_fnc_validCodebook;
	private _hasBook = count _book > 0;
	private _wordLabel = "Read the code word";
	if (_hasBook) then {
		_wordLabel = format ["Read the code word (%1)", _book get "word"];
	};
	["They ask who you are", [
		format ["""Who is this? Give me today's word."" About %1 seconds.", ceil ((_callback get "until") - time) max 0],
		["Officers carry codebooks, and dealers sell them now and then.", "The word is in your codebook."] select _hasBook
	], [
		["WORD", _wordLabel, ["no codebook for this net", ""] select _hasBook, _hasBook],
		["STALL", "Stall: ""Say again?""", "", !(_callback getOrDefault ["hasStalled", false])],
		["CUT", "Say nothing and switch off", "", true]
	]]
};

EOT_fnc_answerCallback = {
	params ["_player", "_state", "_answer"];
	private _callback = _state getOrDefault ["callback", createHashMap];
	if (count _callback == 0) exitWith {};
	private _transmission = _callback get "transmission";
	if (_answer != "CUT" && {([_player, EOT_speakerGuardRange] call EOT_fnc_findGuards) isNotEqualTo []}) then {
		[_player, EOT_suspicionLimit] call EOT_fnc_addSuspicion;
	};
	switch (_answer) do {
		case "WORD": {
			_state deleteAt "callback";
			[_transmission] call EOT_fnc_believeSpoof;
		};
		case "STALL": {
			// It wins time to find the word, and costs some of it
			_callback set ["hasStalled", true];
			_callback set ["until", (_callback get "until") - 4];
		};
		default {
			_state deleteAt "callback";
			[_transmission get "net", "Control: no word, no answer. That was none of ours. All stations, forget that last call."] call EOT_fnc_replyOnNet;
			[_player, _transmission] call EOT_fnc_blowSpoof;
		};
	};
};

// Once a second. Silence is an answer as well
EOT_fnc_updateSpoofs = {
	{
		private _state = [_x] call EOT_fnc_playerState;
		if ("callback" in _state && {time > ((_state get "callback") get "until")}) then {
			[_x, _state, "CUT"] call EOT_fnc_answerCallback;
			[_x, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
		};
	} forEach (call A3E_fnc_GetPlayers);
	private _baitAt = EOT_radio getOrDefault ["baitAt", -1];
	if (_baitAt > 0 && {time > _baitAt}) then {
		EOT_radio set ["baitAt", -1];
		call EOT_fnc_sendBait;
	};
};

// --- When it goes wrong ---
EOT_fnc_blowSpoof = {
	params ["_player", "_transmission"];
	private _netId = _transmission get "net";
	private _postId = _transmission get "postId";
	{
		(_x getOrDefault ["callsigns", createHashMap, true]) deleteAt _postId;
	} forEach (values EOT_players);
	[_player, _netId] call EOT_fnc_takeBearing;
	[getPosATL _player] call EOT_fnc_raiseHeat;
	[_netId, false] call EOT_fnc_requestShift;
	EOT_radio set ["baitAt", time + ([120, 300] call EOT_fnc_randomBetween)];
};

/* Each mast that stands gives a direction, and it is not a good one. Headquarters gets a wide area in that
   direction and never the place itself. */
EOT_fnc_takeBearing = {
	params ["_player", "_netId"];
	private _masts = (EOT_radio get "masts") select {
		_x get "isIntact" && {((_x get "position") distance2D _player) < EOT_uplinkRange}
	};
	private _error = [count _masts] call EOT_fnc_bearingError;
	if (_error < 0) exitWith {};
	private _mast = [_masts, [], {(_x get "position") distance2D _player}, "ASCEND"] call BIS_fnc_sortBy select 0;
	private _from = _mast get "position";
	private _bearing = (_from getDir _player) + ([-_error, _error] call EOT_fnc_randomBetween);
	private _distance = (round ((_from distance2D _player) / 1000) max 1) * 1000;
	private _centre = [_from getPos [_distance, _bearing]] call EOT_fnc_quantizePosition;
	private _text = format ["Somebody is playing with us on this net. Bearing %1 from the mast %2.", [[_bearing mod 360] call EOT_fnc_quantizeHeading] call EOT_fnc_compassName, [_from] call EOT_fnc_describePlace];
	[_netId, objNull, _text, createHashMapFromArray [
		["isBase", true],
		["position", _centre],
		["onSent", {
			params ["_transmission"];
			["MISSED", _transmission get "position", 0, 800, 480] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};

/* Now they play as well: a call that sounds too good. There is always something wrong with it, for those who
   have listened before: no post on this island has that name. */
EOT_fnc_sendBait = {
	private _open = (values (EOT_ops get "opportunities")) select {
		(_x get "state") == "OPEN"
	};
	if (_open isEqualTo []) exitWith {};
	private _opportunity = selectRandom _open;
	private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
	["LOCAL", objNull, format ["Zulu-0 here. The guards %1 are withdrawn. Nobody is left there.", _place], createHashMapFromArray [["isBase", true]]] call EOT_fnc_transmit;
};
