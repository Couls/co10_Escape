/* The receiver of a player: shows what it picks up, clicks quietly, and keeps a personal log.
   Runs on the machine of the player. */

// [call index, net, channel, text, bars, where from, mode, is it a call in a fight]
EOT_fnc_receiveIntercept = {
	params ["_callIndex", "_netName", "_channel", "_text", "_bars", "_origin", "_mode", ["_isUrgent", false]];
	if (!hasInterface) exitWith {};
	// Two speakers next to each other would otherwise repeat the same message
	private _received = missionNamespace getVariable ["EOT_receivedCalls", []];
	if (_callIndex in _received) exitWith {};
	_received pushBack _callIndex;
	if (count _received > 50) then {
		_received deleteAt 0;
	};
	EOT_receivedCalls = _received;

	call EOT_fnc_playSquelch;
	[_text] call EOT_fnc_rememberHeard;
	[_netName, _channel, _callIndex, _text, _bars, _origin, _mode, _isUrgent] call EOT_fnc_showRadio;
	[_channel, _netName, _bars] call EOT_fnc_noteChannel;
	private _recent = EOT_receiver get "recent";
	_recent insert [0, [[[_channel, _callIndex] call EOT_fnc_formatCall, _text]]];
	_recent resize (count _recent min 4);
	private _source = "";
	if (_origin != "") then {
		_source = format [" (from: %1)", _origin];
	};
	private _title = format ["%1 %2, %3", [dayTime, "HH:MM"] call BIS_fnc_timeToString, _netName, [_channel, _callIndex] call EOT_fnc_formatCall];
	player createDiaryRecord ["EOT_radioLog", [_title, _text + _source]];
};

// One short click, never louder than footsteps and never twice within two seconds
EOT_fnc_playSquelch = {
	if (time < (missionNamespace getVariable ["EOT_nextSquelch", 0])) exitWith {};
	EOT_nextSquelch = time + 2;
	playSoundUI ["a3\dubbing_radio_f\sfx\in2a.ogg", EOT_squelchVolume, 1];
};

