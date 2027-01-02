/* Trade that nobody writes down: fences with weapons under the counter, shops with a back room, and guards
   who can be paid to look away. What they sell comes from the lists of the loaded version, so it is RHS with
   RHS and vanilla without. Server only. */

// --- Rules without side effects ---
// Euros a dealer gives for something worth _value. 0 when it is too hot to touch
EOT_fnc_fenceOffer = {
	params ["_value", "_category", "_isNervous", "_alertLevel"];
	if (_category == "ARMY" && {_alertLevel >= 2}) exitWith {
		0
	};
	private _share = [0.5, 0.4] select (_category == "ARMY");
	if (_isNervous) then {
		_share = _share * 0.8;
	};
	round (_value * _share)
};

// TAKEN, TOO_LITTLE, WITNESSED or REPORTED. An honest man and a man who knows the face cannot be bought
EOT_fnc_judgeBribe = {
	params ["_isCorrupt", "_isOverheard", "_isFaceKnown", "_cash", "_price"];
	switch (true) do {
		case (!_isCorrupt || _isFaceKnown): {"REPORTED"};
		case (_isOverheard): {"WITNESSED"};
		case (_cash < _price): {"TOO_LITTLE"};
		default {"TAKEN"};
	}
};

EOT_fnc_bribePrice = {
	params ["_size", "_timesBefore", "_alertLevel"];
	private _factor = (1 + 0.5 * _timesBefore + 0.25 * _alertLevel) min 2.5;
	round ((EOT_bribePrices get _size) * _factor)
};

EOT_fnc_patrolTip = {
	params ["_patrol", "_now"];
	private _remaining = ceil ((_patrol getOrDefault ["nextCallAt", -1]) - _now);
	if (_remaining <= 0 || {_patrol get "isWaiting"}) exitWith {
		""
	};
	format ["%1 checks in about %2 seconds from now.", _patrol get "name", _remaining]
};

EOT_fnc_bodyCash = {
	params ["_usual", "_taken"];
	_usual + _taken
};

EOT_fnc_takeBackStock = {
	params ["_stock", "_row", "_powered"];
	private _left = _stock getOrDefault [_row, 0];
	if (!_powered || {_left <= 0}) exitWith {
		false
	};
	_stock set [_row, _left - 1];
	true
};

