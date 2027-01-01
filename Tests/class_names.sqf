// Which mods are really loaded, and does every class name the mission uses exist in them?
private _isLoaded = {
	isClass (configFile >> "CfgPatches" >> _this)
};
(format ["mods ace=%1 cba=%2 afrf=%3 usaf=%4 gref=%5 saf=%6", "ace_main" call _isLoaded, "cba_main" call _isLoaded, "rhs_main" call _isLoaded, "rhsusf_main" call _isLoaded, "rhsgref_main" call _isLoaded, "rhssaf_main" call _isLoaded]) call DUO_test_note;

private _missingNames = [];
private _checkedCount = 0;
private _checkValue = {
	params ["_listName", "_value"];
	if (_value isEqualType []) exitWith {
		{
			[_listName, _x] call _checkValue;
		} forEach _value;
	};

	private _looksLikeClassName = _value isEqualType "" && {"_" in _value} && {!(" " in _value)} && {!("\" in _value)} && {!("." in _value)};
	if (!_looksLikeClassName) exitWith {};
	_checkedCount = _checkedCount + 1;

	private _foundIn = ["CfgVehicles", "CfgWeapons", "CfgMagazines", "CfgGlasses", "CfgAmmo"] findIf {
		isClass (configFile >> _x >> _value)
	};
	if (_foundIn < 0) then {
		_missingNames pushBackUnique format ["%1:%2", _listName, _value];
	};
};
{
	if ((toLower _x) find "a3e_arr_" == 0) then {
		[_x, missionNamespace getVariable _x] call _checkValue;
	};
} forEach allVariables missionNamespace;

(format ["names checked=%1 missing=%2", _checkedCount, count _missingNames]) call DUO_test_note;
{
	(format ["missing %1", _x]) call DUO_test_note;
} forEach _missingNames;
