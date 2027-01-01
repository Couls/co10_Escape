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

// Tells which of the known channels are in use, and that there are others. Their numbers it does not tell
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
			};
		};
	} forEach (values (EOT_radio get "nets"));
	([_carriers, _state get "knownChannels"] call EOT_fnc_splitCarriers) params ["_known", "_otherCount"];
	[_player, "EOT_fnc_showScan", [_known, _state get "channel", _otherCount]] call EOT_fnc_sendToPlayer;
};

// --- Where channels come from ---
/* A radio holds the channels that were in use when its owner last had it in his hand. So the one of somebody
   who has just died is worth more than an old one, and after every change a new one is needed. Whoever listens
   while a net announces its change learns the new channel as well. */
EOT_fnc_currentChannels = {
	(values (EOT_radio get "nets")) apply {
		_x get "channel"
	}
};

EOT_fnc_rememberChannels = {
	params ["_victim"];
	private _isSoldier = _victim isKindOf "CAManBase" && {!isPlayer _victim} && {(getNumber (configOf _victim >> "side")) in [0, 1, 2]};
	if (_isSoldier) then {
		_victim setVariable ["EOT_radioChannels", call EOT_fnc_currentChannels];
	};
};

// The player has a radio with these channels in his hand. Teammates next to him write them down too
EOT_fnc_learnChannels = {
	params ["_player", "_channels"];
	private _listeners = (call A3E_fnc_GetPlayers) select {
		(_x distance _player) <= EOT_speakerTeamRange && {(_x getVariable ["EOT_custody", ""]) == ""}
	};
	{
		private _state = [_x] call EOT_fnc_playerState;
		private _known = _state get "knownChannels";
		private _isNews = _channels findIf {!(_x in _known)} >= 0;
		{
			_known pushBackUnique _x;
		} forEach _channels;
		// Somebody who sits on a dead channel turns to one of the new ones
		private _isDead = count ([_state get "channel"] call EOT_fnc_netOnChannel) == 0;
		if (_isDead && {_channels isNotEqualTo []}) then {
			_state set ["channel", _channels # 0];
		};
		[_x, _state, true] call EOT_fnc_sendRadioState;
		if (_isNews) then {
			private _numbers = (_channels apply {format ["CH%1", _x]}) joinString ", ";
			[_x, format ["The radio is set to %1.", _numbers]] call EOT_fnc_informPlayer;
		};
	} forEach _listeners;
};

// Somebody searches a soldier. Without a radio of his own he takes this one, and otherwise he reads it
EOT_fnc_takeRadio = {
	params ["_player", "_soldier"];
	if !("ItemRadio" in assignedItems _soldier) exitWith {};
	if !("ItemRadio" in assignedItems _player) then {
		[_soldier, "ItemRadio"] remoteExec ["unlinkItem", _soldier];
		[_player, "ItemRadio"] remoteExec ["linkItem", _player];
	};
	[_player, _soldier getVariable ["EOT_radioChannels", call EOT_fnc_currentChannels]] call EOT_fnc_learnChannels;
};

// The same when he takes it out of the inventory of a body
EOT_fnc_requestRadioChannels = {
	params [["_player", objNull, [objNull]], ["_soldier", objNull, [objNull]]];
	if !([_player, "radioChannels", 1] call EOT_fnc_acceptRequest) exitWith {};
	private _channels = _soldier getVariable ["EOT_radioChannels", []];
	if (_channels isEqualTo [] || {(_soldier distance _player) > 6}) exitWith {};
	[_player, _channels] call EOT_fnc_learnChannels;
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
