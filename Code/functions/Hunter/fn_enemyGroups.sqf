/* Infantry groups of the given sides that a headquarters may use. */
params [["_sides", DUO_enemySides]];

allGroups select {
	(side _x) in _sides
	&& {!(_x getVariable ["DUO_exempt", false])}
	&& {(units _x) findIf {alive _x} >= 0}
	&& {isNull objectParent leader _x}
}
