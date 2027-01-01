/* Sets every limit in DUO_scaledSettings to fit the number of players. Called again and again,
   so the enemy adapts when somebody joins or leaves. */
private _playerCount = call DUO_fnc_countPlayers;
DUO_scalingRange params ["_fewestPlayers", "_mostPlayers"];

{
	_x params ["_settingName", "_valueForFewest", "_valueForMost"];
	private _value = linearConversion [_fewestPlayers, _mostPlayers, _playerCount, _valueForFewest, _valueForMost, true];
	missionNamespace setVariable [_settingName, round _value];
} forEach DUO_scaledSettings;
