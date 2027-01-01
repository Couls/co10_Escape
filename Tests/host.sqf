// Hosted multiplayer: does the mission start, do shots reach the commander, and what happens on going down and dying?
(format ["host started multiplayer=%1 server=%2 dedicated=%3", isMultiplayer, isServer, isDedicated]) call DUO_T_note;
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
(format ["player ready type=%1 slots=%2 players=%3 group=%4", typeOf player, playableSlotsNumber west, count (call BIS_fnc_listPlayers), count units group player]) call DUO_T_note;
sleep 3;
A3E_EscapeHasStarted = true;
publicVariable "A3E_EscapeHasStarted";
private _pos = [getPosATL player, 600, 1500, 5, 0, 0.2] call BIS_fnc_findSafePos;
player setPosATL [_pos # 0, _pos # 1, 0];
player setCaptive false;
player allowDamage false;
private _p = [_pos getPos [350, 0], 0, 80, 3, 0, 0.5] call BIS_fnc_findSafePos;
private _g = [[_p # 0, _p # 1, 0], A3E_VAR_Side_Opfor, 5] call A3E_fnc_spawnPatrol;
[_g] call A3E_fnc_Patrol;

// A real shot through the player's own event handler
player addMagazine "rhs_mag_30Rnd_556x45_M855A1_Stanag";
player addMagazine "30Rnd_556x45_Stanag";
player addWeapon (["arifle_Mk20_F", "rhs_weap_m4a1"] select (isClass (configFile >> "CfgWeapons" >> "rhs_weap_m4a1")));
player selectWeapon primaryWeapon player;
sleep 3;
private _before = count DUO_contacts;
player forceWeaponFire [currentMuzzle player, currentWeaponMode player];
sleep 18;
(format ["shot weapon=%1 contacts before=%2 after=%3 alert=%4 role=%5", primaryWeapon player, _before, count DUO_contacts, round DUO_alert, _g getVariable ["DUO_role", ""]]) call DUO_T_note;
{ deleteVehicle _x } forEach units _g;
player allowDamage true;

private _how = { format ["%1: alive=%2 unconscious=%3 flag=%4 state=%5 captive=%6 failed=%7", _this, alive player, player getVariable ["ACE_isUnconscious", false], player getVariable ["ACE_Revive_isUnconscious", player getVariable ["AT_Revive_isUnconscious", "none"]], lifeState player, captive player, a3e_var_Escape_AllPlayersDead] };
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then {
	[player, true, 15, true] call ace_medical_fnc_setUnconscious;
	sleep 5;
	("down" call _how) call DUO_T_note;
	sleep 16;
	("awake" call _how) call DUO_T_note;
};
private _old = player;
private _place = getPosATL player;
player setDamage 1;
for "_i" from 1 to 4 do {
	sleep 4;
	(("dead+" + str (_i * 4)) call _how) call DUO_T_note;
};
(format ["after death: new body=%1, %2 m from where he died, weapon=%3", player != _old, round (player distance2D _place), primaryWeapon player]) call DUO_T_note;
"scenario finished" call DUO_T_note;
