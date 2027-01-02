/* What the squad has heard about ways off the island, people and work. Nothing is known at the start: papers,
   notes of soldiers, prisoners, talk over a meal, the radio and the players' own eyes bring it in. A lead is
   shared by the squad, written into the diary and marked on the map. New ones are added below the old ones. */

// [kind, source, landmark, detail, status, [name of its mark, position, label]] call EOT_fnc_addLead
EOT_fnc_addLead = {
	params ["_kind", "_source", "_landmark", "_detail", "_status", ["_mark", []]];
	private _leads = EOT_ops get "leads";
	private _isKnown = _leads findIf {
		(_x # 3) == _landmark && {(_x # 4) == _detail} && {(_x # 5) == _status}
	} >= 0;
	if (_isKnown) exitWith {};
	private _markName = "";
	if (_mark isNotEqualTo []) then {
		_mark params ["_id", "_position", "_label"];
		if (_status in ["closed", "departed"]) then {
			[_id] call EOT_fnc_removeMark;
		} else {
			([_kind, _status, _label] call EOT_fnc_markLook) params ["_type", "_colour", "_text"];
			[_id, _position, _type, _colour, _text] call EOT_fnc_setMark;
			_markName = [_id] call EOT_fnc_markName;
		};
	};
	private _lead = [_kind, _source, [dayTime, "HH:MM"] call BIS_fnc_timeToString, _landmark, _detail, _status, _markName];
	_leads pushBack _lead;
	{
		[_x, "EOT_fnc_showLead", [_lead]] call EOT_fnc_sendToPlayer;
		[_x, "EOT_fnc_announceLead", [_lead]] call EOT_fnc_sendToPlayer;
	} forEach (call A3E_fnc_GetPlayers);
};

// --- Ways off the island that the squad does not know about ---
// Without side effects: what is still possible, and was neither seen nor heard of
EOT_fnc_selectUnheard = {
	params ["_records", "_possibleStates"];
	_records select {
		(_x get "state") in _possibleStates && {!(_x getOrDefault ["isHeard", false])}
	}
};

EOT_fnc_markOfOpportunity = {
	params ["_opportunity"];
	private _label = ["Aircraft", "Boat"] select ((_opportunity get "kind") == "SEA");
	[_opportunity get "id", _opportunity get "position", _label]
};

EOT_fnc_markOfVessel = {
	params ["_vessel"];
	["VESSEL", _vessel get "mooring", "Boat with a pilot"]
};

EOT_fnc_markOfPort = {
	params ["_port"];
	[_port get "id", _port get "shore", "Ferry"]
};

// Each of these tells about one way, and remembers that the squad has heard of it
EOT_fnc_revealOpportunity = {
	params ["_opportunity", "_source"];
	_opportunity set ["isHeard", true];
	private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
	private _heading = [_opportunity get "corridor"] call EOT_fnc_compassName;
	private _detail = "%1 is not chained up. Head %2 until the coast is far behind you.";
	if ((_opportunity get "kind") == "AIR") then {
		_detail = "%1 has a transport that still flies. Little fuel. Go out to sea, %2 is the closest way, and stay above 40 m.";
	};
	[_opportunity get "kind", _source, _place, format [_detail, _opportunity get "label", _heading], "unconfirmed", [_opportunity] call EOT_fnc_markOfOpportunity] call EOT_fnc_addLead;
};

EOT_fnc_revealVessel = {
	params ["_vessel", "_source"];
	_vessel set ["isHeard", true];
	private _place = [_vessel get "mooring"] call EOT_fnc_describePlace;
	private _minutes = 10 * (1 max round (((_vessel get "sailAt") - time) / 600));
	["SEA", _source, _place, format ["A small boat sails from the shore %1, in about %2 minutes. The pilot does not count his passengers.", _place, _minutes], "unconfirmed", [_vessel] call EOT_fnc_markOfVessel] call EOT_fnc_addLead;
};

EOT_fnc_revealPort = {
	params ["_port", "_source"];
	_port set ["isHeard", true];
	["FERRY", _source, _port get "place", format ["A ferry sails from here: %1. The timetable is on a board at the shore.", [_port] call EOT_fnc_describeSailing], "unconfirmed", [_port] call EOT_fnc_markOfPort] call EOT_fnc_addLead;
};

EOT_fnc_revealPickup = {
	params ["_source"];
	(EOT_ops get "pickup") set ["isHeard", true];
	["ALLIED", _source, "communications centres", "The terminal of a communications centre can reach our people, as long as its mast stands. So can the radio of a military vehicle that is close enough to one.", "unconfirmed"] call EOT_fnc_addLead;
};

// Somebody knows one way that the squad has not heard of yet. Returns false when it knows them all
EOT_fnc_revealWay = {
	params ["_source"];
	private _ways = ([values (EOT_ops get "opportunities"), ["OPEN"]] call EOT_fnc_selectUnheard) apply {
		["OPPORTUNITY", _x]
	};
	_ways append (([[EOT_ops getOrDefault ["vessel", createHashMapFromArray [["state", "OVER"]]]], ["MOORED"]] call EOT_fnc_selectUnheard) apply {
		["VESSEL", _x]
	});
	_ways append (([values EOT_ports, ["MOORED", "SAILING"]] call EOT_fnc_selectUnheard) apply {
		["PORT", _x]
	});
	if !((EOT_ops get "pickup") getOrDefault ["isHeard", false]) then {
		_ways pushBack ["PICKUP", createHashMap];
	};
	if (_ways isEqualTo []) exitWith {
		false
	};
	(selectRandom _ways) params ["_name", "_way"];
	switch (_name) do {
		case "OPPORTUNITY": {[_way, _source] call EOT_fnc_revealOpportunity};
		case "VESSEL": {[_way, _source] call EOT_fnc_revealVessel};
		case "PORT": {[_way, _source] call EOT_fnc_revealPort};
		default {[_source] call EOT_fnc_revealPickup};
	};
	true
};

// What people talk about: a way off the island, or somebody who can help. Returns false when it is all known
EOT_fnc_tellNews = {
	params ["_position", "_source"];
	if (random 1 < 0.5) exitWith {
		[_source] call EOT_fnc_revealWay || {[_position, _source] call EOT_fnc_revealContact}
	};
	[_position, _source] call EOT_fnc_revealContact || {[_source] call EOT_fnc_revealWay}
};

// Some soldiers carry a note about their work, and officers more often
EOT_fnc_readNotes = {
	params ["_body"];
	private _chance = EOT_noteChances select (rankId _body >= 3);
	if (random 1 >= _chance) exitWith {};
	private _source = "Note of a soldier";
	if (random 1 < 0.5) exitWith {
		if !([_source] call EOT_fnc_revealWay) then {
			[getPosATL _body, _source] call EOT_fnc_revealClosestPost;
		};
	};
	if !([getPosATL _body, _source] call EOT_fnc_revealClosestPost) then {
		[_source] call EOT_fnc_revealWay;
	};
};

// Who listens to the army now and then hears about something that the squad has not found yet
EOT_fnc_sendChatter = {
	if (time < (EOT_ops get "nextChatter")) exitWith {};
	EOT_ops set ["nextChatter", time + ([480, 900] call EOT_fnc_randomBetween)];
	private _unheard = [values (EOT_ops get "opportunities"), ["OPEN"]] call EOT_fnc_selectUnheard;
	private _posts = call EOT_fnc_unknownPosts;
	if (_unheard isNotEqualTo [] && {random 1 < 0.5 || {_posts isEqualTo []}}) exitWith {
		private _opportunity = selectRandom _unheard;
		private _place = [_opportunity get "position"] call EOT_fnc_describePlace;
		["OPS", objNull, format ["The transport %1 is still waiting for its crew. Keep the guard there.", _place], createHashMapFromArray [
			["isBase", true],
			["onHeard", {
				params ["_transmission"];
				[_transmission get "opportunity", "Radio"] call EOT_fnc_revealOpportunity;
			}],
			["opportunity", _opportunity]
		]] call EOT_fnc_transmit;
	};
	if (_posts isEqualTo []) exitWith {};
	(selectRandom _posts) params ["", "_markerType", "", "_position"];
	private _text = format ["Supplies for the %1 %2 are on their way.", [_markerType] call EOT_fnc_postLabel, [_position] call EOT_fnc_describePlace];
	["OPS", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["onHeard", {
			params ["_transmission"];
			[_transmission get "post", "Radio"] call EOT_fnc_revealPostAt;
		}],
		["post", _position]
	]] call EOT_fnc_transmit;
};

