/* Calls mortars or a jet on players who stayed in one place for too long. The commander in Hunter/
   does the rest of the searching. */
private _lastStrike = missionNamespace getVariable ["A3E_var_LastArtilleryStrike", 0];
private _cooldown = missionNamespace getVariable ["a3e_var_artillery_cooldown", 200];
if (diag_tickTime <= _lastStrike + _cooldown) exitWith {};

private _requiredTime = missionNamespace getVariable ["a3e_var_artilleryTimeThreshold", 300];
private _targets = (missionNamespace getVariable ["A3E_KnownPositions", []]) select {
	private _lastUpdate = _x getVariable ["A3E_LastUpdated", 0];
	private _firstSight = _x getVariable ["A3E_FirstSight", 0];
	(_lastUpdate - _firstSight) >= _requiredTime && {(diag_tickTime - _lastUpdate) < 60}
};
if (_targets isEqualTo []) exitWith {};

private _position = getPosATL (selectRandom _targets);
if (random 100 < 80) then {
	diag_log "Escape Searchleader: Calling for artillery strike!";
	[_position] call A3E_fnc_FireArtillery;
} else {
	diag_log "Escape Searchleader: Calling for CAS strike!";
	[_position] call A3E_fnc_CallCAS;
};
A3E_var_LastArtilleryStrike = diag_tickTime;
