/* Undo everything a retreat or flank switched off, so men fight normally again. */
params ["_grp", "_men"];
{
	_x enableAI "AUTOCOMBAT";
	_x enableAI "TARGET";
	_x enableAI "AUTOTARGET";
	_x enableAI "SUPPRESSION";
	_x setUnitCombatMode "YELLOW";
	_x setUnitPos "AUTO";
	_x doWatch objNull;
} forEach _men;
_grp enableAttack true;
_grp setCombatMode "YELLOW";
