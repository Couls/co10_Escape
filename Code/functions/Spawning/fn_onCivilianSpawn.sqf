/* Takes away everything that would help the players too much, and makes the civilian react to them. */
params ["_civilian"];

_civilian removeItem "FirstAidKit";
private _mapItems = missionNamespace getVariable ["A3E_MapItemsUsedInMission", ["ItemMap"]];
private _removedItems = missionNamespace getVariable ["A3E_ItemsToBeRemoved", []];
{
	_civilian unlinkItem _x;
} forEach (_mapItems + _removedItems + ["ItemCompass", "ItemGPS", "Binocular"]);

[_civilian] call A3E_fnc_watchCivilian;
