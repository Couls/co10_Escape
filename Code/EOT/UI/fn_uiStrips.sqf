/* The radio strip at the bottom left, and the messages without a speaker. Runs on the machine of the
   player. When a display cannot be created, the text goes to the chat: nothing is ever lost. */

EOT_radioMessages = [];
EOT_isRadioShowing = false;

// --- Rules without side effects ---
// Cuts a text into pages at spaces. A word longer than a page gets a page of its own
EOT_fnc_paginate = {
	params ["_text", "_maximumLength"];
	private _pages = [];
	private _page = "";
	{
		private _longer = _x;
		if (_page != "") then {
			_longer = _page + " " + _x;
		};
		if (count _longer > _maximumLength && {_page != ""}) then {
			_pages pushBack _page;
			_page = _x;
		} else {
			_page = _longer;
		};
	} forEach (_text splitString " ");
	if (_page != "") then {
		_pages pushBack _page;
	};
	_pages
};

/* The letters that fit into the four lines of the radio strip. The text is as high as a part of the screen and
   the box is as wide as a part of it, so a screen of 4:3 holds 128 and one of 16:9 holds 170 */
EOT_fnc_pageLength = {
	params ["_widthToHeight"];
	floor (_widthToHeight * 96)
};

/* Chooses what the strip shows next out of all that waits, oldest first, and leaves out what is too old.
   What the own radio answers comes first, because it is in no log. Then calls in a fight, but after some of them
   a report has its turn. Returns [the message or [], those that wait on] */
EOT_fnc_pickMessage = {
	params ["_waiting", "_currentTime", "_callsInARow"];
	private _remaining = _waiting select {
		private _age = _currentTime - (_x # 7);
		switch (_x # 6) do {
			case "CALL": {_age <= EOT_callLifetime};
			case "REPORT": {_age <= EOT_messageLifetime};
			default {true};
		}
	};
	private _order = ["ANSWER", "CALL", "REPORT"];
	if (_callsInARow >= EOT_callsBeforeReport) then {
		_order = ["ANSWER", "REPORT", "CALL"];
	};
	private _index = -1;
	{
		private _kind = _x;
		if (_index < 0) then {
			_index = _remaining findIf {(_x # 6) == _kind};
		};
	} forEach _order;
	if (_index < 0) exitWith {
		[[], []]
	};
	private _next = _remaining deleteAt _index;
	[_next, _remaining]
};

// Opens a strip on its own layer unless it is open already, and returns its display or displayNull
EOT_fnc_openStrip = {
	params ["_className"];
	private _openDisplay = uiNamespace getVariable [_className, displayNull];
	if (!isNull _openDisplay) exitWith {
		_openDisplay
	};
	private _layer = [_className] call BIS_fnc_rscLayer;
	_layer cutRsc [_className, "PLAIN", 0, false];
	uiNamespace getVariable [_className, displayNull]
};

EOT_fnc_closeStrip = {
	params ["_className"];
	([_className] call BIS_fnc_rscLayer) cutFadeOut 0.5;
};

EOT_fnc_escapeMarkup = {
	params ["_text"];
	private _characters = (_text splitString "") apply {
		switch (_x) do {
			case "<": {"&lt;"};
			case ">": {"&gt;"};
			case "&": {"&amp;"};
			default {_x};
		}
	};
	_characters joinString ""
};

/* [net, channel, call index, text, bars, where from, mode, is it urgent]. A call index of 0 is for the
   receiver itself. The message waits for its turn and never ends the one on the screen */
EOT_fnc_showRadio = {
	params ["_netName", "_channel", "_callIndex", "_text", "_bars", "_origin", "_mode", ["_isUrgent", false]];
	private _call = format ["CH%1", _channel];
	if (_callIndex > 0) then {
		_call = [_channel, _callIndex] call EOT_fnc_formatCall;
	};
	private _source = "";
	if (_origin != "") then {
		_source = "FROM " + toUpperANSI _origin;
	};
	private _kind = ["REPORT", "CALL"] select _isUrgent;
	if (_callIndex == 0) then {
		_kind = "ANSWER";
	};
	private _widthToHeight = (safezoneW / pixelW) / (safezoneH / pixelH);
	private _pages = [_text, [_widthToHeight] call EOT_fnc_pageLength] call EOT_fnc_paginate;
	private _message = [_netName, _call, _bars, _source, _mode, _pages, _kind, time];
	// Inside isNil nothing else runs in between, so no message gets lost while the strip closes
	isNil {
		EOT_radioMessages pushBack _message;
		if (!EOT_isRadioShowing) then {
			EOT_isRadioShowing = true;
			[] spawn EOT_fnc_playRadioMessages;
		};
	};
};

// Shows one message after the other, and every page for as long as it takes to read it
EOT_fnc_playRadioMessages = {
	disableSerialization;
	private _callsInARow = 0;
	while {EOT_isRadioShowing} do {
		private _message = [];
		isNil {
			([EOT_radioMessages, time, _callsInARow] call EOT_fnc_pickMessage) params ["_next", "_remaining"];
			_message = _next;
			EOT_radioMessages = _remaining;
		};
		_message params [["_netName", ""], ["_call", ""], ["_bars", 0], ["_source", ""], ["_mode", ""], ["_pages", []], ["_kind", ""]];
		_callsInARow = [0, _callsInARow + 1] select (_kind == "CALL");
		{
			private _display = ["EOT_RadioStrip"] call EOT_fnc_openStrip;
			if (isNull _display) then {
				systemChat format ["[%1 %2] %3 %4", _call, _netName, _x, _source];
			} else {
				(_display displayCtrl 7001) ctrlSetText _call;
				(_display displayCtrl 7002) ctrlSetText toUpperANSI _netName;
				(_display displayCtrl 7003) ctrlSetText _mode;
				(_display displayCtrl 7004) ctrlSetText _source;
				(_display displayCtrl 7005) ctrlSetStructuredText parseText ([_x] call EOT_fnc_escapeMarkup);
				for "_bar" from 1 to 5 do {
					private _colour = [[1, 1, 1, 0.15], [0.6, 0.9, 0.6, 0.95]] select (_bar <= _bars);
					(_display displayCtrl (7010 + _bar)) ctrlSetBackgroundColor _colour;
				};
			};
			sleep (2 + (count _x) / 22);
		} forEach _pages;
		if (_message isEqualTo []) then {
			["EOT_RadioStrip"] call EOT_fnc_closeStrip;
			// A message that comes now needs a new strip and not the one that fades out
			sleep 0.6;
			isNil {
				EOT_isRadioShowing = EOT_radioMessages isNotEqualTo [];
			};
		};
	};
};

// A short note from the game to this player
EOT_fnc_inform = {
	params ["_text"];
	hintSilent _text;
	_text spawn {
		sleep 10;
		if ((missionNamespace getVariable ["EOT_lastHint", ""]) == _this) then {
			hintSilent "";
		};
	};
	EOT_lastHint = _text;
};

// The same from the server
EOT_fnc_informPlayer = {
	params ["_player", "_text"];
	[_player, "EOT_fnc_inform", [_text]] call EOT_fnc_sendToPlayer;
};
