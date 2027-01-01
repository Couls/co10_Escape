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

private _usedAlertSteps = DUO_alertSteps select [0, DUO_maxHunterGroups];
private _wantedHunterCount = {DUO_alert >= _x} count _usedAlertSteps;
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

private _contact = [_hunters] call DUO_fnc_chooseContact;
private _contactId = _contact get "id";
([_contact] call DUO_fnc_estimatePlayerPosition) params ["_searchCentre"];

private _candidates = [_enemyGroups, _searchCentre] call DUO_fnc_findHunterCandidates;
if (_candidates isNotEqualTo []) then {
	// Roles in order of value: follow the trail, cut it off, then sweep the other side
	private _huntersOnTrail = _hunters select {
		(_x getVariable ["DUO_contact", -1]) == _contactId
	};
	private _takenRoles = _huntersOnTrail apply {
		_x getVariable ["DUO_role", ""]
	};
	private _nextRole = (["TRACK", "CUTOFF", "SWEEP"] - _takenRoles) param [0, "SWEEP"];

	[_candidates # 0, _nextRole, _contactId] call DUO_fnc_assignRole;
};
