/* A player made a noise. Groups in earshot react at once; the report only reaches
   the commander if someone who heard it lives long enough to use the radio. */
params ["_pos", "_range"];
if (!isServer || {isNil "DUO_contacts"}) exitWith {};

private _listeners = (call DUO_fnc_groups) select {(leader _x) distance _pos < _range};
if (_listeners isEqualTo []) exitWith {};
_listeners = [_listeners, [], {(leader _x) distance _pos}, "ASCEND"] call BIS_fnc_sortBy;

{
	if (behaviour leader _x in ["CARELESS", "SAFE"]) then {
		_x setBehaviour "AWARE";
		_x setFormDir ((leader _x) getDir _pos);
		{ _x doWatch _pos } forEach units _x;
	};
} forEach _listeners;

private _first = _listeners # 0;
if (time < (_first getVariable ["DUO_nextCall", 0])) exitWith {};
_first setVariable ["DUO_nextCall", time + 20];

[_first, _pos] spawn {
	params ["_grp", "_pos"];
	private _reporter = leader _grp;
	private _err = 20 + (_reporter distance _pos) * DUO_hearingError;
	sleep DUO_radioDelay;
	if (isNull _grp || {!alive _reporter} || {_reporter getVariable ["ACE_isUnconscious", false]}) exitWith {};
	[_pos getPos [random _err, random 360], _err, "SOUND"] call DUO_fnc_report;
};
