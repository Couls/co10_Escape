/* Aim and wits are set apart: upstream used one number for both, so clever also meant deadly. */
params ["_soldier"];

private _highestLevel = (count DUO_skillLevels) - 1;
private _level = (missionNamespace getVariable ["A3E_Param_EnemySkill", 1]) max 0 min _highestLevel;
(DUO_skillLevels # _level) params ["_aimingAccuracy", "_aimingShake", "_aimingSpeed", "_spotDistance", "_spotTime"];
private _variation = 0.85 + random 0.3;

{
	_soldier setSkill _x;
} forEach [
	["general", 0.75],
	["courage", 0.35 + random 0.5],
	["commanding", 0.85],
	["reloadSpeed", 0.5 + random 0.3],
	["aimingAccuracy", _aimingAccuracy * _variation],
	["aimingShake", _aimingShake * _variation],
	["aimingSpeed", _aimingSpeed * _variation],
	["spotDistance", _spotDistance],
	["spotTime", _spotTime]
];
