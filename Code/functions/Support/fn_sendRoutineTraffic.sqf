/* Things that happen without the players' doing: now and then an aircraft passes, or enemies drive
   around in a civilian car. Nothing new comes while the enemy is already busy with the players. */
// Escape Duo: co10 keeps its search helicopter available even when a ground patrol is busy.
if (EOT_isActive && {(call A3E_fnc_GetPlayers) isNotEqualTo []}) then {
	call EOT_fnc_standbyFlight;
	if (time > DUO_nextFlyover) then {
		DUO_nextFlyover = time + (EOT_airDuty call EOT_fnc_randomBetween);
		call DUO_fnc_sendFlyover;
	};
};
private _busyHeadquarters = DUO_headquarters findIf {
	(_x get "contacts") isNotEqualTo []
};
private _isQuiet = _busyHeadquarters < 0 && {(call A3E_fnc_GetPlayers) isNotEqualTo []};
if (!_isQuiet) exitWith {};

if (time > DUO_nextFlyover) then {
	DUO_nextFlyover = time + DUO_flyoverInterval * (0.5 + random 1);
	call DUO_fnc_sendFlyover;
};
if (time > DUO_nextCivilianCar) then {
	DUO_nextCivilianCar = time + DUO_civilianCarInterval * (0.5 + random 1);
	call DUO_fnc_sendCivilianCar;
};
