/* Class of a soldier's night vision goggles, worn or carried. Empty when he has none. */
params ["_soldier"];

private _worn = hmd _soldier;
if (_worn != "") exitWith {
	_worn
};
private _nightVisionType = 616;
private _carriedItems = items _soldier;
private _index = _carriedItems findIf {
	getNumber (configFile >> "CfgWeapons" >> _x >> "ItemInfo" >> "type") == _nightVisionType
};
if (_index < 0) exitWith {
	""
};
_carriedItems # _index
