/* Number of living enemies within 2 km of any player. */
private _players = call A3E_fnc_GetPlayers;
{
	private _unit = _x;
	alive _unit && {(side group _unit) in DUO_enemySides} && {_players findIf {_x distance2D _unit < 2000} >= 0}
} count allUnits
