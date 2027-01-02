/* Generators and pumps. Each place has its own generator: lamps and pumps go out with it at
   once, phones last a little longer on a battery. Fuel is finite, and only what has flowed is paid for.
   Server only, except for the part marked as working on every machine. */

// --- Rules without side effects ---
// [state, seconds of fuel, seconds of battery, seconds that have passed]. Returns the first three
EOT_fnc_stepPower = {
	params ["_state", "_fuel", "_battery", "_elapsed"];
	private _poweredTime = 0;
	if (_state == "RUNNING") then {
		_poweredTime = _elapsed min _fuel;
		_fuel = _fuel - _poweredTime;
		_battery = (_battery + _poweredTime * EOT_batteryCharge) min EOT_batteryTime;
		if (_fuel <= 0) then {
			_state = "NOFUEL";
		};
	};
	_battery = (_battery - (_elapsed - _poweredTime)) max 0;
	[_state, _fuel, _battery]
};

// Whatever its state, a generator can always be looked at
EOT_fnc_generatorVerbs = {
	params ["_state"];
	switch (_state) do {
		case "RUNNING": {["INSPECT", "STOP", "SABOTAGE", "REFUEL"]};
		case "OFF": {["INSPECT", "START", "REFUEL", "SABOTAGE"]};
		case "NOFUEL": {["INSPECT", "REFUEL"]};
		case "FAULTY": {["INSPECT", "REPAIR"]};
		default {["INSPECT"]};
	}
};

EOT_fnc_litresForSale = {
	params ["_wanted", "_tank", "_cash", "_price"];
	private _litres = _wanted min _tank;
	if (_price > 0) then {
		_litres = _litres min (_cash / _price);
	};
	(floor _litres) max 0
};

// Never settle an old offer on new terms, especially after a blackout or the lock closing.
EOT_fnc_pumpDelivery = {
	params ["_mode", "_price", "_currentOffer", "_wanted", "_share", "_room", "_tank", "_cash"];
	if !(_mode in ["PAID", "FREE", "HAND"] && {(_currentOffer select [0, 2]) isEqualTo [_mode, _price]}) exitWith {
		0
	};
	[(_wanted * (_share min 1)) min _room, _tank, _cash, _price] call EOT_fnc_litresForSale
};

// BROKEN, FREE, HAND, PAID or LOCKED
EOT_fnc_pumpMode = {
	params ["_isBroken", "_hasPower", "_isAttended", "_isForced"];
	switch (true) do {
		case (_isBroken): {"BROKEN"};
		case (!_hasPower): {"HAND"};
		case (_isForced): {"FREE"};
		case (_isAttended): {"PAID"};
		default {"LOCKED"};
	}
};

