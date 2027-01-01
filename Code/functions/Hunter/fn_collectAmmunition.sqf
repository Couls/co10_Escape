/* After a battle between the enemy sides, the survivors take ammunition from the fallen. They would
   walk around with empty rifles otherwise. */
params ["_soldiers"];

private _wantedMagazines = 2;
{
	private _soldier = _x;
	private _usualMagazine = (compatibleMagazines primaryWeapon _soldier) param [0, ""];
	private _magazine = (primaryWeaponMagazine _soldier) param [0, _usualMagazine];
	private _spareMagazines = {
		_x == _magazine
	} count magazines _soldier;
	if (_magazine != "" && {_spareMagazines < _wantedMagazines}) then {
		_soldier addMagazines [_magazine, _wantedMagazines - _spareMagazines];
	};
} forEach _soldiers;
