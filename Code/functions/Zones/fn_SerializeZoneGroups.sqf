/* Remembers the groups of a zone and deletes them, so an empty place costs nothing. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;

private _describeObject = {
	params ["_object"];
	private _hitPoints = getAllHitPointsDamage _object;
	private _damage = damage _object;
	if (count _hitPoints >= 3) then {
		_damage = _hitPoints # 2;
	};
	createHashMapFromArray [
		["class", typeOf _object],
		["position", getPosATL _object],
		["direction", getDir _object],
		["damage", _damage]
	]
};

private _serializedGroups = [];
{
	private _group = _x;
	private _soldiers = (units _group) select {
		alive _x
	};
	private _hasLeftHome = (_group getVariable ["DUO_role", ""]) != "" || {([_group] call A3E_fnc_GetTaskState) == "ATTACK"};

	switch (true) do {
		case (isNull _group): {};
		case (_soldiers isEqualTo []): {
			_group deleteGroupWhenEmpty true;
		};
		case (_hasLeftHome): {
			// On the players' trail or attacking the other army: it becomes a roaming squad for good
			_group setVariable ["a3e_homeMarker", "noMarker"];
			A3E_AmbientAIGroups pushBack _group;
		};
		default {
			private _vehicles = [];
			private _serializedSoldiers = _soldiers apply {
				private _soldier = [_x] call _describeObject;
				_soldier set ["loadout", getUnitLoadout [_x, false]];
				_soldier set ["rank", rank _x];
				_soldier set ["witnessId", _x getVariable ["EOT_witnessId", ""]];
				if (!isNull objectParent _x) then {
					_vehicles pushBackUnique objectParent _x;
					_soldier set ["vehicleIndex", _vehicles find objectParent _x];
					_soldier set ["vehicleRole", assignedVehicleRole _x];
				};
				_soldier
			};
			private _serializedVehicles = _vehicles apply {
				private _vehicle = [_x] call _describeObject;
				_vehicle set ["fuel", fuel _x];
				_vehicle
			};
			_serializedGroups pushBack createHashMapFromArray [
				["soldiers", _serializedSoldiers],
				["vehicles", _serializedVehicles],
				["side", side _group],
				["taskState", [_group] call A3E_fnc_GetTaskState]
			];

			{
				deleteVehicle _x;
			} forEach (units _group + _vehicles);
			deleteGroup _group;
		};
	};
} forEach (_zone get "groups");

_zone set ["serializedgroups", _serializedGroups];
_zone set ["groups", []];
["Zone " + str _zoneIndex + " serialized", ["Zones", "Spawning", "Serialization"]] call A3E_fnc_log;
