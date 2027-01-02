/* The card that a player sees when he looks at a vehicle: its plate as it is on the bumper, and what a guard
   would say about it. Only facts that he can see himself, or has heard on his own radio. Client only, except
   for the part marked as server. */

// The soldiers of an army drive with other plates than the people of the island
EOT_fnc_isArmyVehicle = {
	params ["_vehicle"];
	(getNumber (configOf _vehicle >> "side")) in [0, 1, 2]
};

EOT_fnc_showPlate = {
	params ["_vehicle"];
	if (isNull _vehicle) exitWith {};
	disableSerialization;
	private _display = ["EOT_PlateCard"] call EOT_fnc_openStrip;
	if (isNull _display) exitWith {
		[[_vehicle] call EOT_fnc_describeVehicle] call EOT_fnc_inform;
	};
	private _isArmy = [_vehicle] call EOT_fnc_isArmyVehicle;
	private _plate = [_vehicle] call EOT_fnc_vehicleKey;
	(_display displayCtrl 7401) ctrlSetText (["plates\civilian.jpg", "plates\army.jpg"] select _isArmy);
	// The blue band of a civilian plate takes the left end, so its number sits further to the right
	private _number = _display displayCtrl ([7402, 7403] select _isArmy);
	(_display displayCtrl 7402) ctrlSetText "";
	(_display displayCtrl 7403) ctrlSetText "";
	_number ctrlSetText _plate;

	private _colour = [getObjectTextures _vehicle] call EOT_fnc_colourName;
	private _rows = [
		["Model", getText (configOf _vehicle >> "displayName")],
		["Looks like", format ["%1 %2, %3", _colour, [_vehicle] call EOT_fnc_vehicleWord, [damage _vehicle] call EOT_fnc_damageName]],
		["Belongs to", ["somebody from the island", "the army"] select _isArmy]
	];
	if (((missionNamespace getVariable ["EOT_heardTexts", []]) findIf {_plate in _x}) >= 0) then {
		_rows pushBack ["On the radio", "You have heard this plate"];
	};
	private _lines = _rows apply {
		_x params ["_name", "_value"];
		format ["<t color='#9aa08c'>%1</t>  %2", _name, [_value] call EOT_fnc_escapeMarkup]
	};
	(_display displayCtrl 7404) ctrlSetStructuredText parseText (_lines joinString "<br/>");

	// Looking at another one keeps the card open
	private _call = (missionNamespace getVariable ["EOT_plateNumber", 0]) + 1;
	EOT_plateNumber = _call;
	[_vehicle, _call] spawn {
		params ["_vehicle", "_call"];
		private _closeAt = time + EOT_plateTime;
		waitUntil {
			sleep 0.3;
			EOT_plateNumber != _call || {time > _closeAt} || {(_vehicle distance player) > 15}
		};
		if (EOT_plateNumber == _call) then {
			["EOT_PlateCard"] call EOT_fnc_closeStrip;
		};
	};
};

// What came in on his radio, so that he can compare plates with it
EOT_fnc_rememberHeard = {
	params ["_text"];
	private _texts = missionNamespace getVariable ["EOT_heardTexts", []];
	_texts pushBack _text;
	if (count _texts > 60) then {
		_texts deleteAt 0;
	};
	EOT_heardTexts = _texts;
};

// --- Server ---
/* Puts the number that guards and the radio use on the vehicle itself. Arma gives each one a random number of its own, and
   the owner would send that again if another machine changed it. */
EOT_fnc_stampPlates = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _vehicle = _x;
		private _isDue = _vehicle isKindOf "LandVehicle" && {!(_vehicle getVariable ["EOT_isStamped", false])} && {_players findIf {(_x distance _vehicle) < EOT_stampRange} >= 0};
		if (_isDue) then {
			_vehicle setVariable ["EOT_isStamped", true];
			[_vehicle, [_vehicle] call EOT_fnc_vehicleKey] remoteExec ["setPlateNumber", _vehicle];
		};
	} forEach vehicles;
};
