/* Everything that takes time: the player holds the key that the game shows, and letting go breaks it off.
   The server checks the result, and for the cuffs it keeps the time itself. Client only. */

EOT_breakoutWay = "";
EOT_loosened = 0;

EOT_fnc_createHolds = {
	private _timeLeft = EOT_looseningTime - EOT_loosened;
	private _cuffsLabel = "Work on the cuffs";
	if (EOT_loosened > 0) then {
		_cuffsLabel = format ["Go on with the cuffs, %1 seconds left", ceil _timeLeft];
	};
	// Name: [label, icon, seconds, priority, when it is offered, what it needs to go on, start, finish, break off]
	EOT_holds = createHashMapFromArray [
		["cuffs", [_cuffsLabel, "unbind", _timeLeft max 1, 28, {["SOLO", "WAIT"] call EOT_fnc_canLoosen}, {["SOLO", "WAIT"] call EOT_fnc_canLoosen}, {call EOT_fnc_startLoosening}, {}, {call EOT_fnc_stopLoosening}]],
		["cuffsInFight", ["Tear the cuffs off, now!", "unbind", (_timeLeft * EOT_rescueLooseningTime / EOT_looseningTime) max 1, 28, {["RESCUE"] call EOT_fnc_canLoosen}, {["RESCUE"] call EOT_fnc_canLoosen}, {call EOT_fnc_startLoosening}, {}, {call EOT_fnc_stopLoosening}]],
		["slip", ["Slip the cuffs", "unbind", EOT_slipTime, 28, {call EOT_fnc_canSlip}, {call EOT_fnc_canSlip}, {}, {[player] remoteExecCall ["EOT_fnc_requestSlip", 2]}, {}]],
		["untie", ["Cut your teammate's cuffs", "unbind", EOT_untieTime, 28, {!isNull (call EOT_fnc_cuffedTeammate)}, {!isNull (call EOT_fnc_cuffedTeammate)}, {player playActionNow "PutDown"}, {[player, call EOT_fnc_cuffedTeammate] remoteExecCall ["EOT_fnc_requestUntie", 2]}, {}]],
		["clothes", ["Change into these clothes", "search", EOT_changingTime, 20, {(call EOT_fnc_nearbyClothes) isNotEqualTo []}, {(call EOT_fnc_nearbyClothes) isNotEqualTo []}, {player playActionNow "PutDown"}, {call EOT_fnc_finishChanging}, {}]],
		["console", ["Call for pickup", "hack", EOT_pickupHold, 22, {call at_fnc_checkTerminalHack}, {call EOT_fnc_isAtTerminal}, {call EOT_fnc_startConsole}, {call EOT_fnc_finishCall}, {call EOT_fnc_stopConsole}]],
		["call", ["Call for pickup by radio", "connect", EOT_pickupHold, 23, {call EOT_fnc_isCallArmed}, {call EOT_fnc_canCallPickup}, {call EOT_fnc_startCall}, {call EOT_fnc_finishCall}, {EOT_callArmedUntil = time + 15}]]
	];
};

EOT_fnc_canHold = {
	params ["_hold", "_conditionIndex"];
	!([player] call EOT_fnc_isDown)
	&& {!(player getVariable ["EOT_escaped", false])}
	&& {call ((EOT_holds get _hold) # _conditionIndex)}
};

EOT_fnc_addHolds = {
	(keys EOT_holds) apply {
		private _hold = _x;
		(EOT_holds get _hold) params ["_label", "_icon", "_duration", "_priority"];
		private _iconPath = format ["\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_%1_ca.paa", _icon];
		[
			player,
			_label,
			_iconPath,
			_iconPath,
			format ["_this == player && {['%1', 4] call EOT_fnc_canHold}", _hold],
			format ["['%1', 5] call EOT_fnc_canHold", _hold],
			{
				[_this # 3, 6] call EOT_fnc_runHold;
			},
			{},
			{
				[_this # 3, 7] call EOT_fnc_runHold;
			},
			{
				[_this # 3, 8] call EOT_fnc_runHold;
			},
			[_hold],
			_duration,
			_priority,
			false,
			false
		] call BIS_fnc_holdActionAdd
	}
};

EOT_fnc_runHold = {
	params ["_arguments", "_codeIndex"];
	_arguments params ["_hold"];
	if (EOT_traceInput && {_codeIndex == 7}) then {
		diag_log format ["EOT_INPUT source=hold verb=%1 time=%2", _hold, time toFixed 1];
	};
	call ((EOT_holds get _hold) # _codeIndex);
};

// --- Cuffs ---
// The server tells which way out there is: SOLO, RESCUE, WAIT for the team, or WATCHED by a guard
EOT_fnc_setBreakoutWay = {
	params ["_way"];
	EOT_breakoutWay = _way;
};

// How long a hold action takes is fixed once it is in the menu, so the menu is made again
EOT_fnc_setLoosened = {
	params ["_loosened"];
	if (_loosened == EOT_loosened) exitWith {};
	EOT_loosened = _loosened;
	[] spawn {
		// The game is still busy with the hold action that has just ended
		private _giveUpAt = time + 3;
		waitUntil {
			!(missionNamespace getVariable ["BIS_fnc_holdAction_running", false]) || {time > _giveUpAt}
		};
		call EOT_fnc_createHolds;
		call EOT_fnc_addActions;
	};
};

EOT_fnc_canLoosen = {
	["JAILED"] call EOT_fnc_isCustodyPhase && {EOT_loosened < EOT_looseningTime} && {EOT_breakoutWay in _this}
};

EOT_fnc_canSlip = {
	["JAILED"] call EOT_fnc_isCustodyPhase && {EOT_loosened >= EOT_looseningTime}
};

EOT_fnc_cuffedTeammate = {
	(allPlayers select {[player, _x] call EOT_fnc_canUntie}) param [0, objNull]
};

EOT_fnc_startLoosening = {
	[player] remoteExecCall ["EOT_fnc_requestUnfasten", 2];
};

EOT_fnc_stopLoosening = {
	[player] remoteExecCall ["EOT_fnc_requestStopUnfasten", 2];
};

// --- Clothes ---
EOT_fnc_finishChanging = {
	private _clothes = call EOT_fnc_nearbyClothes;
	if (_clothes isNotEqualTo []) then {
		[player, _clothes # 0] remoteExecCall ["EOT_fnc_requestClothes", 2];
	};
};

// --- Pickup ---
EOT_fnc_isCallArmed = {
	time < EOT_callArmedUntil && {call EOT_fnc_canCallPickup}
};

EOT_fnc_isAtTerminal = {
	private _terminal = player getVariable ["A3E_CurrentTerminal", objNull];
	(_terminal distance player) < 3.5 && {_terminal getVariable ["A3E_isTerminal", false]}
};

EOT_fnc_startCall = {
	// The offer must not run out while the player is calling
	EOT_callArmedUntil = time + EOT_pickupHold + 5;
	[player] remoteExecCall ["EOT_fnc_requestCallStart", 2];
};

EOT_fnc_finishCall = {
	EOT_callArmedUntil = -1;
	[player] remoteExecCall ["EOT_fnc_requestPickup", 2];
};

EOT_fnc_startConsole = {
	EOT_usedTerminal = player getVariable ["A3E_CurrentTerminal", objNull];
	[EOT_usedTerminal, 3] call BIS_fnc_dataTerminalAnimate;
	[player] remoteExecCall ["EOT_fnc_requestCallStart", 2];
};

EOT_fnc_stopConsole = {
	[EOT_usedTerminal, 0] call BIS_fnc_dataTerminalAnimate;
};
