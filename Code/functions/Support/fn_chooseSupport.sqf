/* The type of support a headquarters calls now, or "" for none. Only a confirmed sighting brings
   support, and the strongest kind that the alert allows goes first. */
params ["_headquarters"];

// Both armies of the war-torn mode share this limit, so that the players never face twice as much
private _calledSupport = DUO_support select {
	!(_x get "isRoutine")
};
if (time < (_headquarters get "nextSupport") || {count _calledSupport >= DUO_maxSupport}) exitWith {""};
if ((call A3E_fnc_GetPlayers) isEqualTo []) exitWith {""};

private _sighting = [_headquarters] call DUO_fnc_findLatestSighting;
if (count _sighting == 0) exitWith {""};

private _alert = _headquarters get "alert";
private _supportAvailableAt = _headquarters get "supportAvailableAt";
private _availableTypes = DUO_supportTypes select {
	_x params ["_type", "_alertNeeded"];
	_alert >= _alertNeeded
	&& {time >= (_supportAvailableAt getOrDefault [_type, 0])}
	&& {[_headquarters, _type, _sighting] call DUO_fnc_isSupportPossible}
};
// Escape 2.0: a patrol car looks first, and the rest comes when it does not answer
_availableTypes = [_headquarters, _availableTypes] call EOT_fnc_limitSupport;
if (_availableTypes isEqualTo []) exitWith {""};

private _highestAlert = selectMax (_availableTypes apply {
	_x # 1
});
private _strongestTypes = _availableTypes select {
	(_x # 1) == _highestAlert
};
(selectRandom _strongestTypes) # 0
