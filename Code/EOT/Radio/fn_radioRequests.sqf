/* What a player can do with a radio: tune, scan and change the mode. Each is a request of its own, and
   the server checks who sent it. */

// A handset, or the radio of a vehicle the player sits in. Works for every player from the server
EOT_fnc_hasHandset = {
	params ["_player"];
	(_player getVariable ["EOT_custody", ""]) == "" && {"ItemRadio" in assignedItems _player}
};

EOT_fnc_hasVehicleRadio = {
	params ["_player"];
	private _vehicle = objectParent _player;
	if (isNull _vehicle || {(_player getVariable ["EOT_custody", ""]) != ""}) exitWith {
		false
	};
	private _isMilitary = (getNumber (configOf _vehicle >> "side")) in [0, 1, 2];
	[alive _vehicle, fuel _vehicle, _isMilitary] call EOT_fnc_isVehicleRadioUsable
};

EOT_fnc_hasRadio = {
	params ["_player"];
	[_player] call EOT_fnc_hasHandset || {[_player] call EOT_fnc_hasVehicleRadio}
};

// A captured handset is still set to the local net of its last owner
EOT_fnc_prepareReceiver = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	if ((_state get "channel") < 0) then {
		private _localChannel = ((EOT_radio get "nets") get "LOCAL") get "channel";
		_state set ["channel", _localChannel];
		(_state get "knownChannels") pushBackUnique _localChannel;
	};
	_state
};

EOT_fnc_netOnChannel = {
	params ["_channel"];
	private _index = (values (EOT_radio get "nets")) findIf {
		(_x get "channel") == _channel
	};
	if (_index < 0) exitWith {
		createHashMap
	};
	(values (EOT_radio get "nets")) # _index
};

EOT_fnc_sendRadioState = {
	params ["_player", "_state", ["_isQuiet", false]];
	private _net = [_state get "channel"] call EOT_fnc_netOnChannel;
	private _arguments = [_state get "channel", _net getOrDefault ["name", "Dead channel"], _state get "radioMode", _state get "knownChannels", _isQuiet];
	[_player, "EOT_fnc_showRadioState", _arguments] call EOT_fnc_sendToPlayer;
};

// --- Requests of the players ---
// The radio window opens and wants to know how the radio is set
EOT_fnc_requestRadioState = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "radioState"] call EOT_fnc_acceptRequest) exitWith {};
	if !([_player] call EOT_fnc_hasRadio) exitWith {};
	private _state = [_player] call EOT_fnc_prepareReceiver;
	[_player, _state, true] call EOT_fnc_sendRadioState;
};

// To the wanted channel if this player knows it, otherwise to the next one
EOT_fnc_requestTune = {
	params [["_player", objNull, [objNull]], ["_wantedChannel", -1, [0]]];
	if !([_player, "tune"] call EOT_fnc_acceptRequest) exitWith {};
	if !([_player] call EOT_fnc_hasRadio) exitWith {};
	private _state = [_player] call EOT_fnc_prepareReceiver;
	private _channels = _state get "knownChannels";
	if (_channels isNotEqualTo []) then {
		private _position = _channels find (_state get "channel");
		private _nextChannel = _channels select ((_position + 1) mod (count _channels));
		_state set ["channel", [_nextChannel, _wantedChannel] select (_wantedChannel in _channels)];
	};
	[_player, _state] call EOT_fnc_sendRadioState;
};

// Previews the other channels and remembers them for tuning. The tuned channel stays as it is
EOT_fnc_requestScan = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "scan", 3] call EOT_fnc_acceptRequest) exitWith {};
	if !([_player] call EOT_fnc_hasRadio) exitWith {};
	private _state = [_player] call EOT_fnc_prepareReceiver;
	private _carriers = [];
	{
		private _isActive = (time - (_x get "lastCarrier")) < 60 && {(_x get "channel") != (_state get "channel")};
		if (_isActive) then {
			private _bars = [_player, _x get "id", _x get "lastSpeaker"] call EOT_fnc_measureSignal;
			if (_bars > 0) then {
				_carriers pushBack [_x get "channel", _x get "name", _bars];
				(_state get "knownChannels") pushBackUnique (_x get "channel");
			};
		};
	} forEach (values (EOT_radio get "nets"));
	[_player, "EOT_fnc_showScan", [_carriers, _state get "channel"]] call EOT_fnc_sendToPlayer;
};

EOT_fnc_requestMode = {
	params [["_player", objNull, [objNull]], ["_wantedMode", "", [""]]];
	if !([_player, "mode"] call EOT_fnc_acceptRequest) exitWith {};
	if !([_player] call EOT_fnc_hasRadio) exitWith {};
	private _state = [_player] call EOT_fnc_prepareReceiver;
	private _modes = ["EARPIECE", "SPEAKER", "OFF"];
	private _nextMode = ((_modes find (_state get "radioMode")) + 1) mod (count _modes);
	_state set ["radioMode", [_modes # _nextMode, _wantedMode] select (_wantedMode in _modes)];
	[_player, _state] call EOT_fnc_sendRadioState;
};
