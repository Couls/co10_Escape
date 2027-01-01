/* The side of a new enemy group. Most are local soldiers. In the war-torn mode both armies are about
   as strong, so the side with fewer of the given groups gets the next one. */
params [["_existingGroups", []]];

if (!DUO_isWarTorn) exitWith {
	selectRandom [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind, A3E_VAR_Side_Ind, A3E_VAR_Side_Ind]
};
private _countGroups = {
	params ["_side"];
	{
		side _x == _side
	} count _existingGroups
};
private _fewestGroups = selectMin (DUO_enemySides apply {
	[_x] call _countGroups
});
selectRandom (DUO_enemySides select {
	([_x] call _countGroups) == _fewestGroups
})
