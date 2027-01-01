/* Enemy infantry groups the commander may use. */
allGroups select {
	(side _x) in DUO_enemySides
	&& {!(_x getVariable ["DUO_exempt", false])}
	&& {(units _x) findIf {alive _x} >= 0}
	&& {isNull objectParent leader _x}
}
