/* What happens to the things of a prisoner on the way to a jailhouse, and to the trip itself when somebody
   stops it. His gear travels with him: it lies beside him, then in the vehicle, and only at the end in the
   locker. Server only. */

// A breakout in the same district is not proof somebody attacked a vehicle.
EOT_fnc_escortCount = {
	params ["_level", "_ambushUntil", "_now"];
	[0, 2] select (_level > 0 && {_ambushUntil > _now})
};

EOT_fnc_transportAlarm = {
	params ["_hasWitness", "_wrecked", "_driverLost", "_guardLost"];
	switch (true) do {
		case (!_hasWitness): {"OVERDUE"};
		case (_wrecked || _driverLost || _guardLost): {"AMBUSH"};
		default {"STOPPED"};
	}
};

EOT_fnc_overdueGrid = {
	params ["_departure", "_jailPosition"];
	[(_departure vectorAdd _jailPosition) vectorMultiply 0.5] call EOT_fnc_quantizePosition
};

EOT_fnc_escortTypes = {
	params ["_side"];
	private _traffic = [a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses, a3e_arr_Escape_MilitaryTraffic_EnemyVehicleClasses_IND] select (_side == A3E_VAR_Side_Ind);
	private _types = (_traffic + a3e_arr_Escape_MotorizedSearchGroup_vehicleClasses + a3e_arr_ComCenDefence_lightArmorClasses) select {
		_x isKindOf "Car" && {[_x] call EOT_fnc_isArmedType}
	};
	private _light = _types select {!(_x isKindOf "Wheeled_APC_F")};
	[_types, _light] select (_light isNotEqualTo [])
};

// Both cars join the driver's group, so the same order takes the whole convoy to the jail.
EOT_fnc_armTransport = {
	params ["_vehicle", "_driver", "_jailPosition"];
	private _group = group _driver;
	private _side = side _group;
	private _key = [_jailPosition, _side] call EOT_fnc_adaptationKey;
	private _until = (EOT_memory getOrDefault ["ambushedRoutes", createHashMap]) getOrDefault [_key, -1];
	private _count = [["jailhouse", _jailPosition, _side] call EOT_fnc_adaptationLevel, _until, time] call EOT_fnc_escortCount;
	if (_count == 0) exitWith {
		[]
	};
	private _types = [_side] call EOT_fnc_escortTypes;
	if (_types isEqualTo []) exitWith {
		[]
	};
	private _cars = [];
	private _direction = getDir _vehicle;
	_vehicle setConvoySeparation EOT_transportSpacing;
	for "_number" from 1 to _count do {
		private _behind = _vehicle getPos [EOT_transportSpacing * _number, _direction + 180];
		private _road = [_behind, 16] call EOT_fnc_findRoad;
		private _start = _road param [0, _behind];
		if ((_start distance2D _vehicle) < 10 || {_cars findIf {(_start distance2D _x) < 10} >= 0}) then {
			_start = _behind;
		};
		([_start, _direction, selectRandom _types, _group] call BIS_fnc_spawnVehicle) params ["_car", "_crew"];
		_car setConvoySeparation EOT_transportSpacing;
		[_car] call A3E_fnc_onVehicleSpawn;
		{
			[_x] call A3E_fnc_onEnemySoldierSpawn;
			[_x] call DUO_fnc_setSoldierSkill;
		} forEach _crew;
		_cars pushBack _car;
	};
	_group selectLeader _driver;
	_group setFormation "COLUMN";
	_cars
};

