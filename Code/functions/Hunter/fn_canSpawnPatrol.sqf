/* Pacing: no new roaming groups mid-fight, just after one, or when enough enemies are near. */
if (isNil "DUO_enabled") exitWith {true};
(time - DUO_lastFight) > DUO_quietAfterFight && {(call DUO_fnc_nearby) < DUO_maxInfantry}
