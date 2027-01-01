/* A jet attacks a position, using the game's own air strike module. */
params ["_position"];

private _strike = (createGroup sideLogic) createUnit ["Logic", _position, [], 0, "NONE"];
_strike setDir (random 360);
_strike setVariable ["vehicle", selectRandom a3e_arr_CASplane];
_strike setVariable ["type", selectRandom [0, 0, 1, 2, 3, 3, 3, 3, 3]];

[_position] call A3E_fnc_fleeFromStrike;
[_strike] spawn {
	params ["_strike"];
	[_strike, nil, true] call BIS_fnc_moduleCAS;
	deleteVehicle _strike;
};
