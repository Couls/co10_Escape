/* Enemy squads run from a place that their own mortars or jets are about to hit. */
params ["_strikePosition"];

{
	private _leader = leader _x;
	private _isEnemySquad = (side _x) in [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind];
	if (_isEnemySquad && {!isNull _leader} && {(_leader distance2D _strikePosition) < a3e_var_artillery_fleeingDistance}) then {
		private _refuge = _leader getPos [2 * a3e_var_artillery_fleeingDistance, _strikePosition getDir _leader];
		[_x, _refuge] call A3E_fnc_Flee;
	};
} forEach allGroups;
