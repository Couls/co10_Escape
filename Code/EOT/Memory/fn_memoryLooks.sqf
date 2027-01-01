/* What a person or a vehicle looks like to a witness. Only things that can be seen: no names, no IDs. */

// --- Rules without side effects ---
EOT_fnc_isCivilianUniform = {
	params ["_uniform"];
	private _name = toLowerANSI _uniform;
	["u_c_", "u_i_c_", "u_marshal", "rhs_uniform_civ", "uk3cb_chc_c_"] findIf {
		(_name select [0, count _x]) == _x
	} >= 0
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
// The same outfit gives the same array: [uniform, headgear, goggles]
EOT_fnc_readLook = {
	params ["_person"];
	[uniform _person, headgear _person, goggles _person]
};

EOT_fnc_describePerson = {
	params ["_person"];
	private _outfit = ["military clothes", "civilian clothes"] select ([uniform _person] call EOT_fnc_isCivilianUniform);
	private _details = [];
	if (headgear _person != "") then {
		_details pushBack "something on the head";
	};
	if (vest _person != "") then {
		_details pushBack "a vest";
	};
	if (backpack _person != "") then {
		_details pushBack "a backpack";
	};
	if ([_person] call EOT_fnc_hasVisibleWeapon) then {
		_details pushBack "a weapon";
	};
	if (_details isEqualTo []) exitWith {
		"a man in " + _outfit
	};
	format ["a man in %1, with %2", _outfit, _details joinString " and "]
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
		_text = format ["%1, with %2", _text, _details joinString " and "];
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
	private _details = [];
	if (backpack _player != "") then {
		_details pushBack "a backpack";
	};
	if ([_player] call EOT_fnc_hasVisibleWeapon) then {
		_details pushBack "a weapon";
	};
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

// Rifles and launchers show on the back. A pistol in its holster does not, one in the hand does
EOT_fnc_hasVisibleWeapon = {
	params ["_person"];
	primaryWeapon _person != "" || {secondaryWeapon _person != ""} || {
		handgunWeapon _person != "" && {currentWeapon _person == handgunWeapon _person} && {!weaponLowered _person}
	}
};

EOT_fnc_isDisguised = {
	params ["_person"];
	[uniform _person] call EOT_fnc_isCivilianUniform
	&& {vest _person == ""}
	&& {!([_person] call EOT_fnc_hasVisibleWeapon)}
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
