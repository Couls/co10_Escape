/* Clearing a house: some go in and take one room after the other, the others keep the windows busy. Hunting
   squads search houses on their way in the same manner. Server only. */

// The house a place belongs to, or objNull. A few metres round the walls count: he was seen at the door
EOT_fnc_houseAt = {
	params ["_position"];
	private _houses = (nearestObjects [_position, ["House"], 30]) select {
		private _house = _x;
		(boundingBoxReal _house) params ["_minimum", "_maximum"];
		(_house worldToModel _position) params ["_right", "_forward"];
		private _isInside = _right > (_minimum # 0) - EOT_doorDistance
			&& {_right < (_maximum # 0) + EOT_doorDistance}
			&& {_forward > (_minimum # 1) - EOT_doorDistance}
			&& {_forward < (_maximum # 1) + EOT_doorDistance};
		_isInside && {[_house] call EOT_fnc_canBeCleared}
	};
	_houses param [0, objNull]
};

EOT_fnc_canBeCleared = {
	params ["_house"];
	count (_house buildingPos -1) >= 2
};

EOT_fnc_floorOf = {
	params ["_room"];
	floor ((_room # 2) / 2.5)
};

// Floor by floor from below, and on each floor the closest room first
EOT_fnc_orderRooms = {
	params ["_rooms", "_startPosition"];
	private _ranked = _rooms apply {
		[[_x] call EOT_fnc_floorOf, _x distance2D _startPosition, _x]
	};
	_ranked sort true;
	(_ranked apply {
		_x # 2
	}) select [0, EOT_maxRooms]
};

// Those closest to the house go in, never the leader and never more than half
EOT_fnc_chooseEntryTeam = {
	params ["_group", "_soldiers", "_house"];
	private _team = [_soldiers - [leader _group], [], {_x distance2D _house}, "ASCEND"] call BIS_fnc_sortBy;
	_team select [0, (floor ((count _soldiers) / 2) max 2) min 4]
};

// One soldier blocked by a wall must not hold up everybody already at the door.
EOT_fnc_entryReady = {
	params ["_survivors", "_arrived", "_secondsAtDoor"];
	_arrived > 0 && {_arrived == _survivors || {_secondsAtDoor >= EOT_entryWait}}
};

EOT_fnc_clearHouse = {
	params ["_group", "_soldiers", "_house", "_isFight"];
	private _ticket = [_group, EOT_assaultTime] call EOT_fnc_tacticTicket;
	private _team = [_group, _soldiers, _house] call EOT_fnc_chooseEntryTeam;
	private _support = _soldiers - _team;
	private _rooms = [_house buildingPos -1, getPosATL (_team # 0)] call EOT_fnc_orderRooms;
	private _entrance = _house buildingExit 0;
	if (_entrance isEqualTo [0, 0, 0]) then {
		_entrance = _rooms # 0;
	};
	_house setVariable ["EOT_searchedAt", time];
	private _side = [_house getDir (_team # 0)] call EOT_fnc_directionName;
	[_group, ["CHECK_HOUSE", "CLEARING"] select _isFight, _side, _team # 0] call EOT_fnc_callOut;

	// --- To the door ---
	[_team] call EOT_fnc_runBlind;
	_team doMove _entrance;
	if (_isFight) then {
		[_support, selectRandom _rooms] call EOT_fnc_coverWithFire;
		[_team # 0, getPosATL _house] call DUO_fnc_throwSmoke;
	};
	private _atDoor = [];
	private _firstArrival = -1;
	waitUntil {
		sleep 1;
		private _able = _team select {alive _x && {lifeState _x != "INCAPACITATED"}};
		_atDoor = _able select {(_x distance2D _entrance) <= 10};
		if (_atDoor isNotEqualTo [] && {_firstArrival < 0}) then {
			_firstArrival = time;
		};
		_able isEqualTo [] || {[_group, _ticket] call EOT_fnc_isTacticOver}
			|| {[count _able, count _atDoor, time - _firstArrival] call EOT_fnc_entryReady}
	};

	// --- Room by room ---
	if !([_group, _ticket] call EOT_fnc_isTacticOver) then {
		[_atDoor, "UP"] call EOT_fnc_moveReady;
		private _first = _atDoor param [0, objNull];
		if (!isNull _first) then {
			[_group, "AT_DOOR", "", _first] call EOT_fnc_callOut;
		};
	};
	private _hasFound = false;
	private _tasks = createHashMapFromArray [["floor", [_rooms # 0] call EOT_fnc_floorOf]];
	while {!([_group, _ticket] call EOT_fnc_isTacticOver) && {[_atDoor, _rooms, _tasks] call EOT_fnc_takeRooms}} do {
		if (!_hasFound) then {
			private _spotter = [_atDoor, _house] call EOT_fnc_spotterInHouse;
			if (!isNull _spotter) then {
				_hasFound = true;
				[_group, "FOUND", "", _spotter, 1] call EOT_fnc_callOut;
			};
		};
		sleep 1;
	};

	if ([_group, _ticket] call EOT_fnc_isReplaced) exitWith {};
	private _survivors = _team select {
		alive _x
	};
	private _result = switch (true) do {
		case (_survivors isEqualTo []): {"ASSAULT_LOST"};
		case (_hasFound): {""};
		case (_rooms isNotEqualTo []): {"HOUSE_LEFT"};
		default {"HOUSE_CLEAR"};
	};
	if (_result != "") then {
		[_group, _result, "", _survivors param [0, objNull]] call EOT_fnc_callOut;
	};
	[_group, _survivors] call EOT_fnc_endTactic;
	_survivors doFollow leader _group;
	_group setVariable ["EOT_searchUntil", 0];
	if (!_isFight) then {
		_group setCombatMode "YELLOW";
		_group setVariable ["DUO_nextTactic", 0];
	};
};

/* Gives the next room to everybody who has reached his last one, or cannot get there. Returns whether
   somebody still has something to do. */
EOT_fnc_takeRooms = {
	params ["_team", "_rooms", "_tasks"];
	private _isBusy = false;
	{
		if (alive _x) then {
			private _key = hashValue _x;
			(_tasks getOrDefault [_key, [[], 0]]) params ["_room", "_giveUpAt"];
			private _isDone = _room isEqualTo [] || {(_x distance _room) < 2.5} || {time > _giveUpAt};
			if (!_isDone) then {
				_isBusy = true;
			} else {
				if (_rooms isNotEqualTo []) then {
					_room = _rooms deleteAt 0;
					_x doMove _room;
					_tasks set [_key, [_room, time + 12]];
					private _floor = [_room] call EOT_fnc_floorOf;
					if (_floor > (_tasks get "floor")) then {
						_tasks set ["floor", _floor];
						[group _x, "NEXT_FLOOR", "", _x] call EOT_fnc_callOut;
					};
					_isBusy = true;
				};
			};
		};
	} forEach _team;
	_isBusy
};

// Somebody of the team who really sees a player in or at the house
EOT_fnc_spotterInHouse = {
	params ["_team", "_house"];
	private _players = (call A3E_fnc_GetPlayers) select {
		!captive _x && {(_x distance _house) < 25}
	};
	private _spotter = objNull;
	{
		private _soldier = _x;
		if (alive _soldier && {_players findIf {[_soldier, _x] call EOT_fnc_canSee} >= 0}) exitWith {
			_spotter = _soldier;
		};
	} forEach _team;
	_spotter
};

/* A hunting squad has arrived where it wanted to look. Returns true while it searches a house there. Seeing
   somebody starts a fight, which ends the search. */
EOT_fnc_searchHouse = {
	params ["_group", "_ableSoldiers"];
	if (!EOT_isActive) exitWith {
		false
	};
	if (time < (_group getVariable ["EOT_searchUntil", 0])) exitWith {
		true
	};
	_ableSoldiers = _ableSoldiers select {
		isNull objectParent _x
	};
	// A patrol car brings fewer, and looks all the same
	private _menNeeded = [EOT_assaultStrength, 2] select ((_group getVariable ["EOT_postId", ""]) != "");
	if (count _ableSoldiers < _menNeeded || {random 1 > EOT_searchChance}) exitWith {
		false
	};
	private _houses = (nearestObjects [leader _group, ["House"], EOT_searchDistance]) select {
		[_x] call EOT_fnc_canBeCleared && {time > (_x getVariable ["EOT_searchedAt", -1e6]) + EOT_searchedTime}
	};
	if (_houses isEqualTo []) exitWith {
		false
	};
	[_group] call EOT_fnc_newTactic;
	_group setVariable ["EOT_searchUntil", time + EOT_assaultTime + 5];
	[_group, _ableSoldiers, _houses # 0, false] spawn EOT_fnc_clearHouse;
	true
};
