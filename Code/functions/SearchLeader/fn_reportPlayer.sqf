/* Somebody in a group uses the radio to report a player. That takes several seconds, and killing
   him in time stops it. Returns "NOBODY" when no one can use the radio, "STOPPED" or "REPORTED". */
params ["_group", "_player"];

private _ableToReport = (units _group) select {
	private _isStandingBack = stance _x == "STAND" && {_x distance _player > 100};
	private _canUseRadio = _isStandingBack || {isHidden _x} || {!isNull objectParent _x};
	alive _x && {_x distance _player > 10} && {getSuppression _x <= 0} && {_canUseRadio}
};
if (_ableToReport isEqualTo []) exitWith {
	"NOBODY"
};

private _reporter = selectRandom _ableToReport;
private _cover = "";
if (EOT_isActive) then {
	// Escape 2.0: nobody does this in the open if he can help it
	_reporter = [_ableToReport] call EOT_fnc_chooseSpeaker;
	[_reporter, _player] call EOT_fnc_noteSighting;
	_cover = [_reporter] call EOT_fnc_takeRadioCover;
};
// The animation with the radio is for standing people
private _isOnFoot = isNull objectParent _reporter && {!(_cover in ["BEHIND", "OPEN"])};
private _sound = selectRandom (missionNamespace getVariable ["A3E_Radio_Reporting", ["RadioAmbient2", "RadioAmbient6", "RadioAmbient8"]]);
[_reporter, [_sound, 100, 1, true, 0]] remoteExec ["say3D", 0];
[_reporter, true] remoteExec ["setRandomLip", 0];
if (_isOnFoot) then {
	[_reporter, "acts_listeningtoradio_loop"] remoteExec ["playMoveNow", _reporter];
};

private _isThrough = true;
if (EOT_isActive) then {
	// Escape 2.0: the report goes over the air, where it can be stopped and overheard
	_isThrough = [_reporter, _player] call EOT_fnc_transmitSighting;
} else {
	private _finishedAt = time + (missionNamespace getVariable ["A3E_var_ReportTime", 10]);
	waitUntil {
		sleep 1;
		!alive _reporter || {time >= _finishedAt}
	};
};
[_reporter, false] remoteExec ["setRandomLip", 0];

// Another animation means that something interrupted him
private _radioAnimations = ["acts_listeningtoradio_in", "acts_listeningtoradio_loop", "acts_listeningtoradio_out"];
private _wasInterrupted = !_isThrough || {!alive _reporter} || {_isOnFoot && {!((animationState _reporter) in _radioAnimations)}};
if (EOT_isActive) then {
	[_reporter] call EOT_fnc_leaveRadioCover;
};
if (_wasInterrupted) exitWith {
	"STOPPED"
};
if (_isOnFoot) then {
	[_reporter, "acts_listeningtoradio_out"] remoteExec ["playMoveNow", _reporter];
};
[_reporter, _player] call A3E_fnc_recordSighting;
"REPORTED"
