/* What a person or a vehicle looks like to a witness. Only things that can be seen: no names, no IDs. */

EOT_protections = createHashMap;

// --- Rules without side effects ---
// Only for the words of a description. Whether somebody looks dangerous does not depend on the uniform
EOT_fnc_isCivilianUniform = {
	params ["_uniform"];
	private _name = toLowerANSI _uniform;
	["u_c_", "u_i_c_", "u_marshal", "rhs_uniform_civ", "uk3cb_chc_c_"] findIf {
		(_name select [0, count _x]) == _x
	} >= 0
};

// [[body armour, helmet], does a weapon show]. Class names, or "" for what he does not wear
EOT_fnc_looksHarmless = {
	params ["_armour", "_hasWeapon"];
	_armour isEqualTo ["", ""] && {!_hasWeapon}
};

// "body armour, a helmet and a weapon"
EOT_fnc_joinWords = {
	params ["_words"];
	if (count _words < 2) exitWith {
		_words param [0, ""]
	};
	private _last = _words # (count _words - 1);
	format ["%1 and %2", (_words select [0, count _words - 1]) joinString ", ", _last]
};

// The same vehicle has the same plate on every machine, because it comes from its network ID
EOT_fnc_makePlate = {
	params ["_networkId"];
	// Small enough that Arma's numbers stay exact
	private _number = 7;
	{
		_number = (_number * 31 + _x) mod 500000;
	} forEach (toArray _networkId);
	private _letters = "ABEHIKMNOPRSTXYZABEHIKMNOP";
	private _firstLetter = _letters select [floor (_number / 26000), 1];
	private _secondLetter = _letters select [floor ((_number mod 26000) / 1000), 1];
	private _digits = str (_number mod 1000);
	while {count _digits < 3} do {
		_digits = "0" + _digits;
	};
	format ["%1%2-%3", _firstLetter, _secondLetter, _digits]
};

