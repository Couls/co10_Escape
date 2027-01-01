/* Some deaths, such as an exploding vehicle, get past ACE. The player then comes back where they
   died, with their own gear, and is still down. */
params ["_newBody", "_corpse"];

_newBody setVariable ["AT_Revive_isUnconscious", false, true];
_newBody setPosATL getPosATL _corpse;
if (!isNil "DUO_loadoutAtDeath") then {
	_newBody setUnitLoadout DUO_loadoutAtDeath;
};
deleteVehicle _corpse;
[] call DUO_fnc_addReviveAction;

// ACE resets its medical state on respawn, so give it a moment first
sleep 0.5;
[_newBody, true] call ace_medical_fnc_setUnconscious;
