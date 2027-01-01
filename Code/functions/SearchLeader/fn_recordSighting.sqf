params["_reporter","_reported"];
//[format["This is %1 of squad %2. Reporting an enemy at %3. Looks like %4.",name _reporter, str(group _reporter),mapGridPosition _reported,name _reported]] remoteexec ["systemchat",0];
// Escape Duo: look up the vehicle, or players in vehicles are reported at a bogus position (upstream #146)
private _knowledge = _reporter targetKnowledge (vehicle _reported);
private _seenAt = _knowledge select 6;
private _error = _knowledge select 5;
if (_seenAt isEqualTo [0,0,0]) then { _seenAt = getPosASL _reported; _error = 60 };
[_seenAt,_error] call A3E_fnc_CreateKnownPosition;
[_seenAt,(_error max 8) min 150,"SIGHT"] call DUO_fnc_reportContact;
[] spawn {
	sleep 60;
	[] call A3E_fnc_PlayerDetection;
};