/* The drawer at the right of the screen, for everything that has choices: a shop, a pump, papers, a false
   radio call. The server sends its lines and rows, and the client sends back the row that was picked. Tasks
   that take time come as a hold action. Client only. */

EOT_fnc_createDrawer = {
	// [service, title, lines, rows]
	EOT_drawerView = [];
	EOT_drawerActions = [];
	EOT_task = [];
	EOT_taskAction = -1;
	EOT_hubLights = createHashMap;
	EOT_serviceTarget = objNull;
	EOT_seenPrompts = [];
};

// --- What is there to deal with ---
// Looking around in every frame would cost too much, so the result is kept for a moment
EOT_fnc_serviceLabel = {
	if (time > (missionNamespace getVariable ["EOT_serviceCheckedAt", -1]) + 0.5) then {
		EOT_serviceCheckedAt = time;
		EOT_foundService = "";
		EOT_serviceTarget = objNull;
		if (isNull objectParent player) then {
			private _objects = (nearestObjects [player, [], EOT_serviceReach]) select {
				((_x getVariable ["EOT_service", ""]) != "" || {(typeOf _x) in EOT_pumpTypes})
				&& {!(_x isKindOf "CAManBase") || {alive _x && {lifeState _x != "INCAPACITATED"}}}
			};
			if (_objects isNotEqualTo []) then {
				private _index = _objects findIf {(_x getVariable ["EOT_service", ""]) != "Fuel can"};
				EOT_serviceTarget = _objects # (_index max 0);
				if (cursorObject in _objects) then {
					EOT_serviceTarget = cursorObject;
				};
				EOT_foundService = EOT_serviceTarget getVariable ["EOT_service", "Fuel pump"];
				if (!isNil "EOT_dealAction" && {EOT_foundService != (missionNamespace getVariable ["EOT_dealTitle", ""])}) then {
					EOT_dealTitle = EOT_foundService;
					player setUserActionText [EOT_dealAction, format ["<t color='#e0b050'>%1</t>   Ctrl+E", EOT_dealTitle]];
				};
				private _prompt = switch (EOT_foundService) do {
					case "Shop directions": {"Ctrl+E on the sign for directions to the counter and bus stop."};
					case "Shop counter";
					case "Owner";
					case "Goods": {"Ctrl+E to open the shop and look for work."};
					case "Bus timetable": {"Ctrl+E for the timetable. Wait here and pay at the bus."};
					case "Bus": {"Ctrl+E at the bus to choose a stop and pay."};
					default {""};
				};
				if (_prompt != "" && {!(_prompt in EOT_seenPrompts)} && {call EOT_fnc_isFree}) then {
					EOT_seenPrompts pushBack _prompt;
					[_prompt] call EOT_fnc_inform;
				};
			};
		};
	};
	EOT_foundService
};

EOT_fnc_canDeal = {
	!isNil "A3E_EscapeHasStarted" && {call EOT_fnc_serviceLabel != ""}
};

EOT_fnc_isFree = {
	(player getVariable ["EOT_custody", ""]) == ""
};

EOT_fnc_openPage = {
	params ["_kind"];
	[player, _kind] remoteExecCall ["EOT_fnc_requestPage", 2];
};

// --- The drawer ---
EOT_fnc_drawerDisplay = {
	uiNamespace getVariable ["EOT_Drawer", displayNull]
};

