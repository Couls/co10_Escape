/* Members of a group who can still fight (ACE and vanilla unconsciousness both count as out). */
params ["_grp"];
(units _grp) select {
	alive _x
	&& {lifeState _x != "INCAPACITATED"}
	&& {!(_x getVariable ["ACE_isUnconscious", false])}
}
