/* Clears the flag on the teammate. Their own machine notices and gets them up. */
private _teammate = call DUO_fnc_findDownedTeammate;
if (!isNull _teammate) then {
	_teammate setVariable ["AT_Revive_isUnconscious", false, true];
};
