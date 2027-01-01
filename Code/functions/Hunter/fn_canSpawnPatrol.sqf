/* Pacing: no new roaming groups in a fight, just after one, or when enough enemies are near. */
if (isNil "DUO_enabled") exitWith {true};

private _isQuiet = (time - DUO_lastFight) > DUO_quietAfterFight;
_isQuiet && {(call DUO_fnc_countNearbyEnemies) < DUO_maxInfantry}
