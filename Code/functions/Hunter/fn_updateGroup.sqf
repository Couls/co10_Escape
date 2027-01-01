/* One group's turn to think. It fights if it sees players, hunts if it was given a role,
   and otherwise carries on with its patrol. */
params ["_group"];

private _ableSoldiers = [_group] call DUO_fnc_ableSoldiers;
if (_ableSoldiers isEqualTo []) exitWith {};

private _leader = leader _group;
if !(_leader in _ableSoldiers) then {
	_leader = _ableSoldiers # 0;
	_group selectLeader _leader;
};
if (isNil {_group getVariable "DUO_strength"}) then {
	_group setVariable ["DUO_strength", count _ableSoldiers];
};

private _isFallingBack = (_group getVariable ["DUO_fallBackUntil", 0]) > 0;
if (_isFallingBack) exitWith {
	[_group, _ableSoldiers] call DUO_fnc_regroup;
};

([_group, _leader, _ableSoldiers] call DUO_fnc_findKnownPlayer) params ["_player", "_playerPosition"];
if (!isNull _player) exitWith {
	DUO_lastFight = time;
	[_group, _ableSoldiers, _player, _playerPosition] call DUO_fnc_fight;
};

[_group, _leader] call DUO_fnc_checkForBodies;

private _hasOrdersToResume = _group getVariable ["DUO_resume", false];
if (_hasOrdersToResume) then {
	_hasOrdersToResume = !([_group] call DUO_fnc_resumeOrders);
};

private _hasRole = (_group getVariable ["DUO_role", ""]) != "";
if (_hasRole && {!_hasOrdersToResume}) then {
	[_group, _ableSoldiers] call DUO_fnc_hunt;
};
