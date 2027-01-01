/* Sends one type of support to the latest sighting. */
params ["_type"];

private _sighting = call DUO_fnc_findLatestSighting;
private _wasSent = switch (_type) do {
	case "DRONE": {
		[_type, selectRandom a3e_arr_searchdrone, _sighting] call DUO_fnc_sendSearchAircraft
	};
	case "TRUCK": {
		[_type, selectRandom a3e_arr_Escape_ReinforcementTruck_vehicleClasses, _sighting] call DUO_fnc_sendTruck
		|| {[_sighting] call DUO_fnc_sendSquadOnFoot}
	};
	case "SEARCH_HELICOPTER": {
		[_type, selectRandom a3e_arr_searchChopper, _sighting] call DUO_fnc_sendSearchAircraft
	};
	case "AIRDROP": {
		[_sighting] call DUO_fnc_sendAirdrop
	};
	case "ARMOUR": {
		[_type, selectRandom a3e_arr_Escape_MotorizedSearchGroup_vehicleClasses, _sighting] call DUO_fnc_sendTruck
	};
	case "GUNSHIP": {
		DUO_supportAvailableAt set [_type, time + DUO_gunshipCooldown];
		[_type, selectRandom a3e_arr_O_attack_heli, _sighting] call DUO_fnc_sendSearchAircraft
	};
	default {false};
};

if (_wasSent) then {
	DUO_nextSupport = time + DUO_supportCooldown;
} else {
	DUO_nextSupport = time + 60;
};
