/* The player lies on the ground, safe from further harm, until the flag is cleared by a teammate. */
private _isAlreadyDown = player getVariable ["AT_Revive_isUnconscious", false];
if (_isAlreadyDown) exitWith {};

private _downedPlayer = player;
_downedPlayer setVariable ["AT_Revive_isUnconscious", true, true];
_downedPlayer allowDamage false;
(format ["%1 is unconscious.", name _downedPlayer]) remoteExec ["systemChat", 0];

private _isInWater = isNull objectParent _downedPlayer && {surfaceIsWater getPosASL _downedPlayer} && {((getPosASL _downedPlayer) # 2) < 1};
if (_isInWater) then {
	[_downedPlayer] call ATR_FNC_WashAshore;
};

// ACE locks the controls and paints the screen black every second. co10 lets a downed player look
// around, so unlock them and clear the screen again after ACE in every frame
["unconscious", false] call ace_common_fnc_setDisableUserInputStatus;
private _clearViewHandler = [{
	ace_medical_feedback_ppUnconsciousBlur ppEffectEnable false;
	ace_medical_feedback_ppUnconsciousBlackout ppEffectEnable false;
}] call CBA_fnc_addPerFrameHandler;

private _usesHindsightCamera = AT_Revive_Camera == 1;
if (_usesHindsightCamera) then {
	[] spawn ATHSC_fnc_createCam;
};

while {alive _downedPlayer && {_downedPlayer getVariable ["AT_Revive_isUnconscious", false]}} do {
	// Other scripts and ACE take the player out of captivity now and then
	_downedPlayer setCaptive true;
	// ACE locks the controls again on some events. The camera needs them
	if ("unconscious" in (missionNamespace getVariable ["ace_common_DISABLE_USER_INPUT_COLLECTION", []])) then {
		["unconscious", false] call ace_common_fnc_setDisableUserInputStatus;
	};
	sleep 0.5;
};

[_clearViewHandler] call CBA_fnc_removePerFrameHandler;
if (_usesHindsightCamera) then {
	// It can only be closed once it has opened, which takes about two seconds
	private _giveUpAt = time + 5;
	waitUntil {
		sleep 0.1;
		missionNamespace getVariable ["ATHSC_Run", false] || {time > _giveUpAt}
	};
	[] call ATHSC_fnc_exit;
};
if (alive _downedPlayer) then {
	[_downedPlayer] call DUO_fnc_getUp;
};
