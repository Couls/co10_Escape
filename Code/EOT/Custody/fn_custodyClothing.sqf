/* What players wear at the start, and changing into clothes that lie in a box, on the ground or on a body.
   Arma does not let a WEST soldier wear the clothes of other sides from his inventory, so the server hands
   them over and the client puts them on. What was in the pockets goes along, and what does not fit ends up
   on the ground. Who changes unseen, or takes off armour or a helmet, shakes off whoever hunts him. */

// --- Rule without side effects ---
// "SEEN", "LOST" when they lose him, or "NOTHING" when there was nothing to gain
EOT_fnc_judgeChange = {
	params ["_isWatched", "_isHunted", "_isNewLookKnown"];
	switch (true) do {
		case (_isWatched): {"SEEN"};
		case (_isHunted && !_isNewLookKnown): {"LOST"};
		default {"NOTHING"};
	}
};

// Works on every machine: [source, uniform], or [] when nothing suitable is in reach
EOT_fnc_findClothes = {
	params ["_player"];
	private _sources = nearestObjects [_player, ["CAManBase", "ReammoBox_F", "WeaponHolder", "WeaponHolderSimulated", "LandVehicle", "Ship"], 4];
	private _found = [];
	{
		private _uniform = [_x, _player] call EOT_fnc_uniformIn;
		if (_uniform != "") exitWith {
			_found = [_x, _uniform];
		};
	} forEach _sources;
	_found
};

