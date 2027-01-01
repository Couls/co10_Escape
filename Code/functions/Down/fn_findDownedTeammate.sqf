/* A teammate who is down within arm's reach, or objNull. */
private _downedTeammates = (call A3E_fnc_GetPlayers) select {
	_x != player
	&& {_x getVariable ["AT_Revive_isUnconscious", false]}
	&& {(_x distance player) < 2.5}
};
_downedTeammates param [0, objNull]
