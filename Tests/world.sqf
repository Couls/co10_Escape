// What the mission builds at the start: how long it takes, how places are spread out, what the crates hold.
private _startedAt = diag_tickTime;
private _noteDuration = {
	params ["_step"];
	(format ["%1 ready after %2 s", _step, (diag_tickTime - _startedAt) toFixed 1]) call DUO_test_note;
};
waitUntil {uiSleep 0.05; !isNil "A3E_FenceIsCreated"};
["prison"] call _noteDuration;
waitUntil {uiSleep 0.05; !isNil "a3e_var_Escape_communicationCenterPositions"};
["communication centres"] call _noteDuration;
waitUntil {uiSleep 0.05; !isNil "a3e_var_Escape_MotorPoolPositions"};
["motor pools"] call _noteDuration;
waitUntil {uiSleep 0.05; !isNil "a3e_var_Escape_AmmoDepotPositions"};
["ammo depots"] call _noteDuration;
call compile preprocessFileLineNumbers "Tests\prepare_player.sqf";
sleep 8;

// The mission may still be filling the list
private _mortarSites = (A3E_Zones select {!isNil "_x" && {(_x get "type") == "MORTAR"}}) apply {
	getMarkerPos (_x get "marker")
};
private _places = A3E_Var_ClearedPositions;
private _smallestGap = 1e6;
{
	private _place = _x;
	{
		if (_forEachIndex > (_places find _place)) then {
			_smallestGap = _smallestGap min (_place distance2D _x);
		};
	} forEach _places;
} forEach _places;
(format ["centres=%1 motor pools=%2 depots=%3 mortar sites=%4, smallest gap=%5 m", count a3e_var_Escape_communicationCenterPositions, count a3e_var_Escape_MotorPoolPositions, count a3e_var_Escape_AmmoDepotPositions, count _mortarSites, round _smallestGap]) call DUO_test_note;

private _mapCentre = getPosATL center;
private _countQuarters = {
	params ["_positions"];
	private _quarters = [0, 0, 0, 0];
	{
		private _quarter = (parseNumber ((_x # 0) > (_mapCentre # 0))) + 2 * (parseNumber ((_x # 1) > (_mapCentre # 1)));
		_quarters set [_quarter, (_quarters # _quarter) + 1];
	} forEach _positions;
	_quarters
};
(format ["spread over the quarters of the map: depots=%1 mortar sites=%2", [a3e_var_Escape_AmmoDepotPositions] call _countQuarters, [_mortarSites] call _countQuarters]) call DUO_test_note;

// --- Crates, averaged over all depots ---
private _crateCounts = createHashMap;
private _crateContents = createHashMap;
{
	{
		private _crateType = typeOf _x;
		private _contents = [getWeaponCargo _x, getMagazineCargo _x, getItemCargo _x, getBackpackCargo _x] apply {
			private _total = 0;
			{
				_total = _total + _x;
			} forEach (_x # 1);
			_total
		};
		_crateCounts set [_crateType, (_crateCounts getOrDefault [_crateType, 0]) + 1];
		private _sumSoFar = _crateContents getOrDefault [_crateType, [0, 0, 0, 0]];
		_crateContents set [_crateType, _sumSoFar vectorAdd _contents];
	} forEach (_x nearObjects ["ReammoBox_F", 40]);
} forEach a3e_var_Escape_AmmoDepotPositions;
{
	private _crates = _y;
	(format ["crate %1: %2 in %3 depots, on average weapons/magazines/items/backpacks=%4", _x, _crates, count a3e_var_Escape_AmmoDepotPositions, (_crateContents get _x) apply {round (_x / _crates)}]) call DUO_test_note;
} forEach _crateCounts;

// --- Cost of the search for flat ground ---
private _searchStart = diag_tickTime;
isNil {
	for "_attempt" from 1 to 40 do {
		[] call A3E_fnc_findFlatArea;
	};
};
(format ["finding flat ground takes %1 ms on average", ((diag_tickTime - _searchStart) * 1000 / 40) toFixed 1]) call DUO_test_note;
(format ["weather: overcast=%1 fog=%2 rain=%3 wind=%4, time of day=%5", overcast toFixed 2, fog toFixed 2, rain toFixed 2, vectorMagnitude wind toFixed 1, dayTime toFixed 1]) call DUO_test_note;
"scenario finished" call DUO_test_note;
