/* Pacing: no new roaming groups in a fight, just after one, or when enough enemies are near. */
if (isNil "DUO_enabled") exitWith {true};

// Escape Duo: a busy garrison or a distant firefight must not empty either co10 patrol pool on Altis.
if (EOT_isActive) exitWith {
	true
};

private _isQuiet = (time - DUO_lastFight) > DUO_quietAfterFight;
_isQuiet && {(call DUO_fnc_countNearbyEnemies) < DUO_maxInfantry}