// --- Client ---
EOT_fnc_leadName = {
	params ["_kind"];
	switch (_kind) do {
		case "AIR": {"By air"};
		case "SEA": {"By sea"};
		case "TOWN": {"Work"};
		case "FERRY": {"Ferry"};
		case "CONTACT": {"Contact"};
		default {"Allied pickup"};
	}
};

EOT_fnc_announceLead = {
	params ["_lead"];
	_lead params ["_kind", "_source", "", "_landmark", "", "_status"];
	[format ["%1: %2, %3 (%4). More in the diary, under Leads.", _source, toLowerANSI ([_kind] call EOT_fnc_leadName), _landmark, _status]] call EOT_fnc_inform;
};

EOT_fnc_showLead = {
	params ["_lead"];
	_lead params ["_kind", "_source", "_timeLabel", "_landmark", "_detail", "_status", "_markName"];
	private _kindName = [_kind] call EOT_fnc_leadName;
	// A click on the place in the diary moves the map there
	if (_markName != "") then {
		_landmark = format ["<marker name='%1'>%2</marker>", _markName, _landmark];
	};
	private _title = format ["%1 %2 (%3)", _timeLabel, _kindName, _status];
	private _text = format ["Where: %1<br/>Source: %2<br/>Status: %3<br/><br/>%4", _landmark, _source, _status, _detail];
	player createDiaryRecord ["EOT_leads", [_title, _text]];
};
