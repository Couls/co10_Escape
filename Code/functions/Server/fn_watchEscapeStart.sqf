/* Notices when the players break out, and sounds the alarm when the guards find out or the gate opens.
   Until then the players are captive, so nobody shoots at them. */
params ["_guardGroups"];

// Leaving the prison or taking a weapon starts the escape
[] spawn {
	sleep 5;
	while {isNil "A3E_EscapeHasStarted"} do {
		sleep 1;
		private _escapedIndex = (call A3E_fnc_GetPlayers) findIf {
			private _distance = _x distance A3E_StartPos;
			private _hasLeft = _distance > 15 && _distance < 100;
			(_x getVariable ["A3E_PlayerInitializedServer", false]) && {_hasLeft || {weapons _x isNotEqualTo []}}
		};
		if (_escapedIndex >= 0) then {
			call A3E_fnc_startEscape;
		};
	};
};

[] spawn {
	while {isNil "A3E_EscapeHasStarted"} do {
		{
			if (!captive _x) then {
				[_x, true] remoteExec ["setCaptive", _x];
			};
		} forEach (call A3E_fnc_GetPlayers);
		sleep 0.5;
	};
	{
		[_x, false] remoteExec ["setCaptive", _x];
	} forEach (call A3E_fnc_GetPlayers);
};

[_guardGroups] spawn {
	params ["_guardGroups"];
	private _isGateOpen = {
		!isNil "A3E_PrisonGateObject"
		&& {(A3E_PrisonGateObject animationPhase "Door_1_rot") > 0.5 || {(A3E_PrisonGateObject animationPhase "Door_2_rot") > 0.5}}
	};
	private _haveGuardsNoticed = {
		private _players = call A3E_fnc_GetPlayers;
		!isNil "A3E_EscapeHasStarted" && {
			_guardGroups findIf {
				private _group = _x;
				_players findIf {(_group knowsAbout _x) > 2.5} >= 0
			} >= 0
		}
	};
	waitUntil {
		sleep 0.5;
		call _isGateOpen || {call _haveGuardsNoticed}
	};
	call A3E_fnc_startEscape;

	missionNamespace setVariable ["A3E_SoundPrisonAlarm", true, true];
	{
		private _group = _x;
		{
			_group reveal [_x, 1.5];
		} forEach (call A3E_fnc_GetPlayers);
	} forEach _guardGroups;
	sleep 30;
	missionNamespace setVariable ["A3E_SoundPrisonAlarm", false, true];
};
