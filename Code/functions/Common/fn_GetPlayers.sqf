private _list =  ([] call BIS_fnc_listPlayers) select {
	alive _x && {!(_x getVariable ["EOT_escaped", false])}
};
_list;