/* Allied pickup: a call from a terminal or a long-range radio, a choice between two landing zones, the
   wait for the vehicles, and a second try somewhere else when the first one fails. The vehicles
   themselves are those of A3E_fnc_RunExtraction. */

// --- Server ---
EOT_fnc_setTerminal = {
	params ["_terminal", "_isUsable"];
	if (isNull _terminal) exitWith {};
	_terminal setVariable ["A3E_isTerminal", _isUsable, true];
	_terminal setVariable ["A3E_Terminal_Hacked", !_isUsable, true];
	private _colour = ["red", "green"] select _isUsable;
	[_terminal, _colour, _colour, _colour] remoteExec ["BIS_fnc_dataTerminalColor", 0];
};

EOT_fnc_refreshTerminal = {
	params ["_mast"];
	private _terminal = _mast get "terminal";
	if (isNull _terminal) exitWith {
		false
	};
	private _supply = _mast get "supply";
	if (count _supply > 0) then {
		[_supply] call EOT_fnc_updatePower;
	};
	private _intact = (_mast get "isIntact") && {alive (_mast get "object")};
	private _online = [_intact, _mast get "terminalUsed", _supply] call EOT_fnc_terminalOnline;
	if (_online != (_terminal getVariable ["A3E_isTerminal", false])) then {
		[_terminal, _online] call EOT_fnc_setTerminal;
	};
	_online
};

EOT_fnc_reopenTerminals = {
	{
		_x set ["terminalUsed", false];
		[_x] call EOT_fnc_refreshTerminal;
	} forEach (EOT_radio get "masts");
};

EOT_fnc_isRelayInReach = {
	params ["_position"];
	(EOT_radio get "masts") findIf {
		(_x get "isIntact") && {((_x get "position") distance2D _position) < EOT_relayRange}
	} >= 0
};

EOT_fnc_pickupConnection = {
	params ["_player"];
	private _terminalIndex = (EOT_radio get "masts") findIf {
		!isNull (_x get "terminal") && {((_x get "terminal") distance _player) < 6} && {[_x] call EOT_fnc_refreshTerminal}
	};
	private _hasConnection = _terminalIndex >= 0 || {[_player] call EOT_fnc_hasLongRangeRadio && {[getPosATL _player] call EOT_fnc_isRelayInReach}};
	[_hasConnection, _terminalIndex]
};

// Somebody starts to call. That is traffic like any other, and the enemy acts once it is through
EOT_fnc_requestCallStart = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "callStart", 10] call EOT_fnc_acceptRequest) exitWith {};
	if !(([_player] call EOT_fnc_pickupConnection) # 0) exitWith {};
	private _position = [getPosATL _player] call EOT_fnc_quantizePosition;
	private _text = format ["Unknown station on our relay, %1. Check it.", [_position] call EOT_fnc_describePlace];
	["OPS", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["position", _position],
		["onSent", {
			params ["_transmission"];
			["SIGHTING", _transmission get "position", 0, 100, 600] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};

// The call is complete: two landing zones to choose from, never the one that has just failed
EOT_fnc_requestPickup = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "pickup", 5] call EOT_fnc_acceptRequest) exitWith {};
	private _pickup = EOT_ops get "pickup";
	private _position = getPosATL _player;
	([_player] call EOT_fnc_pickupConnection) params ["_hasConnection", "_terminalIndex"];
	private _problem = switch (true) do {
		case (!_hasConnection): {"No connection. Check the terminal's generator or move closer to a working mast."};
		case ((_pickup get "state") != "IDLE"): {"A pickup is already being arranged."};
		case (time < (_pickup get "cooldownUntil")): {"Nobody can come yet. Try again in a few minutes, from another place."};
		default {""};
	};
	if (_problem != "") exitWith {
		[_player, _problem] call EOT_fnc_informPlayer;
	};
	if (_terminalIndex >= 0) then {
		private _mast = (EOT_radio get "masts") # _terminalIndex;
		_mast set ["terminalUsed", true];
		[_mast] call EOT_fnc_refreshTerminal;
	};

	[_position] call EOT_fnc_offerPickup;
};

