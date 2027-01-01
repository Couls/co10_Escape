/* Killing a civilian is a war crime when a player does it, and shots nearby scare him. */
params ["_civilian"];

_civilian addEventHandler ["Killed", {
	params ["_victim", "_killer", "_instigator"];
	private _culprit = _instigator;
	if (isNull _culprit) then {
		_culprit = effectiveCommander _killer;
	};
	if (!isPlayer _culprit) exitWith {};

	private _score = missionNamespace getVariable ["A3E_Warcrime_Score", 0];
	missionNamespace setVariable ["A3E_Warcrime_Score", _score + 500, true];
	[format ["%1 killed a civilian.", name _culprit]] remoteExec ["systemChat"];
	_culprit addScore -5;
	_culprit addRating 1000;
}];
_civilian addEventHandler ["FiredNear", {
	params ["_civilian", "_shooter"];
	if (!(_civilian getVariable ["A3E_IsScared", false])) then {
		_civilian setVariable ["A3E_IsScared", true];
		[_civilian, _shooter] spawn A3E_fnc_scareCivilian;
	};
}];
