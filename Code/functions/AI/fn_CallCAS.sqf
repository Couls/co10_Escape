/* A jet of a headquarters attacks a position, using the game's own air strike module. */
params ["_headquarters", "_position"];

private _jetTypes = [_headquarters, a3e_arr_CASplane] call DUO_fnc_ownVehicleTypes;

private _strike = (createGroup sideLogic) createUnit ["Logic", _position, [], 0, "NONE"];
_strike setDir (random 360);
_strike setVariable ["vehicle", selectRandom _jetTypes];
_strike setVariable ["type", selectRandom [0, 0, 1, 2, 3, 3, 3, 3, 3]];

[_position, _headquarters get "sides"] call A3E_fnc_fleeFromStrike;
[_strike] spawn {
	params ["_strike"];
	[_strike, nil, true] call BIS_fnc_moduleCAS;
	deleteVehicle _strike;
};
