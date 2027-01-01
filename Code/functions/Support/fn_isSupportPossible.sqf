/* Conditions that go beyond the alert, for each type of support. */
params ["_headquarters", "_type", "_sighting"];

private _hasOwn = {
	params ["_types"];
	([_headquarters, _types] call DUO_fnc_ownVehicleTypes) isNotEqualTo []
};
switch (_type) do {
	case "DRONE": {
		[a3e_arr_searchdrone] call _hasOwn
	};
	case "TRUCK": {true};
	case "PATROL": {EOT_isActive};
	case "SEARCH_HELICOPTER": {
		[a3e_arr_searchChopper] call _hasOwn
	};
	case "AIRDROP": {
		// Without a heading there is nothing to get ahead of
		vectorMagnitude (_sighting get "velocity") > 0.5
		&& {[a3e_arr_O_transport_heli + a3e_arr_I_transport_heli] call _hasOwn}
	};
	case "ARMOUR": {
		call DUO_fnc_isArmourAllowed && {[a3e_arr_Escape_MotorizedSearchGroup_vehicleClasses] call _hasOwn}
	};
	case "GUNSHIP": {
		[a3e_arr_O_attack_heli] call _hasOwn && {call DUO_fnc_isGunshipAllowed}
	};
	default {false};
}
