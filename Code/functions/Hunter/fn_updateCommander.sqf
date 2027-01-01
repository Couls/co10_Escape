/* The commander decides how much effort the players are worth and hands out roles.
   It only knows what was reported, never where the players really are. */
private _currentTime = time;

DUO_contacts = DUO_contacts select {
	(_currentTime - (_x get "time")) < DUO_contactLifetime
};
DUO_bodies = DUO_bodies select {
	_x params ["_body", "_timeOfDeath"];
	!isNull _body && {(_currentTime - _timeOfDeath) < 900}
};
if ((_currentTime - DUO_lastReport) > DUO_alertHold) then {
	DUO_alert = (DUO_alert - 10 * DUO_alertDecay) max 0;
};

private _wantedHunterCount = {DUO_alert >= _x} count DUO_alertSteps;
private _enemyGroups = call DUO_fnc_enemyGroups;
private _hunters = _enemyGroups select {
	(_x getVariable ["DUO_role", ""]) != ""
};

private _isTrailCold = DUO_contacts isEqualTo [] || {_wantedHunterCount == 0};
if (_isTrailCold) exitWith {
	{
		[_x] call DUO_fnc_returnToPatrol;
	} forEach _hunters;
};

DUO_contacts = [DUO_contacts, [], {_x get "time"}, "DESCEND"] call BIS_fnc_sortBy;
private _activeContactIds = DUO_contacts apply {
	_x get "id"
};
{
	private _huntedContactId = _x getVariable ["DUO_contact", -1];
	if !(_huntedContactId in _activeContactIds) then {
		[_x] call DUO_fnc_returnToPatrol;
	};
} forEach _hunters;
_hunters = _hunters select {
	(_x getVariable ["DUO_role", ""]) != ""
};
if (count _hunters >= _wantedHunterCount) exitWith {};

private _latestContact = DUO_contacts # 0;
([_latestContact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre"];

private _candidates = [_enemyGroups, _searchCentre] call DUO_fnc_findHunterCandidates;
if (_candidates isNotEqualTo []) exitWith {
	// Roles in order of value: follow the trail, cut it off, then sweep the other side
	private _takenRoles = _hunters apply {
		_x getVariable ["DUO_role", ""]
	};
	private _nextRole = (["TRACK", "CUTOFF", "SWEEP"] - _takenRoles) param [0, "SWEEP"];

	private _recruit = _candidates # 0;
	_recruit setVariable ["DUO_role", _nextRole];
	_recruit setVariable ["DUO_contact", _latestContact get "id"];
	_recruit setVariable ["DUO_arrived", 0];
	_recruit setVariable ["DUO_moveUntil", 0];
	[_recruit, "HUNT"] call A3E_fnc_SetTaskState;
};

private _isConfirmedSighting = (_latestContact get "source") == "SIGHT" && {(_currentTime - (_latestContact get "time")) < 120};
if (_wantedHunterCount >= 2 && {_isConfirmedSighting} && {_currentTime > DUO_nextReinforcement}) then {
	DUO_nextReinforcement = _currentTime + DUO_reinforcementCooldown;
	private _spawnPosition = [1000, 1400, "ROAD"] call A3E_fnc_GetCircularSpawnPos;
	if (count _spawnPosition == 3) then {
		private _reinforcements = [_spawnPosition, A3E_VAR_Side_Opfor, 4] call A3E_fnc_spawnPatrol;
		A3E_AmbientAIGroups = (missionNamespace getVariable ["A3E_AmbientAIGroups", []]) + [_reinforcements];
		[_reinforcements] call A3E_fnc_Patrol;
	};
};
