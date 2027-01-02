/* Rules of the radio without side effects: how strong a signal is, and what is left of a message. */

// 0 to 5 bars. Full near the sender, nothing at the end of the range, two fewer where the mast is gone
EOT_fnc_signalBars = {
	params ["_distance", "_range", ["_isDegraded", false]];
	if (_distance >= _range) exitWith {
		0
	};
	private _bars = 5 - floor (5 * _distance / _range);
	if (_isDegraded) then {
		_bars = _bars - 2;
	};
	(_bars max 0) min 5
};

EOT_fnc_readability = {
	params ["_bars"];
	switch (true) do {
		case (_bars <= 0): {"NONE"};
		case (_bars <= 2): {"PARTIAL"};
		default {"CLEAR"};
	}
};

// Leaves gaps in a message. The same message always loses the same words
EOT_fnc_garble = {
	params ["_text", "_callIndex"];
	private _result = [];
	{
		if ((_forEachIndex + _callIndex) % 3 == 0) then {
			if ((_result param [(count _result) - 1, ""]) != "[...]") then {
				_result pushBack "[...]";
			};
		} else {
			_result pushBack _x;
		};
	} forEach (_text splitString " ");
	_result joinString " "
};

/* Is it worth taking this radio? Only the channel that is in use now counts. One from before the last change is
   as dead as the player's own, even if he has never heard of its channel. */
EOT_fnc_isFreshRadio = {
	params ["_radioChannels", "_knownChannels", "_armyChannel"];
	_armyChannel in _radioChannels && {!(_armyChannel in _knownChannels)}
};

// A box or evidence locker may hold both working and obsolete sets.
EOT_fnc_tuneLootedRadio = {
	params ["_tunedChannel", "_foundChannels", "_armyChannel"];
	if (_tunedChannel == _armyChannel || {_armyChannel in _foundChannels}) exitWith {
		_armyChannel
	};
	_foundChannels param [0, _tunedChannel]
};

EOT_fnc_compassName = {
	params ["_direction"];
	["N", "NE", "E", "SE", "S", "SW", "W", "NW"] select ((round (_direction / 45)) mod 8)
};

// What a listener gets: [text, where it came from, readability]
EOT_fnc_projectMessage = {
	params ["_text", "_callIndex", "_bars", "_direction", "_hasDirectionFinder"];
	private _readability = [_bars] call EOT_fnc_readability;
	switch (_readability) do {
		case "NONE": {["", "", _readability]};
		case "PARTIAL": {[[_text, _callIndex] call EOT_fnc_garble, "Unknown", _readability]};
		default {
			private _origin = "";
			if (_hasDirectionFinder) then {
				_origin = [_direction] call EOT_fnc_compassName;
			};
			[_text, _origin, _readability]
		};
	}
};

EOT_fnc_formatCall = {
	params ["_channel", "_callIndex"];
	private _number = str (_callIndex mod 100);
	if (count _number < 2) then {
		_number = "0" + _number;
	};
	format ["CH%1 · %2", _channel, _number]
};

// A net changes its channel for a good reason only, and not twice within a short time. The exception:
// the channel it has just changed to is known to the players as well
EOT_fnc_mayShift = {
	params ["_currentTime", "_lastShiftAt", "_isCompromised"];
	_isCompromised || {(_currentTime - _lastShiftAt) >= EOT_shiftCooldown}
};

EOT_fnc_isVehicleRadioUsable = {
	params ["_isAlive", "_fuel", "_isMilitary"];
	_isAlive && {_fuel > 0} && {_isMilitary}
};
