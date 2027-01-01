/* A shot nearby: the civilian hides in a house, or runs or drives away from the shooter, and calms down later. */
params ["_civilian", "_shooter"];

private _isOnFoot = isNull objectParent _civilian;
private _house = objNull;
if (_isOnFoot) then {
	_house = [getPosATL _civilian] call A3E_fnc_findBuildingNearby;
};
private _refuge = _shooter getPos [500, _shooter getDir _civilian];
private _isHouseOnTheWayOut = !isNull _house && {(_shooter distance2D _house) > (_shooter distance2D _civilian)};
if (_isHouseOnTheWayOut) then {
	_refuge = selectRandom (_house buildingPos -1);
};

private _group = group _civilian;
_group setBehaviour "AWARE";
_group setSpeedMode "FULL";
_civilian doMove _refuge;
private _giveUpAt = time + 60;
waitUntil {
	sleep 1;
	!alive _civilian || {_civilian distance2D _refuge < 3} || {time > _giveUpAt}
};
if (!alive _civilian) exitWith {};

if (_isOnFoot) then {
	_civilian setUnitPos (selectRandom ["DOWN", "MIDDLE"]);
};
sleep (50 + random 50);
if (!alive _civilian) exitWith {};
_civilian setUnitPos "AUTO";
_civilian setVariable ["A3E_IsScared", false];
_group setBehaviour "SAFE";
_group setSpeedMode "LIMITED";
_civilian doFollow (leader _group);
