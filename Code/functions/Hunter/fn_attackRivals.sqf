/* War between the two enemy sides: now and then a headquarters sends a squad to attack a squad of the
   other side. It picks targets in the players' area, where the war can be seen and heard. */
params ["_headquarters"];

// The prison guards are left alone until the players have broken out
if (isNil "A3E_EscapeHasStarted" || {time < (_headquarters get "nextAttack")}) exitWith {};

private _ownSides = _headquarters get "sides";
private _players = call A3E_fnc_GetPlayers;
private _targets = ([DUO_enemySides - _ownSides] call DUO_fnc_enemyGroups) select {
	private _targetLeader = leader _x;
	_players findIf {(_x distance2D _targetLeader) < DUO_attackRange} >= 0
};
private _ownGroups = ([_ownSides] call DUO_fnc_enemyGroups) select {
	time > (_x getVariable ["DUO_nextAttack", 0]) && {!(_x getVariable ["DUO_resume", false])}
};

private _attacker = grpNull;
private _target = grpNull;
private _closestDistance = DUO_attackRange;
{
	private _targetPosition = getPosATL leader _x;
	private _candidates = [_ownGroups, _targetPosition, DUO_garrisonAttackReach] call DUO_fnc_findHunterCandidates;
	if (_candidates isNotEqualTo []) then {
		private _distance = (leader (_candidates # 0)) distance2D _targetPosition;
		if (_distance < _closestDistance) then {
			_closestDistance = _distance;
			_attacker = _candidates # 0;
			_target = _x;
		};
	};
} forEach _targets;
if (isNull _attacker) exitWith {
	_headquarters set ["nextAttack", time + 30];
};

_headquarters set ["nextAttack", time + DUO_attackInterval * (0.5 + random 1)];
_attacker setVariable ["DUO_attackTarget", _target];
_attacker setVariable ["DUO_legsLeft", DUO_attackLegs];
_attacker setVariable ["DUO_nextAttack", time + DUO_restAfterAttack];
[_attacker] call DUO_fnc_advanceOnRivals;
