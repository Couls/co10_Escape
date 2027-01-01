/* Conditions that go beyond the alert, for each type of support. */
params ["_type", "_sighting"];

switch (_type) do {
	case "DRONE": {
		a3e_arr_searchdrone isNotEqualTo []
	};
	case "TRUCK": {true};
	case "SEARCH_HELICOPTER": {
		a3e_arr_searchChopper isNotEqualTo []
	};
	case "AIRDROP": {
		// Without a heading there is nothing to get ahead of
		vectorMagnitude (_sighting get "velocity") > 0.5
	};
	case "ARMOUR": {
		call DUO_fnc_isArmourAllowed
	};
	case "GUNSHIP": {
		a3e_arr_O_attack_heli isNotEqualTo [] && {call DUO_fnc_isGunshipAllowed}
	};
	default {false};
}
