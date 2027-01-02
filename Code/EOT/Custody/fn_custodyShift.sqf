/* The guards of a jailhouse change at dusk and dawn, from a small garrison that does not grow back. What is
   written in the log goes to the next guard. Faces that somebody remembers, and favours that somebody was
   paid for, leave with him. Server only. */

// --- Rules without side effects ---
EOT_fnc_isShiftDue = {
	params ["_wasDay", "_isDay", "_isQuiet", "_reserve"];
	!(_wasDay isEqualTo _isDay) && {_isQuiet} && {_reserve > 0}
};

// The log counts envelopes, and somebody counts them again
EOT_fnc_isLogWrong = {
	params ["_writtenCount", "_foundCount"];
	_foundCount < _writtenCount
};

// --- The log ---
EOT_fnc_logOf = {
	params ["_jail"];
	if !("log" in _jail) then {
		_jail set ["log", createHashMapFromArray [["prisoners", []], ["envelopes", 0]]];
		_jail set ["reserve", EOT_jailReserve];
		_jail set ["isDayShift", [] call EOT_fnc_isDaylight];
	};
	_jail get "log"
};

EOT_fnc_writeLog = {
	params ["_jail", "_player"];
	private _log = [_jail] call EOT_fnc_logOf;
	(_log get "prisoners") pushBackUnique name _player;
	_log set ["envelopes", count (_jail get "evidence")];
};

// --- Every five seconds, for a jailhouse with players near ---
EOT_fnc_updateShift = {
	params ["_jail"];
	[_jail] call EOT_fnc_logOf;
	private _position = _jail get "position";
	private _hasYard = ([_jail] call EOT_fnc_yardOf) isNotEqualTo [];
	// Nobody can walk up to the one who stands inside the fence
	private _guards = ([_position, 60] call EOT_fnc_findGuards) select {
		!_hasYard || {!([_x, _jail] call EOT_fnc_isPersonInYard)}
	};
	private _isDay = [] call EOT_fnc_isDaylight;
	private _isQuiet = _guards isNotEqualTo [] && {_guards findIf {behaviour _x == "COMBAT" || {_x getVariable ["EOT_isHeld", false]}} < 0};
	if !([_jail get "isDayShift", _isDay, _isQuiet, _jail get "reserve"] call EOT_fnc_isShiftDue) exitWith {};
	_jail set ["isDayShift", _isDay];
	_jail set ["reserve", (_jail get "reserve") - 1];
	[_jail, _guards # 0] spawn EOT_fnc_changeGuard;
};

EOT_fnc_changeGuard = {
	params ["_jail", "_oldGuard"];
	private _group = group _oldGuard;
	private _start = _oldGuard getPos [45, random 360];
	private _road = [_start, 80] call EOT_fnc_findRoad;
	_start = _road param [0, _start];
	private _newGuard = _group createUnit [selectRandom ([side _group] call DUO_fnc_soldierTypes), _start, [], 0, "NONE"];
	[_newGuard] call DUO_fnc_setSoldierSkill;
	[_newGuard, getPosATL _oldGuard] remoteExec ["doMove", _newGuard];
	private _giveUpAt = time + 60;
	waitUntil {
		sleep 1;
		!alive _newGuard || {!alive _oldGuard} || {(_newGuard distance _oldGuard) < 5} || {time > _giveUpAt}
	};
	if (!alive _newGuard || {!alive _oldGuard} || {(_newGuard distance _oldGuard) >= 5} || {behaviour _oldGuard == "COMBAT"}) exitWith {
		if (alive _newGuard) then {
			[[_newGuard], 60] spawn EOT_fnc_cleanUpLater;
		};
	};

	// For a moment both of them look into the log and not at the prisoners
	_jail set ["handingOver", true];
	{
		_x params ["_guard", "_other"];
		[_guard, _other] remoteExec ["doWatch", _guard];
	} forEach [[_oldGuard, _newGuard], [_newGuard, _oldGuard]];
	private _log = [_jail] call EOT_fnc_logOf;
	["LOCAL", _newGuard, format ["Taking over at the jailhouse %1. %2 prisoners and %3 envelopes in the log.", [[_jail get "position"] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace, count (_log get "prisoners"), _log get "envelopes"]] call EOT_fnc_transmit;
	sleep EOT_handoverTime;
	_jail set ["handingOver", false];
	if (!alive _newGuard || {!alive _oldGuard} || {behaviour _oldGuard == "COMBAT"} || {behaviour _newGuard == "COMBAT"}) exitWith {};
	if ([_log get "envelopes", count (_jail get "evidence")] call EOT_fnc_isLogWrong) then {
		_log set ["envelopes", count (_jail get "evidence")];
		["LOCAL", _newGuard, "There is an envelope missing in the locker. Who had the last shift?", createHashMapFromArray [
			["position", [_jail get "position"] call EOT_fnc_quantizePosition],
			["onSent", {
				params ["_transmission"];
				["underworld", _transmission] call EOT_fnc_adaptDistrict;
			}]
		]] call EOT_fnc_transmit;
	};
	{
		if (alive _x) then {
			[_x, objNull] remoteExec ["doWatch", _x];
		};
	} forEach [_oldGuard, _newGuard];
	// Prisoners of the old guard are now his
	{
		private _custody = ([_x] call EOT_fnc_playerState) get "custody";
		if ((_custody getOrDefault ["guard", objNull]) isEqualTo _oldGuard) then {
			_custody set ["guard", _newGuard];
		};
	} forEach (call A3E_fnc_GetPlayers);
	if (!alive _oldGuard) exitWith {};
	// A group of his own, or the others would wait for him
	private _leaving = createGroup [side _group, true];
	[_oldGuard] joinSilent _leaving;
	_leaving setVariable ["DUO_exempt", true];
	[_oldGuard, _start getPos [250, _newGuard getDir _start]] remoteExec ["doMove", _oldGuard];
	[[_oldGuard], 60] spawn EOT_fnc_cleanUpLater;
};
