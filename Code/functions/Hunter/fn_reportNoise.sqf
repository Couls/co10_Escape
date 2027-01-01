/* The leader of a group calls in a noise. The position he gives is less exact the further away it was. */
params ["_headquarters", "_group", "_noisePosition"];

private _reporter = leader _group;
private _error = 20 + (_reporter distance _noisePosition) * DUO_hearingError;
sleep DUO_radioDelay;

private _canReport = !isNull _group && {alive _reporter} && {!(_reporter getVariable ["ACE_isUnconscious", false])};
if (_canReport) then {
	private _guessedPosition = _noisePosition getPos [random _error, random 360];
	[_headquarters, _guessedPosition, _error, "SOUND"] call DUO_fnc_reportContact;
};
