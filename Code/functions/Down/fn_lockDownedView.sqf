/* Keeps a downed player in first person, so they cannot scout for the others from the ground.
   Only when the lobby setting "View when you are down" says so. */
if (!hasInterface) exitWith {};

while {true} do {
	private _isDown = player getVariable ["AT_Revive_isUnconscious", false];
	private _isFirstPersonOnly = AT_Revive_Camera == 0;
	if (_isDown && {_isFirstPersonOnly} && {cameraView != "INTERNAL"}) then {
		cameraOn switchCamera "INTERNAL";
	};
	sleep 0.25;
};
