/* Bodies and battles only matter for a while. */
DUO_bodies = DUO_bodies select {
	_x params ["_body", "_timeOfDeath"];
	!isNull _body && {(time - _timeOfDeath) < 900}
};
DUO_battles = DUO_battles select {
	_x params ["", "_lastShotAt"];
	(time - _lastShotAt) < DUO_battleMemory
};
