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
		["The radio window did not open. The keys Ctrl+Shift+T, R and M still work."] call EOT_fnc_inform;
	};
	if ([player] call EOT_fnc_hasRadio) then {
		[player] remoteExecCall ["EOT_fnc_requestRadioState", 2];
	};
	[] spawn {
		disableSerialization;
		private _shownRows = [];
		while {!isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull])} do {
			private _isLost = !(["radio"] call EOT_fnc_canUseVerb);
			if (_isLost) exitWith {
				closeDialog 0;
			};
			_shownRows = [uiNamespace getVariable ["EOT_RadioPanel", displayNull], _shownRows] call EOT_fnc_refreshRadioPanel;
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
	} forEach [7204, 7205, 7206];
	(_display displayCtrl 7207) ctrlEnable (call EOT_fnc_canCallPickup);

	private _recent = (EOT_receiver get "recent") apply {
		_x params ["_call", "_text"];
		format ["<t color='#9fd08f'>%1</t> %2", _call, [_text] call EOT_fnc_escapeMarkup]
	};
	if (_recent isEqualTo []) then {
		_recent = ["<t color='#808080'>Nothing heard yet.</t>"];
	};
	(_display displayCtrl 7208) ctrlSetStructuredText parseText (_recent joinString "<br/>");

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
