/* The radio in the hand of the player: a window with the channels, the modes, the last messages and the
   landing zones of a pickup. It only shows what this player has learned, and every button is a request
   that the server checks. Client only. */

EOT_fnc_createReceiver = {
	EOT_receiver = createHashMapFromArray [
		["channel", -1],
		["netName", ""],
		["mode", ""],
		// Channel number: [net, bars of the last signal]. Only those that this player knows
		["channels", createHashMap],
		["recent", []]
	];
	EOT_zoneChoices = [];
	EOT_callArmedUntil = -1;
};

EOT_fnc_canOpenRadio = {
	[player] call EOT_fnc_hasRadio || {EOT_zoneChoices isNotEqualTo []}
};

EOT_fnc_openRadioPanel = {
	if (!isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull])) exitWith {
		closeDialog 0;
	};
	if (!createDialog "EOT_RadioPanel") exitWith {
		["The radio window did not open. The keys Ctrl+Shift+T and M still work."] call EOT_fnc_inform;
		EOT_radioFallbackUntil = uiTime + 20;
		["SPOOF"] call EOT_fnc_openPage;
	};
	EOT_radioFallbackUntil = -1;
	if ([player] call EOT_fnc_hasRadio) then {
		[player] remoteExecCall ["EOT_fnc_requestRadioState", 2];
	};
	if (isNil "EOT_speakView") then {
		EOT_speakView = [];
	};
	call EOT_fnc_drawSpeak;
	[] spawn {
		disableSerialization;
		private _shownRows = [];
		private _nextQuestion = 0;
		while {!isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull])} do {
			private _isLost = !(["radio"] call EOT_fnc_canUseVerb);
			if (_isLost) exitWith {
				closeDialog 0;
			};
			_shownRows = [uiNamespace getVariable ["EOT_RadioPanel", displayNull], _shownRows] call EOT_fnc_refreshRadioPanel;
			// What can be said depends on the channel, the place and the time
			if (uiTime > _nextQuestion && {[player] call EOT_fnc_hasRadio}) then {
				_nextQuestion = uiTime + 2;
				["SPOOF"] call EOT_fnc_openPage;
			};
			uiSleep 0.2;
		};
	};
};

