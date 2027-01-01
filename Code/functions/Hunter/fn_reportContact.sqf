/* A report has reached the commander. Updates the matching contact or opens a new one.
   [position, error in metres, "SIGHT" | "SOUND" | "BODY"] call DUO_fnc_report */
params ["_pos", "_err", "_source"];
if (isNil "DUO_contacts") exitWith {};
_pos = [_pos # 0, _pos # 1, 0];
private _now = time;

DUO_lastReport = _now;
DUO_alert = (DUO_alert + (DUO_alertPerReport getOrDefault [_source, 10])) min 100;

private _match = createHashMap;
private _best = 1e9;
{
	([_x] call DUO_fnc_estimate) params ["_centre", "_radius"];
	private _gap = _centre distance2D _pos;
	if (_gap < (_radius + _err + 150) && {_gap < _best}) then { _best = _gap; _match = _x };
} forEach DUO_contacts;

if (count _match == 0) exitWith {
	if (count DUO_contacts >= DUO_maxContacts) then {
		DUO_contacts = [DUO_contacts, [], {_x get "time"}, "ASCEND"] call BIS_fnc_sortBy;
		DUO_contacts deleteAt 0;
	};
	DUO_contactId = DUO_contactId + 1;
	DUO_contacts pushBack createHashMapFromArray [
		["id", DUO_contactId], ["pos", _pos], ["err", _err], ["time", _now],
		["vel", [0, 0, 0]], ["source", _source], ["searched", []]
	];
};

// A vague report never blurs a better one that is still fresh
private _age = _now - (_match get "time");
if (_age < 20 && {_err > ((_match get "err") + 40)}) exitWith {};

if (_err < 120 && {(_match get "err") < 120} && {_age > 4} && {_age < 180}) then {
	private _vel = (_pos vectorDiff (_match get "pos")) vectorMultiply (1 / _age);
	private _speed = vectorMagnitude _vel;
	if (_speed > 15) then { _vel = _vel vectorMultiply (15 / _speed) };
	_match set ["vel", ((_match get "vel") vectorMultiply 0.4) vectorAdd (_vel vectorMultiply 0.6)];
};
_match set ["pos", _pos];
_match set ["err", _err];
_match set ["time", _now];
_match set ["source", _source];
if (_source == "SIGHT") then { _match set ["searched", []] };