// Litres that fit into a generator
EOT_fnc_generatorRoom = {
	params ["_state", "_fuel"];
	if (_state in ["FAULTY", "DESTROYED"]) exitWith {
		0
	};
	EOT_generatorLitres * (1 - _fuel / (EOT_generatorFuel # 1))
};

/* Why an owner does not serve somebody, or "" when he does. The more has happened around him, the less he
   puts up with. */
EOT_fnc_judgeCustomer = {
	params ["_isVehicleWanted", "_isArmed", "_isWanted", "_isKnown", "_reputation", "_isStation", "_fuel", "_hasArmyVehicle", "_loudCiv", "_couldHideGun"];
	private _isCareful = _isStation && {_fuel > 0};
	switch (true) do {
		case (_isVehicleWanted): {"They read out that plate on the radio. Take your car and leave."};
		case (_isArmed): {"We don't want trouble. Leave."};
		case (_isKnown): {"You again? I know your face. Get out."};
		case (_isWanted): {"They are looking for somebody dressed like you. Leave."};
		case (_reputation <= ([-3, -1] select _isCareful)): {"I have heard about you. Leave."};
		case (_isCareful && _hasArmyVehicle): {"That car belongs to the army, and you don't. Leave."};
		case (_loudCiv > 0 && _couldHideGun): {"People get robbed here. Leave your bag outside, and take off what is on your head and chest."};
		default {""};
	}
};

// --- Power of a place ---
EOT_fnc_createPower = {
	params ["_hub"];
	_hub set ["powerState", selectRandomWeighted ["RUNNING", 0.8, "NOFUEL", 0.1, "FAULTY", 0.1]];
	_hub set ["generatorFuel", EOT_generatorFuel call EOT_fnc_randomBetween];
	_hub set ["battery", EOT_batteryTime];
	_hub set ["powerAt", time];
	if ((_hub get "powerState") == "NOFUEL") then {
		_hub set ["generatorFuel", 0];
	};
	if ((_hub get "powerState") != "RUNNING") then {
		_hub set ["battery", 0];
	};
};

EOT_fnc_updatePower = {
	params ["_hub"];
	private _generator = _hub getOrDefault ["generator", objNull];
	private _state = _hub get "powerState";
	if (!isNull _generator) then {
		if (!alive _generator) then {
			_state = "DESTROYED";
		} else {
			if (damage _generator > 0.4 && {_state != "FAULTY"}) then {
				_state = "FAULTY";
			};
		};
	};
	([_state, _hub get "generatorFuel", _hub get "battery", time - (_hub get "powerAt")] call EOT_fnc_stepPower) params ["_newState", "_fuel", "_battery"];
	_hub set ["powerState", _newState];
	_hub set ["generatorFuel", _fuel];
	_hub set ["battery", _battery];
	_hub set ["powerAt", time];
};

// The lamps of the place change at once, and not with the next regular check
EOT_fnc_setPower = {
	params ["_hub", "_state"];
	_hub set ["powerState", _state];
	[call A3E_fnc_GetPlayers] call EOT_fnc_shareHubLights;
};

EOT_fnc_hasMainPower = {
	params ["_hub"];
	(_hub get "powerState") == "RUNNING"
};

EOT_fnc_hasPhonePower = {
	params ["_hub"];
	[_hub] call EOT_fnc_hasMainPower || {(_hub get "battery") > 0}
};

// A fixed terminal shares the battery rule of a payphone. A radio only needs the mast.
EOT_fnc_terminalOnline = {
	params ["_isIntact", "_isUsed", "_supply"];
	_isIntact && {!_isUsed} && {count _supply == 0 || {[_supply] call EOT_fnc_hasPhonePower}}
};

// These sites have no shops, jobs or map marks. If there is no safe pad, leave the terminal usable.
EOT_fnc_createTerminalPower = {
	params ["_terminal", "_number"];
	if (isNull _terminal) exitWith {
		createHashMap
	};
	private _centre = getPosATL _terminal;
	private _pad = [_centre, 9, 60, 1.3] call EOT_fnc_findPad;
	if (_pad isEqualTo []) exitWith {
		createHashMap
	};
	private _supply = createHashMapFromArray [
		["id", format ["TERMINAL%1", _number]], ["position", _centre], ["isAwake", true],
		["place", "at the communications centre"], ["isStation", false], ["pumps", []],
		["clerk", objNull], ["isReporting", false], ["objects", []],
		["plan", createHashMapFromArray [["GENERATOR", _pad]]],
		["powerState", "RUNNING"], ["powerAt", time], ["battery", EOT_batteryTime],
		["generatorFuel", EOT_generatorFuel call EOT_fnc_randomBetween]
	];
	private _generator = [_supply, "GENERATOR", EOT_generatorTypes] call EOT_fnc_placeProp;
	if (isNull _generator) exitWith {
		createHashMap
	};
	_supply set ["generator", _generator];
	[_generator, "GENERATOR", "Generator", createHashMapFromArray [["hub", _supply]]] call EOT_fnc_addService;
	(EOT_ops get "terminals") pushBack _supply;
	_supply
};

// --- Generator ---
EOT_fnc_mayRepair = {
	params ["_player"];
	[_player] call EOT_fnc_hasToolKit || {_player getUnitTrait "engineer"}
};

EOT_fnc_viewGenerator = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	[_hub] call EOT_fnc_updatePower;
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _state = _hub get "powerState";
	private _condition = switch (_state) do {
		case "RUNNING": {"It is running."};
		case "OFF": {"Somebody has switched it off."};
		case "NOFUEL": {"The tank is dry."};
		case "FAULTY": {"It is broken, but it can be repaired."};
		default {"Beyond field repair."};
	};
	private _lines = [
		_condition,
		format ["Fuel for about %1 minutes.", round ((_hub get "generatorFuel") / 60)],
		format ["Lamps and pumps %1. Phones %2.", ["are out", "have power"] select ([_hub] call EOT_fnc_hasMainPower), ["are dead", "work"] select ([_hub] call EOT_fnc_hasPhonePower)]
	];
	private _hasTools = [_player] call EOT_fnc_hasToolKit;
	private _mayRepair = [_player] call EOT_fnc_mayRepair;
	private _hasPart = (_pocket get "spares") > 0;
	([_player, 1, EOT_canLitres] call EOT_fnc_findCan) params ["", ["_litres", 0]];
	private _hasRoom = ([_state, _hub get "generatorFuel"] call EOT_fnc_generatorRoom) >= 1;
	private _fuelText = switch (true) do {
		case (_litres < 1): {"no fuel"};
		case (!_hasRoom): {"its tank is full"};
		default {format ["%1 l", _litres]};
	};
	private _rows = ([_state] call EOT_fnc_generatorVerbs) apply {
		switch (_x) do {
			case "INSPECT": {["INSPECT", "Take a closer look", "", true]};
			case "STOP": {["STOP", "Shut it off", "", true]};
			case "START": {["START", "Start it", "", (_hub get "generatorFuel") > 0]};
			case "REFUEL": {["REFUEL", "Pour in your fuel can", _fuelText, _litres >= 1 && _hasRoom]};
			case "SABOTAGE": {["SABOTAGE", "Break it quietly", ["needs a toolkit", "6 s"] select _hasTools, _hasTools]};
			default {["REPAIR", "Repair it", ["needs tools and a spare part", "10 s"] select (_mayRepair && _hasPart), _mayRepair && _hasPart]};
		}
	};
	[format ["Generator %1", _hub get "place"], _lines, _rows]
};

EOT_fnc_useGenerator = {
	params ["_player", "_service", "_row"];
	private _hub = _service get "hub";
	private _generator = _service get "object";
	private _details = createHashMapFromArray [["hub", _hub]];
	switch (_row) do {
		case "INSPECT": {
			private _mark = ["A green lamp is lit.", "No lamp is lit."] select ((_hub get "powerState") in ["OFF", "DESTROYED"]);
			if ((_hub get "powerState") in ["NOFUEL", "FAULTY"]) then {
				_mark = ["A red lamp is lit.", "An amber lamp is lit."] select ((_hub get "powerState") == "NOFUEL");
			};
			[_player, format ["%1 The housing is %2. It feeds the lamps, the pumps and the phone of this place.", _mark, [damage _generator] call EOT_fnc_damageName]] call EOT_fnc_informPlayer;
		};
		case "STOP": {
			[_hub, "OFF"] call EOT_fnc_setPower;
			[_hub, _player, "somebody who cut the power", true] call EOT_fnc_reportCrime;
		};
		case "START": {
			[_hub, "RUNNING"] call EOT_fnc_setPower;
		};
		case "REFUEL": {
			[_player, _generator, {
				params ["_task"];
				private _hub = _task get "hub";
				[_hub] call EOT_fnc_updatePower;
				[_hub get "powerState", _hub get "generatorFuel"] call EOT_fnc_generatorRoom
			}, {
				params ["_task", "_litres"];
				private _hub = _task get "hub";
				_hub set ["generatorFuel", ((_hub get "generatorFuel") + _litres / EOT_generatorLitres * (EOT_generatorFuel # 1)) min (EOT_generatorFuel # 1)];
				if ((_hub get "powerState") == "NOFUEL") then {
					[_hub, "RUNNING"] call EOT_fnc_setPower;
				};
			}, _details] call EOT_fnc_offerPouring;
		};
		case "SABOTAGE": {
			[_player, "Break the generator", "hack", 6, _generator, {
				params ["_player", "_task", "_share"];
				if (_share < 1) exitWith {};
				private _hub = _task get "hub";
				[_hub] call EOT_fnc_updatePower;
				if !((_hub get "powerState") in ["RUNNING", "OFF"] && {[_player] call EOT_fnc_hasToolKit} && {[_player, _task] call EOT_fnc_isTaskPossible}) exitWith {};
				[_hub, "FAULTY"] call EOT_fnc_setPower;
				[_hub, _player, "sabotage", true] call EOT_fnc_reportCrime;
			}, _details] call EOT_fnc_offerTask;
		};
		case "REPAIR": {
			[_player, "Repair the generator", "connect", 10, _generator, {
				params ["_player", "_task", "_share"];
				private _pocket = [_player] call EOT_fnc_pocketOf;
				if (_share < 1 || {(_pocket get "spares") < 1}) exitWith {};
				private _hub = _task get "hub";
				[_hub] call EOT_fnc_updatePower;
				if !((_hub get "powerState") == "FAULTY" && {[_player] call EOT_fnc_mayRepair} && {[_player, _task] call EOT_fnc_isTaskPossible}) exitWith {};
				_pocket set ["spares", (_pocket get "spares") - 1];
				(_task get "anchor") setDamage 0;
				[_hub, ["NOFUEL", "RUNNING"] select ((_hub get "generatorFuel") > 0)] call EOT_fnc_setPower;
				[_hub get "position", 1] call EOT_fnc_changeReputation;
			}, _details] call EOT_fnc_offerTask;
		};
	};
};

// --- Pumps ---
// Litres that fit into a vehicle. ACE knows it better than Arma, whose numbers have no unit
EOT_fnc_tankSize = {
	params ["_vehicle"];
	private _size = getNumber (configOf _vehicle >> "ace_refuel_fuelCapacity");
	if (_size <= 0) then {
		_size = getNumber (configOf _vehicle >> "fuelCapacity");
	};
	(_size max 30) min 2000
};

EOT_fnc_tankLitres = {
	params ["_vehicle"];
	if (!alive _vehicle) exitWith {
		0
	};
	(fuel _vehicle) * ([_vehicle] call EOT_fnc_tankSize)
};

EOT_fnc_tankRoom = {
	params ["_vehicle"];
	if (!alive _vehicle) exitWith {
		0
	};
	(1 - fuel _vehicle) * ([_vehicle] call EOT_fnc_tankSize)
};

EOT_fnc_addFuel = {
	params ["_vehicle", "_litres"];
	if (isNull _vehicle) exitWith {};
	private _newLevel = (fuel _vehicle + _litres / ([_vehicle] call EOT_fnc_tankSize)) max 0;
	[_vehicle, _newLevel min 1] remoteExec ["setFuel", _vehicle];
};

EOT_fnc_findVehicleNear = {
	params ["_player", "_radius"];
	private _vehicles = (nearestObjects [_player, ["LandVehicle", "Air", "Ship"], _radius]) select {
		alive _x && {!(_x isKindOf "StaticWeapon")} && {([_x] call EOT_fnc_tankSize) > 0}
	};
	_vehicles param [0, objNull]
};

// What the owner has against this customer and the vehicle next to him, or ""
EOT_fnc_refusalOf = {
	params ["_hub", "_player"];
	private _headquarters = [A3E_VAR_Side_Ind] call EOT_fnc_headquartersOf;
	private _position = getPosATL _player;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _isHot = !isNull _vehicle && {[_headquarters, [_vehicle] call EOT_fnc_vehicleKey, time] call EOT_fnc_isVehicleWanted};
	[
		_isHot,
		[_player] call EOT_fnc_hasVisibleWeapon,
		[_headquarters, [_player] call EOT_fnc_readLook, _position, time] call EOT_fnc_isLookWanted,
		(([_player] call EOT_fnc_playerState) get "id") in (_hub get "knownFaces"),
		([_position] call EOT_fnc_districtAt) get "reputation",
		(_hub get "pumps") isNotEqualTo [],
		["fuel", _hub get "position"] call EOT_fnc_adaptationLevel,
		!isNull _vehicle && {[_vehicle] call EOT_fnc_isArmyVehicle},
		["loudCiv", _hub get "position"] call EOT_fnc_adaptationLevel,
		[_player] call EOT_fnc_couldHideGun
	] call EOT_fnc_judgeCustomer
};

EOT_fnc_readPump = {
	params ["_player", "_hub", "_pump"];
	private _isOpen = [_hub] call EOT_fnc_isHubOpen;
	private _refusal = "";
	if (_isOpen) then {
		_refusal = [_hub, _player] call EOT_fnc_refusalOf;
	};
	private _isRefused = _refusal != "";
	private _isForced = time < (_hub get "unlockedUntil");
	private _mode = [damage _pump >= 0.9, [_hub] call EOT_fnc_hasMainPower, _isOpen && {!_isRefused}, _isForced] call EOT_fnc_pumpMode;
	private _price = [0, EOT_fuelPrice] select (_mode == "PAID" || {_mode == "HAND" && {_isOpen} && {!_isForced}});
	// By hand and under the eyes of somebody who does not want your money
	if (_mode == "HAND" && {_isRefused} && {!_isForced}) then {
		_mode = "LOCKED";
	};
	[_mode, _price, _refusal]
};

EOT_fnc_viewPump = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	[_hub] call EOT_fnc_updatePower;
	([_player, _hub, _service get "object"] call EOT_fnc_readPump) params ["_mode", "_price", "_refusal"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _canPump = _mode in ["PAID", "FREE", "HAND"] && {(_hub get "tank") >= 1};
	private _explanation = switch (_mode) do {
		case "BROKEN": {"The pump is wrecked."};
		case "HAND": {"No power. It can be worked by hand, three times as slowly."};
		case "PAID": {format ["%1 euros a litre. You pay for what flows.", EOT_fuelPrice]};
		case "FREE": {"The lock is open."};
		default {[_refusal, trim format ["Locked. Nobody is here. %1", [_hub] call EOT_fnc_closureOf]] select (_refusal == "")};
	};
	private _lines = [_explanation, format ["Your money: %1 euros.", _pocket get "cash"]];
	if ((_hub get "tank") < 1) then {
		_lines pushBack "The tank of the station is empty.";
	};
	private _rows = [];
	if (!isNull _vehicle) then {
		private _space = [_vehicle] call EOT_fnc_tankRoom;
		private _name = getText (configOf _vehicle >> "displayName");
		_lines pushBack format ["%1: %2%% full.", _name, round (100 * fuel _vehicle)];
		{
			_x params ["_row", "_label", "_wanted"];
			private _litres = [_wanted min _space, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
			_rows pushBack [_row, format ["%1 (%2 l)", _label, _litres], ["", format ["%1 euros", _litres * _price]] select (_price > 0), _canPump && {_litres > 0}];
		} forEach [["VEHICLE20", "Some fuel", 20], ["VEHICLE", "Fill it up", 1e4]];
	};
	private _can = [_player, 0, EOT_canLitres - 1] call EOT_fnc_findCan;
	if (_can isNotEqualTo []) then {
		private _litres = [EOT_canLitres - (_can # 1), _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
		_rows pushBack ["CAN", format ["Fill your can (%1 l)", _litres], ["", format ["%1 euros", _litres * _price]] select (_price > 0), _canPump && {_litres > 0}];
	};
	if (_mode == "LOCKED" && {[_hub] call EOT_fnc_hasMainPower}) then {
		_rows pushBack ["FORCE", "Force the lock", "10 s, loud", true];
	};
	[format ["Fuel pump %1", _hub get "place"], _lines, _rows]
};

EOT_fnc_usePump = {
	params ["_player", "_service", "_row"];
	private _hub = _service get "hub";
	private _pump = _service get "object";
	if (_row == "FORCE") exitWith {
		[_player, "Force the lock of the pump", "hack", 10, _pump, {
			params ["_player", "_task", "_share"];
			if (_share <= 0) exitWith {};
			[getPosATL _player, EOT_lockNoise] call DUO_fnc_reactToNoise;
			private _hub = _task get "hub";
			[_hub, _player, "somebody breaking into the pumps", true] call EOT_fnc_reportCrime;
			[_hub] call EOT_fnc_updatePower;
			private _mode = ([_player, _hub, _task get "anchor"] call EOT_fnc_readPump) # 0;
			if (_share >= 1 && {_mode == "LOCKED"} && {[_hub] call EOT_fnc_hasMainPower} && {[_player, _task] call EOT_fnc_isTaskPossible}) then {
				_hub set ["unlockedUntil", time + 300];
			};
		}, createHashMapFromArray [["hub", _hub]]] call EOT_fnc_offerTask;
	};

	([_player, _hub, _pump] call EOT_fnc_readPump) params ["_mode", "_price"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _can = [];
	private _space = 0;
	if (_row == "CAN") then {
		_can = [_player, 0, EOT_canLitres - 1] call EOT_fnc_findCan;
		_space = EOT_canLitres - (_can # 1);
		_vehicle = objNull;
	} else {
		_space = [_vehicle] call EOT_fnc_tankRoom;
	};
	if (_row == "VEHICLE20") then {
		_space = _space min 20;
	};
	private _litres = [_space, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
	private _duration = _litres * EOT_pumpTime * ([1, EOT_handPumpFactor] select (_mode == "HAND"));
	[_player, format ["Pump %1 litres", _litres], "takeOff2", _duration max 2, _pump, EOT_fnc_endPumping, createHashMapFromArray [
		["hub", _hub],
		["litres", _litres],
		["mode", _mode],
		["price", _price],
		["vehicle", _vehicle],
		["can", _can],
		["isHonest", _price > 0]
	]] call EOT_fnc_offerTask;
};

// Charges for what has really flowed, however it ended
EOT_fnc_endPumping = {
	params ["_player", "_task", "_share"];
	if (_share <= 0 || {!([_player, _task] call EOT_fnc_isTaskPossible)}) exitWith {};
	private _hub = _task get "hub";
	private _pump = _task get "anchor";
	private _price = _task get "price";
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = _task get "vehicle";
	private _can = _task get "can";
	private _isForCan = _can isNotEqualTo [];
	// Somebody else may have filled it in the meantime
	private _room = if (_isForCan) then {
		EOT_canLitres - (_can call EOT_fnc_readCan)
	} else {
		[_vehicle] call EOT_fnc_tankRoom
	};
	[_hub] call EOT_fnc_updatePower;
	private _offer = [_player, _hub, _pump] call EOT_fnc_readPump;
	private _litres = [_task get "mode", _price, _offer, _task get "litres", _share, _room, _hub get "tank", _pocket get "cash"] call EOT_fnc_pumpDelivery;
	if (_litres < 1 || {!_isForCan && {(_vehicle distance _player) > EOT_pumpVehicleReach}}) exitWith {};
	if (_isForCan && {!([_player, _can, _litres] call EOT_fnc_changeCan)}) exitWith {};
	if (!_isForCan) then {
		[_vehicle, _litres] call EOT_fnc_addFuel;
	};
	_hub set ["tank", (_hub get "tank") - _litres];
	if (_price > 0) then {
		_hub set ["till", (_hub get "till") + _litres * _price];
		[_player, -_litres * _price] call EOT_fnc_changeCash;
	} else {
		[_hub, _player, "a fuel theft", true] call EOT_fnc_reportCrime;
	};
};

// --- What the player carries ---
EOT_fnc_walletLines = {
	params ["_cash", "_spares", "_papers", "_cans", "_cargo"];
	private _lines = [format ["%1 euros", _cash]];
	_lines append _papers;
	_lines pushBack format ["Spare parts: %1", _spares];
	_lines append _cans;
	{
		_lines pushBack format ["Goods: %1.", _x get "label"];
	} forEach _cargo;
	_lines
};

EOT_fnc_viewCarry = {
	params ["_player"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	([_player] call EOT_fnc_listPapers) params ["_paperLines", "_paperRows"];
	private _lines = [_pocket get "cash", _pocket get "spares", _paperLines, [_player] call EOT_fnc_describeCans, _pocket get "cargo"] call EOT_fnc_walletLines;
	// At a check the officer can see your papers and any money you offer him.
	if ((_player getVariable ["EOT_custody", ""]) != "") exitWith {
		private _guard = (([_player] call EOT_fnc_playerState) get "custody") getOrDefault ["guard", objNull];
		_paperRows append ([_player, _guard] call EOT_fnc_officerRows);
		["Open wallet", _lines, _paperRows]
	};
	private _rows = [_player] call EOT_fnc_listCanRows;
	_rows append (([_player] call EOT_fnc_parcelOffers) apply {_x # 0});
	private _teammate = [_player] call EOT_fnc_findTeammate;
	if (!isNull _teammate) then {
		_rows pushBack ["GIVECASH", format ["Give %1 half of your money", name _teammate], "", (_pocket get "cash") > 1];
		_rows pushBack ["GIVECAN", format ["Give %1 the fuel can", name _teammate], "", ([_player] call EOT_fnc_carriedCans) findIf {_x >= 1} >= 0];
		_rows pushBack ["GIVESPARE", format ["Give %1 a spare part", name _teammate], "", (_pocket get "spares") > 0];
	};
	["Open wallet", _lines, _paperRows + _rows]
};

EOT_fnc_findTeammate = {
	params ["_player"];
	(((call A3E_fnc_GetPlayers) - [_player]) select {(_x distance _player) < 4 && {!([_x] call EOT_fnc_isDown)}}) param [0, objNull]
};

EOT_fnc_useCarry = {
	params ["_player", "", "_row"];
	if ((_row select [0, 4]) == "TIP:") exitWith {
		private _guard = (([_player] call EOT_fnc_playerState) get "custody") getOrDefault ["guard", objNull];
		[_player, _guard, _row] call EOT_fnc_askOfficer;
	};
	if ((_row select [0, 7]) == "PARCEL:") exitWith {
		[_player, _row] call EOT_fnc_moveParcel;
	};
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _teammate = [_player] call EOT_fnc_findTeammate;
	switch (_row) do {
		case "POUR";
		case "SIPHON";
		case "TAKECAN";
		case "PUTCAN": {
			_this call EOT_fnc_useCan;
		};
		case "GIVECASH": {
			private _half = floor ((_pocket get "cash") / 2);
			[_player, -_half] call EOT_fnc_changeCash;
			[_teammate, _half] call EOT_fnc_changeCash;
		};
		case "GIVECAN": {
			private _litres = [_player] call EOT_fnc_takeCarriedCan;
			if (_litres >= 1) then {
				[_teammate, "EOT_fnc_receiveCan", [_litres]] call EOT_fnc_sendToPlayer;
			};
		};
		case "GIVESPARE": {
			private _otherPocket = [_teammate] call EOT_fnc_pocketOf;
			_otherPocket set ["spares", (_otherPocket get "spares") + 1];
			_pocket set ["spares", (_pocket get "spares") - 1];
		};
		default {
			[_player, _row] call EOT_fnc_usePaper;
		};
	};
};

// --- Works on every machine ---
/* Pumps of the map give fuel for free: Arma refuels whoever parks there, and ACE has a nozzle on each pump
   that never runs dry. ACE ignores ace_refuel_fnc_setFuel for those, so they are marked as no source at all
   (-1 is its REFUEL_DISABLED_FUEL). Without a position this is done for the whole island. */
EOT_fnc_closePumps = {
	params [["_position", []]];
	private _pumps = [];
	if (_position isEqualTo []) then {
		private _mapCentre = [worldSize / 2, worldSize / 2, 0];
		{
			_pumps append (nearestObjects [getPosATL _x, EOT_pumpTypes, 40]);
		} forEach (nearestTerrainObjects [_mapCentre, ["FUELSTATION"], worldSize, false, true]);
	} else {
		_pumps = nearestObjects [_position, EOT_pumpTypes, EOT_stationReach + 50];
	};
	{
		_x setFuelCargo 0;
		_x setVariable ["ace_refuel_capacity", -1];
	} forEach _pumps;
};
