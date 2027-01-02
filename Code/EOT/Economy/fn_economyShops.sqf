/* Shops: one stock and one till for each place, whoever takes from them and however. Prices are in euros, and
   the only money is what people carry. Server only, except for the part marked as client. */

// --- Rule without side effects ---
// SERVE, REFUSED, CLOSED or ALONE when nobody is there
EOT_fnc_shopAnswer = {
	params ["_hasClerk", "_isClosed", "_isRefused"];
	switch (true) do {
		case (!_hasClerk): {"ALONE"};
		case (_isClosed): {"CLOSED"};
		case (_isRefused): {"REFUSED"};
		default {"SERVE"};
	}
};

// Nobody tells how much is in it before it is open
EOT_fnc_describeTill = {
	params ["_isRobbed", ["_isLockedAway", false]];
	if (_isLockedAway && {!_isRobbed}) exitWith {
		"Till: locked (unknown). The owner has no key."
	};
	["Till: locked (unknown)", "Till: empty"] select _isRobbed
};

// --- Stock ---
EOT_fnc_findItemClass = {
	params ["_classNames"];
	private _available = _classNames select {
		private _className = _x;
		["CfgWeapons", "CfgMagazines", "CfgVehicles", "CfgGlasses"] findIf {isClass (configFile >> _x >> _className)} >= 0
	};
	_available param [0, ""]
};

EOT_fnc_fillStock = {
	params ["_hub"];
	private _stock = _hub get "stock";
	if (_hub getOrDefaultCall ["hasBackRoom", {random 1 < EOT_backRoomShare}, true]) then {
		_stock set ["AMMO", 3];
		_stock set ["BACKPAPER", 2];
		_stock set ["PUMPKEY", 1];
	};
	{
		_x params ["_name", "", "", "_classNames", "_range"];
		if (([_classNames] call EOT_fnc_findItemClass) != "") then {
			_range params ["_least", "_most"];
			_stock set [_name, (_stock getOrDefault [_name, 0]) max (_least + floor random (_most - _least + 1))];
		};
	} forEach EOT_goods;
	{
		_x params ["_name", "_least", "_most"];
		_stock set [_name, (_stock getOrDefault [_name, 0]) max (_least + floor random (_most - _least + 1))];
	} forEach [["CLOTHES", 1, 3], ["EMPTYCAN", 0, 2], ["SPARE", 0, 2], ["MEAL", 5, 5]];
	// Places with pumps always have something for the road
	if ((_hub get "pumps") isNotEqualTo []) then {
		_stock set ["EMPTYCAN", (_stock get "EMPTYCAN") max 2];
		_stock set ["SPARE", (_stock get "SPARE") max 1];
	};
};

