/* The commander: decides how much effort the players are worth and hands out roles.
   It only knows what was reported, never where the players really are. */
private _now = time;
DUO_contacts = DUO_contacts select {(_now - (_x get "time")) < DUO_contactLifetime};
DUO_bodies = DUO_bodies select {!isNull (_x # 0) && {(_now - (_x # 1)) < 900}};
if (_now - DUO_lastReport > DUO_alertHold) then { DUO_alert = (DUO_alert - 10 * DUO_alertDecay) max 0 };

private _wanted = {DUO_alert >= _x} count DUO_alertSteps;
private _groups = call DUO_fnc_groups;
private _hunters = _groups select {(_x getVariable ["DUO_role", ""]) != ""};

// Stand down when the trail is cold
if (DUO_contacts isEqualTo [] || {_wanted == 0}) exitWith {
	{ [_x] call DUO_fnc_release } forEach _hunters;
};

DUO_contacts = [DUO_contacts, [], {_x get "time"}, "DESCEND"] call BIS_fnc_sortBy;
private _ids = DUO_contacts apply {_x get "id"};
{
	if !((_x getVariable ["DUO_contact", -1]) in _ids) then { [_x] call DUO_fnc_release };
} forEach _hunters;
_hunters = _hunters select {(_x getVariable ["DUO_role", ""]) != ""};
if (count _hunters >= _wanted) exitWith {};

private _contact = DUO_contacts # 0;
([_contact] call DUO_fnc_estimate) params ["_centre", "_radius"];

private _free = _groups select {
	(_x getVariable ["DUO_role", ""]) == ""
	&& {_now > (_x getVariable ["DUO_fallBackUntil", 0])}
	&& {count ([_x] call DUO_fnc_fit) >= 2}
	&& {
		private _home = _x getVariable ["a3e_homeMarker", "noMarker"];
		private _gap = (leader _x) distance2D _centre;
		if (_home == "noMarker") then { _gap < DUO_recruitRange } else {
			// A garrison helps nearby but never empties its post
			private _size = selectMax (getMarkerSize _home);
			((getMarkerPos _home) distance2D _centre) < (_size + DUO_zoneReach)
			&& {
				{(_x getVariable ["a3e_homeMarker", ""]) == _home && {(_x getVariable ["DUO_role", ""]) == ""}} count _groups > 1
			}
		}
	}
};
_free = [_free, [], {(leader _x) distance2D _centre}, "ASCEND"] call BIS_fnc_sortBy;

if (_free isNotEqualTo []) exitWith {
	// Fill the roles in order of value: follow the trail, cut it off, then sweep the flank
	private _taken = _hunters apply {_x getVariable ["DUO_role", ""]};
	private _role = (["TRACK", "CUTOFF", "SWEEP"] - _taken) param [0, "SWEEP"];
	private _grp = _free # 0;
	_grp setVariable ["DUO_role", _role];
	_grp setVariable ["DUO_contact", _contact get "id"];
	_grp setVariable ["DUO_arrived", 0];
	_grp setVariable ["DUO_moveUntil", 0];
	_grp setVariable ["DUO_phase", 0];
	[_grp, "HUNT"] call A3E_fnc_SetTaskState;
};

// Nobody left nearby: one fresh squad, but only for a confirmed, recent sighting
if (_wanted >= 2 && {_now > DUO_nextQRF} && {(_contact get "source") == "SIGHT"} && {_now - (_contact get "time") < 120}) then {
	DUO_nextQRF = _now + DUO_qrfCooldown;
	private _pos = [1000, 1400, "ROAD"] call A3E_fnc_GetCircularSpawnPos;
	if (count _pos == 3) then {
		private _grp = [_pos, A3E_VAR_Side_Opfor, 4] call A3E_fnc_spawnPatrol;
		A3E_AmbientAIGroups = (missionNamespace getVariable ["A3E_AmbientAIGroups", []]) + [_grp];
		[_grp] call A3E_fnc_Patrol;
	};
};
