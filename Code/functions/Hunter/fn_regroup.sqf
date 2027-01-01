/* While falling back: join the friends once they are reached, or carry on alone when time is up. */
params ["_group", "_ableSoldiers"];

private _groupToJoin = _group getVariable ["DUO_groupToJoin", grpNull];
private _hasFriendsAlive = !isNull _groupToJoin && {((units _groupToJoin) findIf {alive _x}) >= 0};
private _hasReachedFriends = _hasFriendsAlive && {((leader _group) distance2D (leader _groupToJoin)) < 50};

if (_hasReachedFriends) exitWith {
	[_group, _ableSoldiers] call DUO_fnc_restoreNormalBehaviour;
	private _joinedStrength = (count ([_groupToJoin] call DUO_fnc_ableSoldiers)) + count _ableSoldiers;
	_groupToJoin setVariable ["DUO_strength", _joinedStrength];
	_ableSoldiers joinSilent _groupToJoin;
	[_groupToJoin, "REGROUPED"] call EOT_fnc_callOut;
};

private _isTimeUp = time > ((_group getVariable ["DUO_fallBackUntil", 0]) - 5);
if (_isTimeUp) then {
	_group setVariable ["DUO_fallBackUntil", 0];
	// What is left counts as full strength from now on
	_group setVariable ["DUO_strength", count _ableSoldiers];
	[_group] call DUO_fnc_returnToPatrol;
};