EOT_fnc_isSting = {
	params ["_state", "_level", "_risk"];
	_state == "COMPROMISED" && {_risk < (EOT_stingRisk # _level)}
};

EOT_fnc_shouldRelocate = {
	params ["_kind", "_state", "_level"];
	_kind == "FENCE" && {_state in ["WATCHED", "COMPROMISED"]} && {_level >= 2}
};

EOT_fnc_inspectorAction = {
	params ["_level", "_bent", "_busy", "_staffed"];
	switch (true) do {
		case (!_staffed || _level < 1): {"NONE"};
		case (_level >= 2 && {_bent} && {!_busy}): {"ROTATE"};
		default {"PAIR"};
	}
};

// --- What things are worth ---
/* [value in euros, CLEAN or ARMY]. The same thing always has the same price. BIS_fnc_itemType guesses wrong
   for weapons of some mods, and the slot that a weapon takes is the same in all of them. */
EOT_fnc_valueOf = {
	params ["_className"];
	private _slot = getNumber (configFile >> "CfgWeapons" >> _className >> "type");
	if (_className == "ItemRadio") then {
		_slot = -1;
	};
	private _range = switch (_slot) do {
		case -1: {[150, 300]};
		case 1: {[300, 700]};
		case 2: {[120, 250]};
		case 4: {[500, 900]};
		default {[60, 140]};
	};
	private _sum = 0;
	{
		_sum = (_sum + _x) mod 101;
	} forEach (toArray toLowerANSI _className);
	private _isArmy = _slot in [-1, 1, 4];
	[round ((_range # 0) + ((_range # 1) - (_range # 0)) * _sum / 100), ["CLEAN", "ARMY"] select _isArmy]
};

EOT_fnc_itemName = {
	params ["_className"];
	private _config = ["CfgWeapons", "CfgMagazines"] findIf {isClass (configFile >> _x >> _className)};
	if (_config < 0) exitWith {
		_className
	};
	getText (configFile >> (["CfgWeapons", "CfgMagazines"] select _config) >> _className >> "displayName")
};

// --- Fences ---
/* Stock: [what it is, class, label, price, how many, trust that is needed, magazine]. The lists come from the unit
   classes of this version: pistols of the prison, and rifles and launchers of the ammunition depots. */
EOT_fnc_stockFence = {
	params ["_contact"];
	private _stock = [];
	private _addWeapon = {
		params ["_className", "_magazine", "_trust"];
		if (isClass (configFile >> "CfgWeapons" >> _className)) then {
			([_className] call EOT_fnc_valueOf) params ["_price"];
			_stock pushBack ["WEAPON", _className, [_className] call EOT_fnc_itemName, _price, 1, _trust, _magazine];
			_stock pushBack ["MAGAZINE", _magazine, [_magazine] call EOT_fnc_itemName, 20 + floor random 30, 2 + floor random 4, 0, ""];
		};
	};
	{
		_x params ["_className", "_magazine"];
		[_className, _magazine, 0] call _addWeapon;
	} forEach ((+a3e_arr_PrisonBackpackWeapons call BIS_fnc_arrayShuffle) select [0, 2]);
	{
		[_x # 0, (_x # 4) param [0, ""], 0] call _addWeapon;
	} forEach ((+a3e_arr_AmmoDepotBasicWeapons call BIS_fnc_arrayShuffle) select [0, 3]);
	if (random 1 < 0.3) then {
		private _launcher = selectRandom a3e_arr_AmmoDepotLaunchers;
		[_launcher # 0, (_launcher # 4) param [0, ""], 3] call _addWeapon;
	};
	private _sight = selectRandom a3e_arr_Scopes;
	_stock append [
		["MAGAZINE", _sight, [_sight] call EOT_fnc_itemName, 120 + floor random 120, 1, 0, ""],
		["MAGAZINE", "ToolKit", "Toolkit", 60, 2, 0, ""],
		["MAGAZINE", "ItemRadio", "Army radio", 220, 1, 0, ""],
		["SPARE", "", "Spare part for a generator", 60, 2, 0, ""],
		["ROUGH", "", "An identity card, quick work", 200, 3, 0, ""],
		["CLEAN", "", "An identity card, good work", 420, 1, 1, ""]
	];
	if (random 1 < 0.5) then {
		_stock pushBack ["CODEBOOK", "", "A codebook of the army", 300, 1, 1, ""];
	};
	{
		if (isClass (configFile >> "CfgWeapons" >> _x)) then {
			_stock pushBack ["MAGAZINE", _x, [_x] call EOT_fnc_itemName, 20, 2, 0, ""];
		};
	} forEach ["ACE_fieldDressing", "ACE_tourniquet"];
	_contact set ["stock", _stock];
	_contact set ["stockedAt", time];
};

// What he takes: the weapons and the radio that the player carries
EOT_fnc_listFencing = {
	params ["_player", "_contact", "_trust"];
	if (time > (_contact get "stockedAt") + EOT_fenceRestockTime) then {
		[_contact] call EOT_fnc_stockFence;
		_contact set ["till", (_contact get "till") max 300];
	};
	[_player, _contact] call EOT_fnc_springSting;
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _rows = [];
	{
		_x params ["", "", "_label", "_price", "_count", "_neededTrust"];
		if (_count > 0) then {
			private _isTrusted = _trust >= _neededTrust;
			_rows pushBack [format ["BUY:%1", _forEachIndex], _label, ["not for strangers", format ["%1 euros, %2 left", _price, _count]] select _isTrusted, _isTrusted && {_cash >= _price}];
		};
	} forEach (_contact get "stock");
	{
		private _offer = [_contact, _player, _x] call EOT_fnc_offerFor;
		private _isPossible = _offer > 0 && {(_contact get "till") >= _offer};
		private _note = switch (true) do {
			case (_offer <= 0): {"too hot right now"};
			case (!_isPossible): {"he can't pay for it"};
			default {format ["%1 euros", _offer]};
		};
		_rows pushBack ["SELL:" + _x, "Sell: " + ([_x] call EOT_fnc_itemName), _note, _isPossible];
	} forEach ([_player] call EOT_fnc_sellableThings);
	_rows
};

EOT_fnc_sellableThings = {
	params ["_player"];
	private _things = [primaryWeapon _player, handgunWeapon _player, secondaryWeapon _player, binocular _player] - [""];
	if ("ItemRadio" in assignedItems _player) then {
		_things pushBack "ItemRadio";
	};
	_things
};

EOT_fnc_offerFor = {
	params ["_contact", "_player", "_className"];
	([_className] call EOT_fnc_valueOf) params ["_value", "_category"];
	[_value, _category, (_contact get "state") != "CLEAN", ["underworld", getPosATL _player] call EOT_fnc_adaptationLevel] call EOT_fnc_fenceOffer
};

EOT_fnc_useFence = {
	params ["_player", "_contact", "_row"];
	private _action = _row select [0, 4];
	if (_action == "SELL") exitWith {
		private _className = _row select [5];
		private _offer = [_contact, _player, _className] call EOT_fnc_offerFor;
		if (_offer <= 0 || {_offer > (_contact get "till")} || {!(_className in ([_player] call EOT_fnc_sellableThings))}) exitWith {};
		if (_className == "ItemRadio") then {
			[_player, _className] remoteExec ["unlinkItem", _player];
		} else {
			_player removeWeaponGlobal _className;
		};
		_contact set ["till", (_contact get "till") - _offer];
		[_player, _offer] call EOT_fnc_changeCash;
	};
	private _index = parseNumber (_row select [4]);
	private _goods = (_contact get "stock") param [_index, []];
	if (_goods isEqualTo []) exitWith {};
	_goods params ["_what", "_className", "", "_price", "_count", "", "_magazine"];
	if (_count <= 0 || {(([_player] call EOT_fnc_pocketOf) get "cash") < _price}) exitWith {};
	_goods set [4, _count - 1];
	_contact set ["till", (_contact get "till") + _price];
	[_player, -_price] call EOT_fnc_changeCash;
	switch (_what) do {
		case "WEAPON": {
			private _pile = createVehicle ["GroundWeaponHolder", getPosATL _player, [], 0.5, "CAN_COLLIDE"];
			_pile addWeaponCargoGlobal [_className, 1];
			_pile addMagazineCargoGlobal [_magazine, 1];
		};
		case "MAGAZINE": {
			[_player, "EOT_fnc_receiveItem", [_className]] call EOT_fnc_sendToPlayer;
			// He only buys fresh ones
			if (_className == "ItemRadio") then {
				[_player, [call EOT_fnc_armyChannel]] call EOT_fnc_learnChannels;
			};
		};
		case "SPARE": {
			private _pocket = [_player] call EOT_fnc_pocketOf;
			_pocket set ["spares", (_pocket get "spares") + 1];
		};
		case "CODEBOOK": {
			[_player] call EOT_fnc_giveCodebook;
		};
		default {
			[_player, ["ID", name _player, "forged", toLower _what] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
	};
};

/* Somebody who is already in the hands of the police calls them while he talks. It takes him as long as any
   other call, and there were signs: the chalk mark, the boy who is missing. */
EOT_fnc_springSting = {
	params ["_player", "_contact"];
	private _person = _contact get "person";
	private _risk = _contact getOrDefaultCall ["stingRoll", {random 1}, true];
	private _level = ["underworld", getPosATL _person] call EOT_fnc_adaptationLevel;
	private _isTrap = [_contact get "state", _level, _risk] call EOT_fnc_isSting && {!(_contact getOrDefault ["hasStung", false])};
	if (!_isTrap) exitWith {};
	_contact set ["hasStung", true];
	["LOCAL", _person, format ["They are here now, %1. Come quickly.", [[getPosATL _person] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace], createHashMapFromArray [
		["position", [getPosATL _person] call EOT_fnc_quantizePosition],
		["isBroken", {
			params ["_transmission"];
			[_transmission get "speaker"] call EOT_fnc_isUnderControl
		}],
		["onSent", {
			params ["_transmission"];
			["MISSED", _transmission get "position", 0, 100, 600] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};

// --- Back rooms ---
// One shop in five has one, and only people with a good name hear of it
EOT_fnc_hasBackRoom = {
	params ["_player", "_hub"];
	_hub getOrDefault ["hasBackRoom", false]
	&& {(([_hub get "position"] call EOT_fnc_districtAt) get "reputation") >= 1 || {(([_player] call EOT_fnc_playerState) get "id") in (_hub getOrDefault ["stash", createHashMap])}}
};

EOT_fnc_listBackRoom = {
	params ["_player", "_hub"];
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _magazine = [_player] call EOT_fnc_ownMagazine;
	private _hasStash = _playerId in (_hub getOrDefault ["stash", createHashMap]);
	private _rows = [
		["AMMO", "From the back: a magazine for your weapon", ["you have none", "40 euros"] select (_magazine != ""), _magazine != "" && {_cash >= 40}],
		["BACKPAPER", "From the back: an identity card, quick work", "200 euros", _cash >= 200],
		["STASH", "Leave radio and secret papers here", "", !_hasStash],
		["UNSTASH", "Get back what you left here", "", _hasStash]
	];
	if ((_hub get "pumps") isNotEqualTo []) then {
		_rows pushBack ["PUMPKEY", "The key to the pumps, no questions", "60 euros", _cash >= 60];
	};
	{
		if ((_x # 0) in ["AMMO", "BACKPAPER", "PUMPKEY"]) then {
			if (((_hub get "stock") getOrDefault [_x # 0, 0]) < 1) then {
				_x set [2, "sold out"];
				_x set [3, false];
			};
			if !([_hub] call EOT_fnc_hasMainPower) then {
				_x set [2, "no power"];
				_x set [3, false];
			};
		};
	} forEach _rows;
	_rows
};

EOT_fnc_ownMagazine = {
	params ["_player"];
	private _weapon = primaryWeapon _player;
	if (_weapon == "") then {
		_weapon = handgunWeapon _player;
	};
	if (_weapon == "") exitWith {
		""
	};
	(compatibleMagazines _weapon) param [0, ""]
};

EOT_fnc_useBackRoom = {
	params ["_player", "_hub", "_row"];
	if (_row in ["AMMO", "BACKPAPER", "PUMPKEY"] && {!([_hub get "stock", _row, [_hub] call EOT_fnc_hasMainPower] call EOT_fnc_takeBackStock)}) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	private _stash = _hub getOrDefault ["stash", createHashMap, true];
	private _pay = {
		params ["_price"];
		[_player, -_price] call EOT_fnc_changeCash;
		_hub set ["till", (_hub get "till") + _price];
	};
	switch (_row) do {
		case "AMMO": {
			[40] call _pay;
			[_player, "EOT_fnc_receiveItem", [[_player] call EOT_fnc_ownMagazine]] call EOT_fnc_sendToPlayer;
		};
		case "BACKPAPER": {
			[200] call _pay;
			[_player, ["ID", name _player, "forged", "rough"] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
		case "PUMPKEY": {
			[60] call _pay;
			_hub set ["unlockedUntil", time + 300];
		};
		case "STASH": {
			private _isHarmless = {
				_x get "isShown" || {(_x get "kind") in ["PASS", "TICKET"]}
			};
			private _hasRadio = "ItemRadio" in assignedItems _player;
			private _pouch = _state get "pouch";
			_stash set [_state get "id", [_hasRadio, _pouch select {!(call _isHarmless)}]];
			_state set ["pouch", _pouch select {call _isHarmless}];
			if (_hasRadio) then {
				[_player, "ItemRadio"] remoteExec ["unlinkItem", _player];
			};
		};
		case "UNSTASH": {
			(_stash deleteAt (_state get "id")) params ["_hasRadio", "_papers"];
			(_state get "pouch") append _papers;
			if (_hasRadio) then {
				[_player, "ItemRadio"] remoteExec ["linkItem", _player];
			};
		};
	};
};

// --- Bribes ---
// Decided when somebody asks for the first time, and never told to a client
EOT_fnc_isCorrupt = {
	params ["_guard"];
	if (behaviour _guard == "COMBAT") exitWith {
		false
	};
	if (isNil {_guard getVariable "EOT_isCorrupt"}) then {
		_guard setVariable ["EOT_isCorrupt", random 1 < EOT_corruptShare];
	};
	_guard getVariable "EOT_isCorrupt"
};

/* [player, guard, MINOR | MAJOR | HEAVY, is there evidence that he knows the face]. Takes the money and returns the result
   of judgeBribe. After trouble in the district, guards stand in pairs more often, and then nobody takes it. */
EOT_fnc_offerBribe = {
	params ["_player", "_guard", "_size", "_isFaceKnown", ["_verbal", false]];
	if (!alive _guard || {lifeState _guard == "INCAPACITATED"}) exitWith {
		"WITNESSED"
	};
	private _alertLevel = ["underworld", getPosATL _player, side group _guard] call EOT_fnc_adaptationLevel;
	private _isOverheard = ([_guard, EOT_overhearDistance] call EOT_fnc_findGuards) findIf {
		_x != _guard && {side group _x == side group _guard}
	} >= 0;
	private _timesBefore = _guard getVariable ["EOT_bribesTaken", 0];
	private _price = [_size, _timesBefore, _alertLevel] call EOT_fnc_bribePrice;
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _known = _isFaceKnown || {[_guard, ([_player] call EOT_fnc_playerState) get "id"] call EOT_fnc_doesWitnessKnow};
	private _result = [[_guard] call EOT_fnc_isCorrupt, _isOverheard, _known, _pocket get "cash", _price] call EOT_fnc_judgeBribe;
	switch (_result) do {
		case "TAKEN": {
			[_player, -_price] call EOT_fnc_changeCash;
			_guard setVariable ["EOT_bribesTaken", _timesBefore + 1];
			_guard setVariable ["EOT_bribeCash", (_guard getVariable ["EOT_bribeCash", 0]) + _price];
			if (!_verbal) then {
				[_player, _guard, "I have seen nothing."] call EOT_fnc_sayToPlayer;
				[getPosATL _guard, side group _guard] spawn EOT_fnc_findGap;
			};
		};
		case "TOO_LITTLE": {
			[_player, _guard, format ["Is that all? %1 euros, or you come with me.", _price]] call EOT_fnc_sayToPlayer;
		};
		case "WITNESSED": {
			[_player, _guard, "Not here. Are you blind?"] call EOT_fnc_sayToPlayer;
		};
		default {
			[_player, _guard, "You want to buy me?", true] call EOT_fnc_sayToPlayer;
			private _place = [getPosATL _guard] call EOT_fnc_quantizePosition;
			["LOCAL", _guard, format ["Attempted bribe %1. Send a second man.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
				["position", _place],
				["onSent", {
					params ["_transmission"];
					["underworld", _transmission] call EOT_fnc_adaptDistrict;
				}]
			]] call EOT_fnc_transmit;
		};
	};
	_result
};

// Only a live patrol on this guard's own net can give him a real check-in time.
EOT_fnc_guardPatrol = {
	params ["_guard"];
	private _headquarters = [side group _guard] call DUO_fnc_findHeadquarters;
	private _patrol = _headquarters getOrDefault ["patrol", createHashMap];
	if (count _patrol == 0 || {(_patrol get "support") getOrDefault ["isOrdered", false]} || {([_patrol] call EOT_fnc_ableMembers) isEqualTo []}) exitWith {
		createHashMap
	};
	_patrol
};

EOT_fnc_officerRows = {
	params ["_player", "_guard"];
	if (!alive _guard || {(_player distance _guard) > EOT_serviceReach} || {!([_guard, _player] call EOT_fnc_hasSightline)}) exitWith {
		[]
	};
	private _level = ["underworld", getPosATL _guard, side group _guard] call EOT_fnc_adaptationLevel;
	private _count = _guard getVariable ["EOT_bribesTaken", 0];
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _namePrice = ["MAJOR", _count, _level] call EOT_fnc_bribePrice;
	private _timePrice = ["MINOR", _count, _level] call EOT_fnc_bribePrice;
	private _id = netId _guard;
	private _rows = [
		["TIP:ASK:" + _id, "Can we talk privately?", name _guard, true],
		["TIP:NAME:" + _id, "Buy the post's callsign", format ["%1 euros", _namePrice], _cash >= _namePrice]
	];
	if (([[_guard] call EOT_fnc_guardPatrol, time] call EOT_fnc_patrolTip) != "") then {
		_rows pushBack ["TIP:TIME:" + _id, "Buy patrol check-in time", format ["%1 euros", _timePrice], _cash >= _timePrice];
	};
	_rows
};

EOT_fnc_askOfficer = {
	params ["_player", "_guard", "_row"];
	if (([_player, _guard] call EOT_fnc_officerRows) findIf {(_x # 0) == _row && {_x # 3}} < 0) exitWith {};
	if ((_row select [0, 8]) == "TIP:ASK:") exitWith {
		private _answer = ["Nothing to discuss. Show me your papers.", "Maybe. Wait until my colleague is gone."] select ([_guard] call EOT_fnc_isCorrupt);
		[_player, _guard, _answer] call EOT_fnc_sayToPlayer;
	};
	private _timing = (_row select [0, 9]) == "TIP:TIME:";
	private _tip = [[_guard] call EOT_fnc_guardPatrol, time] call EOT_fnc_patrolTip;
	if (_timing && {_tip == ""}) exitWith {};
	private _result = [_player, _guard, ["MAJOR", "MINOR"] select _timing, [_guard, _player] call EOT_fnc_isFaceKnown, true] call EOT_fnc_offerBribe;
	if (_result == "REPORTED") exitWith {
		if ((_player getVariable ["EOT_custody", ""]) == "CHECK") then {
			[_player, _guard, "offered a bribe"] call EOT_fnc_arrest;
		} else {
			[_guard, _player] call EOT_fnc_startChallenge;
		};
	};
	if (_result != "TAKEN") exitWith {};
	if (!_timing) then {
		private _state = [_player] call EOT_fnc_playerState;
		[_state, createHashMapFromArray [["speaker", _guard]]] call EOT_fnc_learnCallsign;
		_tip = format ["We answer to %1. You never heard it from me.", [[_guard] call EOT_fnc_postOf] call EOT_fnc_callsignOfPost];
	};
	[_player, _guard, _tip] call EOT_fnc_sayToPlayer;
};

// A dealer can only draw a pistol he still has. Break contact as soon as the threat is gone.
EOT_fnc_defendTill = {
	params ["_contact", "_player"];
	private _person = _contact get "person";
	if (!local _person || {!alive _person} || {[_player] call EOT_fnc_isDown} || {!([_person, _player] call EOT_fnc_hasSightline)}) exitWith {};
	private _stock = _contact get "stock";
	private _index = _stock findIf {
		(_x # 0) == "WEAPON" && {(_x # 4) > 0} && {getNumber (configFile >> "CfgWeapons" >> (_x # 1) >> "type") == 2}
	};
	if (_index < 0) exitWith {};
	private _pistol = _stock # _index;
	_pistol set [4, (_pistol # 4) - 1];
	_person addMagazine (_pistol # 6);
	_person addWeapon (_pistol # 1);
	[_person] call DUO_fnc_setSoldierSkill;
	(group _person) setBehaviour "COMBAT";
	_person doTarget _player;
	private _until = time + 5;
	waitUntil {
		sleep 0.25;
		private _threat = alive _person && {alive _player} && {!([_player] call EOT_fnc_isDown)}
			&& {[_player] call EOT_fnc_hasVisibleWeapon} && {[_person, _player] call EOT_fnc_hasSightline};
		if (_threat) then {
			_person doFire _player;
		};
		!_threat || {time >= _until}
	};
	if (alive _person) then {
		_person doWatch objNull;
		(group _person) setBehaviour "CARELESS";
	};
};

// What is missing in the books is found later. It tells where, and not who
EOT_fnc_findGap = {
	params ["_position", "_side"];
	if (random 1 < 0.5) exitWith {};
	sleep ([600, 1200] call EOT_fnc_randomBetween);
	private _place = [_position] call EOT_fnc_quantizePosition;
	["LOCAL", objNull, format ["The books do not add up %1. Put two men on every check there.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
		["isBase", true],
		["side", _side],
		["position", _place],
		["onSent", {
			params ["_transmission"];
			["underworld", _transmission] call EOT_fnc_adaptDistrict;
		}]
	]] call EOT_fnc_transmit;
};

// Money instead of an answer at an ID check
EOT_fnc_bribeGuard = {
	params ["_player", "_custody"];
	private _guard = _custody get "guard";
	private _evidence = _custody get "evidence";
	private _size = ["MINOR", "MAJOR"] select (_evidence isNotEqualTo []);
	switch ([_player, _guard, _size, "was recognised" in _evidence] call EOT_fnc_offerBribe) do {
		case "TAKEN": {
			[_player] call EOT_fnc_endCustody;
		};
		case "REPORTED": {
			[_player, _guard, "offered a bribe"] call EOT_fnc_arrest;
		};
		default {
			// He may still say something else
			_custody deleteAt "answer";
			_custody set ["decideAt", time + EOT_answerPatience];
			_player setVariable ["EOT_custody", "CHECK", true];
		};
	};
};
