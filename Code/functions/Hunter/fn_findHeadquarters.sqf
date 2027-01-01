/* The headquarters that a side reports to. Civilians call the army of their own country. */
params ["_side"];

private _reportingSide = _side;
if !(_side in DUO_enemySides) then {
	_reportingSide = A3E_VAR_Side_Ind;
};
private _index = DUO_headquarters findIf {
	_reportingSide in (_x get "sides")
};
DUO_headquarters # _index
