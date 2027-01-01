/* Whether the squad is out. Stragglers are put out when it takes too long. Once out, the commander
   takes the squad over and the vehicle may move again. */
params ["_support"];

private _vehicle = _support get "vehicle";
private _passengers = _support get "passengers";
private _stillInside = (units _passengers) select {
	alive _x && {objectParent _x == _vehicle}
};
if (_stillInside isNotEqualTo [] && {time < (_support get "unloadAt")}) exitWith {false};

{
	moveOut _x;
} forEach _stillInside;
if (!isNull _passengers) then {
	[_passengers, "TRACK", _support get "contactId"] call DUO_fnc_releaseToCommander;
	_support set ["passengers", grpNull];
};
_vehicle forceSpeed -1;
true
