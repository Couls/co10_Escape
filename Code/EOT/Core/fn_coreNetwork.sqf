/* Messages between the server and the players. The server owns every decision: a client only asks,
   and only for its own player. */

// True when the running request really came from the machine of this player
EOT_fnc_isFromOwner = {
	params [["_player", objNull, [objNull]]];
	if (isNull _player || {!isPlayer _player}) exitWith {
		false
	};
	!isRemoteExecuted || {remoteExecutedOwner == owner _player}
};

// Every request starts with this. It also stops a client from flooding the server
EOT_fnc_acceptRequest = {
	params [["_player", objNull, [objNull]], ["_name", "", [""]], ["_minimumInterval", 0.3]];
	if (!isServer || {!EOT_isActive}) exitWith {
		false
	};
	if !([_player] call EOT_fnc_isFromOwner) exitWith {
		diag_log format ["Escape 2.0: rejected %1 from machine %2.", _name, remoteExecutedOwner];
		false
	};
	private _lastRequests = ([_player] call EOT_fnc_playerState) get "requests";
	private _isTooSoon = time < (_lastRequests getOrDefault [_name, -1e6]) + _minimumInterval;
	if (!_isTooSoon) then {
		_lastRequests set [_name, time];
	};
	!_isTooSoon
};

// Everything the server knows about a player. It never leaves the server
EOT_fnc_playerState = {
	params ["_player"];
	private _playerId = getPlayerUID _player;
	if (_playerId in EOT_players) exitWith {
		EOT_players get _playerId
	};
	private _state = createHashMapFromArray [
		["id", _playerId],
		["requests", createHashMap],
		["radioMode", "EARPIECE"],
		["channel", -1],
		["knownChannels", []],
		["suspicion", 0],
		["hostileUntil", -1e6],
		["challenge", createHashMap],
		["custody", createHashMap],
		["capture", createHashMap],
		["isSurrendering", false],
		["task", createHashMap],
		["pocket", call EOT_fnc_emptyPocket],
		["pouch", []],
		["serialCheck", createHashMap],
		["wasDown", false],
		["vehicleKey", ""],
		["escaped", false]
	];
	EOT_players set [_playerId, _state];
	_state
};

EOT_fnc_sendToPlayer = {
	params ["_player", "_functionName", "_arguments"];
	if (!isNull _player && {isPlayer _player}) then {
		_arguments remoteExec [_functionName, _player];
	};
};

EOT_fnc_isDown = {
	params ["_player"];
	_player getVariable ["AT_Revive_isUnconscious", false]
};

// A player has loaded. Nobody hears old radio messages, but the squad shares what it has found out
EOT_fnc_requestHello = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "hello", 5] call EOT_fnc_acceptRequest) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	_state set ["custody", createHashMap];
	_state set ["challenge", createHashMap];
	_state set ["task", createHashMap];
	_state set ["serialCheck", createHashMap];
	_state deleteAt "callback";
	// Whoever joins again starts in other clothes, which is no disguise
	_state deleteAt "look";
	// The client has just started and knows nothing about the lights around it
	_state set ["shownHubs", createHashMap];
	_player setVariable ["EOT_custody", "", true];
	_player setVariable ["EOT_isCovered", false, true];
	if (_state get "escaped") exitWith {
		[_player] call EOT_fnc_markEscaped;
	};
	{
		[_player, "EOT_fnc_showLead", [_x]] call EOT_fnc_sendToPlayer;
	} forEach (EOT_ops get "leads");
};
