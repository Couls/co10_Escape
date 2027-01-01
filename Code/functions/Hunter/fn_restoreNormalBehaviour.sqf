/* Undoes everything a retreat or a flanking run switched off. */
params ["_group", "_soldiers"];
[_soldiers, false] call EOT_fnc_lendSoldiers;

{
	_x enableAI "AUTOCOMBAT";
	_x enableAI "TARGET";
	_x enableAI "AUTOTARGET";
	_x enableAI "SUPPRESSION";
	_x setUnitCombatMode "YELLOW";
	_x setUnitPos "AUTO";
	_x doWatch objNull;
} forEach _soldiers;
_group enableAttack true;
_group setCombatMode "YELLOW";
