/* Decides who pins the enemy and who goes round: [base of fire, flankers]. */
params ["_group", "_ableSoldiers", "_enemyPosition"];

private _leader = leader _group;
private _enemyDistance = _leader distance2D _enemyPosition;
private _isInFlankingRange = _enemyDistance > 35 && {_enemyDistance < 380};
if (!_isInFlankingRange) exitWith {
	[_ableSoldiers, []]
};

if (count _ableSoldiers < 4) exitWith {
	private _friendlySides = ([side _group] call DUO_fnc_findHeadquarters) get "sides";
	private _groupPinningThem = ([_friendlySides] call DUO_fnc_enemyGroups) findIf {
		_x != _group
		&& {(_x getVariable ["DUO_tactic", ""]) == "FIX"}
		&& {(time - (_x getVariable ["DUO_tacticTime", -1e6])) < 45}
		&& {((leader _x) distance2D _enemyPosition) < 400}
	};
	if (_groupPinningThem >= 0) then {
		[[], _ableSoldiers]
	} else {
		[_ableSoldiers, []]
	}
};

// The leader and the machine gunners stay as the base of fire
private _soldiersByFirepower = [_ableSoldiers, [], {
	private _weaponMass = getNumber (configFile >> "CfgWeapons" >> primaryWeapon _x >> "WeaponSlotsInfo" >> "mass");
	private _largeMagazineIndex = (primaryWeaponMagazine _x) findIf {
		getNumber (configFile >> "CfgMagazines" >> _x >> "count") > 60
	};
	private _isMachineGunner = _weaponMass > 130 || {_largeMagazineIndex >= 0};
	switch (true) do {
		case (_x == _leader): {2};
		case (_isMachineGunner): {1};
		default {0};
	}
}, "DESCEND"] call BIS_fnc_sortBy;

private _baseOfFireSize = ceil (count _soldiersByFirepower / 2);
[
	_soldiersByFirepower select [0, _baseOfFireSize],
	_soldiersByFirepower select [_baseOfFireSize, count _soldiersByFirepower]
]
