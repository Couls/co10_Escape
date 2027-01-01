/* Number of living enemies within 2 km of any player. */
private _players = call A3E_fnc_GetPlayers;
{
	private _soldier = _x;
	alive _soldier
	&& {(side group _soldier) in DUO_enemySides}
	&& {(_players findIf {(_x distance2D _soldier) < 2000}) >= 0}
} count allUnits
