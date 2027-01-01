/* co10's revive rules for players who use ACE: down until a teammate helps, never simply dead.
   Uses the same "AT_Revive_isUnconscious" flag as co10's own revive, so the rest of the mission
   treats both the same way. */
if (!hasInterface) exitWith {};
waitUntil {sleep 0.1; !isNil "DUO_reviveTime"};

player setVariable ["AT_Revive_isUnconscious", false, true];
[] call DUO_fnc_addReviveAction;

["ace_unconscious", {
	params ["_unit", "_isUnconscious"];
	if (_unit != player) exitWith {};

	if (_isUnconscious) then {
		[] spawn DUO_fnc_goDown;
	} else {
		player setVariable ["AT_Revive_isUnconscious", false, true];
	};
}] call CBA_fnc_addEventHandler;

player addEventHandler ["Killed", {
	params ["_unit"];
	DUO_loadoutAtDeath = getUnitLoadout _unit;
}];
player addEventHandler ["Respawn", {
	_this spawn DUO_fnc_respawnDowned;
}];
