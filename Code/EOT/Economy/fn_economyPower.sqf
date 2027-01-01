/* Generators, pumps and fuel cans. Each place has its own generator: lamps and pumps go out with it at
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

EOT_fnc_hasMainPower = {
	params ["_hub"];
	(_hub get "powerState") == "RUNNING"
};

EOT_fnc_hasPhonePower = {
	params ["_hub"];
	[_hub] call EOT_fnc_hasMainPower || {(_hub get "battery") > 0}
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
	private _rows = ([_state] call EOT_fnc_generatorVerbs) apply {
		switch (_x) do {
			case "INSPECT": {["INSPECT", "Take a closer look", "", true]};
			case "STOP": {["STOP", "Shut it off", "", true]};
			case "START": {["START", "Start it", "", (_hub get "generatorFuel") > 0]};
			case "REFUEL": {["REFUEL", "Pour in your fuel can", ["no fuel", format ["%1 l", _pocket get "can"]] select ((_pocket get "can") > 0), (_pocket get "can") > 0]};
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
			_hub set ["powerState", "OFF"];
			[_hub, _player, "somebody who cut the power", true] call EOT_fnc_reportCrime;
		};
		case "START": {
			_hub set ["powerState", "RUNNING"];
		};
		case "REFUEL": {
			[_player, "Pour in the fuel", "loadDevice", 6, _generator, {
				params ["_player", "_task", "_share"];
				private _hub = _task get "hub";
				private _pocket = [_player] call EOT_fnc_pocketOf;
				private _litres = (_pocket get "can") * _share;
				_pocket set ["can", (_pocket get "can") - _litres];
				_hub set ["generatorFuel", ((_hub get "generatorFuel") + _litres / EOT_generatorLitres * (EOT_generatorFuel # 1)) min (EOT_generatorFuel # 1)];
				if (_litres > 0 && {(_hub get "powerState") == "NOFUEL"}) then {
					_hub set ["powerState", "RUNNING"];
				};
			}, _details] call EOT_fnc_offerTask;
		};
		case "SABOTAGE": {
			[_player, "Break the generator", "hack", 6, _generator, {
				params ["_player", "_task", "_share"];
				if (_share < 1) exitWith {};
				private _hub = _task get "hub";
				_hub set ["powerState", "FAULTY"];
				[_hub, _player, "sabotage", true] call EOT_fnc_reportCrime;
			}, _details] call EOT_fnc_offerTask;
		};
		case "REPAIR": {
			[_player, "Repair the generator", "connect", 10, _generator, {
				params ["_player", "_task", "_share"];
				private _pocket = [_player] call EOT_fnc_pocketOf;
				if (_share < 1 || {(_pocket get "spares") < 1}) exitWith {};
				private _hub = _task get "hub";
				_pocket set ["spares", (_pocket get "spares") - 1];
				(_task get "anchor") setDamage 0;
				_hub set ["powerState", ["NOFUEL", "RUNNING"] select ((_hub get "generatorFuel") > 0)];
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

// A clerk does not serve people he is afraid of, or a vehicle the police looks for
EOT_fnc_isCustomerRefused = {
	params ["_hub", "_player"];
	private _headquarters = [A3E_VAR_Side_Ind] call EOT_fnc_headquartersOf;
	private _position = getPosATL _player;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _isHot = !isNull _vehicle && {[_headquarters, [_vehicle] call EOT_fnc_vehicleKey, time] call EOT_fnc_isVehicleWanted};
	_isHot
	|| {[_player] call EOT_fnc_hasVisibleWeapon}
	|| {[_headquarters, [_player] call EOT_fnc_readLook, _position, time] call EOT_fnc_isLookWanted}
	|| {(([_position] call EOT_fnc_districtAt) get "reputation") <= -3}
};

EOT_fnc_readPump = {
	params ["_player", "_hub", "_pump"];
	private _isOpen = [_hub] call EOT_fnc_isHubOpen;
	private _isRefused = _isOpen && {[_hub, _player] call EOT_fnc_isCustomerRefused};
	private _isForced = time < (_hub get "unlockedUntil");
	private _mode = [damage _pump >= 0.9, [_hub] call EOT_fnc_hasMainPower, _isOpen && {!_isRefused}, _isForced] call EOT_fnc_pumpMode;
	private _price = [0, EOT_fuelPrice] select (_mode == "PAID" || {_mode == "HAND" && {_isOpen} && {!_isForced}});
	// By hand and under the eyes of somebody who does not want your money
	if (_mode == "HAND" && {_isRefused} && {!_isForced}) then {
		_mode = "LOCKED";
	};
	[_mode, _price, _isRefused]
};

EOT_fnc_viewPump = {
	params ["_player", "_service"];
	private _hub = _service get "hub";
	[_hub] call EOT_fnc_updatePower;
	([_player, _hub, _service get "object"] call EOT_fnc_readPump) params ["_mode", "_price", "_isRefused"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _canPump = _mode in ["PAID", "FREE", "HAND"] && {(_hub get "tank") >= 1};
	private _explanation = switch (_mode) do {
		case "BROKEN": {"The pump is wrecked."};
		case "HAND": {"No power. It can be worked by hand, three times as slowly."};
		case "PAID": {format ["%1 euros a litre. You pay for what flows.", EOT_fuelPrice]};
		case "FREE": {"The lock is open."};
		default {["Locked. Nobody is here.", "We don't want trouble. Leave."] select _isRefused};
	};
	private _lines = [_explanation, format ["Your money: %1 euros.", _pocket get "cash"]];
	if ((_hub get "tank") < 1) then {
		_lines pushBack "The tank of the station is empty.";
	};
	private _rows = [];
	if (!isNull _vehicle) then {
		private _space = (1 - fuel _vehicle) * ([_vehicle] call EOT_fnc_tankSize);
		private _name = getText (configOf _vehicle >> "displayName");
		_lines pushBack format ["%1: %2%% full.", _name, round (100 * fuel _vehicle)];
		{
			_x params ["_row", "_label", "_wanted"];
			private _litres = [_wanted min _space, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
			_rows pushBack [_row, format ["%1 (%2 l)", _label, _litres], ["", format ["%1 euros", _litres * _price]] select (_price > 0), _canPump && {_litres > 0}];
		} forEach [["VEHICLE20", "Some fuel", 20], ["VEHICLE", "Fill it up", 1e4]];
	};
	private _can = _pocket get "can";
	if (_can >= 0 && {_can < EOT_canLitres}) then {
		private _litres = [EOT_canLitres - _can, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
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
			private _hub = _task get "hub";
			[_hub, _player, "somebody breaking into the pumps", true] call EOT_fnc_reportCrime;
			if (_share >= 1) then {
				_hub set ["unlockedUntil", time + 300];
			};
		}, createHashMapFromArray [["hub", _hub]]] call EOT_fnc_offerTask;
	};

	([_player, _hub, _pump] call EOT_fnc_readPump) params ["_mode", "_price"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = [_player, EOT_pumpVehicleReach] call EOT_fnc_findVehicleNear;
	private _space = EOT_canLitres - (_pocket get "can");
	if (_row != "CAN") then {
		_space = (1 - fuel _vehicle) * ([_vehicle] call EOT_fnc_tankSize);
	};
	if (_row == "VEHICLE20") then {
		_space = _space min 20;
	};
	private _litres = [_space, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
	private _duration = _litres * EOT_pumpTime * ([1, EOT_handPumpFactor] select (_mode == "HAND"));
	[_player, format ["Pump %1 litres", _litres], "takeOff2", _duration max 2, _pump, EOT_fnc_endPumping, createHashMapFromArray [
		["hub", _hub],
		["litres", _litres],
		["price", _price],
		["vehicle", [_vehicle, objNull] select (_row == "CAN")],
		["isHonest", _mode == "PAID"]
	]] call EOT_fnc_offerTask;
};

// Charges for what has really flowed, however it ended
EOT_fnc_endPumping = {
	params ["_player", "_task", "_share"];
	private _hub = _task get "hub";
	private _pump = _task get "anchor";
	private _price = _task get "price";
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = _task get "vehicle";
	private _litres = [(_task get "litres") * _share, _hub get "tank", _pocket get "cash", _price] call EOT_fnc_litresForSale;
	private _isPumpWorking = damage _pump < 0.9 && {isNull _vehicle || {alive _vehicle && {(_vehicle distance _player) < EOT_pumpVehicleReach + 3}}};
	if (_litres < 1 || {!_isPumpWorking}) exitWith {};
	_hub set ["tank", (_hub get "tank") - _litres];
	if (isNull _vehicle) then {
		_pocket set ["can", ((_pocket get "can") + _litres) min EOT_canLitres];
	} else {
		[_vehicle, _litres] call EOT_fnc_addFuel;
	};
	if (_price > 0) then {
		_hub set ["till", (_hub get "till") + _litres * _price];
		[_player, -_litres * _price] call EOT_fnc_changeCash;
	} else {
		[_hub, _player, "a fuel theft", true] call EOT_fnc_reportCrime;
	};
};

// --- What the player carries ---
EOT_fnc_viewCarry = {
	params ["_player"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _can = _pocket get "can";
	private _canText = [format ["A fuel can with %1 litres", round _can], "No fuel can"] select (_can < 0);
	private _lines = [format ["%1 euros. %2. Spare parts: %3.", _pocket get "cash", _canText, _pocket get "spares"]];
	{
		_lines pushBack format ["Goods: %1.", _x get "label"];
	} forEach (_pocket get "cargo");
	([_player] call EOT_fnc_listPapers) params ["_paperLines", "_paperRows"];
	_lines append _paperLines;
	// In front of a guard only the papers are of use
	if ((_player getVariable ["EOT_custody", ""]) != "") exitWith {
		["What you carry", _lines, _paperRows]
	};
	private _vehicle = [_player, 6] call EOT_fnc_findVehicleNear;
	private _rows = [];
	if (!isNull _vehicle && {_can >= 0}) then {
		private _name = getText (configOf _vehicle >> "displayName");
		_rows pushBack ["POUR", format ["Pour the can into: %1", _name], "", _can >= 1 && {fuel _vehicle < 1}];
		private _isLocked = locked _vehicle > 1;
		_rows pushBack ["SIPHON", format ["Siphon fuel from: %1", _name], ["", "locked"] select _isLocked, !_isLocked && {_can < EOT_canLitres} && {fuel _vehicle > 0}];
	};
	private _teammate = [_player] call EOT_fnc_findTeammate;
	if (!isNull _teammate) then {
		_rows pushBack ["GIVECASH", format ["Give %1 half of your money", name _teammate], "", (_pocket get "cash") > 1];
		_rows pushBack ["GIVECAN", format ["Give %1 the fuel can", name _teammate], "", _can >= 0 && {(([_teammate] call EOT_fnc_pocketOf) get "can") < 0}];
		_rows pushBack ["GIVESPARE", format ["Give %1 a spare part", name _teammate], "", (_pocket get "spares") > 0];
	};
	["What you carry", _lines, _paperRows + _rows]
};

EOT_fnc_findTeammate = {
	params ["_player"];
	(((call A3E_fnc_GetPlayers) - [_player]) select {(_x distance _player) < 4 && {!([_x] call EOT_fnc_isDown)}}) param [0, objNull]
};

EOT_fnc_useCarry = {
	params ["_player", "", "_row"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _vehicle = [_player, 6] call EOT_fnc_findVehicleNear;
	private _teammate = [_player] call EOT_fnc_findTeammate;
	private _details = createHashMapFromArray [["reach", 7]];
	switch (_row) do {
		case "POUR": {
			[_player, "Pour in the fuel", "loadDevice", 7, _vehicle, {
				params ["_player", "_task", "_share"];
				private _pocket = [_player] call EOT_fnc_pocketOf;
				private _vehicle = _task get "anchor";
				private _litres = ((_pocket get "can") * _share) min ((1 - fuel _vehicle) * ([_vehicle] call EOT_fnc_tankSize));
				_pocket set ["can", (_pocket get "can") - _litres];
				[_vehicle, _litres] call EOT_fnc_addFuel;
			}, _details] call EOT_fnc_offerTask;
		};
		case "SIPHON": {
			private _litres = (EOT_canLitres - (_pocket get "can")) min (fuel _vehicle * ([_vehicle] call EOT_fnc_tankSize));
			_details set ["litres", _litres];
			[_player, "Siphon fuel", "unloadDevice", (_litres * EOT_pumpTime * EOT_handPumpFactor) max 2, _vehicle, {
				params ["_player", "_task", "_share"];
				private _pocket = [_player] call EOT_fnc_pocketOf;
				private _vehicle = _task get "anchor";
				private _litres = ((_task get "litres") * _share) min (fuel _vehicle * ([_vehicle] call EOT_fnc_tankSize));
				_pocket set ["can", ((_pocket get "can") + _litres) min EOT_canLitres];
				[_vehicle, -_litres] call EOT_fnc_addFuel;
			}, _details] call EOT_fnc_offerTask;
		};
		case "GIVECASH": {
			private _half = floor ((_pocket get "cash") / 2);
			[_player, -_half] call EOT_fnc_changeCash;
			[_teammate, _half] call EOT_fnc_changeCash;
		};
		case "GIVECAN": {
			([_teammate] call EOT_fnc_pocketOf) set ["can", _pocket get "can"];
			_pocket set ["can", -1];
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
