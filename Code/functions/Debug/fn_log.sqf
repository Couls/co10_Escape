/* Sends a message to every machine's debug log. Does nothing unless debug or a log filter is on. */
params [["_message", "No Message", [""]], ["_types", "General", ["", []]], ["_data", []]];

private _isWanted = (missionNamespace getVariable ["A3E_Debug", false]) || {(missionNamespace getVariable ["A3E_DebugLogFilter", []]) isNotEqualTo []};
if (!_isWanted) exitWith {};

[_message, _types, _data] spawn {
	waitUntil {sleep 0.1; time > 1};
	_this remoteExec ["A3E_fnc_logMessage", 0];
};
