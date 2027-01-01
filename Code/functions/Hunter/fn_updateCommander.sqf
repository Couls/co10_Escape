/* The commander of a headquarters decides how much effort the players are worth and hands out roles.
   He only knows what was reported, never where the players really are. */
params ["_headquarters"];

private _currentTime = time;
private _contacts = (_headquarters get "contacts") select {
	(_currentTime - (_x get "time")) < DUO_contactLifetime
};
_contacts = [_contacts, [], {_x get "time"}, "DESCEND"] call BIS_fnc_sortBy;
_headquarters set ["contacts", _contacts];
if ((_currentTime - (_headquarters get "lastReport")) > DUO_alertHold) then {
	_headquarters set ["alert", ((_headquarters get "alert") - 10 * DUO_alertDecay) max 0];
};

// Two headquarters share the work of one, or the players would face twice as many hunters
private _maximumHunters = round (DUO_maxHunterGroups * ([1, DUO_hunterShareAtWar] select DUO_isWarTorn));
private _usedAlertSteps = DUO_alertSteps select [0, _maximumHunters];
private _alert = _headquarters get "alert";
private _wantedHunterCount = {_alert >= _x} count _usedAlertSteps;
private _enemyGroups = [_headquarters get "sides"] call DUO_fnc_enemyGroups;
private _hunters = _enemyGroups select {
	(_x getVariable ["DUO_role", ""]) != ""
};

private _isTrailCold = _contacts isEqualTo [] || {_wantedHunterCount == 0};
if (_isTrailCold) exitWith {
	{
		[_x] call DUO_fnc_returnToPatrol;
	} forEach _hunters;
};

private _activeContactIds = _contacts apply {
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

private _contact = [_contacts, _hunters] call DUO_fnc_chooseContact;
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
