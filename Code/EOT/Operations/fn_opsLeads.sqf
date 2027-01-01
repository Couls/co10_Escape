/* What the squad has heard about ways off the island. A lead is a rumour in plain words, shared by the
   squad and written into the diary. New ones are added below the old ones: nothing is overwritten, and
   nothing appears on the map. */

// [kind, source, landmark, detail, status] call EOT_fnc_addLead
EOT_fnc_addLead = {
	params ["_kind", "_source", "_landmark", "_detail", "_status"];
	private _leads = EOT_ops get "leads";
	private _isKnown = _leads findIf {
		(_x # 3) == _landmark && {(_x # 4) == _detail} && {(_x # 5) == _status}
	} >= 0;
	if (_isKnown) exitWith {};
	private _lead = [_kind, _source, [dayTime, "HH:MM"] call BIS_fnc_timeToString, _landmark, _detail, _status];
	_leads pushBack _lead;
	{
		[_x, "EOT_fnc_showLead", [_lead]] call EOT_fnc_sendToPlayer;
	} forEach (call A3E_fnc_GetPlayers);
};

// The notes that were hidden in the prison: one lead for each way out
EOT_fnc_seedLeads = {
	private _opportunities = values (EOT_ops get "opportunities");
	{
		_x params ["_kind", "_detail"];
		private _ofThisKind = _opportunities select {
			(_x get "kind") == _kind
		};
		if (_ofThisKind isNotEqualTo []) then {
			private _opportunity = selectRandom _ofThisKind;
			private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
			private _heading = [_opportunity get "corridor"] call EOT_fnc_compassName;
			[_kind, "Note in the prison", _place, format [_detail, _opportunity get "label", _heading], "unconfirmed"] call EOT_fnc_addLead;
		};
	} forEach [
		["AIR", "%1 has a transport that still flies. Little fuel. Go out to sea, %2 is the closest way, and stay above 40 m."],
		["SEA", "%1 is not chained up. Head %2 until the coast is far behind you."]
	];
	private _vessel = EOT_ops getOrDefault ["vessel", createHashMap];
	if (count _vessel > 0) then {
		private _place = [_vessel get "mooring"] call EOT_fnc_describePlace;
		["SEA", "Note in the prison", _place, format ["A small boat sails from the shore %1, in about an hour. The pilot does not count his passengers.", _place], "unconfirmed"] call EOT_fnc_addLead;
	};
	["ALLIED", "Note in the prison", "communications centres", "The terminal of a communications centre can reach our people, as long as its mast stands. So can the radio of a military vehicle that is close enough to one.", "unconfirmed"] call EOT_fnc_addLead;
};

// Who listens to Ops / Transit now and then hears about something that is still open
EOT_fnc_sendChatter = {
	if (time < (EOT_ops get "nextChatter")) exitWith {};
	EOT_ops set ["nextChatter", time + ([480, 900] call EOT_fnc_randomBetween)];
	private _open = (values (EOT_ops get "opportunities")) select {
		(_x get "state") == "OPEN"
	};
	if (_open isEqualTo []) exitWith {};
	private _opportunity = selectRandom _open;
	private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
	private _text = format ["Transport %1 is still waiting for its crew. Keep the guard there.", _place];
	["OPS", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["lead", [_opportunity get "kind", "Radio", _place, _text, "unconfirmed"]]
	]] call EOT_fnc_transmit;
};

// Papers taken from the enemy name one place that the squad has not seen yet
EOT_fnc_readDocuments = {
	private _unseen = (values (EOT_ops get "opportunities")) select {
		(_x get "state") == "OPEN" && {!(_x get "isObserved")}
	};
	if (_unseen isEqualTo []) exitWith {};
	private _opportunity = selectRandom _unseen;
	private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
	[_opportunity get "kind", "Captured papers", _place, format ["A guard roster names %1.", _opportunity get "label"], "unconfirmed"] call EOT_fnc_addLead;
};

// --- Client ---
EOT_fnc_showLead = {
	params ["_lead"];
	_lead params ["_kind", "_source", "_timeLabel", "_landmark", "_detail", "_status"];
	private _kindName = switch (_kind) do {
		case "AIR": {"By air"};
		case "SEA": {"By sea"};
		case "TOWN": {"Town"};
		case "FERRY": {"Ferry"};
		case "CONTACT": {"Contact"};
		default {"Allied pickup"};
	};
	private _title = format ["%1 %2 (%3)", _timeLabel, _kindName, _status];
	private _text = format ["Where: %1<br/>Source: %2<br/>Status: %3<br/><br/>%4", _landmark, _source, _status, _detail];
	player createDiaryRecord ["EOT_leads", [_title, _text]];
};
