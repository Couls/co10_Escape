/* Things that happen without the players' doing: now and then an aircraft passes, or enemies drive
   around in a civilian car. Nothing new comes while the enemy is already busy with the players. */
private _isQuiet = DUO_contacts isEqualTo [] && {(call A3E_fnc_GetPlayers) isNotEqualTo []};
if (!_isQuiet) exitWith {};

if (time > DUO_nextFlyover) then {
	DUO_nextFlyover = time + DUO_flyoverInterval * (0.5 + random 1);
	call DUO_fnc_sendFlyover;
};
if (time > DUO_nextCivilianCar) then {
	DUO_nextCivilianCar = time + DUO_civilianCarInterval * (0.5 + random 1);
	call DUO_fnc_sendCivilianCar;
};
