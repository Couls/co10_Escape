/* Puts a vehicle on the list of active support. _details holds what is special about this one. */
params ["_type", "_vehicle", "_group", "_update", ["_details", []]];

private _support = createHashMapFromArray [
	["type", _type],
	["vehicle", _vehicle],
	["group", _group],
	["update", _update],
	["headquarters", [side _group] call DUO_fnc_findHeadquarters],
	["home", getPosATL _vehicle],
	["passengers", grpNull],
	["contactId", -1],
	["isRoutine", false],
	["isFinished", false],
	["state", "SEARCHING"],
	["hasArrived", false],
	["searchUntil", time + DUO_longestJourney],
	["orderedAt", -1],
	["nextOrderAt", 0]
];
{
	_x params ["_key", "_value"];
	_support set [_key, _value];
} forEach _details;
DUO_support pushBack _support;
_support