// The first uniform other than his own, of whatever side, or ""
EOT_fnc_uniformIn = {
	params ["_source", "_player"];
	private _isOther = {
		params ["_className"];
		getNumber (configFile >> "CfgWeapons" >> _className >> "ItemInfo" >> "type") == 801 && {_className != uniform _player}
	};
	if (_source isKindOf "CAManBase") exitWith {
		private _isBody = (!alive _source || {!isPlayer _source && {lifeState _source == "INCAPACITATED"}}) && {[uniform _source] call _isOther};
		["", uniform _source] select _isBody
	};
	private _uniforms = ((getItemCargo _source) # 0) select {
		[_x] call _isOther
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
	private _uniform = [_source, _player] call EOT_fnc_uniformIn;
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

// --- What a change of clothes is worth. Server ---
/* Once a second for each free player. In a vehicle a change counts when he gets out, because until then they
   look for the vehicle. */
EOT_fnc_watchClothes = {
	params ["_player", "_state", "_look", "_witnesses"];
	if (_witnesses isNotEqualTo []) then {
		_state set ["watchedAt", time];
	};
	private _oldLook = _state getOrDefault ["look", _look];
	if (!isNull objectParent _player) exitWith {};
	_state set ["look", _look];
	if (_oldLook isEqualTo _look) exitWith {};

	private _informed = DUO_headquarters select {
		([_x get "id", _oldLook, time] call EOT_fnc_alertsAbout) isNotEqualTo []
	};
	private _isHunted = time < (_state get "hostileUntil") || {_informed isNotEqualTo []} || {[_player] call EOT_fnc_isBeingChased};
	private _isWatched = (time - (_state getOrDefault ["watchedAt", -1e6])) < EOT_unseenTime || {_isHunted && {[_player] call EOT_fnc_isInSight}};
	private _usedLooks = _state getOrDefault ["usedLooks", createHashMap, true];
	private _isNewLookKnown = time < (_usedLooks getOrDefault [str _look, -1]) || {
		DUO_headquarters findIf {([_x get "id", _look, time] call EOT_fnc_alertsAbout) isNotEqualTo []} >= 0
	};
	private _result = [_isWatched, _isHunted, _isNewLookKnown] call EOT_fnc_judgeChange;
	if (_result == "NOTHING") exitWith {};

	// Changing back and forth between the same clothes must not work again and again
	{
		_usedLooks set [str _x, time + (EOT_lookLifetime # 1)];
	} forEach [_oldLook, _look];
	if (_result == "LOST") then {
		[_player, _state, _oldLook, _informed] call EOT_fnc_shakeOff;
	};
	[_player, "EOT_fnc_explainChange", [_result]] call EOT_fnc_sendToPlayer;
};

// Somebody whom they may shoot at, and a squad or a crew that has noticed him
EOT_fnc_isBeingChased = {
	params ["_player"];
	!captive _player && {
		allGroups findIf {(side _x) in DUO_enemySides && {(_x knowsAbout _player) > 1.5}} >= 0
	}
};

// Soldiers in a fight and aircrews see further than the guards of fn_memoryObserver.sqf
EOT_fnc_isInSight = {
	params ["_player"];
	allUnits findIf {
		(side group _x) in DUO_enemySides && {alive _x} && {
			private _seenAt = (_x targetKnowledge _player) # 2;
			_seenAt > 0 && {(time - _seenAt) < EOT_unseenTime}
		}
	} >= 0
};

/* Nobody connects him with the man they were after. Headquarters keeps the last place and the old clothes, so
   the search there goes on. A Known Witness still knows his face, and a wanted vehicle stays wanted. */
EOT_fnc_shakeOff = {
	params ["_player", "_state", "_oldLook", "_informed"];
	_state set ["hostileUntil", -1e6];
	_state set ["suspicion", 0];
	_player setVariable ["EOT_changedAt", time];
	{
		if ((side _x) in DUO_enemySides && {(_x knowsAbout _player) > 0}) then {
			[_x, _player] remoteExecCall ["EOT_fnc_loseTrackOf", _x];
		};
	} forEach allGroups;
	{
		private _headquarters = _x;
		private _alert = _headquarters get "alert";
		// It stays high enough for one squad to go on looking
		_headquarters set ["alert", _alert min ((_alert - EOT_calmAlert) max (DUO_alertSteps # 0))];
		private _side = (_headquarters get "sides") # 0;
		private _positions = createHashMap;
		{
			private _position = _x get "position";
			_positions set [[_position, _side] call EOT_fnc_adaptationKey, _position];
		} forEach ([_headquarters get "id", _oldLook, time] call EOT_fnc_alertsAbout);
		{
			[_x, _side] call EOT_fnc_calmDistrict;
		} forEach (values _positions);
	} forEach _informed;
};

// Runs where the group is local. Arma would otherwise remember where he is, whatever he wears
EOT_fnc_loseTrackOf = {
	params ["_group", "_player"];
	_group forgetTarget _player;
	{
		_x doWatch objNull;
	} forEach units _group;
};

// --- Client ---
EOT_fnc_wearStartClothes = {
	player forceAddUniform (selectRandom EOT_civilianUniforms);
	// The body is gone a moment later. co10 then hands its clothes over with addUniform, which fails for those of other sides
	player addEventHandler ["Respawn", {
		params ["_unit", "_body"];
		[_unit, (getUnitLoadout _body) # 3] spawn EOT_fnc_keepClothes;
	}];
};

EOT_fnc_keepClothes = {
	params ["_unit", "_worn"];
	sleep 1;
	_worn params [["_uniform", ""], ["_pockets", []]];
	if (_uniform in ["", uniform _unit]) exitWith {};
	_unit forceAddUniform _uniform;
	[_unit, _pockets, objNull] call EOT_fnc_fillPockets;
};

// Returns how many things did not fit. They are put onto the pile, if there is one
EOT_fnc_fillPockets = {
	params ["_unit", "_pockets", "_pile"];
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
				if (_unit canAddItemToUniform _item) then {
					_target = uniformContainer _unit;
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
	_droppedCount
};

// What he still wears that gives him away, as the end of a message
EOT_fnc_warnOfArmour = {
	if ([player] call EOT_fnc_isDisguised) exitWith {
		""
	};
	private _dangerous = ([player] call EOT_fnc_visibleDetails) - ["a backpack"];
	format [" You still show %1, and soldiers shoot at that.", [_dangerous] call EOT_fnc_joinWords]
};

EOT_fnc_explainChange = {
	params ["_result"];
	private _text = "Somebody has seen you change. They know your new look as well.";
	if (_result == "LOST") then {
		_text = "Nobody has seen you change. Whoever is after you has lost you and looks for your old outfit.";
	};
	// The message about the clothes themselves came just before, and this one takes its place
	sleep 5;
	[_text + call EOT_fnc_warnOfArmour] call EOT_fnc_inform;
};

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
	private _droppedCount = [player, _pockets, _pile] call EOT_fnc_fillPockets;
	[_pile] spawn EOT_fnc_reportPile;

	private _message = "You have changed clothes. Your old ones are on the ground.";
	if (_droppedCount > 0) then {
		_message = format ["%1 %2 things from your pockets did not fit and lie there too.", _message, _droppedCount];
	};
	[_message + call EOT_fnc_warnOfArmour] call EOT_fnc_inform;
};
