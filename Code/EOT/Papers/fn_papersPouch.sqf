/* The papers that a player carries: identity cards, travel passes, tickets, letters of introduction and
   codebooks. Each is genuine, borrowed or forged, and its flaws can be read before it is shown to anybody.
   They belong to the person: an arrest puts them into the locker of that jailhouse. Server only. */

EOT_paperNames = createHashMapFromArray [
	["ID", "Identity card"], ["PASS", "Travel pass"], ["TICKET", "Ferry ticket"], ["INTRO", "Letter of introduction"], ["CODEBOOK", "Codebook"]
];
EOT_civilianNames = ["Nikos Petridis", "Andreas Vlachos", "Giorgos Manolis", "Dimitris Kazan", "Kostas Raptis", "Stelios Markou", "Yannis Floros", "Petros Lazaridis", "Christos Zervas", "Alexis Doukas"];

// --- Rules without side effects ---
// What is wrong with a paper, in plain words. A good forgery only fails when somebody asks for its number
EOT_fnc_paperTells = {
	params ["_paper", ["_currentTime", 0]];
	private _tells = [];
	switch (_paper get "origin") do {
		case "borrowed": {
			_tells pushBack "the photo shows somebody else";
		};
		case "forged": {
			if ((_paper get "quality") == "rough") then {
				_tells append ["the seal is smudged", "a date cannot be right"];
			};
		};
	};
	private _expiresAt = _paper getOrDefault ["expiresAt", -1];
	if (_expiresAt >= 0 && {_currentTime > _expiresAt}) then {
		_tells pushBack "it has run out";
	};
	_tells
};

// Registries know their own numbers, until somebody reports the card as missing
EOT_fnc_isSerialGood = {
	params ["_paper", "_currentTime"];
	private _revokedAt = _paper getOrDefault ["revokedAt", -1];
	private _isRevoked = _revokedAt >= 0 && {_currentTime >= _revokedAt};
	(_paper get "origin") != "forged" && {!_isRevoked}
};

/* [papers shown, kinds needed, is the face known, is the post on alert, time, port] call EOT_fnc_judgePapers.
   Returns [PASS, ""], [SERIAL, kind], [MISSING, kind] or [FAIL, reason]. No chance is involved */
EOT_fnc_judgePapers = {
	params ["_papers", "_needs", "_isKnown", "_isAlert", "_currentTime", "_port"];
	if (_isKnown) exitWith {
		["FAIL", "was recognised"]
	};
	private _verdict = ["PASS", ""];
	{
		private _kind = _x;
		private _index = _papers findIf {
			(_x get "kind") == _kind && {_kind != "TICKET" || {(_x get "port") == _port}}
		};
		if (_index < 0) exitWith {
			_verdict = ["MISSING", _kind];
		};
		private _paper = _papers # _index;
		private _tells = [_paper, _currentTime] call EOT_fnc_paperTells;
		private _isBorrowed = (_paper get "origin") == "borrowed";
		if (_tells isNotEqualTo [] && {!_isBorrowed || {count _tells > 1}}) exitWith {
			_verdict = ["FAIL", "carries bad papers"];
		};
		if (_kind == "ID" && {_isBorrowed || _isAlert}) then {
			_verdict = ["SERIAL", _kind];
		};
	} forEach _needs;
	_verdict
};

// --- The pouch ---
EOT_fnc_pouchOf = {
	params ["_player"];
	([_player] call EOT_fnc_playerState) get "pouch"
};

// [kind, name, origin, quality] call EOT_fnc_makePaper
EOT_fnc_makePaper = {
	params ["_kind", "_name", "_origin", ["_quality", ""], ["_details", createHashMap]];
	private _paper = createHashMapFromArray [
		["kind", _kind],
		["name", _name],
		["origin", _origin],
		["quality", _quality],
		["serial", format ["%1-%2", 100 + floor random 900, 1000 + floor random 9000]],
		["expiresAt", -1],
		["port", ""],
		["revokedAt", -1],
		["isShown", false]
	];
	_paper merge [_details, true];
	_paper
};

