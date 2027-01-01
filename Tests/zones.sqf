// Places that wake up when players come near: who is there, and who is still there after a second visit.
call compile preprocessFileLineNumbers "Tests\prepare_player.sqf";
waitUntil {sleep 1; !isNil "A3E_Zones" && {count A3E_Zones > 290}};

private _findZones = {
	params ["_wantedType"];
	private _found = [];
	{
		if ((_x get "type") == _wantedType) then {
			_found pushBack _forEachIndex;
		};
	} forEach A3E_Zones;
	_found
};
private _wakeZone = {
	params ["_zoneIndex"];
	isNil {
		[_zoneIndex] call A3E_fnc_activateZone;
	};
};
private _sleepZone = {
	params ["_zoneIndex"];
	isNil {
		[_zoneIndex] call A3E_fnc_deactivateZone;
	};
};
private _describeZone = {
	params ["_moment", "_zoneIndex"];
	private _soldiers = [];
	{
		if (!isNull _x && {(side _x) in DUO_enemySides}) then {
			_soldiers append (units _x);
		};
	} forEach ((A3E_Zones # _zoneIndex) getOrDefault ["groups", []]);
	private _accuracies = _soldiers apply {
		_x skill "aimingAccuracy"
	};
	private _averageAccuracy = -1;
	if (_accuracies isNotEqualTo []) then {
		_averageAccuracy = (_accuracies call BIS_fnc_arithmeticMean) toFixed 2;
	};
	private _seated = {!isNull objectParent _x} count _soldiers;
	(format ["%1: soldiers=%2 alive=%3 seated=%4 accuracy=%5", _moment, count _soldiers, {alive _x} count _soldiers, _seated, _averageAccuracy]) call DUO_test_note;
	_soldiers
};
private _waitForState = {
	params ["_zoneIndex", "_wantedState", "_timeLimit"];
	private _startedAt = time;
	waitUntil {
		sleep 0.5;
		((A3E_Zones # _zoneIndex) get "active") isEqualTo _wantedState || {time - _startedAt > _timeLimit}
	};
	private _reached = ((A3E_Zones # _zoneIndex) get "active") isEqualTo _wantedState;
	format ["%1 after %2 s", _reached, round (time - _startedAt)]
};

private _villages = ["VILLAGE"] call _findZones;
_villages = [_villages, [], {(A3E_Zones # _x) get "zonearea"}, "DESCEND"] call BIS_fnc_sortBy;
(format ["zones=%1 villages=%2 triggers=%3", count A3E_Zones, count _villages, count allMissionObjects "EmptyDetector"]) call DUO_test_note;

// --- A village on the second visit ---
private _secondVisitIndex = _villages # 5;
[_secondVisitIndex] call _wakeZone;
private _soldiers = ["village, first visit", _secondVisitIndex] call _describeZone;
(_soldiers # 0) setDamage 1;
[_secondVisitIndex] call _sleepZone;
[_secondVisitIndex] call _wakeZone;
["village, second visit", _secondVisitIndex] call _describeZone;
[_secondVisitIndex] call _sleepZone;

// --- A roadblock with crewed guns or vehicles on the second visit ---
private _roadblockIndex = -1;
private _searchStart = time;
waitUntil {
	sleep 1;
	{
		private _groups = (A3E_Zones # _x) getOrDefault ["groups", []];
		private _hasCrew = _groups findIf {(units _x) findIf {!isNull objectParent _x} >= 0} >= 0;
		if (_hasCrew) exitWith {
			_roadblockIndex = _x;
		};
	} forEach (["ROADBLOCK"] call _findZones);
	_roadblockIndex >= 0 || {time - _searchStart > 60}
};
if (_roadblockIndex >= 0) then {
	[_roadblockIndex] call _wakeZone;
	["roadblock, first visit", _roadblockIndex] call _describeZone;
	[_roadblockIndex] call _sleepZone;
	[_roadblockIndex] call _wakeZone;
	sleep 2;
	["roadblock, second visit", _roadblockIndex] call _describeZone;
	setAccTime 4;
	sleep 60;
	setAccTime 1;
	["roadblock, a minute later", _roadblockIndex] call _describeZone;
	[_roadblockIndex] call _sleepZone;
} else {
	"no roadblock with a crew appeared" call DUO_test_note;
};

// --- The armour of a communication centre ---
private _centreIndex = (["COMCENTER"] call _findZones) # 0;
private _noteArmour = {
	params ["_moment"];
	private _vehicles = [];
	{
		if (!isNull objectParent _x) then {
			_vehicles pushBackUnique objectParent _x;
		};
	} forEach (flatten (((A3E_Zones # _centreIndex) get "groups") apply {units _x}));
	(format ["communication centre, %1: %2", _moment, _vehicles apply {format ["%1 with %2 crew, %3 waypoints", typeOf _x, count crew _x, count waypoints group driver _x]}]) call DUO_test_note;
};
[_centreIndex] call _wakeZone;
["first visit"] call _noteArmour;
[_centreIndex] call _sleepZone;
[_centreIndex] call _wakeZone;
["second visit"] call _noteArmour;
[_centreIndex] call _sleepZone;

// --- Which sides patrol the larger towns ---
private _localSquads = 0;
private _foreignSquads = 0;
{
	[_x] call _wakeZone;
	{
		switch (side _x) do {
			case A3E_VAR_Side_Ind: {
				_localSquads = _localSquads + 1;
			};
			case A3E_VAR_Side_Opfor: {
				_foreignSquads = _foreignSquads + 1;
			};
		};
	} forEach ((A3E_Zones # _x) get "groups");
	[_x] call _sleepZone;
} forEach (_villages select [10, 16]);
(format ["16 larger towns: local squads=%1, main army squads=%2", _localSquads, _foreignSquads]) call DUO_test_note;

// --- Walking in and out for real, with a squad that hunts the player ---
private _visitIndex = _villages # 0;
private _visitPosition = getMarkerPos ((A3E_Zones # _visitIndex) get "marker");
player setPosATL _visitPosition;
(format ["player arrives: awake=%1", [_visitIndex, true, 20] call _waitForState]) call DUO_test_note;
["arrival", _visitIndex] call _describeZone;

private _squadIndex = ((A3E_Zones # _visitIndex) get "groups") findIf {(side _x) in DUO_enemySides};
private _hunters = grpNull;
if (_squadIndex >= 0) then {
	_hunters = ((A3E_Zones # _visitIndex) get "groups") # _squadIndex;
	[DUO_test_headquarters, _visitPosition, 30, "SIGHT"] call DUO_fnc_reportContact;
	[_hunters, "TRACK", ((DUO_test_headquarters get "contacts") # 0) get "id"] call DUO_fnc_assignRole;
};
private _farPosition = [_visitPosition getPos [1800, 90], 0, 400, 5, 0, 0.4] call BIS_fnc_findSafePos;
player setPosATL [_farPosition # 0, _farPosition # 1, 0];
{
	_x setPosATL (player getPos [150, 200]);
} forEach units _hunters;
(format ["player leaves: asleep=%1", [_visitIndex, false, 20] call _waitForState]) call DUO_test_note;
sleep 2;
(format ["hunters 150 m behind the player: still there=%1 (%2 soldiers)", !isNull _hunters, count units _hunters]) call DUO_test_note;

// --- The first player leaves the game ---
private _firstPlayer = player;
private _secondPlayer = (group player) createUnit [typeOf player, getPosATL player, [], 5, "NONE"];
selectPlayer _secondPlayer;
deleteVehicle _firstPlayer;
sleep 1;
player allowDamage false;
player setCaptive true;
player setVariable ["A3E_PlayerInitializedServer", true];
private _laterIndex = _villages # 1;
player setPosATL getMarkerPos ((A3E_Zones # _laterIndex) get "marker");
(format ["the first player left, the second arrives: awake=%1", [_laterIndex, true, 25] call _waitForState]) call DUO_test_note;
"scenario finished" call DUO_test_note;
