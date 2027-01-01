// War-torn mode: the two enemy armies fight each other, and a player who stands between them.
call compile preprocessFileLineNumbers "Tests\prepare_war.sqf";
DUO_headquarters params ["_mainHeadquarters", "_localHeadquarters"];
private _main = A3E_VAR_Side_Opfor;
private _local = A3E_VAR_Side_Ind;

// Two squads that meet
call DUO_test_clearArea;
([115] call DUO_test_findClearPlace) params ["", "_firstPlace", "_secondPlace"];
private _first = [_local, _firstPlace, 6] call DUO_test_spawnSquad;
private _second = [_main, _secondPlace, 6] call DUO_test_spawnSquad;
private _startedAt = time;
private _stages = [];
for "_stage" from 1 to 9 do {
	sleep 10;
	_stages pushBack format ["%1 s: %2 v %3 (%4/%5)", round (time - _startedAt), count ([_first] call DUO_fnc_ableSoldiers), count ([_second] call DUO_fnc_ableSoldiers), _first getVariable ["DUO_tactic", "-"], _second getVariable ["DUO_tactic", "-"]];
};
(format ["six against six at 230 m: %1. Battles=%2, %3", _stages joinString ", ", count DUO_battles, call DUO_test_describeHeadquarters]) call DUO_test_note;

// Survivors of a battle find new ammunition
call DUO_test_clearArea;
private _survivors = [_local, [13700, 15800, 0], 3] call DUO_test_spawnSquad;
private _countMagazines = {
	(units _survivors) apply {
		count (magazines _x + primaryWeaponMagazine _x)
	}
};
{
	_x setVehicleAmmo 0;
} forEach units _survivors;
private _magazinesBefore = call _countMagazines;
_survivors setVariable ["DUO_resume", true];
sleep 32;
(format ["magazines after a battle: %1 -> %2", _magazinesBefore, call _countMagazines]) call DUO_test_note;

// An attack that a headquarters orders, over dry land
call DUO_test_clearArea;
private _attackers = [_main, [13700, 15800, 0], 6] call DUO_test_spawnSquad;
private _defenders = [_local, [13700, 16800, 0], 6] call DUO_test_spawnSquad;
{
	A3E_AmbientAIGroups pushBack _x;
	[_x] call A3E_fnc_Patrol;
} forEach [_attackers, _defenders];
_mainHeadquarters set ["nextAttack", 0];
[_mainHeadquarters] call DUO_fnc_attackRivals;
private _isAttacking = ([_attackers] call A3E_fnc_GetTaskState) == "ATTACK";
private _distanceBefore = (leader _attackers) distance2D (leader _defenders);
setAccTime 4;
_startedAt = time;
private _isFighting = {
	(_attackers getVariable ["DUO_tacticTime", -1e6]) > _startedAt
};
private _closestDistance = _distanceBefore;
waitUntil {
	sleep 1;
	_closestDistance = _closestDistance min ((leader _attackers) distance2D (leader _defenders));
	call _isFighting || {time - _startedAt > 450}
};
private _metAfter = time - _startedAt;
sleep 60;
setAccTime 1;
(format ["attack ordered=%1 from %2 m, fighting=%3 after %4 s, closest %7 m, a minute later %5 attackers against %6 defenders", _isAttacking, round _distanceBefore, call _isFighting, round _metAfter, count ([_attackers] call DUO_fnc_ableSoldiers), count ([_defenders] call DUO_fnc_ableSoldiers), round _closestDistance]) call DUO_test_note;

// The players between both armies
call DUO_test_clearArea;
([150] call DUO_test_findClearPlace) params ["_playerPlace", "_northPlace", "_southPlace"];
player setPosATL _playerPlace;
private _north = [_local, _northPlace, 6] call DUO_test_spawnSquad;
private _south = [_main, _southPlace, 6] call DUO_test_spawnSquad;
player setCaptive false;
{
	_x reveal [player, 4];
} forEach [_north, _south];
DUO_war_hits = [];
private _hitHandler = player addEventHandler ["HandleDamage", {
	params ["_unit", "", "", "_source"];
	if (!isNull _source) then {
		DUO_war_hits pushBackUnique str side group _source;
	};
	0
}];
private _targetsSeen = [];
_startedAt = time;
while {time - _startedAt < 75} do {
	sleep 1;
	{
		private _side = side group _x;
		private _target = assignedTarget _x;
		if (!isNull _target) then {
			_targetsSeen pushBackUnique format ["%1 at %2", _side, side group _target];
		};
	} forEach (units _north + units _south);
};
player removeEventHandler ["HandleDamage", _hitHandler];
player setCaptive true;
_targetsSeen sort true;
(format ["three-way fight: shooting %1, player hit by %2, fit local=%3 main=%4, %5", _targetsSeen, DUO_war_hits, count ([_north] call DUO_fnc_ableSoldiers), count ([_south] call DUO_fnc_ableSoldiers), call DUO_test_describeHeadquarters]) call DUO_test_note;

"scenario finished" call DUO_test_note;
