/* A shot nearby: the civilian hides in a house, or runs or drives away from the shooter, and calms down later. */
params ["_civilian", "_shooter"];

private _isOnFoot = isNull objectParent _civilian;
private _house = objNull;
if (_isOnFoot) then {
	_house = [getPosATL _civilian] call A3E_fnc_findBuildingNearby;
};
private _refuge = _shooter getPos [500, _shooter getDir _civilian];
private _wayOut = (getPosATL _shooter) vectorFromTo (getPosATL _civilian);
private _isHouseOnTheWayOut = !isNull _house && {
	private _wayToHouse = (getPosATL _civilian) vectorFromTo (getPosATL _house);
	(_wayOut vectorDotProduct _wayToHouse) > 0
};
if (_isHouseOnTheWayOut) then {
	_refuge = selectRandom (_house buildingPos -1);
};

private _group = group _civilian;
// Any other behaviour makes him run from cover to cover, sometimes towards the shooter
_group setBehaviour "CARELESS";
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
// Escape 2.0: shopkeepers and others who wait for the players stand up again
_civilian setUnitPos (_civilian getVariable ["EOT_stance", "AUTO"]);
_civilian setVariable ["A3E_IsScared", false];
_group setBehaviour "SAFE";
_group setSpeedMode "LIMITED";
_civilian doFollow (leader _group);
