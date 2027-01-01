/* Brings back the groups that A3E_fnc_SerializeZoneGroups remembered. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;
private _homeMarker = _zone get "marker";

private _restoreObject = {
	params ["_object", "_description"];
	_object setDir (_description get "direction");
	_object setPosATL (_description get "position");
	private _damage = _description get "damage";
	if (_damage isEqualType []) then {
		{
			_object setHitIndex [_forEachIndex, _x];
		} forEach _damage;
	} else {
		_object setDamage _damage;
	};
};

private _takeSeat = {
	params ["_soldier", "_vehicle", "_vehicleRole"];
	_vehicleRole params ["_seat", ["_turretPath", []]];
	switch (toLower _seat) do {
		case "driver": {
			_soldier assignAsDriver _vehicle;
			_soldier moveInDriver _vehicle;
		};
		case "turret": {
			_soldier assignAsTurret [_vehicle, _turretPath];
			_soldier moveInTurret [_vehicle, _turretPath];
		};
		default {
			_soldier assignAsCargo _vehicle;
			_soldier moveInCargo _vehicle;
		};
	};
};

private _groups = (_zone get "serializedgroups") apply {
	private _side = _x get "side";
	private _vehicles = (_x get "vehicles") apply {
		private _vehicle = createVehicle [_x get "class", _x get "position", [], 0, "NONE"];
		[_vehicle, _x] call _restoreObject;
		_vehicle setFuel (_x get "fuel");
		[_vehicle] call A3E_fnc_onVehicleSpawn;
		_vehicle
	};

	private _group = createGroup _side;
	{
		private _soldier = _group createUnit [_x get "class", _x get "position", [], 0, "FORM"];
		[_soldier, _x] call _restoreObject;
		_soldier setRank (_x get "rank");
		_soldier setUnitLoadout [_x get "loadout", false];
		if (_side == civilian) then {
			[_soldier] call A3E_fnc_watchCivilian;
		} else {
			[_soldier] call DUO_fnc_setSoldierSkill;
			if ((_x get "witnessId") != "") then {
				[_soldier, _x get "witnessId"] call EOT_fnc_restoreWitness;
			};
		};
		if ("vehicleIndex" in _x) then {
			[_soldier, _vehicles # (_x get "vehicleIndex"), _x get "vehicleRole"] call _takeSeat;
		};
	} forEach (_x get "soldiers");

	_group setVariable ["a3e_homeMarker", _homeMarker];
	if (_side == civilian) then {
		[_group] call A3E_fnc_onCivilianGroupSpawn;
	} else {
		[_group] call A3E_fnc_onEnemyGroupSpawn;
	};
	switch (_x get "taskState") do {
		// Crews of guns and parked vehicles never had an order and stay where they are
		case "IDLE": {};
		case "VEHICLE GUARD": {
			[_group, getMarkerPos _homeMarker] call A3E_fnc_guardWithVehicle;
		};
		case "GUARD": {
			[_group] call A3E_fnc_Guard;
		};
		case "STROLL": {
			[_group] call A3E_fnc_Stroll;
		};
		default {
			[_group] call A3E_fnc_Patrol;
		};
	};
	_group
};

_zone set ["groups", _groups];
_zone set ["serializedgroups", []];
["Zone " + str _zoneIndex + " deserialized", ["Zones", "Spawning", "Serialization"]] call A3E_fnc_log;
