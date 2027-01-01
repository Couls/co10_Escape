/* A day of 45 minutes and a night of 15, for as long as the lobby setting for the clock is at its default.
   Server only. */

// How fast the clock has to run so that day and night last as long as the config says
EOT_fnc_clockSpeed = {
	params ["_hour", "_sunrise", "_sunset"];
	private _daylight = _sunset - _sunrise;
	if (_hour >= _sunrise && {_hour < _sunset}) exitWith {
		_daylight * 3600 / EOT_dayLength
	};
	(24 - _daylight) * 3600 / EOT_nightLength
};

EOT_fnc_updateClock = {
	if (A3E_Param_TimeMultiplier != 0) exitWith {};
	(date call BIS_fnc_sunriseSunsetTime) params ["_sunrise", "_sunset"];
	setTimeMultiplier ([dayTime, _sunrise, _sunset] call EOT_fnc_clockSpeed);
};
