/* The first mortar of a headquarters that is in range fires at a position. Returns whether one could. */
params ["_headquarters", "_position"];

private _sides = _headquarters get "sides";
private _mortarIndex = a3e_var_artillery_units findIf {
	private _shells = getArtilleryAmmo [_x];
	_shells isNotEqualTo []
	&& {alive gunner _x}
	&& {(side group gunner _x) in _sides}
	&& {_position inRangeOfArtillery [[_x], _shells # 0]}
};
if (_mortarIndex < 0) exitWith {
	false
};

[a3e_var_artillery_units # _mortarIndex, _position] spawn {
	params ["_mortar", "_position"];
	private _shell = (getArtilleryAmmo [_mortar]) # 0;
	private _spread = a3e_var_artillery_dispersion;
	for "_round" from 0 to (a3e_var_artillery_rounds * A3E_Param_Artillery) do {
		private _target = _position vectorAdd [random (2 * _spread) - _spread, random (2 * _spread) - _spread, 0];
		_target set [2, 0];
		_mortar commandArtilleryFire [_target, _shell, 1];
		sleep 3;
	};
};
[_position, _sides] call A3E_fnc_fleeFromStrike;
true