EOT_fnc_showRadioState = {
	params ["_channel", "_netName", "_mode", "_knownChannels", "_isQuiet"];
	private _channels = EOT_receiver get "channels";
	{
		if !(_x in _knownChannels) then {
			_channels deleteAt _x;
		};
	} forEach (keys _channels);
	{
		if !(_x in _channels) then {
			[_x, "not identified", 0] call EOT_fnc_noteChannel;
		};
	} forEach _knownChannels;
	[_channel, _netName, (_channels getOrDefault [_channel, ["", 0]]) # 1] call EOT_fnc_noteChannel;
	EOT_receiver set ["channel", _channel];
	EOT_receiver set ["netName", _netName];
	EOT_receiver set ["mode", _mode];
	if (_isQuiet) exitWith {};
	// Who switches it off does not want to read on. The log has the rest
	if (_mode == "OFF") then {
		EOT_radioMessages = [];
	};
	private _text = switch (_mode) do {
		case "SPEAKER": {"Speaker on. People close by can hear it, guards too."};
		case "OFF": {"Receiver off."};
		default {"Earpiece in. Nobody else can hear it."};
	};
	[_netName, _channel, 0, _text, 0, "", _mode] call EOT_fnc_showRadio;
};

// --- Radios in the inventory of a body or a pile ---
// The window comes a moment after the event, and is a new one each time
EOT_fnc_watchInventory = {
	disableSerialization;
	private _giveUpAt = uiTime + 3;
	waitUntil {
		!isNull findDisplay 602 || {uiTime > _giveUpAt}
	};
	private _display = findDisplay 602;
	if (isNull _display || {_display getVariable ["EOT_isWatched", false]}) exitWith {};
	_display setVariable ["EOT_isWatched", true];
	// One of them keeps coming, whether the mouse moves or not
	_display displayAddEventHandler ["MouseMoving", {call EOT_fnc_markFreshRadios}];
	_display displayAddEventHandler ["MouseHolding", {call EOT_fnc_markFreshRadios}];
};

EOT_fnc_askAboutRadios = {
	params ["_holders"];
	EOT_openHolders = _holders;
	EOT_freshLists = [];
	[player, _holders] remoteExecCall ["EOT_fnc_requestRadioCheck", 2];
};

/* The answer of the server. Arma shows what lies on the ground in list 632, and an opened body or box in list
   640. It names the opened one first, and the ground alone when there is nothing else. */
EOT_fnc_showFreshRadios = {
	params ["_holders", "_areFresh"];
	// He may have gone on to another body since
	if (_holders isNotEqualTo (missionNamespace getVariable ["EOT_openHolders", []])) exitWith {};
	_holders params ["", ["_ground", objNull]];
	private _lists = [[640], [632]];
	if (isNull _ground) then {
		_lists = [[640, 632], []];
	};
	EOT_freshLists = [];
	{
		if (_x) then {
			EOT_freshLists append (_lists # _forEachIndex);
		};
	} forEach _areFresh;
	if (EOT_freshLists isNotEqualTo []) then {
		["[NEW CHANNEL] There is a radio here with a channel that you don't have."] call EOT_fnc_inform;
	};
};

// Arma fills its lists again whenever something moves, so the mark has to be set again as well
EOT_fnc_markFreshRadios = {
	params ["_display"];
	{
		private _list = _display displayCtrl _x;
		for "_row" from 0 to (lbSize _list - 1) do {
			if ((_list lbData _row) == "ItemRadio") then {
				_list lbSetText [_row, (["ItemRadio"] call EOT_fnc_itemName) + " [NEW CHANNEL]"];
				_list lbSetColor [_row, [0.95, 0.75, 0.2, 1]];
			};
		};
	} forEach EOT_freshLists;
};

EOT_fnc_createDiary = {
	{
		player createDiarySubject _x;
	} forEach [
		["EOT_radioLog", "Radio Log"],
		["EOT_contacts", "Contacts / Seen By"],
		["EOT_leads", "Opportunities / Leads"],
		["EOT_help", "Escape 2.0"]
	];
	// The newest record is on top, so the first one to read comes last
	{
		player createDiaryRecord ["EOT_help", _x];
	} forEach [
		["False calls", "With a radio you can speak to them yourself, in the lower part of the radio window (Ctrl+Shift+O). Use the name of a post that has gone silent, because one that still lives will protest. You have to speak aloud. If they ask for a code word, you need their codebook. Officers carry them. Who is found out is located, roughly."],
		["Contacts", "Smugglers, people from the resistance and dealers live in some of the towns, away from the main street. You hear of them in talk over a meal and from each other. Don't park an army truck at their door, and don't let soldiers see you with them."],
		["Papers and ferries", "Your papers are under What you carry (Ctrl+Shift+I), with what is wrong with them. At a check, 3 shows them and 4 offers money. Borrowed cards are asked about by radio, and bad forgeries are seen at once. Ferries sail from a few ports: the board at the shore has the timetable. Off the island you need a card, a travel pass and a ticket."],
		["Towns", "Every part of the island has a town with a shop and work, and there are fuel stations. Ctrl+E deals with whoever or whatever is in front of you, and Ctrl+Shift+I shows what you carry, papers too. Money is on dead soldiers, in tills and in honest work. Fuel costs money. Lamps and pumps need the generator of the place. Who has been robbed reaches for a phone as soon as you look away."],
		["Prison", "Your things are in a locker outside the jailhouse. Hold the key shown to work on your cuffs while no guard looks. With teammates close by, wait until they start a fight. By day you are let out into the yard, without cuffs. It is fenced. Cut the wire while no guard looks, which is quicker with a tool, take the key from a guard you have knocked out, or pay one of them to leave the gate open."],
		["Clothes", "You start in civilian clothes. Soldiers shoot at body armour, a helmet or a weapon that shows, and not at a uniform, a cap or a plain chest rig. When you are hunted, get out of sight and change: clothes lie in boxes, in piles and on bodies, and the key is shown next to them. Taking off body armour or a helmet counts as well. If nobody sees it, they lose you, headquarters goes on looking for the old outfit at the last place, and the alarm goes down a little. It does not help if somebody watches, if the new outfit is wanted too, or against a guard who knows your face. A wanted vehicle stays wanted."],
		["Guards", "Without body armour, a helmet and a weapon you pass as harmless until you run past a guard or meet somebody who knows your face. The guards of the first prison know all of you: don't let them see you outside its walls. When a guard stops you, raise your hands with Ctrl+H. Answer with 1 (explain) or 2 (say nothing). Who runs gets one warning shot."],
		["Radio", "Search a dead soldier to take his radio. The whole army speaks on one channel, and the radio is set to the one that was in use when he died. When they change it, yours goes quiet. You need a fresh one, from a body, an army vehicle or a dealer, unless you hear the warning in time. In the inventory of a body, [NEW CHANNEL] marks a radio with a channel that you don't have. Ctrl+Shift+O opens it, Ctrl+Shift+T changes the channel, and Ctrl+Shift+M switches between earpiece, speaker and off.<br /><br />The squads call out what they do: who is pinning you, which side they come from, when they fall back, and what they see you do. A soldier needs about eight seconds to report you. Stop him in time and headquarters learns nothing."],
		["Stopping cars", "Stand still in the road and look at the driver, or point a gun at him. He pulls over, steps on it or turns round. At the roadside Ctrl+E asks him about the road ahead. Point a gun at a car that has stopped, and everybody gets out. The driver reports you and his plate once he has found a phone."],
		["Getting around", "Stop a car and ask for a lift with Ctrl+E, call a taxi from a payphone in a town, or wait at a bus stop, where the timetable tells when the next one comes. Put away weapons, body armour and helmets. Whoever pays is put into a seat, and the others have a moment to get in. The action menu has Let me out here. If a guard stops the car, raise your hands as usual, and the driver goes on afterwards."],
		["Fists", "Stand next to a civilian and hold Knock him down in the action menu. Nobody dies and it is no war crime. From behind it always works, and he can't describe you. He calls the police when he wakes up, and so does anybody who sees it."],
		["The map", "Shops, fuel stations and jailhouses are on it from the start. Everything else you have to find out: search soldiers and above all officers, pick up papers, talk to prisoners and over a meal, listen to the radio, and look around. Orange marks with a question mark are hearsay, and green ones you have seen. Depots, roadblocks and the other posts of the army appear when you see them or hear of them."],
		["Ways off the island", "By air, by sea, or with the pickup that our people send. You leave by air 2.5 km beyond the coast and higher than 40 m, and by sea 1.5 km out, both in the direction given in your leads. Everybody escapes for himself: the others play on."]
	];
};
