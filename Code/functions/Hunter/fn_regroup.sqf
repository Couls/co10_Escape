/* While falling back: join the friends once we reach them, or rally when time is up. */
params ["_grp", "_fit"];
private _mate = _grp getVariable ["DUO_mate", grpNull];
private _lead = leader _grp;
if (!isNull _mate && {(units _mate) findIf {alive _x} >= 0} && {_lead distance2D leader _mate < 50}) exitWith {
	[_grp, _fit] call DUO_fnc_rally;
	_mate setVariable ["DUO_strength", (count ([_mate] call DUO_fnc_fit)) + count _fit];
	_fit joinSilent _mate;
};
if (time > ((_grp getVariable ["DUO_fallBackUntil", 0]) - 5)) then {
	_grp setVariable ["DUO_fallBackUntil", 0];
	_grp setVariable ["DUO_strength", count _fit];   // what is left is the new normal
	[_grp] call DUO_fnc_release;
};
