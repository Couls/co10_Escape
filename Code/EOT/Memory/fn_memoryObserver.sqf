/* What guards notice about players, once a second. Everything starts with an eyewitness here. Others only
   learn of it at the same post, or when somebody gets a report through by radio. Server only. */

// Living enemies near a position or person, closest first
EOT_fnc_findGuards = {
	params ["_centre", "_radius"];
	private _guards = (_centre nearEntities ["CAManBase", _radius]) select {
		(side group _x) in DUO_enemySides && {alive _x} && {lifeState _x != "INCAPACITATED"} && {!isPlayer _x}
	};
	[_guards, [], {_x distance _centre}, "ASCEND"] call BIS_fnc_sortBy
};

EOT_fnc_hasSightline = {
	params ["_observer", "_target"];
	private _lookedAt = aimPos _target;
	if (_target isKindOf "CAManBase") then {
		_lookedAt = eyePos _target;
	};
	([vehicle _observer, "VIEW", vehicle _target] checkVisibility [eyePos _observer, _lookedAt]) > 0.2
};

// Guards look ahead, and not as far at night. Somebody right behind them is heard
EOT_fnc_canSee = {
	params ["_guard", "_target"];
	private _distance = _guard distance _target;
	private _sight = EOT_guardSight;
	if (sunOrMoon < 0.4) then {
		_sight = _sight * 0.4;
	};
	private _angle = _guard getRelDir _target;
	private _isInView = _angle < 70 || {_angle > 290} || {_distance < 4};
	_distance < _sight && {_isInView} && {[_guard, _target] call EOT_fnc_hasSightline}
};

EOT_fnc_observePlayers = {
	if (isNil "A3E_EscapeHasStarted") exitWith {};
	{
		private _isFree = (_x getVariable ["EOT_custody", ""]) == "" && {!([_x] call EOT_fnc_isDown)};
		if (_isFree) then {
			[_x] call EOT_fnc_observePlayer;
		} else {
			// What guards or a respawn do to his clothes is no disguise
			([_x] call EOT_fnc_playerState) set ["look", [_x] call EOT_fnc_readLook];
		};
	} forEach (call A3E_fnc_GetPlayers);
};

EOT_fnc_observePlayer = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	private _look = [_player] call EOT_fnc_readLook;
	private _guards = ([_player, EOT_guardSight] call EOT_fnc_findGuards) select [0, 8];
	private _witnesses = _guards select {
		[_x, _player] call EOT_fnc_canSee
	};
	[_player, _state, _witnesses] call EOT_fnc_watchVehicle;
	{
		[_x, _player, _state, _look] call EOT_fnc_linkOutfits;
	} forEach _witnesses;
	[_player, _state, _look, _witnesses] call EOT_fnc_watchClothes;

	private _vehicle = objectParent _player;
	private _isInMilitaryVehicle = !isNull _vehicle && {(getNumber (configOf _vehicle >> "side")) in [0, 1, 2]};
	private _looksHarmless = [_player] call EOT_fnc_isDisguised && {!_isInMilitaryVehicle};
	private _isHostile = !_looksHarmless
		|| {time < (_state get "hostileUntil")}
		|| {[_player, _state get "id", _witnesses] call EOT_fnc_isMissedInPrison};
	// Somebody who has slipped out of a cell is missed once a guard sees him
	if (_state getOrDefault ["isSlipping", false]) then {
		if (_witnesses isEqualTo []) then {
			_isHostile = false;
		} else {
			_state set ["isSlipping", false];
			[_state get "slippedFrom", _look] call EOT_fnc_reportBreakout;
		};
	};
	if (_isHostile) then {
		if (_witnesses isNotEqualTo []) then {
			_state set ["hostileUntil", time + EOT_hostileTime];
			{
				[[_x] call EOT_fnc_postOf, _look] call EOT_fnc_tellPost;
			} forEach _witnesses;
		};
		_state set ["suspicion", 0];
	} else {
		[_player, _state, _look, _witnesses] call EOT_fnc_judgeDisguise;
	};
	// Somebody with raised hands is not shot at either
	private _isCovered = !_isHostile || {_state get "isSurrendering"};
	if ((_player getVariable ["EOT_isCovered", false]) isNotEqualTo _isCovered) then {
		_player setVariable ["EOT_isCovered", _isCovered, true];
	};
};

