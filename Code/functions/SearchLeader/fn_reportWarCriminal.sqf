/* Civilians who recognise a player with a war crime record call the enemy. */
params ["_group", "_player"];

private _isFeared = (missionNamespace getVariable ["A3E_Warcrime_Score", 0]) >= (missionNamespace getVariable ["A3E_Warcrime_Score_CivilianFear", 1000]);
private _reportedRecently = time < (_group getVariable ["A3E_LastReportedPlayer", -300]) + 300;
private _isReporting = _group getVariable ["A3E_IsReporting", false];
if (!_isFeared || {_reportedRecently} || {_isReporting} || {captive _player}) exitWith {};

_group setVariable ["A3E_IsReporting", true];
private _result = [_group, _player] call A3E_fnc_reportPlayer;
_group setVariable ["A3E_IsReporting", false];
if (_result == "REPORTED") then {
	_group setVariable ["A3E_LastReportedPlayer", time];
};
