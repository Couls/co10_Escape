/* Fuel cans. A mission cannot add items, so a can in the inventory is EOT_canItem, a magazine whose rounds
   stand for the litres. It can be dropped, handed over and found on a body like any other thing. On the ground
   it is EOT_canObject, which keeps its litres itself. An empty can only exists on the ground, because nobody
   knows whether Arma keeps a magazine without rounds. Server only, except for the part marked as client. */

// --- Rules without side effects ---
/* Litres are whole numbers, and a round is less than a litre. Rounds are rounded down and litres up again, so
   a can reads as it was filled, and packing several together never gives more than was in them. */
EOT_fnc_roundsOfLitres = {
	params ["_litres", "_maximumRounds"];
	floor (_litres * _maximumRounds / EOT_canLitres)
};

EOT_fnc_litresOfRounds = {
	params ["_rounds", "_maximumRounds"];
	ceil (_rounds * EOT_canLitres / _maximumRounds)
};

// Litres that leave a can: [litres in it, share of the work that was done, litres that fit where they go]
EOT_fnc_litresPoured = {
	params ["_inCan", "_share", "_room"];
	((floor (_inCan * _share)) min (floor _room)) max 0
};

// --- Cans in the inventory ---
EOT_fnc_canRounds = {
	getNumber (configFile >> "CfgMagazines" >> EOT_canItem >> "count")
};