// [name, label, price] of everything a shop can sell
EOT_fnc_listGoods = {
	params ["_isLoot"];
	private _list = EOT_goods apply {
		[_x # 0, _x # 1, _x # 2]
	};
	_list append [
		["CLOTHES", "Civilian clothes", EOT_clothesPrice],
		["EMPTYCAN", "Fuel can, empty", EOT_canPrice],
		["SPARE", "Spare part for a generator", EOT_sparePrice]
	];
	if (!_isLoot) then {
		_list pushBack ["MEAL", "A hot meal and the talk of the town", EOT_mealPrice];
	};
	_list
};

// Two standing places under the same roof with room for a table and no wall between them.
EOT_fnc_indoorCounter = {
	params ["_street"];
	private _houses = nearestObjects [_street, ["House"], 28];
	private _result = [];
	{
		private _house = _x;
		private _rooms = (_house buildingPos -1) select {
			([_x] call EOT_fnc_floorOf) == 0 && {!surfaceIsWater _x} && {!isOnRoad _x}
		};
		{
			private _seller = _x;
			private _eyes = (AGLToASL _seller) vectorAdd [0, 0, 1.5];
			private _roof = lineIntersectsSurfaces [_eyes, _eyes vectorAdd [0, 0, 5], objNull, objNull, true, 1, "GEOM", "NONE"];
			if (_roof isEqualTo [] || {((_roof # 0) # 2) != _house}) then {
				continue;
			};
			{
				private _buyer = _x;
				private _distance = _seller distance2D _buyer;
				if (_distance < 2.1 || {_distance > 4} || {abs ((_buyer # 2) - (_seller # 2)) > 0.15}) then {
					continue;
				};
				private _across = _seller getDir _buyer;
				private _middle = (AGLToASL _seller) getPos [1.1, _across];
				_middle set [2, (_eyes # 2) - 0.8];
				private _side = [0.9 * cos _across, -0.9 * sin _across, 0];
				private _floor = lineIntersectsSurfaces [_middle, _middle vectorAdd [0, 0, -0.9], objNull, objNull, true, 1, "GEOM", "NONE"];
				if (_floor isNotEqualTo [] && {((_floor # 0) # 2) == _house}
					&& {(lineIntersectsSurfaces [_eyes, (AGLToASL _buyer) vectorAdd [0, 0, 1.2], objNull, objNull, true, 1, "VIEW", "GEOM"]) isEqualTo []}
					&& {(lineIntersectsSurfaces [_middle vectorDiff _side, _middle vectorAdd _side, objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []}) exitWith {
					_result = [ASLToATL (AGLToASL _seller), ASLToATL (AGLToASL _buyer), (_floor # 0) # 0];
				};
			} forEach _rooms;
			if (_result isNotEqualTo []) exitWith {};
		} forEach (_rooms select [0, 6]);
		if (_result isNotEqualTo []) exitWith {};
	} forEach (_houses select [0, 8]);
	_result
};

// The display uses the same five portions that the owner has for sale.
EOT_fnc_stockCounter = {
	params ["_hub"];
	private _pad = (_hub get "plan") getOrDefault ["COUNTER", []];
	if (_pad isEqualTo []) exitWith {};
	_pad params ["_seller", "_buyer"];
	private _direction = _seller getDir _buyer;
	private _base = _pad param [2, ATLToASL (_seller getPos [1.1, _direction])];
	private _tableType = [["Land_WoodenTable_small_F", "Land_CampingTable_F"]] call EOT_fnc_pickClass;
	if (_tableType == "") exitWith {};
	private _table = createVehicle [_tableType, ASLToATL _base, [], 0, "CAN_COLLIDE"];
	_table enableSimulationGlobal false;
	_table setDir _direction;
	_table setVectorUp [0, 0, 1];
	(boundingBoxReal _table) params ["_low", "_high"];
	_table setPosWorld (_base vectorAdd [0, 0, -(_low # 2)]);
	(_hub get "objects") pushBack _table;
	[_table, "SHOP", "Shop counter", createHashMapFromArray [["hub", _hub]]] call EOT_fnc_addService;
	private _food = [];
	private _portions = (_hub get "stock") getOrDefault ["MEAL", 0];
	for "_index" from 1 to _portions do {
		private _type = [["Land_BakedBeans_F", "Land_Can_V2_F", "Land_BottlePlastic_V2_F"]] call EOT_fnc_pickClass;
		if (_type == "") exitWith {};
		private _item = createVehicle [_type, ASLToATL _base, [], 0, "CAN_COLLIDE"];
		_item enableSimulationGlobal false;
		_item setVectorUp [0, 0, 1];
		private _bottom = ((boundingBoxReal _item) # 0) # 2;
		_item setPosWorld (_table modelToWorldWorld [(_index - 3) * 0.16, 0.08 * (-1)^_index, (_high # 2) - _bottom]);
		_food pushBack _item;
		(_hub get "objects") pushBack _item;
	};
	_hub set ["food", _food];
};

EOT_fnc_counterNotice = {
	params ["_answer", "_inside", "_distance", "_direction"];
	private _location = ["outside", "inside"] select _inside;
	if (_answer in ["CLOSED", "ALONE"]) exitWith {
		format ["No seller on duty. Goods %1, %2 m %3.", _location, _distance, _direction]
	};
	format ["Shop %1, %2 m %3. Use Ctrl+E at the counter.", _location, _distance, _direction]
};

EOT_fnc_viewShopSign = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	private _plan = _hub get "plan";
	private _counter = _plan getOrDefault ["COUNTER", []];
	private _lines = [];
	if (_counter isNotEqualTo []) then {
		private _position = _counter # 0;
		private _direction = [_player getDir _position] call EOT_fnc_directionName;
		_lines pushBack ([[_player, _hub] call EOT_fnc_readShop, "inside" in _plan, round (_player distance2D _position), _direction] call EOT_fnc_counterNotice);
	} else {
		_lines pushBack "No counter here today.";
	};
	private _closure = [_hub] call EOT_fnc_closureOf;
	if (_closure != "") then {
		_lines pushBack _closure;
	};
	private _stop = _hub getOrDefault ["busStop", objNull];
	if (!isNull _stop) then {
		_lines pushBack format ["Bus shelter %1 m %2. Ctrl+E for the timetable.", round (_player distance2D _stop), [_player getDir _stop] call EOT_fnc_directionName];
	};
	[_hub get "place", _lines, []]
};

// --- The counter ---
EOT_fnc_readShop = {
	params ["_player", "_hub"];
	private _clerk = _hub get "clerk";
	private _hasClerk = alive _clerk && {lifeState _clerk != "INCAPACITATED"};
	[_hasClerk, ([_hub] call EOT_fnc_closureOf) != "", ([_hub, _player] call EOT_fnc_refusalOf) != ""] call EOT_fnc_shopAnswer
};

EOT_fnc_viewShop = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	private _answer = [_player, _hub] call EOT_fnc_readShop;
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _isFree = time < (_hub get "freeUntil");
	private _greeting = switch (_answer) do {
		case "SERVE": {"What can I do for you?"};
		case "REFUSED": {[_hub, _player] call EOT_fnc_refusalOf};
		case "CLOSED": {[_hub] call EOT_fnc_closureOf};
		default {trim format ["Nobody is here. %1", [_hub] call EOT_fnc_closureOf]};
	};
	if (_isFree) then {
		_greeting = ["Take it! Take what you want!", "The store is unattended."] select (_answer == "ALONE");
	};
	private _lines = [_greeting, format ["Your money: %1 euros.", _pocket get "cash"], [(_hub get "till") == 0, [_hub] call EOT_fnc_isMoneyLockedAway] call EOT_fnc_describeTill];
	private _rows = [];
	if (_answer == "SERVE" || _isFree) then {
		{
			_x params ["_name", "_label", "_price"];
			private _count = (_hub get "stock") getOrDefault [_name, 0];
			if (_isFree) then {
				_price = 0;
			};
			if (_count > 0) then {
				_rows pushBack [_name, _label, format ["%1 euros, %2 left", _price, _count], (_pocket get "cash") >= _price];
			};
		} forEach ([_isFree] call EOT_fnc_listGoods);
	};
	if (_answer == "SERVE" && {!_isFree}) then {
		_rows append ([_player, _hub] call EOT_fnc_listJobs);
		if (_hub get "isLarge") then {
			_rows append ([_player, _hub] call EOT_fnc_listRegistry);
		};
		if ([_player, _hub] call EOT_fnc_hasBackRoom) then {
			_rows append ([_player, _hub] call EOT_fnc_listBackRoom);
		};
	};
	private _isArmed = [_player] call EOT_fnc_hasVisibleWeapon;
	if (_answer in ["SERVE", "REFUSED", "CLOSED"] && {_isArmed} && {!_isFree}) then {
		_rows pushBack ["HOLDUP", "Holdup clerk", "", true];
	};
	if (_answer == "ALONE" && {!_isFree}) then {
		_rows pushBack ["BREAKIN", "Break open the till and the store", "10 s, loud", true];
	};
	[format ["Shop %1", _hub get "place"], _lines, _rows]
};

EOT_fnc_useShop = {
	params ["_player", "_service", "_row"];
	private _hub = _service get "hub";
	private _details = createHashMapFromArray [["hub", _hub], ["reach", 6]];
	switch (true) do {
		case (_row == "HOLDUP"): {
			[_player, "Keep the gun on him", "secure", EOT_holdupTime, _hub get "clerk", {
				params ["_player", "_task", "_share"];
				if (_share >= 1 && {[_player] call EOT_fnc_hasVisibleWeapon}) then {
					[_player, _task get "hub", "a robbery"] call EOT_fnc_robShop;
				};
			}, _details] call EOT_fnc_offerTask;
		};
		case (_row == "BREAKIN"): {
			[_player, "Break it open", "hack", 10, _service get "object", {
				params ["_player", "_task", "_share"];
				if (_share >= 1) then {
					[_player, _task get "hub", "a break-in"] call EOT_fnc_robShop;
				};
			}, _details] call EOT_fnc_offerTask;
		};
		case ((_row select [0, 4]) == "JOB:"): {
			[_player, _hub, _row select [4]] call EOT_fnc_takeJob;
		};
		case (_row in ["AMMO", "BACKPAPER", "STASH", "UNSTASH", "PUMPKEY"]): {
			[_player, _hub, _row] call EOT_fnc_useBackRoom;
		};
		case (_row in ["ID", "PASS"]): {
			[_player, _row] call EOT_fnc_buyGenuinePaper;
		};
		case ((_row select [0, 5]) == "DONE:"): {
			[_player, _hub, _row select [5]] call EOT_fnc_handOver;
		};
		default {
			[_player, _hub, _row] call EOT_fnc_sellGoods;
		};
	};
};

EOT_fnc_sellGoods = {
	params ["_player", "_hub", "_name"];
	private _stock = _hub get "stock";
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _isLoot = time < (_hub get "freeUntil");
	if (!_isLoot && {([_player, _hub] call EOT_fnc_readShop) != "SERVE"}) exitWith {};
	private _goods = ([_isLoot] call EOT_fnc_listGoods) select {
		(_x # 0) == _name
	};
	if (_goods isEqualTo [] || {(_stock getOrDefault [_name, 0]) < 1}) exitWith {};
	private _price = (_goods # 0) # 2;
	if (_isLoot) then {
		_price = 0;
	};
	if ((_pocket get "cash") < _price) exitWith {};
	_stock set [_name, (_stock get _name) - 1];
	_hub set ["till", (_hub get "till") + _price];
	if (_price > 0) then {
		[_player, -_price] call EOT_fnc_changeCash;
	};
	switch (_name) do {
		case "CLOTHES": {
			// Changing into them works as with any other clothes that lie around
			[_player] call EOT_fnc_layOutClothes;
		};
		case "MEAL": {
			private _food = _hub getOrDefault ["food", []];
			if (_food isNotEqualTo []) then {
				private _item = _food deleteAt (count _food - 1);
				_hub set ["objects", (_hub get "objects") - [_item]];
				deleteVehicle _item;
			};
			[_player, _hub] call EOT_fnc_tellRumour;
		};
		case "EMPTYCAN": {
			[_player, _hub] call EOT_fnc_handOutCan;
		};
		case "SPARE": {
			_pocket set ["spares", (_pocket get "spares") + 1];
		};
		default {
			private _index = EOT_goods findIf {(_x # 0) == _name};
			[_player, "EOT_fnc_receiveItem", [[(EOT_goods # _index) # 3] call EOT_fnc_findItemClass]] call EOT_fnc_sendToPlayer;
		};
	};
};

EOT_fnc_layOutClothes = {
	params ["_player"];
	private _pile = createVehicle ["GroundWeaponHolder", getPosATL _player, [], 0.5, "CAN_COLLIDE"];
	_pile addItemCargoGlobal [selectRandom EOT_civilianUniforms, 1];
};

// In larger towns the owner knows the clerk of the registry. He asks him only for somebody with a good name
EOT_fnc_listRegistry = {
	params ["_player", "_hub"];
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _isTrusted = (([_hub get "position"] call EOT_fnc_districtAt) get "reputation") >= 2;
	[["ID", "An identity card from the registry"], ["PASS", "A travel pass"]] apply {
		_x params ["_kind", "_label"];
		private _price = EOT_registryPrices get _kind;
		[_kind, _label, ["he hardly knows you", format ["%1 euros", _price]] select _isTrusted, _isTrusted && {_cash >= _price}]
	}
};

EOT_fnc_buyGenuinePaper = {
	params ["_player", "_kind"];
	[_player, -(EOT_registryPrices get _kind)] call EOT_fnc_changeCash;
	private _details = createHashMap;
	if (_kind == "PASS") then {
		_details set ["expiresAt", time + EOT_passLifetime];
	};
	[_player, [_kind, name _player, "legit", "", _details] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
};

// At a guarded station the owner cannot open the till himself. Breaking it open still works
EOT_fnc_isMoneyLockedAway = {
	params ["_hub"];
	(_hub get "pumps") isNotEqualTo [] && {(["fuel", _hub get "position"] call EOT_fnc_adaptationLevel) >= 2}
};

// Takes the till, and opens the shelves and the pumps for a while
EOT_fnc_robShop = {
	params ["_player", "_hub", "_offence"];
	private _clerk = _hub get "clerk";
	private _loot = _hub get "till";
	if (alive _clerk && {[_hub] call EOT_fnc_isMoneyLockedAway}) then {
		_loot = 0;
		[_player, "EOT_fnc_showCaption", ["Owner", "I have no key for the money! The army takes it away! Take the rest!", true]] call EOT_fnc_sendToPlayer;
	} else {
		_hub set ["till", 0];
	};
	_hub set ["freeUntil", time + 90];
	_hub set ["unlockedUntil", time + 300];
	if (alive _clerk) then {
		[_clerk, "AmovPercMstpSsurWnonDnon"] remoteExec ["switchMove", 0];
	};
	[_player, _loot] call EOT_fnc_changeCash;
	if (_hub getOrDefault ["hasBackRoom", false] && {alive _clerk} && {[_clerk, _player] call EOT_fnc_hasSightline}) exitWith {
		(_hub get "knownFaces") pushBackUnique (([_player] call EOT_fnc_playerState) get "id");
		[_hub get "position", -1] call EOT_fnc_changeReputation;
		{
			if ((_x get "kind") == "FENCE") then {
				[_x, ([_player] call EOT_fnc_playerState) get "id", -2] call EOT_fnc_changeTrust;
			};
		} forEach (values EOT_contacts);
		[_player, _clerk, "My friends will hear about this."] call EOT_fnc_sayToPlayer;
	};
	// Without a witness it is only found out, and nobody knows who it was
	if !([_hub, _player, _offence] call EOT_fnc_reportCrime) then {
		[_hub, "Closed after the trouble."] call EOT_fnc_closeHub;
		[_hub get "position", -1] call EOT_fnc_changeReputation;
	};
};

// What people talk about over a meal
EOT_fnc_tellRumour = {
	params ["_player", "_hub"];
	[_player, "EOT_fnc_showCaption", ["Owner", "Sit down. You didn't hear it from me...", false]] call EOT_fnc_sendToPlayer;
	[getPosATL _player, "Talk over a meal"] call EOT_fnc_tellNews;
};

// --- Money on the dead ---
EOT_fnc_requestSearch = {
	params [["_player", objNull, [objNull]], ["_body", objNull, [objNull]]];
	if !([_player, "search", 1] call EOT_fnc_acceptRequest) exitWith {};
	private _isInReach = [_body] call EOT_fnc_isSearchable && {(_body distance _player) < 4};
	if (!_isInReach || {[_player] call EOT_fnc_isDown}) exitWith {};
	_body setVariable ["EOT_isSearched", true, true];
	private _isSoldier = getNumber (configOf _body >> "side") in [0, 1, 2];
	private _range = [[5, 40], EOT_soldierCash] select _isSoldier;
	if (_isSoldier && {rankId _body >= 3}) then {
		_range = EOT_officerCash;
	};
	private _cash = [round (_range call EOT_fnc_randomBetween), _body getVariable ["EOT_bribeCash", 0]] call EOT_fnc_bodyCash;
	_body setVariable ["EOT_bribeCash", 0];
	[_player, _cash] call EOT_fnc_changeCash;
	[_player, _body, _isSoldier] call EOT_fnc_searchPapers;
	if (_isSoldier) then {
		[_player, _body] call EOT_fnc_takeRadio;
		[_player, _body] call EOT_fnc_takeJailKey;
		[_body] call EOT_fnc_readNotes;
	};
};

// Works on every machine: the client needs it to offer the action
EOT_fnc_isSearchable = {
	params ["_body"];
	!isNull _body
	&& {_body isKindOf "CAManBase"}
	&& {!isPlayer _body}
	&& {!alive _body || {lifeState _body == "INCAPACITATED"}}
	&& {!(_body getVariable ["EOT_isSearched", false])}
};

// --- Client ---
EOT_fnc_receiveItem = {
	params ["_className"];
	private _isBag = isClass (configFile >> "CfgVehicles" >> _className);
	if (_isBag && {backpack player == ""}) exitWith {
		player addBackpack _className;
	};
	if (!_isBag && {player canAdd _className}) exitWith {
		player addItem _className;
	};
	private _pile = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0.5, "CAN_COLLIDE"];
	if (_isBag) then {
		_pile addBackpackCargoGlobal [_className, 1];
	} else {
		[_pile, _className] call EOT_fnc_dropItem;
	};
	["You can't carry that. It lies on the ground."] call EOT_fnc_inform;
};
