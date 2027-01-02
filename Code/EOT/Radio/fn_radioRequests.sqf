/* What a player can do with a radio: tune it, change the mode, and read the channel of one that he finds. Each
   is a request of its own, and the server checks who sent it. */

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

// Unmarked sets can only receive the original channel. After a shift, only a verified source can retune them.
EOT_fnc_prepareReceiver = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	if ((_state get "channel") < 0 && {(((EOT_radio get "nets") get "SECTOR") get "lastShiftAt") < 0}) then {
		private _channel = call EOT_fnc_armyChannel;
		_state set ["channel", _channel];
		(_state get "knownChannels") pushBackUnique _channel;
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

// --- Where channels come from ---
/* A radio holds the channels that were in use when its owner last had it in his hand. So the one of somebody
   who has just died is worth more than an old one, and after every change a new one is needed. */
EOT_fnc_rememberChannels = {
	params ["_victim"];
	if ([_victim] call EOT_fnc_isSoldier && {[_victim] call EOT_fnc_holdsRadio}) then {
		_victim setVariable ["EOT_radioChannels", [call EOT_fnc_armyChannel]];
	};
};

EOT_fnc_isSoldier = {
	params ["_person"];
	_person isKindOf "CAManBase" && {!isPlayer _person} && {(getNumber (configOf _person >> "side")) in [0, 1, 2]}
};

// Somebody has put a radio in there. Arma cannot tell two of them apart, so the place remembers the channels
EOT_fnc_storeChannels = {
	params ["_holder", "_channels"];
	private _stored = +(_holder getVariable ["EOT_storedChannels", []]);
	{
		_stored pushBackUnique _x;
	} forEach _channels;
	_holder setVariable ["EOT_storedChannels", _stored];
};

// The channels of the radios on a body, in a pile or in a box. Nothing ever comes from a soldier who is on his feet
EOT_fnc_channelsIn = {
	params ["_holder"];
	private _stored = _holder getVariable ["EOT_storedChannels", []];
	if !(_holder isKindOf "CAManBase") exitWith {
		_stored
	};
	if (!alive _holder) exitWith {
		(_holder getVariable ["EOT_radioChannels", []]) + _stored
	};
	if (lifeState _holder != "INCAPACITATED") exitWith {
		[]
	};
	// Somebody who was knocked out still has the channel of today
	([[], [call EOT_fnc_armyChannel]] select ([_holder] call EOT_fnc_isSoldier)) + _stored
};

EOT_fnc_holdsRadio = {
	params ["_holder"];
	if (_holder isKindOf "CAManBase") exitWith {
		"ItemRadio" in (assignedItems _holder + items _holder)
	};
	"ItemRadio" in itemCargo _holder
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
		private _isFresh = [_channels, _known, call EOT_fnc_armyChannel] call EOT_fnc_isFreshRadio;
		{
			_known pushBackUnique _x;
		} forEach _channels;
		private _tuned = [_state get "channel", _channels, call EOT_fnc_armyChannel] call EOT_fnc_tuneLootedRadio;
		_state set ["channel", _tuned];
		[_x, _state, true] call EOT_fnc_sendRadioState;
		if (_isNews) then {
			private _numbers = (_channels apply {format ["CH%1", _x]}) joinString ", ";
			private _mark = ["", "[NEW CHANNEL] "] select _isFresh;
			[_x, format ["%1The radio is set to %2.", _mark, _numbers]] call EOT_fnc_informPlayer;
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
	[_player, [_soldier] call EOT_fnc_channelsIn] call EOT_fnc_learnChannels;
};

// The same when he takes it out of an inventory
EOT_fnc_requestRadioChannels = {
	params [["_player", objNull, [objNull]], ["_holder", objNull, [objNull]]];
	if !([_player, "radioChannels"] call EOT_fnc_acceptRequest) exitWith {};
	if (isNull _holder || {(_holder distance _player) > 6}) exitWith {};
	if !([_player] call EOT_fnc_holdsRadio) exitWith {};
	private _channels = [_holder] call EOT_fnc_channelsIn;
	if (_channels isEqualTo []) exitWith {};
	[_player, _channels] call EOT_fnc_learnChannels;
	if !([_holder] call EOT_fnc_holdsRadio) then {
		_holder setVariable ["EOT_storedChannels", nil];
		if (_holder isKindOf "CAManBase") then {
			_holder setVariable ["EOT_radioChannels", nil];
		};
	};
};

// He puts a radio down. It keeps the channel that he had it on
EOT_fnc_requestStoreRadio = {
	params [["_player", objNull, [objNull]], ["_holder", objNull, [objNull]]];
	if !([_player, "storeRadio"] call EOT_fnc_acceptRequest) exitWith {};
	private _channel = ([_player] call EOT_fnc_playerState) get "channel";
	if (_channel < 0 || {isNull _holder} || {(_holder distance _player) > 6}) exitWith {};
	if !([_holder] call EOT_fnc_holdsRadio) exitWith {};
	[_holder, [_channel]] call EOT_fnc_storeChannels;
};

EOT_fnc_shouldMarkRadio = {
	params ["_player", "_holder"];
	if (isNull _holder || {(_holder distance _player) > 6}) exitWith {
		false
	};
	private _known = ([_player] call EOT_fnc_playerState) get "knownChannels";
	[_holder] call EOT_fnc_holdsRadio
	&& {[[_holder] call EOT_fnc_channelsIn, _known, call EOT_fnc_armyChannel] call EOT_fnc_isFreshRadio}
};

/* He has opened one or two inventories. The answer only says which of them holds a radio worth taking: the
   channel itself stays here until he has the radio in his hand. */
EOT_fnc_requestRadioCheck = {
	params [["_player", objNull, [objNull]], ["_holders", [], [[]]]];
	if !([_player, "radioCheck"] call EOT_fnc_acceptRequest) exitWith {};
	if (count _holders > 2 || {_holders findIf {!(_x isEqualType objNull)} >= 0}) exitWith {};
	private _areFresh = _holders apply {
		[_player, _x] call EOT_fnc_shouldMarkRadio
	};
	[_player, "EOT_fnc_showFreshRadios", [_holders, _areFresh]] call EOT_fnc_sendToPlayer;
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
