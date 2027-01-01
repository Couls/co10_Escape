/* Who has got away. Each player escapes alone or with whoever is in the same vehicle, and the others play
   on. Server only, except for the part marked as client. */

// --- Rule without side effects ---
// True in the sector of the sea that leads away from a place
EOT_fnc_isInCorridor = {
	params ["_position", "_origin", "_direction"];
	private _bearing = _origin getDir _position;
	private _difference = abs (((_bearing - _direction) + 540) mod 360 - 180);
	_difference <= EOT_corridorHalfWidth
};

// Swimming, skimming the waves and wrecks do not count
EOT_fnc_isClearOfIsland = {
	params ["_player"];
	private _vehicle = objectParent _player;
	if (isNull _vehicle || {!alive _vehicle} || {!canMove _vehicle}) exitWith {
		false
	};
	private _position = getPosASL _vehicle;
	private _distance = switch (true) do {
		case (_vehicle isKindOf "Air"): {
			EOT_airCorridor params ["_minimumHeight", "_airDistance"];
			[-1, _airDistance] select (((ASLToAGL _position) # 2) >= _minimumHeight)
		};
		case (_vehicle isKindOf "Ship"): {EOT_seaCorridor};
		default {-1};
	};
	_distance > 0
	&& {(EOT_ops get "corridors") findIf {[_position, _x # 0, _x # 1] call EOT_fnc_isInCorridor} >= 0}
	&& {[_position, _distance] call EOT_fnc_isBeyondCoast}
};

EOT_fnc_updateExits = {
	{
		private _mayEscape = (_x getVariable ["EOT_custody", ""]) == "" && {[_x] call EOT_fnc_isClearOfIsland};
		if (_mayEscape) then {
			[_x] call EOT_fnc_markEscaped;
		};
	} forEach (call A3E_fnc_GetPlayers);
	call EOT_fnc_endWhenResolved;
};

EOT_fnc_hasAnyoneEscaped = {
	(values (missionNamespace getVariable ["EOT_players", createHashMap])) findIf {
		_x get "escaped"
	} >= 0
};

/* The mission ends when nobody is left who could still get away. Prisoners can. Somebody who is down can
   not, unless a teammate is on his feet or a guard takes him prisoner. */
EOT_fnc_endWhenResolved = {
	if !(call EOT_fnc_hasAnyoneEscaped) exitWith {};
	private _isSomebodyActive = (call A3E_fnc_GetPlayers) findIf {
		!([_x] call EOT_fnc_isDown) || {(_x getVariable ["EOT_custody", ""]) != ""} || {[_x] call EOT_fnc_mayBeCaptured}
	} >= 0;
	if (_isSomebodyActive) exitWith {
		EOT_ops set ["resolvedSince", -1];
	};
	if ((EOT_ops getOrDefault ["resolvedSince", -1]) < 0) then {
		EOT_ops set ["resolvedSince", time];
	};
	if (time > (EOT_ops get "resolvedSince") + 10) then {
		missionNamespace setVariable ["A3E_Task_Exfil_Complete", true, true];
		missionNamespace setVariable ["a3e_var_Escape_MissionComplete", true, true];
	};
};

EOT_fnc_markEscaped = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	private _isRejoining = _state get "escaped";
	_state set ["escaped", true];
	_player setVariable ["EOT_escaped", true, true];
	private _vehicle = objectParent _player;
	[_player, "EOT_fnc_leaveWorld", []] call EOT_fnc_sendToPlayer;
	_player hideObjectGlobal true;
	if (_isRejoining) exitWith {};
	(format ["%1 has escaped.", name _player]) remoteExec ["systemChat", 0];
	if (isNull _vehicle) exitWith {};
	[_vehicle] spawn {
		params ["_vehicle"];
		sleep 10;
		if ((crew _vehicle) findIf {isPlayer _x} < 0) then {
			deleteVehicleCrew _vehicle;
			deleteVehicle _vehicle;
		};
	};
};

// Client: out of the world, and free to watch the others
EOT_fnc_leaveWorld = {
	titleText ["You have escaped.", "BLACK OUT", 2];
	sleep 3;
	moveOut player;
	player setVariable ["AT_Revive_isUnconscious", false, true];
	player allowDamage false;
	player setCaptive true;
	player setPosASL [0, 0, 300];
	player enableSimulation false;
	titleText ["You have escaped. The others are still on the island.", "BLACK IN", 3];
	["Initialize", [player, [], true]] call BIS_fnc_EGSpectator;
};