EOT_fnc_colourName = {
	params ["_textureNames"];
	private _allNames = toLowerANSI (_textureNames joinString " ");
	private _families = [
		["white", "white"], ["black", "black"], ["red", "red"], ["blue", "blue"], ["green", "green"], ["olive", "green"],
		["yellow", "yellow"], ["orange", "orange"], ["brown", "brown"], ["beige", "sand"], ["sand", "sand"], ["grey", "grey"],
		["_ig_", "green"], ["hex", "sand"], ["indp", "green"], ["guerilla", "green"]
	];
	private _index = _families findIf {
		(_x # 0) in _allNames
	};
	if (_index < 0) exitWith {
		"plain"
	};
	(_families # _index) # 1
};

EOT_fnc_damageName = {
	params ["_damage"];
	switch (true) do {
		case (_damage >= 0.5): {"badly damaged"};
		case (_damage >= 0.15): {"dented"};
		default {"undamaged"};
	}
};

// --- Looking at the world ---
// The best protection that a vest or something on the head gives to any part of the body. Mods name things as
// they like, but all of them state this. Some classes only inherit it, which configClasses would leave out
EOT_fnc_protectionOf = {
	params ["_className"];
	if !(_className in EOT_protections) then {
		private _parts = configProperties [configFile >> "CfgWeapons" >> _className >> "ItemInfo" >> "HitpointsProtectionInfo", "isClass _x", true];
		private _best = 0;
		{
			_best = _best max getNumber (_x >> "armor");
		} forEach _parts;
		EOT_protections set [_className, _best];
	};
	EOT_protections get _className
};

// [body armour, helmet], each "" when he wears none
EOT_fnc_readArmour = {
	params ["_person"];
	private _vest = vest _person;
	if (_vest != "" && {([_vest] call EOT_fnc_protectionOf) < EOT_vestArmour}) then {
		_vest = "";
	};
	private _helmet = headgear _person;
	if (_helmet != "" && {([_helmet] call EOT_fnc_protectionOf) < EOT_helmetArmour}) then {
		_helmet = "";
	};
	[_vest, _helmet]
};

// The same outfit gives the same array: [uniform, body armour, helmet]. Caps and glasses are too little to remember
EOT_fnc_readLook = {
	params ["_person"];
	[uniform _person] + ([_person] call EOT_fnc_readArmour)
};

// What matters to somebody who tells others about him
EOT_fnc_visibleDetails = {
	params ["_person"];
	([_person] call EOT_fnc_readArmour) params ["_vest", "_helmet"];
	private _details = [];
	if (_vest != "") then {
		_details pushBack "body armour";
	};
	if (_helmet != "") then {
		_details pushBack "a helmet";
	};
	if (backpack _person != "") then {
		_details pushBack "a backpack";
	};
	if ([_person] call EOT_fnc_hasVisibleWeapon) then {
		_details pushBack "a weapon";
	};
	_details
};

EOT_fnc_describePerson = {
	params ["_person"];
	private _outfit = ["military clothes", "civilian clothes"] select ([uniform _person] call EOT_fnc_isCivilianUniform);
	private _details = [_person] call EOT_fnc_visibleDetails;
	if (_details isEqualTo []) exitWith {
		"a man in " + _outfit
	};
	format ["a man in %1, with %2", _outfit, [_details] call EOT_fnc_joinWords]
};

// --- How the radio describes somebody ---
/* [outfit, what he carries, vehicle or "", does he drive it, direction or ""] call EOT_fnc_phraseSuspect.
   "Escapee is driving a white pickup truck north" */
EOT_fnc_phraseSuspect = {
	params ["_outfit", "_details", "_vehicleText", "_isDriving", "_direction"];
	if (_vehicleText != "") exitWith {
		private _article = ["a", "an"] select ((_vehicleText select [0, 1]) in ["a", "e", "i", "o", "u"]);
		private _text = format ["Escapee is %1 %2 %3", ["in", "driving"] select _isDriving, _article, _vehicleText];
		if (_direction != "") then {
			_text = _text + " " + _direction;
		};
		_text
	};
	private _text = "Prison escapee wearing " + _outfit;
	if (_details isNotEqualTo []) then {
		_text = format ["%1, with %2", _text, [_details] call EOT_fnc_joinWords];
	};
	if (_direction != "") then {
		_text = format ["%1, moving %2", _text, _direction];
	};
	_text
};

// The word that a soldier would use. Vehicles of mods are built on the same base classes
EOT_fnc_vehicleWord = {
	params ["_vehicle"];
	private _words = [
		["Quadbike_01_base_F", "quad bike"], ["Offroad_01_base_F", "pickup truck"], ["Van_01_base_F", "small truck"], ["Van_02_base_F", "van"],
		["Truck_F", "truck"], ["MRAP_01_base_F", "armoured car"], ["MRAP_02_base_F", "armoured car"], ["MRAP_03_base_F", "armoured car"],
		["Wheeled_APC_F", "armoured vehicle"], ["Tank", "tank"], ["Motorcycle", "motorcycle"], ["Car", "car"],
		["Helicopter", "helicopter"], ["Plane", "plane"], ["Ship", "boat"]
	];
	private _index = _words findIf {
		_vehicle isKindOf (_x # 0)
	};
	if (_index < 0) exitWith {
		"vehicle"
	};
	(_words # _index) # 1
};

// What somebody sees of a player right now. No name, no place
EOT_fnc_describeSuspect = {
	params ["_player"];
	private _outfit = ["a military uniform", "civilian clothes"] select ([uniform _player] call EOT_fnc_isCivilianUniform);
	private _details = [_player] call EOT_fnc_visibleDetails;
	private _vehicle = objectParent _player;
	private _vehicleText = "";
	if (!isNull _vehicle) then {
		_vehicleText = [_vehicle] call EOT_fnc_vehicleWord;
		private _colour = [getObjectTextures _vehicle] call EOT_fnc_colourName;
		if (_colour != "plain") then {
			_vehicleText = _colour + " " + _vehicleText;
		};
	};
	private _direction = "";
	private _mover = vehicle _player;
	if (vectorMagnitude velocity _mover > 1.5) then {
		_direction = [(velocity _mover) call {(_this # 0) atan2 (_this # 1)}] call EOT_fnc_bearingName;
	};
	[_outfit, _details, _vehicleText, _player == driver _vehicle, _direction] call EOT_fnc_phraseSuspect
};

EOT_fnc_bearingName = {
	params ["_angle"];
	[(_angle + 360) mod 360] call EOT_fnc_directionName
};

// The normal holster key and inventory transfers both leave the hands empty.
// During transitions Arma can still name the last weapon in an unarmed pose.
EOT_fnc_weaponShows = {
	params ["_guns", "_selected", "_animation"];
	_selected != "" && {_selected in _guns} && {!("wnon" in toLowerANSI _animation)}
};

EOT_fnc_hasVisibleWeapon = {
	params ["_person"];
	private _guns = [primaryWeapon _person, secondaryWeapon _person, handgunWeapon _person];
	[_guns, currentWeapon _person, animationState _person] call EOT_fnc_weaponShows
};

// A uniform alone alarms nobody. Body armour, a helmet or a weapon does
EOT_fnc_isDisguised = {
	params ["_person"];
	[[_person] call EOT_fnc_readArmour, [_person] call EOT_fnc_hasVisibleWeapon] call EOT_fnc_looksHarmless
};

EOT_fnc_vehicleKey = {
	params ["_vehicle"];
	[netId _vehicle] call EOT_fnc_makePlate
};

// Guards further away than the plate can be read only know the kind and the colour
EOT_fnc_describeVehicle = {
	params ["_vehicle", ["_distance", 0]];
	private _name = getText (configOf _vehicle >> "displayName");
	private _colour = [getObjectTextures _vehicle] call EOT_fnc_colourName;
	private _condition = [damage _vehicle] call EOT_fnc_damageName;
	private _description = format ["%1, %2, %3", _name, _colour, _condition];
	if (_distance <= EOT_plateDistance) then {
		_description = format ["%1, plate %2", _description, [_vehicle] call EOT_fnc_vehicleKey];
	};
	_description
};
