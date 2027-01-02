/* A headquarters sends one type of support to its latest sighting. */
params ["_headquarters", "_type", ["_isAnnounced", false]];

// Escape 2.0: the call goes over the radio first, and comes back here when it is through
if (EOT_isActive && {!_isAnnounced}) exitWith {
	[_headquarters, _type] call EOT_fnc_announceSupport;
};
private _sighting = [_headquarters] call DUO_fnc_findLatestSighting;
if (count _sighting == 0) exitWith {
	_headquarters set ["nextSupport", time + 30];
};
private _chooseOwn = {
	params ["_types"];
	selectRandom ([_headquarters, _types] call DUO_fnc_ownVehicleTypes)
};
private _wasSent = switch (_type) do {
	case "PATROL": {
		[_headquarters, _sighting] call EOT_fnc_sendPatrol
	};
	case "DRONE": {
		[_headquarters, _type, [a3e_arr_searchdrone] call _chooseOwn, _sighting] call DUO_fnc_sendSearchAircraft
	};
	case "TRUCK": {
		private _truckTypes = a3e_arr_Escape_ReinforcementTruck_vehicleClasses;
		if (((_headquarters get "sides") # 0) == A3E_VAR_Side_Ind) then {
			_truckTypes = a3e_arr_Escape_ReinforcementTruck_vehicleClasses_Ind;
		};
		[_headquarters, _type, selectRandom _truckTypes, _sighting] call DUO_fnc_sendTruck
		|| {[_headquarters, _sighting] call DUO_fnc_sendSquadOnFoot}
	};
	case "SEARCH_HELICOPTER": {
		// Escape Duo: a missing variant in the faction pool cannot answer the call.
		private _types = ([_headquarters, a3e_arr_searchChopper] call DUO_fnc_ownVehicleTypes) select {
			isClass (configFile >> "CfgVehicles" >> _x)
		};
		_types isNotEqualTo [] && {[_headquarters, _type, selectRandom _types, _sighting] call DUO_fnc_sendSearchAircraft}
	};
	case "AIRDROP": {
		[_headquarters, [a3e_arr_O_transport_heli + a3e_arr_I_transport_heli] call _chooseOwn, _sighting] call DUO_fnc_sendAirdrop
	};
	case "ARMOUR": {
		[_headquarters, _type, [a3e_arr_Escape_MotorizedSearchGroup_vehicleClasses] call _chooseOwn, _sighting] call DUO_fnc_sendTruck
	};
	case "GUNSHIP": {
		(_headquarters get "supportAvailableAt") set [_type, time + DUO_gunshipCooldown];
		[_headquarters, _type, [a3e_arr_O_attack_heli] call _chooseOwn, _sighting] call DUO_fnc_sendSearchAircraft
	};
	default {false};
};

// Escape Duo: distinguish a request heard on the net from a real dispatch in the server log.
diag_log format ["EOT_DISPATCH|%1|%2", _type, ["UNAVAILABLE", "DEPLOYED"] select _wasSent];
if (_wasSent) then {
	_headquarters set ["nextSupport", time + DUO_supportCooldown];
} else {
	_headquarters set ["nextSupport", time + 60];
};
