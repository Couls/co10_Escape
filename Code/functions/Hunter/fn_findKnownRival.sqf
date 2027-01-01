/* The closest soldier or vehicle on the ground of the other enemy side this group has just seen, and where.
   Returns [objNull, []] when there is none, and always outside the war-torn mode. */
params ["_group", "_leader"];

if (!DUO_isWarTorn) exitWith {
	[objNull, []]
};
private _rivalSides = DUO_enemySides - [side _group];
private _rivals = (_leader targets [true, DUO_rivalFightDistance, _rivalSides, 15]) select {
	alive _x && {!(_x isKindOf "Air")}
};
_rivals = [_rivals, [], {_leader distance2D _x}, "ASCEND"] call BIS_fnc_sortBy;
[_rivals select [0, 4], _leader, [_leader]] call DUO_fnc_findClosestSeen
