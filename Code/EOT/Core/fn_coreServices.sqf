/* People and things that a player can deal with: a shop, a pump, a generator, his own papers. The server
   describes what is possible as a view of lines and rows, the client shows it in the drawer and sends back
   the row that was picked. What takes time becomes a task: a hold action whose time the server checks.
   Server only. */

EOT_fnc_createServices = {
	EOT_services = createHashMap;
	EOT_roadLines = createHashMap;
	EOT_stops = [];
	EOT_rides = [];
	EOT_rideGroups = [];
	EOT_lastServiceNumber = 0;
	EOT_cans = [];
	// Kind: [makes the view, does what was picked, phases of custody in which it is possible]
	EOT_serviceKinds = createHashMapFromArray [
		["GENERATOR", [EOT_fnc_viewGenerator, EOT_fnc_useGenerator, [""]]],
		["PUMP", [EOT_fnc_viewPump, EOT_fnc_usePump, [""]]],
		["CAN", [EOT_fnc_viewCan, EOT_fnc_useCan, [""]]],
		["SHOP", [EOT_fnc_viewShop, EOT_fnc_useShop, [""]]],
		["SHOP_SIGN", [EOT_fnc_viewShopSign, {}, [""]]],
		["CONTACT", [EOT_fnc_viewContact, EOT_fnc_useContact, [""]]],
		["LOCKER", [EOT_fnc_viewLocker, EOT_fnc_useLocker, [""]]],
		["DRIVER", [EOT_fnc_viewDriver, EOT_fnc_useDriver, [""]]],
		["RIDE", [EOT_fnc_viewRide, EOT_fnc_useRide, [""]]],
		["PHONE", [EOT_fnc_viewPhone, EOT_fnc_usePhone, [""]]],
		["BUSSTOP", [EOT_fnc_viewBusStop, {}, [""]]],
		["TIMETABLE", [EOT_fnc_viewTimetable, EOT_fnc_useTimetable, [""]]],
		["INSPECTOR", [EOT_fnc_viewInspector, EOT_fnc_useInspector, [""]]],
		["WIRE", [EOT_fnc_viewWire, EOT_fnc_useWire, ["", "YARD"]]],
		["INMATE", [EOT_fnc_viewInmate, EOT_fnc_useInmate, ["", "YARD"]]],
		["QUESTIONS", [EOT_fnc_viewQuestions, EOT_fnc_useQuestions, ["JAILED"]]],
		["SPOOF", [EOT_fnc_viewSpoof, EOT_fnc_useSpoof, [""]]],
		["CARRY", [EOT_fnc_viewCarry, EOT_fnc_useCarry, ["", "CHECK"]]]
	];
	// Kinds that belong to the player himself and have no object in the world
	EOT_personalKinds = ["CARRY", "QUESTIONS", "SPOOF"];
};

// Players only see that there is something to deal with, and the word for it
EOT_fnc_addService = {
	params ["_object", "_kind", "_label", ["_details", createHashMap]];
	EOT_lastServiceNumber = EOT_lastServiceNumber + 1;
	private _id = format ["S%1", EOT_lastServiceNumber];
	private _service = createHashMapFromArray [["id", _id], ["object", _object], ["kind", _kind]];
	_service merge [_details, true];
	EOT_services set [_id, _service];
	_object setVariable ["EOT_service", _label, true];
	_service
};

EOT_fnc_removeService = {
	params ["_object"];
	private _ids = (keys EOT_services) select {
		((EOT_services get _x) get "object") isEqualTo _object
	};
	{
		EOT_services deleteAt _x;
	} forEach _ids;
	if (!isNull _object) then {
		_object setVariable ["EOT_service", "", true];
	};
};

// A dead or unconscious person does not talk. Things stay usable whatever happened to them
EOT_fnc_isServiceReady = {
	params ["_player", "_service"];
	private _object = _service get "object";
	private _isAble = !(_object isKindOf "CAManBase") || {alive _object && {lifeState _object != "INCAPACITATED"}};
	!isNull _object && {_isAble} && {(_object distance _player) < EOT_serviceReach}
};

EOT_fnc_findService = {
	params ["_player", ["_target", objNull]];
	private _found = createHashMap;
	private _closestDistance = 1e9;
	{
		if ((isNull _target || {(_y get "object") == _target}) && {[_player, _y] call EOT_fnc_isServiceReady}) then {
			private _distance = (_y get "object") distance _player;
			// A can often stands at the pump or generator that somebody wants to use. Its rows also appear in the wallet.
			if ((_y get "kind") == "CAN") then {
				_distance = _distance + EOT_serviceReach;
			};
			if (_distance < _closestDistance) then {
				_closestDistance = _distance;
				_found = _y;
			};
		};
	} forEach EOT_services;
	_found
};

