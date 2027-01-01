/* Calls mortars or a jet on players who stayed in one place for too long. The commanders in Hunter/
   do the rest of the searching. */
private _requiredTime = missionNamespace getVariable ["a3e_var_artilleryTimeThreshold", 300];
{
	private _headquarters = _x;
	if (diag_tickTime > (_headquarters get "nextStrike")) then {
		private _targets = (missionNamespace getVariable ["A3E_KnownPositions", []]) select {
			private _lastUpdate = _x getVariable ["A3E_LastUpdated", 0];
			private _firstSight = _x getVariable ["A3E_FirstSight", 0];
			(_x getVariable "DUO_headquartersId") == (_headquarters get "id")
			&& {(_lastUpdate - _firstSight) >= _requiredTime}
			&& {(diag_tickTime - _lastUpdate) < 60}
		};
		if (_targets isNotEqualTo []) then {
			private _position = getPosATL (selectRandom _targets);
			private _hasJets = ([_headquarters, a3e_arr_CASplane] call DUO_fnc_ownVehicleTypes) isNotEqualTo [];
			if (!_hasJets || {random 100 < 80}) then {
				diag_log "Escape Searchleader: Calling for artillery strike!";
				[_headquarters, _position] call A3E_fnc_FireArtillery;
			} else {
				diag_log "Escape Searchleader: Calling for CAS strike!";
				[_headquarters, _position] call A3E_fnc_CallCAS;
			};
			_headquarters set ["nextStrike", diag_tickTime + a3e_var_artillery_cooldown];
		};
	};
} forEach DUO_headquarters;
