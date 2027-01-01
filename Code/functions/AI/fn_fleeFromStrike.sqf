/* Squads of the given sides run from a place that their own mortars or jets are about to hit. */
params ["_strikePosition", "_sides"];

{
	private _leader = leader _x;
	if ((side _x) in _sides && {!isNull _leader} && {(_leader distance2D _strikePosition) < a3e_var_artillery_fleeingDistance}) then {
		private _refuge = _leader getPos [2 * a3e_var_artillery_fleeingDistance, _strikePosition getDir _leader];
		[_x, _refuge] call A3E_fnc_Flee;
	};
} forEach allGroups;
