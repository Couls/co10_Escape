/* Everything that takes time: the player holds the key that the game shows, and letting go breaks it off.
   The server checks the result, and for the cuffs it keeps the time itself. Client only. */

EOT_fnc_createHolds = {
	// Name: [label, icon, seconds, priority, when it is offered, what it needs to go on, start, finish, break off]
	EOT_holds = createHashMapFromArray [
		["untie", ["Cut your teammate's cuffs", "unbind", EOT_untieTime, 28, {!isNull (call EOT_fnc_cuffedTeammate)}, {!isNull (call EOT_fnc_cuffedTeammate)}, {player playActionNow "PutDown"}, {[player, call EOT_fnc_cuffedTeammate] remoteExecCall ["EOT_fnc_requestUntie", 2]}, {}]],
		["clothes", ["Change into these clothes", "search", EOT_changingTime, 20, {(call EOT_fnc_nearbyClothes) isNotEqualTo []}, {(call EOT_fnc_nearbyClothes) isNotEqualTo []}, {player playActionNow "PutDown"}, {call EOT_fnc_finishChanging}, {}]],
		["search", ["Search the body", "search", 2.5, 21, {(player getVariable ["EOT_custody", ""]) in ["", "YARD"] && {!isNull (call EOT_fnc_bodyInReach)}}, {!isNull (call EOT_fnc_bodyInReach)}, {player playActionNow "PutDown"}, {[player, call EOT_fnc_bodyInReach] remoteExecCall ["EOT_fnc_requestSearch", 2]}, {}]],
		["takedown", ["Knock him out", "takeOff1", 2.5, 27, {call EOT_fnc_canTakeDown}, {call EOT_fnc_canTakeDown}, {}, {[player] remoteExecCall ["EOT_fnc_requestTakedown", 2]}, {}]],
		["punch", ["Knock him down", "takeOff1", 1.5, 3, {call EOT_fnc_canPunch}, {call EOT_fnc_canPunch}, {}, {[player] remoteExecCall ["EOT_fnc_requestPunch", 2]}, {}]],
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
EOT_breakoutWay = "";
EOT_loosened = 0;
EOT_cuffsAction = -1;
EOT_isWorkingOnCuffs = false;

// The server tells which way out there is: SOLO, RESCUE, WAIT for the team, or WATCHED by a guard
EOT_fnc_setBreakoutWay = {
	params ["_way"];
	EOT_breakoutWay = _way;
};

/* The game's own hold action starts every time with an empty circle. This one looks the same, but shows
   the work that the server has counted, also while nobody holds the key. */
EOT_fnc_addCuffsAction = {
	EOT_cuffsAction = player addAction ["Work on the cuffs", {
		call EOT_fnc_workOnCuffs;
	}, nil, 28, true, false, "", "_this == player && {call EOT_fnc_canLoosen}"];
	call EOT_fnc_drawCuffs;
	EOT_cuffsAction
};

EOT_fnc_circleTexture = {
	params ["_notches"];
	format ["a3\ui_f\data\IGUI\Cfg\holdactions\progress\progress_%1_ca.paa", _notches]
};

EOT_fnc_drawCuffs = {
	private _image = "<img size='3' shadow='0' color='#ffffff' image='%1'/>";
	private _circle = format [_image, [EOT_loosened] call EOT_fnc_circleTexture];
	private _icon = format [_image, "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_unbind_ca.paa"];
	private _key = ((actionKeysNames ["Action", 1, "Keyboard"]) splitString """") joinString "";
	private _hint = format ["<br/><t color='#ffae00'>Hold %1</t> to work on the cuffs", _key];
	player setUserActionText [EOT_cuffsAction, "Work on the cuffs", _circle, _icon + _hint];
};

EOT_fnc_setLoosened = {
	params ["_loosened"];
	EOT_loosened = _loosened;
	call EOT_fnc_drawCuffs;
};

EOT_fnc_canLoosen = {
	["JAILED"] call EOT_fnc_isCustodyPhase
	&& {EOT_breakoutWay in ["SOLO", "WAIT", "RESCUE"]}
	&& {!([player] call EOT_fnc_isDown)}
};

EOT_fnc_workOnCuffs = {
	if (EOT_isWorkingOnCuffs) exitWith {};
	EOT_isWorkingOnCuffs = true;
	if (EOT_traceInput) then {
		diag_log format ["EOT_INPUT source=hold verb=cuffs time=%1", time toFixed 1];
	};
	[player] remoteExecCall ["EOT_fnc_requestUnfasten", 2];
	waitUntil {
		private _isKeyHeld = inputAction "Action" > 0 || {inputAction "ActionContext" > 0};
		!_isKeyHeld || {!(call EOT_fnc_canLoosen)}
	};
	[player] remoteExecCall ["EOT_fnc_requestStopUnfasten", 2];
	EOT_isWorkingOnCuffs = false;
};

EOT_fnc_cuffedTeammate = {
	(allPlayers select {[player, _x] call EOT_fnc_canUntie}) param [0, objNull]
};

EOT_fnc_canTakeDown = {
	(player getVariable ["EOT_custody", ""]) in ["", "YARD"]
	&& {isNull objectParent player}
	&& {!isNull ([player] call EOT_fnc_takedownTarget)}
};

EOT_fnc_canPunch = {
	(player getVariable ["EOT_custody", ""]) in ["", "YARD"]
	&& {isNull objectParent player}
	&& {!isNull ([player] call EOT_fnc_brawlTarget)}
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
