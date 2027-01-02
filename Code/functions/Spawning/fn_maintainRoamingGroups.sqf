/* Keeps a number of groups on the move around the players: removes the ones left behind and adds
   at most one new group per call. Called every few seconds by the scheduler. */
params ["_listName", "_maximum", "_positionMode", "_maySpawn", "_spawnGroup"];

// With everybody dead there is no position to spawn around
if ((call A3E_fnc_GetPlayers) isEqualTo []) exitWith {};

private _groups = missionNamespace getVariable [_listName, []];
missionNamespace setVariable [_listName, _groups];
[_groups] call A3E_fnc_removeDistantGroups;
if (count _groups >= _maximum || {!(call _maySpawn)}) exitWith {};

// Escape Duo: keep both pools alive under load. Never stall cleanup or the first car and armoured crew.
private _isPatrol = EOT_isActive && {_listName in ["A3E_AmbientAIGroups", "A3E_MilitaryTrafficGroups"]};
private _lastSpawn = _listName + "_lastSpawnAt";
if (_isPatrol && {time - (missionNamespace getVariable [_lastSpawn, -1e6]) < ([count _groups, diag_fps] call EOT_fnc_roamingDelay)}) exitWith {};

private _minimumDistance = missionNamespace getVariable ["A3E_MinSpawnCircleDistance", 800];
private _maximumDistance = missionNamespace getVariable ["A3E_MaxSpawnCircleDistance", 1500];
private _isMissionStart = time < 10;
if (_isMissionStart) then {
	_minimumDistance = _minimumDistance / 2;
	_maximumDistance = _maximumDistance / 2;
};
private _position = [_minimumDistance, _maximumDistance, _positionMode] call A3E_fnc_GetCircularSpawnPos;
if (_position isEqualTo []) exitWith {};
if (_isPatrol && {!([_position, _minimumDistance] call EOT_fnc_isUnseen)}) exitWith {};

private _group = [_position] call _spawnGroup;
if (isNull _group || {units _group isEqualTo []}) exitWith {};
_groups pushBack _group;
if (_isPatrol) then {
	missionNamespace setVariable [_lastSpawn, time];
};
[_listName + ": group created", ["Spawning"], [_group, _position, count units _group]] call A3E_fnc_log;
