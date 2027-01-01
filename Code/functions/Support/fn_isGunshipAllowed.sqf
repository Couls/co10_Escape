/* Follows the lobby setting "Attack helicopters", and keeps the start of the mission free of them. */
if (time < DUO_gunshipEarliest) exitWith {false};
switch (A3E_Param_Gunships) do {
	case 1: {(call DUO_fnc_countPlayers) >= 4};
	case 2: {true};
	default {false};
}