EOT_fnc_givePaper = {
	params ["_player", "_paper"];
	private _pouch = [_player] call EOT_fnc_pouchOf;
	_pouch pushBack _paper;
	// The first card is the one that is shown, until the player picks another
	if ((_paper get "kind") == "ID" && {_pouch findIf {(_x get "kind") == "ID" && {_x get "isShown"}} < 0}) then {
		_paper set ["isShown", true];
	};
	[_player, format ["%1: %2. See Your papers.", EOT_paperNames get (_paper get "kind"), _paper get "name"]] call EOT_fnc_informPlayer;
};

// What he puts on the desk: one identity card, and everything else of use there
EOT_fnc_shownPapers = {
	params ["_player"];
	([_player] call EOT_fnc_pouchOf) select {
		_x get "isShown" || {(_x get "kind") in ["PASS", "TICKET"]}
	}
};

EOT_fnc_findPaper = {
	params ["_player", "_kind"];
	private _pouch = [_player] call EOT_fnc_pouchOf;
	_pouch param [_pouch findIf {(_x get "kind") == _kind}, createHashMap]
};

EOT_fnc_takePaper = {
	params ["_player", "_paper"];
	private _pouch = [_player] call EOT_fnc_pouchOf;
	private _index = _pouch findIf {
		(_x get "serial") == (_paper get "serial")
	};
	if (_index >= 0) then {
		_pouch deleteAt _index;
	};
};

EOT_fnc_describePaper = {
	params ["_paper"];
	private _tells = [_paper, time] call EOT_fnc_paperTells;
	private _text = format ["%1, %2, no. %3", EOT_paperNames get (_paper get "kind"), _paper get "name", _paper get "serial"];
	if ((_paper get "expiresAt") > time) then {
		_text = format ["%1, good for %2 more minutes", _text, ceil (((_paper get "expiresAt") - time) / 60)];
	};
	if (_tells isEqualTo []) exitWith {
		_text + ". Nothing looks wrong."
	};
	format ["%1. Look closely: %2.", _text, _tells joinString ", "]
};

// --- The page "Your papers" ---
EOT_fnc_viewPouch = {
	params ["_player"];
	private _pouch = [_player] call EOT_fnc_pouchOf;
	private _picked = ([_player] call EOT_fnc_playerState) getOrDefault ["pickedPaper", ""];
	private _lines = ["You carry no papers."];
	if (_pouch isNotEqualTo []) then {
		_lines = ["Pick a paper to look at it. Only the identity card marked as shown goes on the desk. A search finds all of them."];
	};
	private _rows = _pouch apply {
		private _mark = ["", "shown"] select (_x get "isShown");
		["PICK:" + (_x get "serial"), format ["%1, %2", EOT_paperNames get (_x get "kind"), _x get "name"], _mark, true]
	};
	private _index = _pouch findIf {
		(_x get "serial") == _picked
	};
	if (_index >= 0) then {
		private _paper = _pouch # _index;
		_lines = [[_paper] call EOT_fnc_describePaper];
		if ((_paper get "kind") == "ID") then {
			_rows pushBack ["SHOW", "Show this card at checks", "", !(_paper get "isShown")];
		};
		private _teammate = [_player] call EOT_fnc_findTeammate;
		if (!isNull _teammate) then {
			_rows pushBack ["GIVE", format ["Give it to %1", name _teammate], "", true];
		};
		_rows pushBack ["THROW", "Throw it away", "", true];
	};
	["Your papers", _lines, _rows]
};

EOT_fnc_usePouch = {
	params ["_player", "", "_row"];
	private _state = [_player] call EOT_fnc_playerState;
	private _pouch = _state get "pouch";
	if ((_row select [0, 5]) == "PICK:") exitWith {
		_state set ["pickedPaper", _row select [5]];
	};
	private _index = _pouch findIf {
		(_x get "serial") == (_state getOrDefault ["pickedPaper", ""])
	};
	if (_index < 0) exitWith {};
	private _paper = _pouch # _index;
	switch (_row) do {
		case "SHOW": {
			{
				_x set ["isShown", false];
			} forEach _pouch;
			_paper set ["isShown", true];
		};
		case "GIVE": {
			private _teammate = [_player] call EOT_fnc_findTeammate;
			if (!isNull _teammate) then {
				[_player, _paper] call EOT_fnc_takePaper;
				_paper set ["isShown", false];
				[_teammate, _paper] call EOT_fnc_givePaper;
			};
		};
		case "THROW": {
			[_player, _paper] call EOT_fnc_takePaper;
		};
	};
};

