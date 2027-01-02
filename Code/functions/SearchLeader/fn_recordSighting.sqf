/* A report about a player has come through. The headquarters of whoever sent it now knows the position. */
params ["_reporter", "_reported"];

// Escape Duo: look up the vehicle, or players in vehicles are reported at a bogus position (upstream #146)
private _knowledge = _reporter targetKnowledge (vehicle _reported);
private _seenAt = _knowledge # 6;
private _error = _knowledge # 5;
if (_seenAt isEqualTo [0, 0, 0]) then {
	_seenAt = getPosASL _reported;
	_error = 60;
};
if (EOT_isActive) then {
	// Escape 2.0: headquarters gets a rounded place, and remembers the clothes and the vehicle
	if (_error == 60) then {
		_seenAt = ([_reporter, _reported] call EOT_fnc_sightingOf) get "position";
	};
	_seenAt = [_seenAt] call EOT_fnc_quantizePosition;
	[_reporter, _reported, _seenAt, (_error max 8) min 150] call EOT_fnc_rememberSighting;
};

private _headquarters = [side group _reporter] call DUO_fnc_findHeadquarters;
[_headquarters, _seenAt, _error] call A3E_fnc_createKnownPosition;
[_headquarters, _seenAt, (_error max 8) min 150, "SIGHT"] call DUO_fnc_reportContact;
[_headquarters] spawn {
	params ["_headquarters"];
	sleep 60;
	[_headquarters] call A3E_fnc_PlayerDetection;
};
