/* Members of a group who can still fight. Unconscious soldiers count as out, with or without ACE. */
params ["_group"];
(units _group) select {
	alive _x
	&& {lifeState _x != "INCAPACITATED"}
	&& {!(_x getVariable ["ACE_isUnconscious", false])}
}
