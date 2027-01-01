/* The radio strip at the bottom left, and the messages without a speaker. Runs on the machine of the
   player. When a display cannot be created, the text goes to the chat: nothing is ever lost. */

// --- Rule without side effects ---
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
   receiver itself. Calls in a fight go before everything else that waits */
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
	private _messages = missionNamespace getVariable ["EOT_radioMessages", []];
	private _message = [_netName, _call, _bars, _source, _mode, [_text, 120] call EOT_fnc_paginate, _isUrgent, time];
	private _place = count _messages;
	if (_isUrgent) then {
		private _firstOrdinary = _messages findIf {!(_x # 6)};
		if (_firstOrdinary >= 0) then {
			_place = _firstOrdinary;
		};
	};
	EOT_radioMessages = (_messages select [0, _place]) + [_message] + (_messages select [_place, count _messages]);
	if (missionNamespace getVariable ["EOT_isRadioShowing", false]) exitWith {};
	EOT_isRadioShowing = true;
	[] spawn EOT_fnc_playRadioMessages;
};

// Shows one message after the other, page by page
EOT_fnc_playRadioMessages = {
	disableSerialization;
	while {EOT_radioMessages isNotEqualTo []} do {
		(EOT_radioMessages deleteAt 0) params ["_netName", "_call", "_bars", "_source", "_mode", "_pages", "_isUrgent", "_receivedAt"];
		// Everything comes in on one channel, and an old call would mislead. It is still in the radio log
		private _lifetime = [EOT_messageLifetime, EOT_callLifetime] select _isUrgent;
		if ((time - _receivedAt) > _lifetime) then {
			_pages = [];
		};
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
			private _shownAt = time;
			private _readingTime = (2 + (count _x) / 22) min 8;
			waitUntil {
				sleep 0.2;
				private _isUrgentWaiting = (EOT_radioMessages param [0, []]) param [6, false];
				private _shownTime = time - _shownAt;
				_shownTime >= _readingTime || {_isUrgentWaiting && {_shownTime >= 2}}
			};
		} forEach _pages;
	};
	["EOT_RadioStrip"] call EOT_fnc_closeStrip;
	EOT_isRadioShowing = false;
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