// --- Papers in the world ---
// On a dead civilian is his own card, and on an officer now and then a codebook
EOT_fnc_searchPapers = {
	params ["_player", "_body", "_isSoldier"];
	if (!_isSoldier) exitWith {
		if (random 1 < 0.7) then {
			// Sooner or later somebody misses him
			private _details = createHashMapFromArray [["revokedAt", time + ([900, 2700] call EOT_fnc_randomBetween)]];
			[_player, ["ID", selectRandom EOT_civilianNames, "borrowed", "", _details] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
	};
	if (rankId _body >= 3 && {random 1 < 0.5}) then {
		[_player] call EOT_fnc_giveCodebook;
	};
};

// Good for one net, until that net changes its channel
EOT_fnc_giveCodebook = {
	params ["_player", ["_netId", ""]];
	if (_netId == "") then {
		_netId = selectRandom ["LOCAL", "SECTOR"];
	};
	private _net = (EOT_radio get "nets") get _netId;
	private _word = selectRandom ["OLIVE", "HARBOUR", "LANTERN", "MARBLE", "SPARROW", "ANCHOR"];
	private _details = createHashMapFromArray [["net", _netId], ["channel", _net get "channel"], ["word", _word]];
	[_player, ["CODEBOOK", _net get "name", "legit", "", _details] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
};

/* Arrested: money, goods and papers go to the same place as the rest of his things. Nothing comes back by
   itself. */
EOT_fnc_seizePapers = {
	params ["_player", "_evidence"];
	private _state = [_player] call EOT_fnc_playerState;
	private _pocket = _state get "pocket";
	private _hasAnything = (_state get "pouch") isNotEqualTo [] || {(_pocket get "cash") > 0} || {(_pocket get "can") >= 0} || {(_pocket get "spares") > 0} || {(_pocket get "cargo") isNotEqualTo []};
	if (_hasAnything) then {
		_evidence pushBack createHashMapFromArray [["owner", name _player], ["pocket", _pocket], ["pouch", _state get "pouch"]];
	};
	_state set ["pocket", call EOT_fnc_emptyPocket];
	_state set ["pouch", []];
};

// Somebody takes a bundle out of a locker. It need not be his own
EOT_fnc_takeEvidence = {
	params ["_player", "_evidence", "_index"];
	private _bundle = _evidence deleteAt _index;
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _found = _bundle get "pocket";
	_pocket set ["can", (_pocket get "can") max (_found get "can")];
	_pocket set ["spares", (_pocket get "spares") + (_found get "spares")];
	(_pocket get "cargo") append (_found get "cargo");
	[_player, _found get "cash"] call EOT_fnc_changeCash;
	{
		_x set ["isShown", false];
		[_player, _x] call EOT_fnc_givePaper;
	} forEach (_bundle get "pouch");
};

EOT_fnc_viewLocker = {
	params ["_player", "_service"];
	private _evidence = (_service get "jail") get "evidence";
	private _lines = ["Weapons and clothes are in the box itself. Money and papers are in envelopes."];
	private _rows = [];
	{
		_rows pushBack [format ["TAKE:%1", _forEachIndex], format ["Envelope of %1", _x get "owner"], "", true];
	} forEach _evidence;
	if (_evidence isEqualTo []) then {
		_lines pushBack "There are no envelopes.";
	};
	["Locker of the jailhouse", _lines, _rows]
};

EOT_fnc_useLocker = {
	params ["_player", "_service", "_row"];
	private _jail = _service get "jail";
	[_player, _jail get "evidence", parseNumber (_row select [5])] call EOT_fnc_takeEvidence;
};
