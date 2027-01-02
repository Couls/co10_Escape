/* The only way in which Escape 2.0 gives orders to squads. An order holds a rounded position, a radius
   and a revision, never a player. With LAMBS loaded it patrols the area, without it Arma's waypoints do. */

EOT_fnc_quantizePosition = {
	params ["_position"];
	[
		(round ((_position # 0) / EOT_gridSize)) * EOT_gridSize,
		(round ((_position # 1) / EOT_gridSize)) * EOT_gridSize,
		0
	]
};

EOT_fnc_quantizeHeading = {
	params ["_heading"];
	((round (_heading / EOT_headingStep)) * EOT_headingStep) mod 360
};

// Takes one of a few tokens, each free again after a while: [was there one, times when they are free]
EOT_fnc_takeToken = {
	params ["_busyUntil", "_currentTime", "_duration", "_capacity"];
	private _stillBusy = _busyUntil select {
		_x > _currentTime
	};
	if (count _stillBusy >= _capacity) exitWith {
		[false, _stillBusy]
	};
	[true, _stillBusy + [_currentTime + _duration]]
};

// [group, rounded position, radius, revision]. An order older than the last one is ignored
EOT_fnc_orderSearch = {
	params ["_group", "_targetGrid", "_radius", "_revision"];
	if (isNull _group || {_revision <= (_group getVariable ["EOT_orderRevision", -1])}) exitWith {
		false
	};
	([missionNamespace getVariable ["EOT_orderTokens", []], time, EOT_searchOrderTime, EOT_searchOrders] call EOT_fnc_takeToken) params ["_isGranted", "_tokens"];
	EOT_orderTokens = _tokens;
	if (!_isGranted) exitWith {
		false
	};

	_group setVariable ["EOT_orderRevision", _revision];
	// Every group has one boss: the commander leaves it alone until this order is over
	_group setVariable ["DUO_exempt", true];
	if (!isNil "lambs_wp_fnc_taskPatrol") then {
		[_group, _targetGrid, _radius] remoteExec ["lambs_wp_fnc_taskPatrol", leader _group];
	} else {
		[_group, _targetGrid, "SAD", "WEDGE", "NORMAL", "AWARE"] call A3E_fnc_move;
	};
	[_group, _revision] spawn {
		params ["_group", "_revision"];
		sleep EOT_searchOrderTime;
		if (!isNull _group && {(_group getVariable ["EOT_orderRevision", -1]) == _revision}) then {
			_group setVariable ["DUO_exempt", false];
			[_group] call A3E_fnc_Patrol;
		};
	};
	true
};

// Sends the closest free squad to an alert that headquarters has received
EOT_fnc_sendSearch = {
	params ["_alert"];
	private _targetGrid = _alert get "position";
	private _sides = (DUO_headquarters # (_alert get "headquarters")) get "sides";
	private _candidates = [[_sides] call DUO_fnc_enemyGroups, _targetGrid] call DUO_fnc_findHunterCandidates;
	// A squad that still sees its target keeps fighting, regardless of what somebody says over the radio.
	if (_alert getOrDefault ["isSpoof", false]) then {
		_candidates = _candidates select {
			private _soldiers = [_x] call DUO_fnc_ableSoldiers;
			isNull (([_x, leader _x, _soldiers] call DUO_fnc_findKnownPlayer) # 0)
		};
	};
	if (_candidates isEqualTo []) exitWith {
		false
	};
	[_candidates # 0, _targetGrid, _alert get "radius", _alert get "revision"] call EOT_fnc_orderSearch
};

/* Every squad has one boss, so LAMBS leaves its tactics to this mission. What its soldiers do by themselves,
   such as dodging, taking cover and storming a close enemy, stays on. */
EOT_fnc_registerGroup = {
	params ["_group"];
	if (!EOT_isActive) exitWith {};
	_group setVariable ["lambs_danger_disableGroupAI", true, true];
	[_group] call EOT_fnc_watchNearMisses;
};

// A guard who deals with somebody stands still and does not shoot. This state belongs to the machine that
// runs him, so it is sent again when he moves to another one
EOT_fnc_holdGuard = {
	params ["_guard", "_isHeld"];
	if (isNull _guard) exitWith {};
	// Somebody who has died is not in his group any more, and the others must not stay without orders
	private _group = group _guard;
	if (_isHeld) then {
		_guard setVariable ["EOT_heldGroup", _group];
	} else {
		_group = _guard getVariable ["EOT_heldGroup", _group];
	};
	if (isNull _group) exitWith {};
	_guard setVariable ["EOT_isHeld", _isHeld];
	_group setVariable ["DUO_exempt", _isHeld];
	[_guard, _isHeld] remoteExec ["EOT_fnc_applyHold", _guard];
	if (isNil {_group getVariable "EOT_localityHandler"}) then {
		private _handler = _group addEventHandler ["Local", {
			params ["_group"];
			{
				if (_x getVariable ["EOT_isHeld", false]) then {
					[_x, true] remoteExec ["EOT_fnc_applyHold", _x];
				};
			} forEach units _group;
		}];
		_group setVariable ["EOT_localityHandler", _handler];
	};
};

EOT_fnc_applyHold = {
	params ["_guard", "_isHeld"];
	if (!local _guard) exitWith {};
	if (_isHeld) then {
		_guard disableAI "AUTOCOMBAT";
		_guard disableAI "FSM";
		doStop _guard;
	} else {
		_guard enableAI "AUTOCOMBAT";
		_guard enableAI "FSM";
		_guard doWatch objNull;
		_guard doFollow (leader _guard);
	};
};
