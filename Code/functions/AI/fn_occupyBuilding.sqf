/* Spreads a squad over the positions of a building once it arrives there. Stops waiting as soon as
   the squad gets another order, so it can never freeze a squad that is hunting. */
params ["_group", "_building", "_orderNumber"];

private _giveUpAt = time + 600;
private _isOutdated = {
	isNull _group
	|| {(_group getVariable ["A3E_orderNumber", 0]) != _orderNumber}
	|| {time > _giveUpAt}
};
waitUntil {
	sleep 5;
	call _isOutdated || {(leader _group) distance _building < 30}
};
if (call _isOutdated) exitWith {};

private _soldiers = units _group;
private _positions = (_building buildingPos -1) call BIS_fnc_arrayShuffle;
doStop _soldiers;
{
	if (_forEachIndex < count _positions) then {
		_x doMove (_positions # _forEachIndex);
	};
} forEach _soldiers;
