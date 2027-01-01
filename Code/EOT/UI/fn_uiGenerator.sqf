/* What a running generator sounds and looks like. Each machine makes it for itself, and EOT_fnc_hideHub deletes
   it together with the lamps. Client only. */

// Grey puffs out of a running engine
EOT_fnc_showExhaust = {
	params ["_generator"];
	private _exhaust = "#particlesource" createVehicleLocal (getPosATL _generator);
	_exhaust setParticleParams [
		["\A3\data_f\ParticleEffects\Universal\Universal", 16, 7, 48, 1], "", "Billboard", 1, 3,
		[0, 0, 0], [0, 0, 0.7], 0, 1.27, 1, 0.1, [0.15, 0.5, 1],
		[[0.3, 0.3, 0.3, 0.35], [0.4, 0.4, 0.4, 0.15], [0.5, 0.5, 0.5, 0]], [1], 0.5, 0.1, "", "", ""
	];
	_exhaust setDropInterval 0.25;
	_exhaust attachTo [_generator, [0.3, 0, 0.5]];
	_exhaust
};

// Returns what has to be deleted when it stops
EOT_fnc_showEngine = {
	params ["_generator"];
	[
		createSoundSourceLocal ["EOT_GeneratorHum", _generator, [], 0],
		[_generator] call EOT_fnc_showExhaust
	]
};
