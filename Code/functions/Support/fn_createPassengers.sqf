/* Fills the back of a vehicle with a squad, or returns grpNull if there is no room.
   The commander leaves them alone until they have got out. */
params ["_vehicle", "_side", "_soldierTypes", "_wantedCount"];

private _soldierCount = _wantedCount min (_vehicle emptyPositions "Cargo");
if (_soldierCount < 1) exitWith {grpNull};

private _squad = createGroup [_side, true];
_squad setVariable ["DUO_exempt", true];
for "_index" from 1 to _soldierCount do {
	private _soldier = _squad createUnit [selectRandom _soldierTypes, [0, 0, 0], [], 0, "NONE"];
	_soldier moveInCargo _vehicle;
	_soldier assignAsCargo _vehicle;
	[_soldier] call A3E_fnc_onEnemySoldierSpawn;
};
[_squad] call A3E_fnc_onEnemyGroupSpawn;
_squad
