/* Changing into clothes that lie in a box, on the ground or on a body. Arma does not let a WEST soldier
   wear civilian clothes from his inventory, so the server hands them over and the client puts them on.
   What was in the pockets goes along, and what does not fit ends up on the ground. */

// Works on every machine: [source, uniform], or [] when nothing suitable is in reach
EOT_fnc_findClothes = {
	params ["_player"];
	private _sources = nearestObjects [_player, ["CAManBase", "ReammoBox_F", "WeaponHolder", "WeaponHolderSimulated", "LandVehicle", "Ship"], 4];
	private _found = [];
	{
		private _uniform = [_x, _player] call EOT_fnc_civilianUniformIn;
		if (_uniform != "") exitWith {
			_found = [_x, _uniform];
		};
	} forEach _sources;
	_found
};

EOT_fnc_civilianUniformIn = {
	params ["_source", "_player"];
	if (_source isKindOf "CAManBase") exitWith {
		private _isBody = (!alive _source || {!isPlayer _source && {lifeState _source == "INCAPACITATED"}}) && {[uniform _source] call EOT_fnc_isCivilianUniform};
		["", uniform _source] select _isBody
	};
	private _uniforms = ((getItemCargo _source) # 0) select {
		[_x] call EOT_fnc_isCivilianUniform && {_x != uniform _player}
	};
	_uniforms param [0, ""]
};

// --- Server ---
EOT_fnc_requestClothes = {
	params [["_player", objNull, [objNull]], ["_source", objNull, [objNull]]];
	if !([_player, "clothes", 2] call EOT_fnc_acceptRequest) exitWith {};
	private _isInReach = !isNull _source && {(_player distance _source) < 6} && {isNull objectParent _player};
	private _mayChange = (_player getVariable ["EOT_custody", ""]) == "" && {!([_player] call EOT_fnc_isDown)};
	if (!_isInReach || {!_mayChange}) exitWith {};
	private _uniform = [_source, _player] call EOT_fnc_civilianUniformIn;
	if (_uniform == "") exitWith {};

	if (_source isKindOf "CAManBase") then {
		[_player, _source, _uniform] call EOT_fnc_undressBody;
	} else {
		[_source, _uniform] call EOT_fnc_takeFromContainer;
	};
	[_player, "EOT_fnc_wearClothes", [_uniform]] call EOT_fnc_sendToPlayer;
};

// What the body had in its pockets stays with it on the ground
EOT_fnc_undressBody = {
	params ["_player", "_body", "_uniform"];
	private _magazines = magazinesAmmoCargo (uniformContainer _body);
	private _contents = (uniformItems _body) select {!isClass (configFile >> "CfgMagazines" >> _x)};
	[_body] remoteExec ["removeUniform", _body];
	if ((_contents + _magazines) isNotEqualTo []) then {
		private _pile = createVehicle ["GroundWeaponHolder", getPosATL _body, [], 0, "CAN_COLLIDE"];
		{
			[_pile, _x] call EOT_fnc_dropItem;
		} forEach _contents;
		{
			_pile addMagazineAmmoCargo [_x # 0, 1, _x # 1];
		} forEach _magazines;
		[_pile] call EOT_fnc_unpackCans;
	};
};

// There is no command that takes one item out of a box, so the rest is put back after emptying it
EOT_fnc_takeFromContainer = {
	params ["_container", "_uniform"];
	(getItemCargo _container) params ["_itemNames", "_itemCounts"];
	private _nested = (everyContainer _container) apply {
		_x params ["_name", "_object"];
		[_name, getItemCargo _object, magazinesAmmoCargo _object, weaponsItemsCargo _object]
	};
	private _index = _itemNames find _uniform;
	_itemCounts set [_index, (_itemCounts # _index) - 1];
	clearItemCargoGlobal _container;
	{
		if (_itemCounts # _forEachIndex > 0) then {
			_container addItemCargoGlobal [_x, _itemCounts # _forEachIndex];
		};
	} forEach _itemNames;

	// Vests and uniforms came back empty: what was inside goes into the box itself. Backpacks were not touched
	{
		_x params ["_name", "_items", "_magazines", "_weapons"];
		if (!isClass (configFile >> "CfgVehicles" >> _name)) then {
			{
				_container addItemCargoGlobal [_x, (_items # 1) # _forEachIndex];
			} forEach (_items # 0);
			{
				_container addMagazineAmmoCargo [_x # 0, 1, _x # 1];
			} forEach _magazines;
			{
				_container addWeaponWithAttachmentsCargoGlobal [_x, 1];
			} forEach _weapons;
		};
	} forEach _nested;
};

EOT_fnc_dropItem = {
	params ["_pile", "_item"];
	switch (true) do {
		case (isClass (configFile >> "CfgMagazines" >> _item)): {
			_pile addMagazineCargoGlobal [_item, 1];
		};
		case (getNumber (configFile >> "CfgWeapons" >> _item >> "type") in [1, 2, 4]): {
			_pile addWeaponCargoGlobal [_item, 1];
		};
		default {
			_pile addItemCargoGlobal [_item, 1];
		};
	};
};

// --- Client ---
EOT_fnc_wearClothes = {
	params ["_uniform"];
	private _oldUniform = uniform player;
	private _pockets = ((getUnitLoadout player) # 3) param [1, []];
	player playActionNow "PutDown";
	sleep 1;
	player forceAddUniform _uniform;

	private _pile = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0, "CAN_COLLIDE"];
	if (_oldUniform != "") then {
		_pile addItemCargoGlobal [_oldUniform, 1];
	};
	private _droppedCount = 0;
	{
		// [item, count], [magazine, count, rounds], or [weapon with its parts, count]
		_x params ["_item", "_count", ["_rounds", -1]];
		if (_item isEqualType []) then {
			_pile addWeaponWithAttachmentsCargoGlobal [_item, _count];
			_droppedCount = _droppedCount + _count;
		} else {
			for "_number" from 1 to _count do {
				private _target = _pile;
				if (player canAddItemToUniform _item) then {
					_target = uniformContainer player;
				} else {
					_droppedCount = _droppedCount + 1;
				};
				if (_rounds >= 0) then {
					_target addMagazineAmmoCargo [_item, 1, _rounds];
				} else {
					_target addItemCargoGlobal [_item, 1];
				};
			};
		};
	} forEach _pockets;
	[_pile] spawn EOT_fnc_reportPile;

	private _message = "You have changed clothes. Your old ones are on the ground.";
	if (_droppedCount > 0) then {
		_message = format ["%1 %2 things from your pockets did not fit and lie there too.", _message, _droppedCount];
	};
	[_message] call EOT_fnc_inform;
};
