/* The infantry of an enemy side. */
params ["_side"];

if (_side == A3E_VAR_Side_Ind) then {
	a3e_arr_Escape_InfantryTypes_Ind
} else {
	a3e_arr_Escape_InfantryTypes
}