EOT_fnc_showDrawer = {
	params ["_id", "_title", "_lines", "_rows"];
	if (_id == "SPOOF") exitWith {
		[_this] call EOT_fnc_showSpeak;
	};
	disableSerialization;
	private _selected = "";
	private _display = call EOT_fnc_drawerDisplay;
	if (!isNull _display) then {
		_selected = (_display displayCtrl 7303) lbData (lbCurSel (_display displayCtrl 7303));
	} else {
		// Another window of Escape 2.0 may be open. The drawer replaces it
		if (!isNull (uiNamespace getVariable ["EOT_RadioPanel", displayNull])) then {
			closeDialog 0;
		};
		createDialog "EOT_Drawer";
		_display = call EOT_fnc_drawerDisplay;
		[] spawn EOT_fnc_watchDrawer;
	};
	EOT_drawerView = [_id, _title, _lines, _rows];
	if (isNull _display) exitWith {
		call EOT_fnc_showDrawerInMenu;
	};

	private _wallet = _id == "CARRY";
	(_display displayCtrl 7310) ctrlShow _wallet;
	(_display displayCtrl 7312) ctrlShow _wallet;
	(_display displayCtrl 7302) ctrlShow (!_wallet);
	(_display displayCtrl 7301) ctrlSetText toUpperANSI _title;
	(_display displayCtrl 7304) ctrlSetText (["DO IT", "SELECT"] select _wallet);
	if (_wallet) then {
		(_display displayCtrl 7311) ctrlSetText (_lines param [0, ""]);
		private _text = ((_lines select [1]) apply {[_x] call EOT_fnc_escapeMarkup}) joinString "<br/>";
		private _details = _display displayCtrl 7313;
		_details ctrlSetStructuredText parseText format ["<t color='#322716'>%1</t>", _text];
		_details ctrlSetPositionH ((ctrlTextHeight _details) max ((ctrlPosition (_display displayCtrl 7312)) # 3));
		_details ctrlCommit 0;
	} else {
		private _text = (_lines apply {[_x] call EOT_fnc_escapeMarkup}) joinString "<br/>";
		(_display displayCtrl 7302) ctrlSetStructuredText parseText _text;
	};
	private _list = _display displayCtrl 7303;
	lbClear _list;
	{
		_x params ["_row", "_label", "_right", "_isEnabled"];
		private _index = _list lbAdd _label;
		_list lbSetTextRight [_index, _right];
		_list lbSetData [_index, _row];
		_list lbSetTooltip [_index, _label];
		if (!_isEnabled) then {
			_list lbSetColor [_index, [0.9, 0.9, 0.85, 0.35]];
		};
		if (_row == _selected) then {
			_list lbSetCurSel _index;
		};
	} forEach _rows;
	if (lbCurSel _list < 0 && {_rows isNotEqualTo []}) then {
		_list lbSetCurSel 0;
	};
};

EOT_fnc_closeDrawer = {
	if (!isNull (call EOT_fnc_drawerDisplay)) then {
		closeDialog 0;
	};
	call EOT_fnc_clearDrawerMenu;
};

// Walking away, being knocked out or arrested closes it
EOT_fnc_watchDrawer = {
	private _openedAt = getPosATL player;
	private _custody = player getVariable ["EOT_custody", ""];
	while {!isNull (call EOT_fnc_drawerDisplay)} do {
		private _hasLeft = isNull objectParent player && {(player distance _openedAt) > EOT_serviceReach};
		private _isLost = _hasLeft || {[player] call EOT_fnc_isDown} || {(player getVariable ["EOT_custody", ""]) != _custody};
		if (_isLost) exitWith {
			closeDialog 0;
		};
		uiSleep 0.3;
	};
};

EOT_fnc_pickRow = {
	params ["_row"];
	private _rows = EOT_drawerView param [3, []];
	private _index = _rows findIf {
		(_x # 0) == _row
	};
	if (_index < 0 || {!((_rows # _index) # 3)}) exitWith {};
	[player, EOT_drawerView # 0, _row] remoteExecCall ["EOT_fnc_requestChoice", 2];
};

EOT_fnc_pressRow = {
	disableSerialization;
	private _list = (call EOT_fnc_drawerDisplay) displayCtrl 7303;
	private _index = lbCurSel _list;
	if (_index >= 0) then {
		[_list lbData _index] call EOT_fnc_pickRow;
	};
};

// Without a window the lines go to the chat and the rows to the action menu, so that nothing is lost
EOT_fnc_showDrawerInMenu = {
	EOT_drawerView params ["", "_title", "_lines", "_rows"];
	call EOT_fnc_clearDrawerMenu;
	systemChat format ["%1: %2", _title, _lines joinString " "];
	EOT_drawerActions = (_rows select {_x # 3}) apply {
		player addAction [format ["<t color='#e0b050'>%1</t> %2", _x # 1, _x # 2], {
			params ["", "", "", "_row"];
			[_row] call EOT_fnc_pickRow;
		}, _x # 0, 24, false, true]
	};
	private _actions = EOT_drawerActions;
	_actions spawn {
		sleep 20;
		if (EOT_drawerActions isEqualTo _this) then {
			call EOT_fnc_clearDrawerMenu;
		};
	};
};

EOT_fnc_clearDrawerMenu = {
	{
		player removeAction _x;
	} forEach EOT_drawerActions;
	EOT_drawerActions = [];
};

// --- Tasks ---
EOT_fnc_showTask = {
	params ["_number", "_label", "_icon", "_duration"];
	call EOT_fnc_removeTaskAction;
	EOT_task = [_number];
	private _iconPath = format ["\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_%1_ca.paa", _icon];
	EOT_taskAction = [
		player,
		_label,
		_iconPath,
		_iconPath,
		"_this == player && {EOT_task isNotEqualTo []}",
		"EOT_task isNotEqualTo []",
		{
			[player, EOT_task param [0, -1]] remoteExecCall ["EOT_fnc_requestTaskStart", 2];
		},
		{},
		{
			call EOT_fnc_finishTask;
		},
		{
			call EOT_fnc_finishTask;
		},
		[],
		_duration,
		29,
		true,
		false
	] call BIS_fnc_holdActionAdd;
	[format ["%1: hold the key shown. Letting go ends it.", _label]] call EOT_fnc_inform;
};

// The server measures the time itself, so the same message serves for the end and for letting go
EOT_fnc_finishTask = {
	private _number = EOT_task param [0, -1];
	EOT_task = [];
	[player, _number] remoteExecCall ["EOT_fnc_requestTaskEnd", 2];
	// Not from within the action itself
	[] spawn EOT_fnc_removeTaskAction;
};

EOT_fnc_hideTask = {
	params ["_number"];
	if ((EOT_task param [0, -1]) == _number) then {
		EOT_task = [];
		call EOT_fnc_removeTaskAction;
	};
};

EOT_fnc_removeTaskAction = {
	if (EOT_taskAction >= 0) then {
		[player, EOT_taskAction] call BIS_fnc_holdActionRemove;
		EOT_taskAction = -1;
	};
};

// --- Bodies ---
EOT_fnc_bodyInReach = {
	if (time > (missionNamespace getVariable ["EOT_bodyCheckedAt", -1]) + 0.5) then {
		EOT_bodyCheckedAt = time;
		private _bodies = (nearestObjects [player, ["CAManBase"], 2.5]) select {
			[_x] call EOT_fnc_isSearchable
		};
		EOT_foundBody = _bodies param [0, objNull];
	};
	EOT_foundBody
};

// --- ACE ---
/* Players with ACE look for things in its self-interaction menu. The same verbs are offered there, with the
   same conditions. Without ACE nothing happens here. */
EOT_fnc_addAceActions = {
	if (isNil "ace_interact_menu_fnc_createAction") exitWith {};
	private _root = ["EOT_root", "Escape 2.0", "", {}, {true}] call ace_interact_menu_fnc_createAction;
	[player, 1, ["ACE_SelfActions"], _root] call ace_interact_menu_fnc_addActionToObject;
	{
		(EOT_verbs get _x) params ["_label"];
		private _action = [
			"EOT_" + _x,
			_label,
			"",
			{
				[(_this # 2) # 0, "ace"] call EOT_fnc_useVerb;
			},
			{
				[(_this # 2) # 0] call EOT_fnc_canUseVerb
			},
			{},
			[_x]
		] call ace_interact_menu_fnc_createAction;
		[player, 1, ["ACE_SelfActions", "EOT_root"], _action] call ace_interact_menu_fnc_addActionToObject;
	} forEach EOT_aceVerbs;
};
