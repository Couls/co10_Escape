/* Everything that takes time: the player holds the key that the game shows, and letting go breaks it off.
   The server checks the result, and for the cuffs it keeps the time itself. Client only. */

EOT_fnc_createHolds = {
	EOT_breakoutWay = "";
	// Name: [label, icon, seconds, priority, when it is offered, what it needs to go on, start, finish, break off]
	EOT_holds = createHashMapFromArray [
		["cuffs", ["Work on the cuffs", "unbind", EOT_looseningTime, 28, {["SOLO"] call EOT_fnc_canLoosen}, {["SOLO"] call EOT_fnc_canLoosen}, {call EOT_fnc_startLoosening}, {}, {call EOT_fnc_stopLoosening}]],
		["cuffsInFight", ["Slip the cuffs, now!", "unbind", EOT_rescueLooseningTime, 28, {["RESCUE"] call EOT_fnc_canLoosen}, {["RESCUE"] call EOT_fnc_canLoosen}, {call EOT_fnc_startLoosening}, {}, {call EOT_fnc_stopLoosening}]],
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

EOT_fnc_canLoosen = {
	params ["_way"];
	["JAILED"] call EOT_fnc_isCustodyPhase && {EOT_breakoutWay == _way}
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