// Returns the rows of the list, so that it is only filled again when something changed
EOT_fnc_refreshRadioPanel = {
	params ["_display", "_shownRows"];
	disableSerialization;
	private _hasRadio = [player] call EOT_fnc_hasRadio;
	private _channel = EOT_receiver get "channel";
	private _mode = EOT_receiver get "mode";
	private _isOn = _hasRadio && {_mode != "OFF"} && {_channel >= 0};
	private _bars = ((EOT_receiver get "channels") getOrDefault [_channel, ["", 0]]) # 1;

	(_display displayCtrl 7201) ctrlSetText (["CH --", format ["CH %1", _channel]] select (_hasRadio && {_channel >= 0}));
	(_display displayCtrl 7202) ctrlSetText (["No receiver", EOT_receiver get "netName"] select _hasRadio);
	for "_bar" from 1 to 5 do {
		private _colour = [[0.1, 0.16, 0.08, 0.25], [0.1, 0.16, 0.08, 1]] select (_isOn && {_bar <= _bars});
		(_display displayCtrl (7210 + _bar)) ctrlSetBackgroundColor _colour;
	};
	{
		_x params ["_button", "_buttonMode"];
		private _colour = [[0.16, 0.18, 0.15, 1], [0.55, 0.38, 0.08, 1]] select (_hasRadio && {_mode == _buttonMode});
		(_display displayCtrl _button) ctrlSetBackgroundColor _colour;
		(_display displayCtrl _button) ctrlEnable _hasRadio;
	} forEach [[7221, "EARPIECE"], [7222, "SPEAKER"], [7223, "OFF"]];
	{
		(_display displayCtrl _x) ctrlEnable _hasRadio;
	} forEach [7204, 7205];
	(_display displayCtrl 7207) ctrlEnable (call EOT_fnc_canCallPickup);

	private _recent = (EOT_receiver get "recent") apply {
		_x params ["_call", "_text"];
		format ["<t color='#9fd08f'>%1</t> %2", _call, [_text] call EOT_fnc_escapeMarkup]
	};
	if (_recent isEqualTo []) then {
		_recent = ["<t color='#808080'>Nothing heard yet.</t>"];
	};
	private _recentText = _recent joinString "<br/>";
	private _window = _display displayCtrl 7208;
	private _messages = _window controlsGroupCtrl 7218;
	// As high as its text, so that the window around it can scroll to the end
	if ((_messages getVariable ["EOT_shownText", ""]) isNotEqualTo _recentText) then {
		_messages setVariable ["EOT_shownText", _recentText];
		_messages ctrlSetStructuredText parseText _recentText;
		_messages ctrlSetPositionH ((ctrlTextHeight _messages) max ((ctrlPosition _window) # 3));
		_messages ctrlCommit 0;
	};

	{
		private _control = _display displayCtrl _x;
		private _choice = EOT_zoneChoices param [_forEachIndex, []];
		_control ctrlShow (_choice isNotEqualTo []);
		if (_choice isNotEqualTo []) then {
			_control ctrlSetText ("LAND " + (_choice # 1));
		};
	} forEach [7231, 7232];

	private _numbers = keys (EOT_receiver get "channels");
	_numbers sort true;
	private _rows = _numbers apply {
		((EOT_receiver get "channels") get _x) params ["_netName", "_rowBars"];
		[_x, format ["CH%1  %2", _x, _netName], [_rowBars] call EOT_fnc_signalWord, _x == _channel]
	};
	if (_rows isEqualTo _shownRows) exitWith {
		_shownRows
	};
	private _list = _display displayCtrl 7204;
	private _selected = _list lbValue (lbCurSel _list);
	lbClear _list;
	{
		_x params ["_number", "_label", "_signal", "_isTuned"];
		private _row = _list lbAdd _label;
		_list lbSetTextRight [_row, _signal];
		_list lbSetValue [_row, _number];
		if (_isTuned) then {
			_list lbSetColor [_row, [0.62, 0.82, 0.56, 1]];
		};
		if (_number == _selected) then {
			_list lbSetCurSel _row;
		};
	} forEach _rows;
	_rows
};

// --- Speaking ---
/* The lower part of the radio: what to say, as whom, and where. When the others ask who is there, the same
   buttons hold the answers, and the radio opens by itself. */
EOT_fnc_showSpeak = {
	params ["_view"];
	EOT_speakView = _view;
	private _isAsked = (_view # 3) findIf {(_x # 0) == "WORD"} >= 0;
	private _isOpen = !isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull]);
	if (!_isOpen && {uiTime < (missionNamespace getVariable ["EOT_radioFallbackUntil", -1])}) exitWith {
		EOT_drawerView = _view;
		call EOT_fnc_showDrawerInMenu;
	};
	if (!_isOpen && !_isAsked) exitWith {};
	if (!_isOpen) then {
		call EOT_fnc_closeDrawer;
		call EOT_fnc_openRadioPanel;
	};
	// Without a window the answers go to the action menu
	if (isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull])) exitWith {
		EOT_drawerView = _view;
		call EOT_fnc_showDrawerInMenu;
	};
	call EOT_fnc_drawSpeak;
};

EOT_fnc_drawSpeak = {
	disableSerialization;
	private _display = uiNamespace getVariable ["EOT_RadioPanel", displayNull];
	if (isNull _display) exitWith {};
	EOT_speakView params [["_id", ""], ["_title", ""], ["_lines", []], ["_rows", []]];
	if !([player] call EOT_fnc_hasRadio) then {
		_rows = [];
		_lines = ["You need a radio to speak."];
	};
	(_display displayCtrl 7240) ctrlSetStructuredText parseText ((_lines apply {[_x] call EOT_fnc_escapeMarkup}) joinString "<br/>");
	{
		private _button = _display displayCtrl _x;
		(_rows param [_forEachIndex, []]) params [["_row", ""], ["_label", ""], ["_right", ""], ["_isEnabled", false]];
		_button ctrlShow (_row != "");
		_button ctrlEnable _isEnabled;
		private _text = _label;
		if (_right != "") then {
			_text = format ["%1: %2", _label, _right];
		};
		_button ctrlSetText _text;
	} forEach [7241, 7242, 7243, 7244];
};

EOT_fnc_pressSpeak = {
	params ["_index"];
	private _row = (EOT_speakView param [3, []]) param [_index, []];
	if (_row isNotEqualTo []) then {
		[player, "SPOOF", _row # 0] remoteExecCall ["EOT_fnc_requestChoice", 2];
	};
};

EOT_fnc_signalWord = {
	params ["_bars"];
	["silent", "faint", "weak", "fair", "good", "strong"] select ((_bars max 0) min 5)
};

EOT_fnc_noteChannel = {
	params ["_channel", "_netName", "_bars"];
	(EOT_receiver get "channels") set [_channel, [_netName, _bars]];
};

// --- Buttons ---
EOT_fnc_pressTune = {
	disableSerialization;
	private _list = (uiNamespace getVariable ["EOT_RadioPanel", displayNull]) displayCtrl 7204;
	private _row = lbCurSel _list;
	if (_row < 0) exitWith {
		["tune", "panel"] call EOT_fnc_useVerb;
	};
	[player, _list lbValue _row] remoteExecCall ["EOT_fnc_requestTune", 2];
};

EOT_fnc_pressMode = {
	params ["_mode"];
	[player, _mode] remoteExecCall ["EOT_fnc_requestMode", 2];
};

EOT_fnc_pressZone = {
	params ["_index"];
	private _choice = EOT_zoneChoices param [_index, []];
	if (_choice isNotEqualTo []) then {
		[player, _choice # 0] remoteExecCall ["EOT_fnc_requestZone", 2];
	};
};

// The call itself is a hold action, because it takes time and the player has to see what happens around him
EOT_fnc_pressCall = {
	if !(call EOT_fnc_canCallPickup) exitWith {};
	EOT_callArmedUntil = time + 30;
	closeDialog 0;
	["Hold the key shown to call for pickup. Stay where you are until it is through."] call EOT_fnc_inform;
};
