/* A beaten group pops smoke and runs for the nearest friends instead of dying in place. */
params ["_grp", "_fit", "_enemyPos"];
private _lead = leader _grp;
private _friends = (call DUO_fnc_groups) select {
	_x != _grp && {side _x == side _grp} && {(leader _x) distance2D _lead < 900}
	&& {(leader _x) distance2D _enemyPos > 150}
	// never run past the enemy to get to friends
	&& {cos ((_lead getDir leader _x) - (_lead getDir _enemyPos)) < 0.3}
	&& {time > (_x getVariable ["DUO_fallBackUntil", 0])}
};
_friends = [_friends, [], {(leader _x) distance2D _lead}, "ASCEND"] call BIS_fnc_sortBy;
private _mate = _friends param [0, grpNull];
private _dest = if (isNull _mate) then {
	[_lead getPos [280, _enemyPos getDir _lead], 80, _enemyPos] call DUO_fnc_cover
} else { getPosATL leader _mate };

[_lead, _enemyPos] call DUO_fnc_smoke;
_grp setVariable ["DUO_role", ""];
_grp setVariable ["DUO_tactic", "FALLBACK"];
_grp setVariable ["DUO_mate", _mate];
_grp setVariable ["DUO_fallBackUntil", time + 90];
_grp setVariable ["DUO_contact", -1];
_grp enableAttack false;
_grp setCombatMode "GREEN";
_grp setBehaviour "AWARE";
[_grp, _dest, "MOVE", "COLUMN", "FULL", "AWARE", ""] call A3E_fnc_move;
{
	_x disableAI "AUTOCOMBAT";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "SUPPRESSION";
	_x setCombatBehaviour "AWARE";
	_x setUnitPos "UP";
	_x doWatch objNull;
	_x doMove (_dest getPos [random 8, random 360]);
} forEach _fit;
[_grp, "FLEE"] call A3E_fnc_SetTaskState;