// The resistance arranges the call in person. Both routes share one team pickup and its cooldown.
EOT_fnc_offerPickup = {
	params ["_position"];
	private _pickup = EOT_ops get "pickup";
	if ((_pickup get "state") != "IDLE" || {time < (_pickup get "cooldownUntil")}) exitWith {};
	private _offer = [_position, _pickup get "zone"] call EOT_fnc_chooseZones;
	_pickup set ["state", "OFFERED"];
	_pickup set ["offer", _offer];
	_pickup set ["callPosition", _position];
	private _choices = _offer apply {
		private _zonePosition = getMarkerPos format ["A3E_ExtractionPos%1", _x];
		[_x, format ["%1, %2 km away", [_zonePosition] call EOT_fnc_describePlace, ((_zonePosition distance2D _position) / 1000) toFixed 1]]
	};
	{
		[_x, "EOT_fnc_showZones", [_choices]] call EOT_fnc_sendToPlayer;
	} forEach (call A3E_fnc_GetPlayers);
	[_offer] spawn {
		params ["_offer"];
		sleep 90;
		[_offer # 0] call EOT_fnc_confirmZone;
	};
};

// The closest usable zone and one that is further away
EOT_fnc_chooseZones = {
	params ["_position", "_excludedZone"];
	private _numbers = [];
	for "_number" from 1 to 30 do {
		private _marker = format ["A3E_ExtractionPos%1", _number];
		if (getMarkerColor _marker != "" || {(getMarkerPos _marker) isNotEqualTo [0, 0, 0]}) then {
			_numbers pushBack _number;
		};
	};
	_numbers = _numbers - [_excludedZone];
	_numbers = [_numbers, [], {(getMarkerPos format ["A3E_ExtractionPos%1", _x]) distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	[_numbers # 0, selectRandom (_numbers select [1, 4])]
};

EOT_fnc_requestZone = {
	params [["_player", objNull, [objNull]], ["_number", -1, [0]]];
	if !([_player, "zone"] call EOT_fnc_acceptRequest) exitWith {};
	[_number] call EOT_fnc_confirmZone;
};

EOT_fnc_confirmZone = {
	params ["_number"];
	private _pickup = EOT_ops get "pickup";
	if ((_pickup get "state") != "OFFERED" || {!(_number in (_pickup get "offer"))}) exitWith {};
	_pickup set ["state", "CHOSEN"];
	_pickup set ["zone", _number];
	{
		[_x, "EOT_fnc_showZones", [[]]] call EOT_fnc_sendToPlayer;
	} forEach (call A3E_fnc_GetPlayers);
	[_pickup get "callPosition", _number] spawn A3E_fnc_SelectExtractionZone;
};

// The smoke is out. Instead of appearing at once, the vehicles need a few minutes
EOT_fnc_startPickup = {
	params ["_markerNumber", "_type"];
	private _pickup = EOT_ops get "pickup";
	private _delay = EOT_pickupDelay call EOT_fnc_randomBetween;
	_pickup set ["state", "INBOUND"];
	_pickup set ["zone", _markerNumber];
	_pickup set ["etaAt", time + _delay];
	_pickup set ["boardingSince", -1];
	_pickup set ["attempts", (_pickup get "attempts") + 1];
	private _text = format ["We see you. About %1 minutes. Hold the landing zone.", round (_delay / 60)];
	[[A3E_VAR_Side_Blufor, "HQ"], _text] remoteExec ["sideChat", 0];
	[_markerNumber, _type, _delay] spawn {
		params ["_markerNumber", "_type", "_delay"];
		sleep _delay;
		(EOT_ops get "pickup") set ["state", "ARRIVED"];
		[_markerNumber, _type] spawn A3E_fnc_RunExtraction;
	};
};

/* The vehicles leave once everybody close by is on board, or a minute after the first one. Prisoners and
   people on the other side of the map do not keep them waiting. */
EOT_fnc_isPickupReady = {
	params ["_vehicles", "_position"];
	private _pickup = EOT_ops get "pickup";
	private _players = call A3E_fnc_GetPlayers;
	if (_players findIf {(objectParent _x) in _vehicles} < 0) exitWith {
		_pickup set ["boardingSince", -1];
		false
	};
	if ((_pickup get "boardingSince") < 0) then {
		_pickup set ["boardingSince", time];
	};
	private _isSomebodyComing = _players findIf {
		!((objectParent _x) in _vehicles) && {(_x distance2D _position) < 300} && {(_x getVariable ["EOT_custody", ""]) == ""}
	} >= 0;
	!_isSomebodyComing || {time > (_pickup get "boardingSince") + EOT_boardingTime}
};

// Who is on board has made it. The others are still in the game and can call again
EOT_fnc_departPickup = {
	params ["_vehicles"];
	{
		if ((objectParent _x) in _vehicles) then {
			[_x] call EOT_fnc_markEscaped;
		};
	} forEach (call A3E_fnc_GetPlayers);
	(EOT_ops get "pickup") set ["state", "IDLE"];
	call EOT_fnc_reopenTerminals;
};

EOT_fnc_losePickup = {
	private _pickup = EOT_ops get "pickup";
	_pickup set ["state", "IDLE"];
	_pickup set ["cooldownUntil", time + (EOT_pickupCooldown call EOT_fnc_randomBetween)];
	call EOT_fnc_reopenTerminals;
	["ALLIED", "Radio", "landing zone", "The pickup failed. In a few minutes we can ask for another one, at a different place.", "observed"] call EOT_fnc_addLead;
};

// --- Works on every machine ---
EOT_fnc_hasLongRangeRadio = {
	params ["_player"];
	private _hasBackpackRadio = "radiobag" in toLowerANSI backpack _player;
	_hasBackpackRadio || {[_player] call EOT_fnc_hasVehicleRadio}
};

// --- Client ---
EOT_fnc_showZones = {
	params ["_choices"];
	EOT_zoneChoices = _choices;
	if (_choices isNotEqualTo []) then {
		["We are through. Choose the landing zone in the radio window: Ctrl+Shift+O, or the action menu."] call EOT_fnc_inform;
	};
};
