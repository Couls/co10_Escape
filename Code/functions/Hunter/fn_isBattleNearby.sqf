/* Whether the two enemy sides are fighting each other close to a place. One more shot or body does
   not stand out there. */
params ["_place"];

DUO_battles findIf {
	_x params ["_position", "_lastShotAt"];
	(time - _lastShotAt) < DUO_battleMemory && {(_place distance2D _position) < DUO_battleRadius}
} >= 0
