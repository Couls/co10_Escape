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

// Restrict handovers to the written fields. The guard's personal witness record stays with him.
EOT_fnc_handoverNotes = {
	params ["_log", "_reports", "_headquarters", "_district", "_now"];
	private _open = _reports select {
		(_x # 0) == _headquarters && {(_x # 1) > _now} && {(_x # 3) == _district}
	};
	createHashMapFromArray [
		["prisoners", +(_log get "prisoners")],
		["envelopes", _log get "envelopes"],
		["inventory", +(_log get "inventory")],
		["serials", +(_log get "serials")],
		["alerts", _open apply {[_x # 2, _x # 1]}]
	]
};

EOT_fnc_inventoryMissing = {
	params ["_written", "_found"];
	private _remaining = +_found;
	_written findIf {
		private _index = _remaining find _x;
		if (_index >= 0) then {
			_remaining deleteAt _index;
		};
		_index < 0
	} >= 0
};

// --- The log ---
EOT_fnc_lockerInventory = {
	params ["_locker"];
	(weaponCargo _locker) + (magazineCargo _locker) + (itemCargo _locker) + (backpackCargo _locker)
};

EOT_fnc_logOf = {
	params ["_jail"];
	if !("log" in _jail) then {
		_jail set ["log", createHashMapFromArray [["prisoners", []], ["envelopes", 0], ["inventory", []], ["serials", []], ["alerts", []]]];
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
	_log set ["inventory", [_jail get "locker"] call EOT_fnc_lockerInventory];
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	private _serial = _custody getOrDefault ["flaggedSerial", ""];
	if (_serial != "") then {
		(_log get "serials") pushBackUnique _serial;
	};
};

// --- Every five seconds, for a jailhouse with players near ---
EOT_fnc_updateShift = {
	params ["_jail"];
	[_jail] call EOT_fnc_logOf;
	private _position = _jail get "position";
	private _hasYard = ([_jail] call EOT_fnc_yardOf) isNotEqualTo [];
	// Nobody can walk up to the one who stands inside the fence
	private _guards = ([_position, 60] call EOT_fnc_findGuards) select {
		side group _x == A3E_VAR_Side_Ind && {!_hasYard || {!([_x, _jail] call EOT_fnc_isPersonInYard)}}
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
	if (!alive _newGuard || {!alive _oldGuard} || {behaviour _oldGuard == "COMBAT"} || {behaviour _newGuard == "COMBAT"} || {(_oldGuard distance _newGuard) > 5}) exitWith {
		{
			if (alive _x) then {
				[_x, objNull] remoteExec ["doWatch", _x];
			};
		} forEach [_oldGuard, _newGuard];
		if (alive _newGuard) then {
			[[_newGuard], 60] spawn EOT_fnc_cleanUpLater;
		};
	};
	private _reports = (EOT_memory get "alerts") apply {
		[_x get "headquarters", _x get "expiresAt", _x get "kind", [_x get "position"] call EOT_fnc_districtName]
	};
	private _headquarters = [side _group] call EOT_fnc_headquartersOf;
	private _district = [_jail get "position"] call EOT_fnc_districtName;
	private _notes = [_log, _reports, _headquarters, _district, time] call EOT_fnc_handoverNotes;
	private _inventory = [_jail get "locker"] call EOT_fnc_lockerInventory;
	private _missing = [_notes get "inventory", _inventory] call EOT_fnc_inventoryMissing;
	if (_missing || {[_notes get "envelopes", count (_jail get "evidence")] call EOT_fnc_isLogWrong}) then {
		["LOCAL", _newGuard, "The locker does not match the log. Who had the last shift?", createHashMapFromArray [
			["position", [_jail get "position"] call EOT_fnc_quantizePosition],
			["onSent", {
				params ["_transmission"];
				["underworld", _transmission] call EOT_fnc_adaptDistrict;
			}]
		]] call EOT_fnc_transmit;
	};
	_notes set ["inventory", _inventory];
	_notes set ["envelopes", count (_jail get "evidence")];
	_jail set ["log", _notes];
	_newGuard setVariable ["EOT_postLog", _notes];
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
