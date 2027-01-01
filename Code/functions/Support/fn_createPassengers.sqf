/* Fills the back of a vehicle with a squad, or returns grpNull if there is no room.
   The commander leaves them alone until they have got out. */
params ["_vehicle", "_side", "_soldierTypes", "_wantedCount"];

// Open seats, such as the benches of a Taru, count as turrets. They are the second choice
private _isFree = {
	isNull (_x # 0)
};
private _insideSeats = (fullCrew [_vehicle, "cargo", true]) select _isFree;
private _openSeats = (fullCrew [_vehicle, "turret", true]) select {
	call _isFree && {_x # 4}
};
private _freeSeats = _insideSeats + _openSeats;
private _soldierCount = _wantedCount min (count _freeSeats);
if (_soldierCount < 1) exitWith {grpNull};

private _squad = createGroup [_side, true];
_squad setVariable ["DUO_exempt", true];
for "_index" from 1 to _soldierCount do {
	private _soldier = _squad createUnit [selectRandom _soldierTypes, [0, 0, 0], [], 0, "NONE"];
	(_freeSeats # (_index - 1)) params ["_occupant", "_seatType", "_cargoIndex", "_turretPath"];
	if (_seatType == "cargo") then {
		// Without the seat number, Arma uses the door seats of a Mohawk, and it lands to let them out
		_soldier assignAsCargoIndex [_vehicle, _cargoIndex];
		_soldier moveInCargo [_vehicle, _cargoIndex];
	} else {
		_soldier moveInTurret [_vehicle, _turretPath];
		_soldier assignAsTurret [_vehicle, _turretPath];
	};
	[_soldier] call A3E_fnc_onEnemySoldierSpawn;
};
[_squad] call A3E_fnc_onEnemyGroupSpawn;
_squad
