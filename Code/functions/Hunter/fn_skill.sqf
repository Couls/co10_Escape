/* Aim and wits set apart: upstream used one number for both, so clever also meant deadly. */
params ["_unit"];
private _level = (missionNamespace getVariable ["A3E_Param_EnemySkill", 1]) max 0 min ((count DUO_skillLevels) - 1);
(DUO_skillLevels # _level) params ["_accuracy", "_shake", "_speed", "_spotDistance", "_spotTime"];
private _vary = 0.85 + random 0.3;
{ _unit setSkill _x } forEach [
	["general", 0.75],
	["courage", 0.35 + random 0.5],
	["commanding", 0.85],
	["reloadSpeed", 0.5 + random 0.3],
	["aimingAccuracy", _accuracy * _vary],
	["aimingShake", _shake * _vary],
	["aimingSpeed", _speed * _vary],
	["spotDistance", _spotDistance],
	["spotTime", _spotTime]
];
