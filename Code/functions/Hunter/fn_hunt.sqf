/* Movement of a hunting group that has no eyes on the players.
   TRACK follows the trail, CUTOFF gets ahead and waits, SWEEP clears the other side. */
params ["_grp", "_fit"];
private _id = _grp getVariable ["DUO_contact", -1];
private _index = DUO_contacts findIf {(_x get "id") == _id};
if (_index < 0) exitWith {};
private _contact = DUO_contacts # _index;
([_contact] call DUO_fnc_estimate) params ["_centre", "_radius"];
private _lead = leader _grp;
private _role = _grp getVariable "DUO_role";

// A fresh sighting overrides whatever they were doing
private _fresh = (_contact get "time") > (_grp getVariable ["DUO_orderTime", -1]);
private _arrived = (_grp getVariable ["DUO_arrived", 0]) > 0;
if (!_fresh && {!_arrived} && {time < (_grp getVariable ["DUO_moveUntil", 0])}) exitWith {};

private _dest = [];
private _wait = [4, 8, 14];            // short halts to listen between bounds
private _speed = "NORMAL";
private _mode = "AWARE";
private _formation = "WEDGE";

if (_role == "CUTOFF") then {
	if (_arrived && {!_fresh}) exitWith {
		_role = "SWEEP";               // the ambush came up empty, so push back along the trail
		_grp setVariable ["DUO_role", _role];
	};
	private _vel = _contact get "vel";
	private _dir = if (vectorMagnitude _vel > 0.5) then { (_vel # 0) atan2 (_vel # 1) } else { _lead getDir _centre };
	private _ahead = _centre getPos [(_radius * 0.6 + 250) min 550, _dir + selectRandom [-25, 0, 25]];
	_dest = [_ahead, 90] call DUO_fnc_cover;
	_wait = DUO_ambushTime;
	_speed = "FULL";
};

if (_role != "CUTOFF") then {
	_dest = [_contact, _centre, _radius, _role, _lead] call DUO_fnc_searchCell;
	private _gap = _lead distance2D _centre;
	if (_gap > (_radius + 350)) then { _speed = "FULL" };
	if (_gap < (_radius + 60)) then {
		_speed = "LIMITED";            // careful once they are in the search area
		_formation = selectRandom ["LINE", "WEDGE", "VEE"];
	};
};
if (_dest isEqualTo [] || {surfaceIsWater _dest}) exitWith { _grp setVariable ["DUO_moveUntil", time + 10] };

// At night a sweeping group without night vision has to use its lights, and gives itself away
if (sunOrMoon < 0.4 && {_speed == "LIMITED"}) then { _grp enableGunLights "ForceOn" } else { _grp enableGunLights "AUTO" };

{ _x doWatch objNull; _x enableAI "AUTOCOMBAT" } forEach _fit;
_grp setVariable ["DUO_orderTime", time];
_grp setVariable ["DUO_arrived", 0];
_grp setVariable ["DUO_moveUntil", time + 45 + (_lead distance2D _dest) / (switch (_speed) do {case "FULL": {3}; case "NORMAL": {2}; default {1.2}})];
private _wp = [_grp, _dest, "MOVE", _formation, _speed, _mode,
	"if (isServer) then {(group this) setVariable ['DUO_arrived', time]};"] call A3E_fnc_move;
_wp setWaypointTimeout _wait;
