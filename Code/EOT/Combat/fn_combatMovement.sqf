/* Moving under fire: pushing forward in turns, and going round the side in an arc. Server only. */

/* One half runs to the next cover while the other half shoots, and then they change over. Ends close to the
   enemy or after a few legs. */
EOT_fnc_advanceInBounds = {
	params ["_group", "_soldiers", "_enemyPosition"];
	private _ticket = [_group, EOT_assaultTime] call EOT_fnc_tacticTicket;
	private _half = ceil ((count _soldiers) / 2);
	private _teams = [_soldiers select [_half, count _soldiers], _soldiers select [0, _half]];
	[_soldiers, true] call EOT_fnc_lendSoldiers;

	for "_leg" from 0 to (EOT_boundLegs - 1) do {
		private _movers = (_teams # (_leg mod 2)) select {
			alive _x
		};
		private _support = (_teams # ((_leg + 1) mod 2)) select {
			alive _x
		};
		private _isFinished = _movers isEqualTo []
			|| {_support isEqualTo []}
			|| {((_movers # 0) distance2D _enemyPosition) < EOT_boundRange # 0}
			|| {[_group, _ticket] call EOT_fnc_isTacticOver};
		if (_isFinished) exitWith {};

		[_support, "MIDDLE"] call EOT_fnc_moveReady;
		[_support, _enemyPosition] call EOT_fnc_coverWithFire;
		[_group, "BOUND", "", _movers # 0] call EOT_fnc_callOut;
		[_movers] call EOT_fnc_runBlind;
		private _ahead = (_movers # 0) getPos [EOT_boundLength, (_movers # 0) getDir _enemyPosition];
		private _cover = [_ahead, 12, _enemyPosition] call DUO_fnc_findCover;
		{
			_x doMove (_cover getPos [1 + 2 * _forEachIndex, random 360]);
		} forEach _movers;

		private _arriveBy = time + 12;
		waitUntil {
			sleep 0.5;
			private _isRunning = _movers findIf {
				alive _x && {(_x distance2D _cover) > 10}
			} >= 0;
			!_isRunning || {time > _arriveBy} || {[_group, _ticket] call EOT_fnc_isTacticOver}
		};
		if ([_group, _ticket] call EOT_fnc_isReplaced) exitWith {};
		[_movers, "MIDDLE"] call EOT_fnc_moveReady;
		private _arrived = (_movers select {alive _x && {(_x distance2D _cover) <= 10}}) param [0, objNull];
		if (!isNull _arrived) then {
			[_group, "BOUND_SET", "", _arrived] call EOT_fnc_callOut;
		};

		// Only what the squad has seen in the meantime changes where it goes
		private _ableSoldiers = [_group] call DUO_fnc_ableSoldiers;
		if (_ableSoldiers isNotEqualTo []) then {
			([_group, leader _group, _ableSoldiers] call DUO_fnc_findKnownPlayer) params ["_player", "_seenAt"];
			if (!isNull _player) then {
				_enemyPosition = _seenAt;
			};
		};
	};

	if ([_group, _ticket] call EOT_fnc_isReplaced) exitWith {};
	private _survivors = _soldiers select {
		alive _x
	};
	if (_survivors isNotEqualTo []) then {
		private _closest = selectMin (_survivors apply {_x distance2D _enemyPosition});
		private _event = ["BOUND_STOPPED", "BOUND_CLOSE"] select (_closest < (EOT_boundRange # 0) + 10);
		[_group, _event, "", _survivors # 0] call EOT_fnc_callOut;
	};
	[_group, _survivors] call EOT_fnc_endTactic;
};

/* Flankers who run straight to the side cross the enemy's view. This is the corner of a wider way round, or
   the destination itself where there is no such way. */
EOT_fnc_flankCorner = {
	params ["_startPosition", "_enemyPosition", "_flankPosition"];
	if (!EOT_isActive) exitWith {
		_flankPosition
	};
	private _startDirection = _enemyPosition getDir _startPosition;
	private _turn = ((((_enemyPosition getDir _flankPosition) - _startDirection) + 540) mod 360) - 180;
	private _distance = ((_enemyPosition distance2D _startPosition) * 0.9) max (_enemyPosition distance2D _flankPosition);
	private _corner = [_enemyPosition getPos [_distance, _startDirection + _turn / 2], 25, _enemyPosition] call DUO_fnc_findCover;
	if (surfaceIsWater _corner) exitWith {
		_flankPosition
	};
	_corner
};

// Waits at most half of the time for the corner, and sends the flankers on from there
EOT_fnc_turnCorner = {
	params ["_flankers", "_corner", "_flankPosition", "_giveUpAt"];
	if (_corner isEqualTo _flankPosition) exitWith {};
	private _turnBy = (time + _giveUpAt) / 2;
	waitUntil {
		sleep 1;
		private _isOnTheWay = _flankers findIf {
			alive _x && {(_x distance2D _corner) > 15}
		} >= 0;
		!_isOnTheWay || {time > _turnBy}
	};
	private _runners = _flankers select {
		alive _x && {_x getVariable ["EOT_isLent", false]}
	};
	{
		_x doMove (_flankPosition getPos [2 + random 7, random 360]);
	} forEach _runners;
	if (_runners isNotEqualTo []) then {
		[group (_runners # 0), "FLANK_CORNER", "", _runners # 0] call EOT_fnc_callOut;
	};
};
