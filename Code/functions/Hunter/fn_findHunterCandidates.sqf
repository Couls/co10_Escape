/* Groups that are free to join the hunt, nearest first. */
params ["_enemyGroups", "_searchCentre"];

private _candidates = _enemyGroups select {
	private _group = _x;
	private _isFree = (_group getVariable ["DUO_role", ""]) == "";
	private _hasRecovered = time > (_group getVariable ["DUO_fallBackUntil", 0]);
	private _homeMarker = _group getVariable ["a3e_homeMarker", "noMarker"];
	private _isStrongEnough = (count ([_group] call DUO_fnc_ableSoldiers)) >= 2;

	private _isInReach = false;
	if (_homeMarker == "noMarker") then {
		_isInReach = ((leader _group) distance2D _searchCentre) < DUO_recruitRange;
	} else {
		// A garrison helps nearby but never empties its post
		private _homeRadius = selectMax (getMarkerSize _homeMarker);
		private _isNearHome = ((getMarkerPos _homeMarker) distance2D _searchCentre) < (_homeRadius + DUO_zoneReach);
		private _groupsAtHome = {
			(_x getVariable ["a3e_homeMarker", ""]) == _homeMarker && {(_x getVariable ["DUO_role", ""]) == ""}
		} count _enemyGroups;
		_isInReach = _isNearHome && {_groupsAtHome > 1};
	};

	_isFree && {_hasRecovered} && {_isStrongEnough} && {_isInReach}
};

[_candidates, [], {(leader _x) distance2D _searchCentre}, "ASCEND"] call BIS_fnc_sortBy
