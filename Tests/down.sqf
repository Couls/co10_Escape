// Going down and being revived, with a soldier standing in for the second player
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;

private _hasAce = isClass (configFile >> "CfgPatches" >> "ace_medical");
private _openGround = [getPosATL player, 600, 1500, 5, 0, 0.2] call BIS_fnc_findSafePos;
player setPosATL [_openGround # 0, _openGround # 1, 0];
{
	if (_x != player) then {
		deleteVehicle _x;
	};
} forEach units group player;
DUO_test_teammate = (group player) createUnit [typeOf player, player getPos [30, 0], [], 0, "NONE"];
DUO_test_teammate allowDamage false;
DUO_test_teammate disableAI "ALL";
A3E_fnc_GetPlayers = {
	[player, DUO_test_teammate] select {
		alive _x
	}
};
A3E_EscapeHasStarted = true;
player setCaptive false;

private _describePlayer = {
	params ["_moment"];
	(format ["%1: down=%2 alive=%3 ace=%4 captive=%5 canBeHurt=%6 view=%7 missionFailed=%8", _moment, player getVariable ["AT_Revive_isUnconscious", false], alive player, player getVariable ["ACE_isUnconscious", "none"], captive player, isDamageAllowed player, cameraView, a3e_var_Escape_AllPlayersDead]) call DUO_test_note;
};

private _knockOut = {
	if (_hasAce) then {
		[player, true] call ace_medical_fnc_setUnconscious;
	} else {
		[player, "body", 1.5, objNull, "", 0, objNull, ""] call ATR_FNC_HandleDamage;
	};
};

["before"] call _describePlayer;
player switchCamera "EXTERNAL";
call _knockOut;
sleep 8;
["knocked out"] call _describePlayer;
player switchCamera "EXTERNAL";
sleep 12;
["still down, after trying third person"] call _describePlayer;
player setVariable ["AT_Revive_isUnconscious", false, true];
sleep 6;
["revived"] call _describePlayer;

if (_hasAce) then {
	[player, 10, "Head", "bullet"] call ace_medical_fnc_addDamageToUnit;
	sleep 6;
	["fatal head shot"] call _describePlayer;
	(format ["cardiac arrest=%1", player getVariable ["ace_medical_inCardiacArrest", false]]) call DUO_test_note;
	player setVariable ["AT_Revive_isUnconscious", false, true];
	sleep 15;
	["revived from head shot, 15 s later"] call _describePlayer;
	(format ["open wounds=%1 blood=%2", count (player getVariable ["ace_medical_openWounds", createHashMap]), player getVariable ["ace_medical_bloodVolume", 6]]) call DUO_test_note;

	DUO_test_teammate setVariable ["AT_Revive_isUnconscious", true, true];
	private _tooFar = isNull (call DUO_fnc_findDownedTeammate);
	player setPosATL (DUO_test_teammate getPos [1.5, 0]);
	sleep 1;
	private _inReach = (call DUO_fnc_findDownedTeammate) == DUO_test_teammate;
	call DUO_fnc_reviveTeammate;
	(format ["teammate: ignored at 30 m=%1, found at 1.5 m=%2, still down after revive=%3, revive action added=%4", _tooFar, _inReach, DUO_test_teammate getVariable ["AT_Revive_isUnconscious", false], count (actionIDs player) > 0]) call DUO_test_note;
};

DUO_test_teammate setVariable ["AT_Revive_isUnconscious", true, true];
call _knockOut;
private _bothDownAt = time;
waitUntil {
	sleep 0.25;
	a3e_var_Escape_AllPlayersDead || {time - _bothDownAt > 20}
};
(format ["both down: missionFailed=%1 after %2 s", a3e_var_Escape_AllPlayersDead, round (time - _bothDownAt)]) call DUO_test_note;
"scenario finished" call DUO_test_note;
