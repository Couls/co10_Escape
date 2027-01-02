/* Arma's aircrews hardly ever notice people on foot, so this gives them eyes. Each look can spot a
   player who is in clear view. Distance, lying down, keeping still and darkness all help to hide. */
params ["_aircraft", "_group"];

private _viewPosition = getPosASL _aircraft vectorAdd [0, 0, -3];
private _isDark = sunOrMoon < 0.4;
private _hasSensors = unitIsUAV _aircraft;
{
	private _player = _x;
	private _distance = _aircraft distance _player;
	if (_distance < DUO_aircraftViewDistance) then {
		private _visibility = [_aircraft, "VIEW", vehicle _player] checkVisibility [_viewPosition, eyePos _player];
		private _chance = _visibility * linearConversion [100, DUO_aircraftViewDistance, _distance, DUO_spottingChance, 0, true];

		if (isNull objectParent _player) then {
			_chance = _chance * (switch (stance _player) do {
				case "PRONE": {0.25};
				case "CROUCH": {0.6};
				default {1};
			});
			if (vectorMagnitude velocity _player < 0.5) then {
				_chance = _chance * 0.5;
			};
		};
		if (_isDark && {!_hasSensors}) then {
			_chance = _chance * 0.3;
		};

		if (random 1 < _chance) then {
			_group reveal [vehicle _player, 4];
			// Escape Duo: an aircrew's own observation still has to get through on the radio.
			if (EOT_isActive && {!isNull objectParent _player} && {!unitIsUAV _aircraft}) then {
				[leader _group, _player, "spotted from the air"] call EOT_fnc_reportVehicle;
			};
		};
	};
} forEach ((call A3E_fnc_GetPlayers) select {!captive _x});