EOT_fnc_personalService = {
	params ["_player", "_kind"];
	createHashMapFromArray [["id", _kind], ["kind", _kind], ["object", _player]]
};

// The service behind an ID that a client sent, or an empty map
EOT_fnc_resolveService = {
	params ["_player", "_id"];
	if (_id in EOT_personalKinds) exitWith {
		[_player, _id] call EOT_fnc_personalService
	};
	private _service = EOT_services getOrDefault [_id, createHashMap];
	if (count _service == 0 || {!([_player, _service] call EOT_fnc_isServiceReady)}) exitWith {
		createHashMap
	};
	_service
};

// [title, [line, ...], [[row, label, text on the right, can be picked], ...]], or [] when there is nothing to do
EOT_fnc_viewService = {
	params ["_player", "_service"];
	(EOT_serviceKinds get (_service get "kind")) params ["_makeView", "", "_phases"];
	private _isAllowed = alive _player && {!([_player] call EOT_fnc_isDown)} && {(_player getVariable ["EOT_custody", ""]) in _phases};
	if (!_isAllowed) exitWith {
		[]
	};
	[_player, _service] call _makeView
};

EOT_fnc_sendView = {
	params ["_player", "_service"];
	private _view = [_player, _service] call EOT_fnc_viewService;
	if (_view isEqualTo []) exitWith {
		[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
	};
	[_player, "EOT_fnc_showDrawer", [_service get "id"] + _view] call EOT_fnc_sendToPlayer;
};

// --- Requests ---
EOT_fnc_requestService = {
	params [["_player", objNull, [objNull]], ["_target", objNull, [objNull]]];
	if !([_player, "service"] call EOT_fnc_acceptRequest) exitWith {};
	private _service = [_player, _target] call EOT_fnc_findService;
	if (count _service == 0 || {!isNull objectParent _player}) exitWith {
		[_player, "There is nobody here to deal with."] call EOT_fnc_informPlayer;
	};
	[_player, _service] call EOT_fnc_sendView;
};

EOT_fnc_requestPage = {
	params [["_player", objNull, [objNull]], ["_kind", "", [""]]];
	if !([_player, "page"] call EOT_fnc_acceptRequest) exitWith {};
	if !(_kind in EOT_personalKinds) exitWith {};
	[_player, [_player, _kind] call EOT_fnc_personalService] call EOT_fnc_sendView;
};

// The view is made again, so nobody can pick a row that is not there any more
EOT_fnc_requestChoice = {
	params [["_player", objNull, [objNull]], ["_id", "", [""]], ["_row", "", [""]]];
	if !([_player, "choice", 0.2] call EOT_fnc_acceptRequest) exitWith {};
	private _service = [_player, _id] call EOT_fnc_resolveService;
	if (count _service == 0) exitWith {
		[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
	};
	private _view = [_player, _service] call EOT_fnc_viewService;
	private _isOffered = ((_view param [2, []]) findIf {(_x # 0) == _row && {_x # 3}}) >= 0;
	if (_isOffered) then {
		[_player, _service, _row] call ((EOT_serviceKinds get (_service get "kind")) # 1);
	};
	// A new task needs the player's hands and eyes, so the drawer makes way for it
	private _task = ([_player] call EOT_fnc_playerState) get "task";
	private _hasNewTask = count _task > 0 && {(_task get "offeredAt") == time};
	// A driver who has left or was robbed has nothing more to offer
	private _isGone = count ([_player, _id] call EOT_fnc_resolveService) == 0;
	if (_hasNewTask || _isGone) exitWith {
		[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
	};
	[_player, _service] call EOT_fnc_sendView;
};

// --- Tasks ---
/* [player, label, icon, seconds, object it is about, what happens at the end, options] call EOT_fnc_offerTask.
   The code at the end runs with [player, task, share of the work that was done], also when it broke off.
   Options: reach in metres, isHonest when a weapon in view ends it, and whatever the code needs. */
EOT_fnc_offerTask = {
	params ["_player", "_label", "_icon", "_duration", "_anchor", "_onEnd", ["_options", createHashMap]];
	private _state = [_player] call EOT_fnc_playerState;
	[_player, _state] call EOT_fnc_endTask;
	private _number = (_state getOrDefault ["taskNumber", 0]) + 1;
	_state set ["taskNumber", _number];
	private _task = createHashMapFromArray [
		["number", _number],
		["label", _label],
		["duration", _duration],
		["anchor", _anchor],
		["onEnd", _onEnd],
		["offeredAt", time],
		["startedAt", -1],
		["position", getPosATL _player],
		["custody", _player getVariable ["EOT_custody", ""]],
		["reach", EOT_serviceReach],
		["isHonest", false]
	];
	_task merge [_options, true];
	_state set ["task", _task];
	[_player, "EOT_fnc_showTask", [_number, _label, _icon, _duration]] call EOT_fnc_sendToPlayer;
	_task
};

EOT_fnc_isTaskPossible = {
	params ["_player", "_task"];
	private _anchor = _task get "anchor";
	private _hasStarted = (_task get "startedAt") >= 0;
	private _isStill = !_hasStarted || {(_player distance (_task get "position")) < EOT_taskLeash};
	private _isCalm = !(_task get "isHonest") || {!([_player] call EOT_fnc_hasVisibleWeapon)};
	if (_task getOrDefault ["patDown", false] && {_hasStarted}) then {
		_isCalm = alive _anchor && {lifeState _anchor != "INCAPACITATED"}
			&& {[_anchor distance _player, [_anchor, _player] call EOT_fnc_hasSightline] call EOT_fnc_canSearchHere};
	};
	alive _player
	&& {!([_player] call EOT_fnc_isDown)}
	&& {(_player getVariable ["EOT_custody", ""]) == (_task get "custody")}
	&& {!isNull _anchor}
	&& {(_player distance _anchor) < (_task get "reach") + 2}
	&& {_isStill}
	&& {_isCalm}
};

// How much was done, from 0 to 1. A message may arrive a little early
EOT_fnc_taskShare = {
	params ["_elapsed", "_duration"];
	if (_elapsed >= _duration - 0.6) exitWith {
		1
	};
	(_elapsed / _duration) max 0
};

EOT_fnc_endTask = {
	params ["_player", "_state"];
	private _task = _state get "task";
	if (count _task == 0) exitWith {};
	_state set ["task", createHashMap];
	[_player, "EOT_fnc_hideTask", [_task get "number"]] call EOT_fnc_sendToPlayer;
	private _share = 0;
	if ((_task get "startedAt") >= 0) then {
		_share = [time - (_task get "startedAt"), _task get "duration"] call EOT_fnc_taskShare;
	};
	[_player, _task, _share] call (_task get "onEnd");
};

EOT_fnc_requestTaskStart = {
	params [["_player", objNull, [objNull]], ["_number", -1, [0]]];
	if !([_player, "taskStart", 0] call EOT_fnc_acceptRequest) exitWith {};
	private _task = ([_player] call EOT_fnc_playerState) get "task";
	if (count _task == 0 || {(_task get "number") != _number} || {(_task get "startedAt") >= 0}) exitWith {};
	_task set ["position", getPosATL _player];
	_task set ["startedAt", time];
	if (_task getOrDefault ["patDown", false]) then {
		if !([_player, _task] call EOT_fnc_isTaskPossible) exitWith {
			[_player, [_player] call EOT_fnc_playerState] call EOT_fnc_endTask;
		};
		[_player, _task get "anchor", _task, "FERRY"] call EOT_fnc_animatePatDown;
	};
};

// The key was released, or the circle is full. The server's own clock says which
EOT_fnc_requestTaskEnd = {
	params [["_player", objNull, [objNull]], ["_number", -1, [0]]];
	if !([_player, "taskEnd", 0] call EOT_fnc_acceptRequest) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	private _task = _state get "task";
	if (count _task == 0 || {(_task get "number") != _number}) exitWith {};
	[_player, _state] call EOT_fnc_endTask;
};

// Once a second. A player who has left the game is not in this list, so his task ends with his machine
EOT_fnc_updateTasks = {
	{
		private _state = [_x] call EOT_fnc_playerState;
		private _task = _state get "task";
		if (count _task > 0) then {
			private _hasExpired = (_task get "startedAt") < 0 && {time > (_task get "offeredAt") + EOT_taskOfferTime};
			if (_hasExpired || {!([_x, _task] call EOT_fnc_isTaskPossible)}) then {
				[_x, _state] call EOT_fnc_endTask;
			};
		};
	} forEach (call A3E_fnc_GetPlayers);
};

// --- What a player carries that Arma has no item for ---
EOT_fnc_pocketOf = {
	params ["_player"];
	([_player] call EOT_fnc_playerState) get "pocket"
};

EOT_fnc_emptyPocket = {
	createHashMapFromArray [["cash", 0], ["spares", 0], ["cargo", []]]
};

EOT_fnc_changeCash = {
	params ["_player", "_amount"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _cash = ((_pocket get "cash") + round _amount) max 0;
	_pocket set ["cash", _cash];
	private _sign = ["", "+"] select (_amount > 0);
	[_player, format ["%1%2 euros. You have %3.", _sign, round _amount, _cash]] call EOT_fnc_informPlayer;
};

EOT_fnc_hasToolKit = {
	params ["_player"];
	"ToolKit" in (items _player)
};
