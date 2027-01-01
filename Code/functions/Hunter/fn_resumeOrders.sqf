/* After losing the players, finish the current move and then pick the old orders up again.
   Returns true once the group is free to move on. */
params ["_group"];

private _hasRole = (_group getVariable ["DUO_role", ""]) != "";
private _resumeAt = _group getVariable ["DUO_nextTactic", 0];
if (!_hasRole) then {
	_resumeAt = _resumeAt + 20;
};
if (time < _resumeAt) exitWith {false};

_group setVariable ["DUO_resume", false];
_group setVariable ["DUO_holding", false];
_group setVariable ["DUO_orderTime", -1];
_group setVariable ["DUO_moveUntil", 0];
_group setVariable ["DUO_arrived", 0];
if (DUO_isWarTorn) then {
	[[_group] call DUO_fnc_ableSoldiers] call DUO_fnc_collectAmmunition;
};

if (!_hasRole) then {
	private _isGuard = (_group getVariable ["A3E_TaskState", ""]) == "GUARD";
	if (_isGuard) then {
		[_group] call A3E_fnc_Guard;
	} else {
		[_group] call A3E_fnc_Patrol;
	};
};

true