// Everything in a box, a pile or a vehicle goes into another one. Part-used magazines keep their rounds
EOT_fnc_moveCargo = {
	params ["_from", "_to"];
	{
		_to addWeaponWithAttachmentsCargoGlobal [_x, 1];
	} forEach (weaponsItemsCargo _from);
	{
		_to addMagazineAmmoCargo [_x # 0, 1, _x # 1];
	} forEach (magazinesAmmoCargo _from);
	(getItemCargo _from) params ["_items", "_itemCounts"];
	{
		_to addItemCargoGlobal [_x, _itemCounts # _forEachIndex];
	} forEach _items;
	(getBackpackCargo _from) params ["_bags", "_bagCounts"];
	{
		_to addBackpackCargoGlobal [_x, _bagCounts # _forEachIndex];
	} forEach _bags;
	[_to, _from getVariable ["EOT_storedChannels", []]] call EOT_fnc_storeChannels;
	[_from] call EOT_fnc_emptyCargo;
};

EOT_fnc_emptyCargo = {
	params ["_container"];
	clearWeaponCargoGlobal _container;
	clearMagazineCargoGlobal _container;
	clearItemCargoGlobal _container;
	clearBackpackCargoGlobal _container;
	_container setVariable ["EOT_storedChannels", nil];
};

/* Where the things go at the arrest: into the locker if the jailhouse is next door, and into a pile at his
   feet if a vehicle has to come. Returns [container, envelopes] */
EOT_fnc_startManifest = {
	params ["_player", "_custody", "_jail"];
	if ((_player distance (_jail get "position")) <= EOT_footEscortDistance) exitWith {
		[_jail get "locker", _jail get "evidence"]
	};
	private _pile = createVehicle [[["GroundWeaponHolder_Scripted"]] call EOT_fnc_pickClass, getPosATL _player, [], 1, "CAN_COLLIDE"];
	private _envelopes = [];
	_custody set ["manifest", _pile];
	_custody set ["envelopes", _envelopes];
	[_pile, "LOCKER", "Envelopes", createHashMapFromArray [["jail", createHashMapFromArray [["evidence", _envelopes]]]]] call EOT_fnc_addService;
	[_pile, _envelopes]
};

EOT_fnc_loadManifest = {
	params ["_custody", "_vehicle"];
	private _pile = _custody getOrDefault ["manifest", objNull];
	if (_pile isEqualTo _vehicle) exitWith {};
	[_vehicle] call EOT_fnc_emptyCargo;
	if (isNull _pile) exitWith {};
	[_pile, _vehicle] call EOT_fnc_moveCargo;
	[_pile] call EOT_fnc_removeService;
	deleteVehicle _pile;
	_custody set ["manifest", _vehicle];
	// Whoever stops the vehicle finds the envelopes in it
	[_vehicle, "LOCKER", "Envelopes", createHashMapFromArray [["jail", createHashMapFromArray [["evidence", _custody get "envelopes"]]]]] call EOT_fnc_addService;
};

// Detach the manifest before offering it for salvage. Booking and a second wreck notification see nothing.
EOT_fnc_salvageManifest = {
	params ["_custody", "_vehicle", "_position"];
	private _empty = objNull;
	if (isNull _vehicle || {!((_custody getOrDefault ["manifest", objNull]) isEqualTo _vehicle)}) exitWith {
		_empty
	};
	private _pile = createVehicle ["GroundWeaponHolder_Scripted", _position, [], 2, "NONE"];
	if (isNull _pile) exitWith {
		_empty
	};
	private _envelopes = _custody get "envelopes";
	_custody set ["manifest", objNull];
	_custody set ["envelopes", []];
	[_vehicle] call EOT_fnc_removeService;
	[_vehicle, _pile] call EOT_fnc_moveCargo;
	[_pile, "LOCKER", "Transport envelopes", createHashMapFromArray [["jail", createHashMapFromArray [["evidence", _envelopes]]]]] call EOT_fnc_addService;
	_pile
};

// At the jailhouse everything goes into the locker
EOT_fnc_unloadManifest = {
	params ["_custody"];
	private _container = _custody getOrDefault ["manifest", objNull];
	if (isNull _container) exitWith {};
	private _jail = _custody get "jail";
	[_container, _jail get "locker"] call EOT_fnc_moveCargo;
	(_jail get "evidence") append (_custody get "envelopes");
	_custody set ["envelopes", []];
	_custody set ["manifest", objNull];
	[_container] call EOT_fnc_removeService;
	if (_container isKindOf "WeaponHolder" || {_container isKindOf "WeaponHolderSimulated"}) then {
		deleteVehicle _container;
	};
};

/* Somebody has stopped the transport. If the guard lives he calls for help, once. If nobody is left to call,
   the jailhouse misses them after a while, and only knows the road they should have come. */
EOT_fnc_reportLostTransport = {
	params ["_guard", "_position", "_jailPosition", "_departure", "_side", "_alarm"];
	private _place = [_position] call EOT_fnc_quantizePosition;
	if (alive _guard && {lifeState _guard != "INCAPACITATED"}) then {
		private _call = ["LOCAL", _guard, format ["Our transport was stopped %1. We need another vehicle and some men.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
			["position", _place],
			["jailPosition", _jailPosition],
			["ambushed", _alarm == "AMBUSH"],
			["onSent", {
				params ["_transmission"];
				if (_transmission get "ambushed") then {
					private _jail = _transmission get "jailPosition";
					["jailhouse", _transmission, _jail] call EOT_fnc_adaptDistrict;
					private _key = [_jail, _transmission get "side"] call EOT_fnc_adaptationKey;
					(EOT_memory getOrDefault ["ambushedRoutes", createHashMap, true]) set [_key, time + EOT_adaptationTime];
				};
				["MISSED", _transmission get "position", 0, 150, 600, createHashMapFromArray [["side", _transmission get "side"]]] call EOT_fnc_raiseAlert;
			}]
		]] call EOT_fnc_transmit;
		waitUntil {
			sleep 1;
			!((_call get "status") in ["WAITING", "TRANSMITTING"])
		};
		if ((_call get "status") == "SENT") exitWith {};
		sleep (EOT_overdueTime call EOT_fnc_randomBetween);
		[_departure, _jailPosition, _side] call EOT_fnc_reportOverdue;
	} else {
		sleep (EOT_overdueTime call EOT_fnc_randomBetween);
		[_departure, _jailPosition, _side] call EOT_fnc_reportOverdue;
	};
};

EOT_fnc_reportOverdue = {
	params ["_departure", "_jailPosition", "_side"];
	// Half way, because nobody knows how far they got
	private _middle = [_departure, _jailPosition] call EOT_fnc_overdueGrid;
	["SECTOR", objNull, format ["A transport to the jailhouse is overdue. Look along the road %1.", [_middle] call EOT_fnc_describePlace], createHashMapFromArray [
		["isBase", true],
		["position", _middle],
		["side", _side],
		["onSent", {
			params ["_transmission"];
			["BREAKOUT", _transmission get "position", 0, EOT_breakoutRadius, EOT_breakoutLifetime, createHashMapFromArray [["side", _transmission get "side"]]] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};
