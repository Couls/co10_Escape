// Hosted multiplayer: does the mission start, do shots reach the commander, and what happens on going down and dying?
(format ["host started multiplayer=%1 server=%2 dedicated=%3", isMultiplayer, isServer, isDedicated]) call DUO_test_note;
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
(format ["player ready type=%1 slots=%2 players=%3", typeOf player, playableSlotsNumber west, count (call BIS_fnc_listPlayers)]) call DUO_test_note;
call compile preprocessFileLineNumbers "Tests\hearing.sqf";
sleep 3;

A3E_EscapeHasStarted = true;
publicVariable "A3E_EscapeHasStarted";
private _openGround = [getPosATL player, 600, 1500, 5, 0, 0.2] call BIS_fnc_findSafePos;
player setPosATL [_openGround # 0, _openGround # 1, 0];
player setCaptive false;
player allowDamage false;

private _squadPosition = [_openGround getPos [350, 0], 0, 80, 3, 0, 0.5] call BIS_fnc_findSafePos;
private _squad = [[_squadPosition # 0, _squadPosition # 1, 0], A3E_VAR_Side_Opfor, 5] call A3E_fnc_spawnPatrol;
[_squad] call A3E_fnc_Patrol;

private _hasRHS = isClass (configFile >> "CfgWeapons" >> "rhs_weap_m4a1");
private _rifle = ["arifle_Mk20_F", "rhs_weap_m4a1"] select _hasRHS;
player addMagazine ((compatibleMagazines _rifle) # 0);
player addWeapon _rifle;
player selectWeapon _rifle;
sleep 3;

private _contactsBefore = count DUO_contacts;
player forceWeaponFire [currentMuzzle player, currentWeaponMode player];
sleep 18;
(format ["shot with %1: contacts %2 -> %3, alert=%4, squad role=%5", primaryWeapon player, _contactsBefore, count DUO_contacts, round DUO_alert, _squad getVariable ["DUO_role", ""]]) call DUO_test_note;
{
	deleteVehicle _x;
} forEach units _squad;
player allowDamage true;

private _describePlayer = {
	format ["%1: alive=%2 unconscious=%3 state=%4 captive=%5 missionFailed=%6", _this, alive player, player getVariable ["ACE_isUnconscious", false], lifeState player, captive player, a3e_var_Escape_AllPlayersDead]
};

if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then {
	[player, true, 15, true] call ace_medical_fnc_setUnconscious;
	sleep 5;
	("knocked out" call _describePlayer) call DUO_test_note;
	sleep 16;
	("awake again" call _describePlayer) call DUO_test_note;
};

private _bodyBefore = player;
private _deathPosition = getPosATL player;
player setDamage 1;
for "_check" from 1 to 4 do {
	sleep 4;
	((format ["%1 s after death", _check * 4]) call _describePlayer) call DUO_test_note;
};
(format ["after death: new body=%1, %2 m from where he died, weapon=%3", player != _bodyBefore, round (player distance2D _deathPosition), primaryWeapon player]) call DUO_test_note;
"scenario finished" call DUO_test_note;