// The same guard sees somebody change clothes: for him the new outfit is as bad as the old one
EOT_fnc_linkOutfits = {
	params ["_guard", "_player", "_state", "_look"];
	private _lastLooks = _guard getVariable "EOT_lastLooks";
	if (isNil "_lastLooks") then {
		_lastLooks = createHashMap;
		_guard setVariable ["EOT_lastLooks", _lastLooks];
	};
	private _playerId = _state get "id";
	(_lastLooks getOrDefault [_playerId, [_look, -1e6]]) params ["_previousLook", "_previousTime"];
	_lastLooks set [_playerId, [_look, time]];

	private _hasChangedInView = (time - _previousTime) < 4 && {_previousLook isNotEqualTo _look};
	if (!_hasChangedInView) exitWith {};
	private _postId = [_guard] call EOT_fnc_postOf;
	[_postId, _look] call EOT_fnc_tellPost;
	[_guard, _player, "saw you change clothes"] call EOT_fnc_promoteWitness;
	["SECTOR", _guard, format ["He has changed clothes. Now look for %1.", [_player] call EOT_fnc_describePerson], createHashMapFromArray [
		["position", [getPosATL _player] call EOT_fnc_quantizePosition],
		["target", _player],
		["look", _look],
		["onSent", {
			params ["_transmission"];
			private _details = createHashMapFromArray [["look", _transmission get "look"], ["side", _transmission get "side"]];
			["SIGHTING", _transmission get "position", 0, 150, EOT_lookLifetime call EOT_fnc_randomBetween, _details] call EOT_fnc_raiseAlert;
		}]
	]] call EOT_fnc_transmit;
};

