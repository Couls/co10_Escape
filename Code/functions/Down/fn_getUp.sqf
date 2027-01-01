/* A teammate revived this player. As in co10, they wake up hurt but alive. */
params ["_revivedPlayer"];

_revivedPlayer allowDamage true;

// ACE treatment can also wake somebody up, and then their wounds are already taken care of
private _needsHealing = _revivedPlayer getVariable ["ACE_isUnconscious", false];
if (_needsHealing) then {
	[_revivedPlayer] call ace_medical_treatment_fnc_fullHealLocal;
	[_revivedPlayer, 0.2 + random 0.2, "LeftArm", "bullet"] call ace_medical_fnc_addDamageToUnit;
};

private _reviveCount = missionNamespace getVariable ["A3E_Revive_Count", 0];
missionNamespace setVariable ["A3E_Revive_Count", _reviveCount + 1, true];

// A moment to get back on their feet before the enemy notices them
sleep 3;
private _isDownAgain = _revivedPlayer getVariable ["AT_Revive_isUnconscious", false];
if (!_isDownAgain) then {
	_revivedPlayer setCaptive false;
};
