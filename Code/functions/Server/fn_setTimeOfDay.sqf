/* Sets the clock from the lobby setting: a fixed hour, any hour (24), daytime (25) or night (26). */
private _hour = switch (A3E_Param_TimeOfDay) do {
	case 24: {
		floor random 24
	};
	case 25: {
		6 + round random 10
	};
	case 26: {
		(17 + round random 11) % 24
	};
	default {
		A3E_Param_TimeOfDay
	};
};
private _date = date;
_date set [3, _hour];
_date set [4, 0];
[_date] call BIS_fnc_setDate;
// Escape 2.0: on Altis, 0 stands for a day and a night of fixed length, see EOT_fnc_updateClock
setTimeMultiplier ([A3E_Param_TimeMultiplier, 6] select (A3E_Param_TimeMultiplier == 0));
