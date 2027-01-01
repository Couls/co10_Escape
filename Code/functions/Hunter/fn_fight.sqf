/* A group in contact. It decides again every half minute or so: break off when beaten,
   pin and flank when strong enough, otherwise pin while another group moves round. */
params ["_group", "_ableSoldiers", "_enemy", "_enemyPosition"];
if (time < (_group getVariable ["DUO_nextTactic", 0])) exitWith {};
[_group] call EOT_fnc_newTactic;

private _leader = leader _group;
private _enemyDistance = _leader distance2D _enemyPosition;

private _fullStrength = (_group getVariable ["DUO_strength", count _ableSoldiers]) max 1;
private _strengthLeft = (count _ableSoldiers) / _fullStrength;
private _isFacingArmour = _enemy isKindOf "Tank" || {_enemy isKindOf "Wheeled_APC_F"};
private _hasLauncher = (_ableSoldiers findIf {secondaryWeapon _x != ""}) >= 0;
private _isBeaten = _strengthLeft < 0.45 || {_isFacingArmour && {!_hasLauncher}};
if (_isBeaten && {random 1 < 0.8}) exitWith {
	[_group, _ableSoldiers, _enemyPosition] call DUO_fnc_fallBack;
	[_group, _group getVariable ["DUO_groupToJoin", grpNull], _isFacingArmour] call EOT_fnc_callOutRetreat;
};

_group setVariable ["DUO_nextTactic", time + 25 + random 12];
_group setBehaviour "COMBAT";
_group setCombatMode "RED";
// Patrols walk, and that pace would stick in a fight
_group setSpeedMode "FULL";

private _isNewFight = (time - (_group getVariable ["DUO_tacticTime", -1e6])) > 60;
if (_isNewFight) then {
	[_group, _enemy] call DUO_fnc_shoutForHelp;
	[_group, _enemyPosition] call EOT_fnc_callOutContact;
};
[_group, _enemyPosition] call DUO_fnc_takeFightingPosition;
[_group, _ableSoldiers, _enemyPosition] call EOT_fnc_manGun;
if ([_group, _ableSoldiers, _enemy, _enemyPosition] call EOT_fnc_startAssault) exitWith {};

// Escape 2.0: whoever was sent to a gun stays there
_ableSoldiers = _ableSoldiers select {
	!(_x getVariable ["EOT_isGunner", false])
};
([_group, _ableSoldiers, _enemyPosition] call DUO_fnc_splitForFlanking) params ["_baseOfFire", "_flankers"];
private _tactic = "FIX";
if (_baseOfFire isEqualTo []) then {
	_tactic = "FLANK";
};
_group setVariable ["DUO_tactic", _tactic];
_group setVariable ["DUO_tacticTime", time];

private _aimPosition = AGLToASL (_enemyPosition vectorAdd [0, 0, 0.8]);
// Escape Duo: announce suppressive fire only when somebody has a clear line and gets the order.
private _isSuppressing = false;
{
	_x doWatch _enemyPosition;
	if (_enemyDistance > 30 && {random 1 < 0.75} && {[_x, _enemyPosition] call EOT_fnc_isLineClear}) then {
		_x doSuppressiveFire _aimPosition;
		_isSuppressing = true;
	};
} forEach _baseOfFire;

if (_flankers isNotEqualTo []) then {
	[_group, _flankers, _enemyPosition] call DUO_fnc_flank;
} else {
	if (_isSuppressing) then {
		[_group, "PIN"] call EOT_fnc_callOut;
	};
};
