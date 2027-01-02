/* What happens to the things of a prisoner on the way to a jailhouse, and to the trip itself when somebody
   stops it. His gear travels with him: it lies beside him, then in the vehicle, and only at the end in the
   locker. Server only. */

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
	[_vehicle] call EOT_fnc_emptyCargo;
	if (isNull _pile) exitWith {};
	[_pile, _vehicle] call EOT_fnc_moveCargo;
	[_pile] call EOT_fnc_removeService;
	deleteVehicle _pile;
	_custody set ["manifest", _vehicle];
	// Whoever stops the vehicle finds the envelopes in it
	[_vehicle, "LOCKER", "Envelopes", createHashMapFromArray [["jail", createHashMapFromArray [["evidence", _custody get "envelopes"]]]]] call EOT_fnc_addService;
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
	params ["_guard", "_position", "_jailPosition"];
	private _place = [_position] call EOT_fnc_quantizePosition;
	if (alive _guard && {lifeState _guard != "INCAPACITATED"}) then {
		private _call = ["LOCAL", _guard, format ["Our transport was stopped %1. We need another vehicle and some men.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
			["position", _place],
			["jailPosition", _jailPosition],
			["onSent", {
				params ["_transmission"];
				["jailhouse", _transmission, _transmission get "jailPosition"] call EOT_fnc_adaptDistrict;
				["MISSED", _transmission get "position", 0, 150, 600, createHashMapFromArray [["side", _transmission get "side"]]] call EOT_fnc_raiseAlert;
			}]
		]] call EOT_fnc_transmit;
		waitUntil {
			sleep 1;
			!((_call get "status") in ["WAITING", "TRANSMITTING"])
		};
		if ((_call get "status") == "SENT") exitWith {};
		sleep (EOT_overdueTime call EOT_fnc_randomBetween);
		[_position, _jailPosition] call EOT_fnc_reportOverdue;
	} else {
		sleep (EOT_overdueTime call EOT_fnc_randomBetween);
		[_position, _jailPosition] call EOT_fnc_reportOverdue;
	};
};

EOT_fnc_reportOverdue = {
	params ["_position", "_jailPosition"];
	// Half way, because nobody knows how far they got
	private _middle = [((_position vectorAdd _jailPosition) vectorMultiply 0.5)] call EOT_fnc_quantizePosition;
	["SECTOR", objNull, format ["A transport to the jailhouse is overdue. Look along the road %1.", [_middle] call EOT_fnc_describePlace], createHashMapFromArray [
		["isBase", true],
		["position", _middle],
		["onSent", {
			params ["_transmission"];
			["BREAKOUT", _transmission get "position", 0, EOT_breakoutRadius, EOT_breakoutLifetime] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};
