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

private _contactsBefore = count (DUO_test_headquarters get "contacts");
player forceWeaponFire [currentMuzzle player, currentWeaponMode player];
sleep 18;
(format ["shot with %1: contacts %2 -> %3, alert=%4, squad role=%5", primaryWeapon player, _contactsBefore, count (DUO_test_headquarters get "contacts"), round (DUO_test_headquarters get "alert"), _squad getVariable ["DUO_role", ""]]) call DUO_test_note;
{
	deleteVehicle _x;
} forEach units _squad;
player allowDamage true;

private _describePlayer = {
	params ["_moment"];
	(format ["%1: alive=%2 down=%3 captive=%4 missionFailed=%5", _moment, alive player, player getVariable ["AT_Revive_isUnconscious", false], captive player, a3e_var_Escape_AllPlayersDead]) call DUO_test_note;
};

// A real death gets past ACE. A soldier stands in for the second player, so the mission goes on
DUO_test_teammate = (group player) createUnit [typeOf player, player getPos [30, 0], [], 0, "NONE"];
DUO_test_teammate allowDamage false;
private _getPlayers = A3E_fnc_GetPlayers;
A3E_fnc_GetPlayers = {
	[player, DUO_test_teammate] select {
		alive _x
	}
};
private _bodyBefore = player;
private _deathPosition = getPosATL player;
private _rifleBefore = primaryWeapon player;
private _itemCountBefore = count itemsWithMagazines player;
player setDamage 1;
sleep 3;
["dead"] call _describePlayer;
waitUntil {sleep 0.5; alive player};
sleep 4;
["back"] call _describePlayer;
(format ["new body=%1, %2 m from where he died, same rifle=%3, items %4 -> %5", player != _bodyBefore, round (player distance2D _deathPosition), primaryWeapon player == _rifleBefore, _itemCountBefore, count itemsWithMagazines player]) call DUO_test_note;
player setVariable ["AT_Revive_isUnconscious", false, true];
sleep 6;
["revived"] call _describePlayer;

// Without the stand-in this player is alone, so going down ends the mission
A3E_fnc_GetPlayers = _getPlayers;
player setDamage 1;
sleep 5;
["dead and alone"] call _describePlayer;
"scenario finished" call DUO_test_note;
