/* Decides by chance what a supply crate holds, and fills it. _createCrate returns the crate. It runs
   in the scope of the caller, and only when there is something to put in.
   Weapons: [class or 0, chance in %, minimum, maximum, magazines, magazines per weapon]. Items: the first four. */
params ["_createCrate", "_possibleWeapons", ["_possibleItems", []], ["_backpacks", []]];

private _weapons = [];
private _magazines = [];
private _items = [];
private _rollCount = {
	params ["_minimum", "_maximum"];
	floor (_minimum + random (_maximum - _minimum))
};
{
	_x params ["_weapon", "_chance", "_minimum", "_maximum", "_magazineTypes", "_magazinesPerWeapon"];
	if (random 100 <= _chance) then {
		private _weaponCount = [_minimum, _maximum] call _rollCount;
		if (_weapon isEqualType "") then {
			_weapons pushBack [_weapon, _weaponCount];
		};
		{
			_magazines pushBack [_x, _weaponCount * _magazinesPerWeapon];
		} forEach _magazineTypes;
	};
} forEach _possibleWeapons;
{
	_x params ["_item", "_chance", "_minimum", "_maximum"];
	if (random 100 <= _chance) then {
		_items pushBack [_item, [_minimum, _maximum] call _rollCount];
	};
} forEach _possibleItems;
if ((_weapons + _magazines + _items) isEqualTo []) exitWith {};

private _crate = call _createCrate;
clearWeaponCargoGlobal _crate;
clearMagazineCargoGlobal _crate;
clearItemCargoGlobal _crate;
clearBackpackCargoGlobal _crate;
{
	_crate addWeaponCargoGlobal _x;
} forEach _weapons;
{
	_crate addMagazineCargoGlobal _x;
} forEach _magazines;
{
	_crate addItemCargoGlobal _x;
} forEach _items;
{
	_crate addBackpackCargoGlobal [_x, 4];
} forEach _backpacks;