// Litres of each can that he carries
EOT_fnc_carriedCans = {
	params ["_player"];
	// A change takes a moment to come back from his machine, and nothing may be poured out twice until then
	if (time < ([_player] call EOT_fnc_playerState) getOrDefault ["cansChangeUntil", -1]) exitWith {
		[]
	};
	private _maximumRounds = call EOT_fnc_canRounds;
	((magazinesAmmo [_player, true]) select {(_x # 0) == EOT_canItem}) apply {
		[_x # 1, _maximumRounds] call EOT_fnc_litresOfRounds
	}
};

// No command changes the rounds of one certain magazine, so all cans are taken away and given back
EOT_fnc_setCarriedCans = {
	params ["_player", "_cans"];
	private _maximumRounds = call EOT_fnc_canRounds;
	{
		if (_x == EOT_canItem) then {
			_player removeMagazineGlobal EOT_canItem;
		};
	} forEach (magazines [_player, true]);
	{
		_player addMagazine [EOT_canItem, [_x, _maximumRounds] call EOT_fnc_roundsOfLitres];
	} forEach _cans;
	([_player] call EOT_fnc_playerState) set ["cansChangeUntil", time + 2];
};

// Takes the fullest can away from him. Returns its litres, or -1 when he has none
EOT_fnc_takeCarriedCan = {
	params ["_player"];
	private _cans = [_player] call EOT_fnc_carriedCans;
	if (_cans isEqualTo []) exitWith {
		-1
	};
	private _litres = selectMax _cans;
	_cans deleteAt (_cans find _litres);
	[_player, _cans] call EOT_fnc_setCarriedCans;
	_litres
};

// --- Cans on the ground ---
EOT_fnc_placeCan = {
	params ["_position", "_litres"];
	private _object = createVehicle [EOT_canObject, _position, [], 0, "CAN_COLLIDE"];
	_object setVariable ["EOT_litres", _litres];
	// ACE can treat such a can as a source of fuel of its own. This marks it as none, like the pumps
	_object setVariable ["ace_refuel_capacity", -1, true];
	EOT_cans pushBack _object;
	[_object, "CAN", "Fuel can"] call EOT_fnc_addService;
	_object
};

EOT_fnc_besidePlayer = {
	params ["_player"];
	ASLToATL AGLToASL (_player modelToWorld [0, 0.5, 0.1])
};

// From a shop or for a job. Without a pump there it is filled from a vehicle
EOT_fnc_handOutCan = {
	params ["_player", "_hub"];
	private _pumps = [_hub get "pumps", [], {_x distance _player}, "ASCEND"] call BIS_fnc_sortBy;
	if (_pumps isEqualTo []) exitWith {
		[[_player] call EOT_fnc_besidePlayer, 0] call EOT_fnc_placeCan;
		[_player, "The empty fuel can stands beside you. Siphon fuel into it, and you can carry it."] call EOT_fnc_informPlayer;
	};
	private _pump = _pumps # 0;
	private _position = _pump getPos [1.5, _pump getDir _player];
	_position set [2, ((getPosATL _pump) # 2) + 0.1];
	[_position, 0] call EOT_fnc_placeCan;
	[_player, "The empty fuel can stands at the pump. Fill it there, and you can carry it."] call EOT_fnc_informPlayer;
};

// --- A can, wherever it is: [object or objNull when it is carried, litres] ---
// The closest one on the ground, or else one that he carries. [] when none holds that much
EOT_fnc_findCan = {
	params ["_player", "_least", "_most"];
	EOT_cans = EOT_cans select {alive _x};
	private _near = EOT_cans select {
		private _litres = _x getVariable "EOT_litres";
		(_x distance _player) < EOT_canReach && {_litres >= _least} && {_litres <= _most}
	};
	if (_near isNotEqualTo []) exitWith {
		private _object = ([_near, [], {_x distance _player}, "ASCEND"] call BIS_fnc_sortBy) # 0;
		[_object, _object getVariable "EOT_litres"]
	};
	private _carried = ([_player] call EOT_fnc_carriedCans) select {_x >= _least && {_x <= _most}};
	if (_carried isEqualTo []) exitWith {
		[]
	};
	[objNull, _carried # 0]
};

EOT_fnc_readCan = {
	params ["_object", "_litres"];
	if (isNull _object) exitWith {
		_litres
	};
	_object getVariable "EOT_litres"
};

// Returns false when he does not have that can any more. Then nothing may flow
EOT_fnc_changeCan = {
	params ["_player", "_can", "_change"];
	_can params ["_object", "_litres"];
	if (!isNull _object) exitWith {
		_object setVariable ["EOT_litres", (_object getVariable "EOT_litres") + _change];
		true
	};
	private _carried = [_player] call EOT_fnc_carriedCans;
	private _index = _carried find _litres;
	if (_index < 0) exitWith {
		false
	};
	_carried deleteAt _index;
	private _newLitres = _litres + _change;
	if (_newLitres > 0) then {
		_carried pushBack _newLitres;
	};
	[_player, _carried] call EOT_fnc_setCarriedCans;
	if (_newLitres <= 0) then {
		[[_player] call EOT_fnc_besidePlayer, 0] call EOT_fnc_placeCan;
	};
	true
};

/* [player, what the fuel goes into, code that tells how many litres fit, code that takes them, options].
   Both codes get the task. What does not fit stays in the can. */
EOT_fnc_offerPouring = {
	params ["_player", "_anchor", "_readRoom", "_receive", ["_details", createHashMap]];
	private _can = [_player, 1, EOT_canLitres] call EOT_fnc_findCan;
	if (_can isEqualTo []) exitWith {};
	_details merge [createHashMapFromArray [["can", _can], ["readRoom", _readRoom], ["receive", _receive]], true];
	[_player, "Pour in the fuel", "loadDevice", 6, _anchor, {
		params ["_player", "_task", "_share"];
		private _can = _task get "can";
		private _litres = [_can call EOT_fnc_readCan, _share, [_task] call (_task get "readRoom")] call EOT_fnc_litresPoured;
		if (_litres <= 0) exitWith {};
		private _left = (_can call EOT_fnc_readCan) - _litres;
		if !([_player, _can, -_litres] call EOT_fnc_changeCan) exitWith {};
		[_task, _litres] call (_task get "receive");
		private _rest = [format ["%1 litres are left in the can.", _left], "The can is empty and stands on the ground."] select (_left <= 0);
		[_player, format ["%1 litres poured in. %2", _litres, _rest]] call EOT_fnc_informPlayer;
	}, _details] call EOT_fnc_offerTask;
};

// --- What can be done with it ---
EOT_fnc_describeCans = {
	params ["_player"];
	private _lines = ([_player] call EOT_fnc_carriedCans) apply {
		format ["You carry a fuel can with %1 of %2 litres.", _x, EOT_canLitres]
	};
	([_player, 0, EOT_canLitres] call EOT_fnc_findCan) params [["_object", objNull], ["_litres", 0]];
	if (!isNull _object) then {
		_lines pushBack format ["A fuel can with %1 of %2 litres stands beside you.", _litres, EOT_canLitres];
		if (_litres < 1) then {
			_lines pushBack "You can only take it along with fuel in it.";
		};
	};
	_lines
};

EOT_fnc_listCanRows = {
	params ["_player"];
	private _rows = [];
	([_player, 1, EOT_canLitres] call EOT_fnc_findCan) params [["_object", objNull], ["_litres", 0]];
	private _vehicle = [_player, 6] call EOT_fnc_findVehicleNear;
	if (!isNull _vehicle) then {
		private _name = getText (configOf _vehicle >> "displayName");
		if (_litres > 0) then {
			private _hasRoom = ([_vehicle] call EOT_fnc_tankRoom) >= 1;
			_rows pushBack ["POUR", format ["Pour the can into: %1", _name], ["its tank is full", format ["%1 l", _litres]] select _hasRoom, _hasRoom];
		};
		if (([_player, 0, EOT_canLitres - 1] call EOT_fnc_findCan) isNotEqualTo []) then {
			private _isLocked = locked _vehicle > 1;
			private _hasFuel = ([_vehicle] call EOT_fnc_tankLitres) >= 1;
			_rows pushBack ["SIPHON", format ["Siphon fuel from: %1", _name], ["", "locked"] select _isLocked, !_isLocked && _hasFuel];
		};
	};
	if (!isNull _object) then {
		private _hasRoom = _player canAdd EOT_canItem;
		_rows pushBack ["TAKECAN", "Pick up the fuel can", ["you have no room for it", format ["%1 l", _litres]] select _hasRoom, _hasRoom];
	};
	if (([_player] call EOT_fnc_carriedCans) isNotEqualTo []) then {
		_rows pushBack ["PUTCAN", "Put the fuel can down", "", true];
	};
	_rows
};

EOT_fnc_viewCan = {
	params ["_player"];
	["Fuel can", [_player] call EOT_fnc_describeCans, [_player] call EOT_fnc_listCanRows]
};

EOT_fnc_useCan = {
	params ["_player", "", "_row"];
	private _vehicle = [_player, 6] call EOT_fnc_findVehicleNear;
	private _details = createHashMapFromArray [["reach", 7]];
	switch (_row) do {
		case "POUR": {
			[_player, _vehicle, {
				params ["_task"];
				[_task get "anchor"] call EOT_fnc_tankRoom
			}, {
				params ["_task", "_litres"];
				[_task get "anchor", _litres] call EOT_fnc_addFuel;
			}, _details] call EOT_fnc_offerPouring;
		};
		case "SIPHON": {
			private _can = [_player, 0, EOT_canLitres - 1] call EOT_fnc_findCan;
			private _litres = floor ((EOT_canLitres - (_can # 1)) min ([_vehicle] call EOT_fnc_tankLitres));
			_details set ["can", _can];
			_details set ["litres", _litres];
			[_player, "Siphon fuel", "unloadDevice", (_litres * EOT_pumpTime * EOT_handPumpFactor) max 2, _vehicle, {
				params ["_player", "_task", "_share"];
				private _can = _task get "can";
				private _vehicle = _task get "anchor";
				private _room = (EOT_canLitres - (_can call EOT_fnc_readCan)) min ([_vehicle] call EOT_fnc_tankLitres);
				private _litres = [_task get "litres", _share, _room] call EOT_fnc_litresPoured;
				if (_litres > 0 && {[_player, _can, _litres] call EOT_fnc_changeCan}) then {
					[_vehicle, -_litres] call EOT_fnc_addFuel;
				};
			}, _details] call EOT_fnc_offerTask;
		};
		case "TAKECAN": {
			([_player, 1, EOT_canLitres] call EOT_fnc_findCan) params [["_object", objNull], ["_litres", 0]];
			if (isNull _object) exitWith {};
			[_object] call EOT_fnc_removeService;
			deleteVehicle _object;
			[_player, "EOT_fnc_receiveCan", [_litres]] call EOT_fnc_sendToPlayer;
		};
		case "PUTCAN": {
			private _litres = [_player] call EOT_fnc_takeCarriedCan;
			if (_litres >= 0) then {
				[[_player] call EOT_fnc_besidePlayer, _litres] call EOT_fnc_placeCan;
			};
		};
	};
};

// --- Cans that were dropped through the inventory ---
// Works on every machine
EOT_fnc_isPile = {
	params ["_container"];
	_container isKindOf "WeaponHolder" || {_container isKindOf "WeaponHolderSimulated"}
};

EOT_fnc_unpackCans = {
	params ["_pile"];
	private _maximumRounds = call EOT_fnc_canRounds;
	{
		_x params ["", "_rounds"];
		_pile addMagazineAmmoCargo [EOT_canItem, -1, _rounds];
		private _position = (getPosATL _pile) vectorAdd [0.3 * _forEachIndex, 0, 0.1];
		[_position, [_rounds, _maximumRounds] call EOT_fnc_litresOfRounds] call EOT_fnc_placeCan;
	} forEach ((magazinesAmmoCargo _pile) select {(_x # 0) == EOT_canItem});
};

EOT_fnc_requestUnpack = {
	params [["_player", objNull, [objNull]], ["_pile", objNull, [objNull]]];
	if !([_player, "unpack", 0] call EOT_fnc_acceptRequest) exitWith {};
	if ([_pile] call EOT_fnc_isPile && {(_pile distance _player) < 15}) then {
		[_pile] call EOT_fnc_unpackCans;
	};
};

// --- Client ---
// Nothing is taken out of a pile while somebody looks into it
EOT_fnc_reportPile = {
	params ["_pile"];
	waitUntil {
		sleep 0.5;
		isNull (findDisplay 602) || {!alive player}
	};
	[player, _pile] remoteExecCall ["EOT_fnc_requestUnpack", 2];
};

EOT_fnc_receiveCan = {
	params ["_litres"];
	private _rounds = [_litres, call EOT_fnc_canRounds] call EOT_fnc_roundsOfLitres;
	if (player canAdd EOT_canItem) exitWith {
		player addMagazine [EOT_canItem, _rounds];
		call EOT_fnc_explainCan;
	};
	private _pile = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0.5, "CAN_COLLIDE"];
	_pile addMagazineAmmoCargo [EOT_canItem, 1, _rounds];
	[_pile] spawn EOT_fnc_reportPile;
	["You have no room for the fuel can. It stands on the ground."] call EOT_fnc_inform;
};

// The name of the item cannot be changed, so it is explained once
EOT_fnc_explainCan = {
	if (missionNamespace getVariable ["EOT_knowsCanName", false]) exitWith {};
	EOT_knowsCanName = true;
	private _name = getText (configFile >> "CfgMagazines" >> EOT_canItem >> "displayName");
	[format ["You have a fuel can. Your inventory calls it ""%1"", and its rounds are the fuel in it.", _name]] call EOT_fnc_inform;
};
