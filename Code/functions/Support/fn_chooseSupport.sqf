/* The type of support to call now, or "" for none. Only a confirmed sighting brings support, and
   the strongest kind that the alert allows goes first. */
private _calledSupport = DUO_support select {
	!(_x get "isRoutine")
};
if (time < DUO_nextSupport || {count _calledSupport >= DUO_maxSupport}) exitWith {""};
if ((call A3E_fnc_GetPlayers) isEqualTo []) exitWith {""};

private _sighting = call DUO_fnc_findLatestSighting;
if (count _sighting == 0) exitWith {""};

private _availableTypes = DUO_supportTypes select {
	_x params ["_type", "_alertNeeded"];
	DUO_alert >= _alertNeeded
	&& {time >= (DUO_supportAvailableAt getOrDefault [_type, 0])}
	&& {[_type, _sighting] call DUO_fnc_isSupportPossible}
};
if (_availableTypes isEqualTo []) exitWith {""};

private _highestAlert = selectMax (_availableTypes apply {
	_x # 1
});
private _strongestTypes = _availableTypes select {
	(_x # 1) == _highestAlert
};
(selectRandom _strongestTypes) # 0