// Taking a vehicle under the eyes of a guard makes it a stolen one
EOT_fnc_watchVehicle = {
	params ["_player", "_state", "_witnesses"];
	private _vehicle = objectParent _player;
	private _vehicleKey = "";
	if (!isNull _vehicle) then {
		_vehicleKey = [_vehicle] call EOT_fnc_vehicleKey;
	};
	private _hasJustEntered = _vehicleKey != "" && {_vehicleKey != (_state get "vehicleKey")};
	_state set ["vehicleKey", _vehicleKey];
	// The set of an army vehicle holds the channels from the day it was stolen
	if (_hasJustEntered && {[_player] call EOT_fnc_hasVehicleRadio}) then {
		if (isNil {_vehicle getVariable "EOT_radioChannels"}) then {
			_vehicle setVariable ["EOT_radioChannels", [call EOT_fnc_armyChannel]];
		};
		[_player, _vehicle getVariable "EOT_radioChannels"] call EOT_fnc_learnChannels;
	};
	// Getting into a taxi or a bus is nothing to report
	if (_hasJustEntered && {_witnesses isNotEqualTo []} && {!([_player] call EOT_fnc_isRidden)}) then {
		[_witnesses # 0, _player, "stolen"] call EOT_fnc_reportVehicle;
	};
	if (_vehicleKey == "" || {_hasJustEntered} || {driver _vehicle != _player} || {abs speed _vehicle < 8} || {[_player] call EOT_fnc_isRidden}) exitWith {};
	{
		private _headquarters = [side group _x] call EOT_fnc_headquartersOf;
		if (!captive _player || {_x distance _vehicle <= EOT_plateDistance && {[_headquarters, _vehicleKey, time] call EOT_fnc_isVehicleWanted}}) exitWith {
			[_x, _player, "still fleeing"] call EOT_fnc_reportVehicle;
		};
	} forEach _witnesses;
};

EOT_fnc_reportVehicle = {
	params ["_guard", "_player", "_offence"];
	if (!alive _player || {[_player] call EOT_fnc_isDown}) exitWith {};
	private _vehicle = objectParent _player;
	if (isNull _vehicle || {!alive _guard} || {[_guard] call EOT_fnc_isSpeaking}) exitWith {};
	if (!isNull driver _vehicle && {[driver _vehicle] call EOT_fnc_isDown}) exitWith {};
	private _key = format ["EOT_vehicleReport_%1", [side group _guard] call EOT_fnc_headquartersOf];
	if (time < (_vehicle getVariable [_key, -1])) exitWith {};
	_vehicle setVariable [_key, time + EOT_vehicleReportPause];
	private _position = [getPosATL _vehicle] call EOT_fnc_quantizePosition;
	private _heading = [getDir _vehicle] call EOT_fnc_quantizeHeading;
	private _distance = _guard distance _vehicle;
	private _description = [_vehicle, _distance] call EOT_fnc_describeVehicle;
	private _text = format ["Vehicle %1 %2: %3. Heading %4.", _offence, [_position] call EOT_fnc_describePlace, _description, [_heading] call EOT_fnc_compassName];
	["SECTOR", _guard, _text, createHashMapFromArray [
		["position", _position],
		["heading", _heading],
		["vehicleKey", [_vehicle] call EOT_fnc_vehicleKey],
		["description", _description],
		["offence", _offence],
		["category", [_vehicle] call EOT_fnc_vehicleCategory],
		["isArmed", [typeOf _vehicle] call EOT_fnc_isArmedType],
		["moving", abs speed _vehicle > 35],
		["suspect", [_player] call EOT_fnc_describeSuspect],
		["onSent", {
			params ["_transmission"];
			private _lifetime = EOT_vehicleLifetime call EOT_fnc_randomBetween;
			private _vehicleKey = _transmission get "vehicleKey";
			private _position = _transmission get "position";
			private _heading = _transmission get "heading";
			private _side = _transmission get "side";
			[[_side] call EOT_fnc_headquartersOf, _vehicleKey, _transmission get "description", _transmission get "offence", _position, _heading, _lifetime, time] call EOT_fnc_rememberVehicle;
			private _details = createHashMapFromArray [["vehicleKey", _vehicleKey], ["side", _side], ["category", _transmission get "category"], ["isArmed", _transmission get "isArmed"]];
			_details set ["moving", _transmission get "moving"];
			([_side] call DUO_fnc_findHeadquarters) set ["suspect", _transmission get "suspect"];
			["VEHICLE", _position, _heading, 300, _lifetime, _details] call EOT_fnc_raiseAlert;
			if ((_transmission get "offence") == "stolen") then {
				["loudMil", _transmission] call EOT_fnc_adaptDistrict;
			};
		}]
	]] call EOT_fnc_transmit;
};

/* Headquarters has received a report. The commander gets a rounded place and an error, never a player.
   This is the only way from this memory to his squads. */
EOT_fnc_raiseAlert = {
	params ["_kind", "_position", "_heading", "_radius", "_lifetime", ["_details", createHashMap]];
	private _side = _details getOrDefault ["side", A3E_VAR_Side_Ind];
	private _headquarters = [_side] call DUO_fnc_findHeadquarters;
	_details set ["headquarters", _headquarters get "id"];
	private _alert = [_kind, _position, _heading, _radius, _lifetime, time, _details] call EOT_fnc_addAlert;
	private _source = ["BODY", "SIGHT"] select (_kind in ["SIGHTING", "RUNNER", "VEHICLE"]);
	if (_kind != "BREAKOUT") then {
		[_headquarters, _position, _radius min 150, _source] call DUO_fnc_reportContact;
	};
	if (_kind in ["RUNNER", "MISSED"]) then {
		[_alert] call EOT_fnc_sendSearch;
	};
	if (_kind == "VEHICLE") then {
		[_headquarters, _alert] call EOT_fnc_assessPatrol;
		if ((_alert getOrDefault ["category", ""]) == "AIR") then {
			_headquarters set ["airTrail", [_position, _heading, time, _alert getOrDefault ["moving", false]]];
		};
		[_alert, _headquarters] call EOT_fnc_considerPursuit;
	};
	[_position, _headquarters] call EOT_fnc_alarmAirfield;
	_alert
};

// --- Where the sighting reports of the squads come in. A3E_fnc_reportPlayer and recordSighting call these ---
// Waits until the report is through or broken off. Returns true when it got through
EOT_fnc_transmitSighting = {
	params ["_reporter", "_player"];
	private _sighting = [_reporter, _player] call EOT_fnc_sightingOf;
	private _place = [[_sighting get "position"] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["Contact %1. %2.", _place, _sighting get "suspect"];
	private _net = ["SECTOR", "LOCAL"] select (side group _reporter == civilian);
	// From cover he tells what he saw before. In the open he looks at them while he speaks
	private _options = createHashMapFromArray [
		["position", [_sighting get "position"] call EOT_fnc_quantizePosition],
		["category", ["", (_sighting get "look") call EOT_fnc_loudCategory] select (_sighting get "isFighting")],
		["onSent", {
			params ["_transmission"];
			[_transmission get "category", _transmission] call EOT_fnc_adaptDistrict;
		}]
	];
	if !(_reporter getVariable ["EOT_isInRadioCover", false]) then {
		_options set ["target", _player];
	};
	private _transmission = [_net, _reporter, _text, _options] call EOT_fnc_transmit;
	waitUntil {
		sleep 0.5;
		!((_transmission get "status") in ["WAITING", "TRANSMITTING"])
	};
	(_transmission get "status") == "SENT"
};

EOT_fnc_rememberSighting = {
	params ["_reporter", "_player", "_position", "_error"];
	private _sighting = [_reporter, _player] call EOT_fnc_sightingOf;
	_reporter setVariable ["EOT_sighting", createHashMap];
	private _heading = _sighting get "heading";
	private _details = createHashMapFromArray [
		["look", _sighting get "look"],
		["headquarters", [side group _reporter] call EOT_fnc_headquartersOf]
	];
	["SIGHTING", _position, _heading, _error, EOT_lookLifetime call EOT_fnc_randomBetween, time, _details] call EOT_fnc_addAlert;
	(DUO_headquarters # (_details get "headquarters")) set ["suspect", _sighting get "suspect"];
	private _vehicle = _sighting get "vehicle";
	if (!isNull _vehicle && {objectParent _player == _vehicle} && {[_reporter, _player] call EOT_fnc_hasSightline}) then {
		[_reporter, _player, "seen with the prisoners"] call EOT_fnc_reportVehicle;
	};
};
