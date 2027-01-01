/* Forgets empty groups and deletes those that are far from every player, with their vehicles.
   It changes the list itself, so a group that another script adds meanwhile is never lost. */
params ["_groups"];

private _players = call A3E_fnc_GetPlayers;
private _removalDistance = missionNamespace getVariable ["A3E_UnitRemovalDistance", 2000];
private _isFarFromPlayers = {
	params ["_object"];
	(_players findIf {(_x distance _object) <= _removalDistance}) < 0
};

for "_index" from (count _groups - 1) to 0 step -1 do {
	private _group = _groups # _index;
	private _soldiers = units _group;
	if (_soldiers isEqualTo []) then {
		deleteGroup _group;
		_groups deleteAt _index;
	} else {
		private _isSomebodyNear = (_soldiers findIf {!([_x] call _isFarFromPlayers)}) >= 0;
		if (!_isSomebodyNear) then {
			private _vehicles = [_group getVariable ["A3E_groupVehicle", objNull]];
			{
				_vehicles pushBackUnique objectParent _x;
				deleteVehicle _x;
			} forEach _soldiers;
			{
				if ([_x] call _isFarFromPlayers) then {
					deleteVehicle _x;
				};
			} forEach _vehicles;
			deleteGroup _group;
			_groups deleteAt _index;
			["Group deleted (too far)", ["Spawning"]] call A3E_fnc_log;
		};
	};
};
