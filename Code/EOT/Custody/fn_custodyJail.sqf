/* Arrest, the way to a jailhouse, and the jailhouses themselves: fixed buildings, each with a locker that
   holds what was taken from the prisoners. Server only, except for the parts marked as client. */

EOT_jailBuildings = [
	"Land_i_Barracks_V1_F", "Land_i_Barracks_V2_F", "Land_u_Barracks_V2_F", "Land_MilOffices_V1_F",
	"Land_Cargo_House_V1_F", "Land_Cargo_House_V2_F", "Land_Cargo_House_V3_F", "Land_Cargo_HQ_V1_F",
	"Land_i_Stone_HouseBig_V1_F", "Land_i_House_Big_01_V1_F"
];

// The prison of the start, and one building in each quarter of the map
EOT_fnc_createJails = {
	EOT_jails = [];
	private _prison = [A3E_StartPos # 0, A3E_StartPos # 1, 0];
	[_prison, _prison, 0] call EOT_fnc_addJail;
	private _quarter = worldSize / 4;
	{
		private _centre = [_x # 0 * _quarter, _x # 1 * _quarter, 0];
		private _buildings = (nearestObjects [_centre, EOT_jailBuildings, _quarter]) select {
			private _building = _x;
			(_building buildingPos 1) isNotEqualTo [0, 0, 0]
			&& {EOT_jails findIf {((_x get "position") distance2D _building) < 1000} < 0}
			&& {A3E_ExclusionZones findIf {_building inArea _x} < 0}
		};
		if (_buildings isNotEqualTo []) then {
			private _building = _buildings # 0;
			private _jailIndex = [getPosATL _building, _building buildingPos 0, getDir _building] call EOT_fnc_addJail;
			[getPosATL _building, 40, A3E_VAR_Side_Ind, "JAILHOUSE"] call A3E_fnc_initLocationZone;
			diag_log format ["Escape 2.0: jailhouse %1 at %2.", _jailIndex, getPosATL _building];
		};
	} forEach [[1, 1], [3, 1], [1, 3], [3, 3]];
};

EOT_fnc_addJail = {
	params ["_position", "_cell", "_direction"];
	private _lockerPosition = (_position getPos [14, _direction]) findEmptyPosition [0, 25, "Box_NATO_Equip_F"];
	if (_lockerPosition isEqualTo []) then {
		_lockerPosition = _position getPos [14, _direction];
	};
	private _locker = createVehicle ["Box_NATO_Equip_F", _lockerPosition, [], 0, "NONE"];
	_locker allowDamage false;
	clearWeaponCargoGlobal _locker;
	clearMagazineCargoGlobal _locker;
	clearItemCargoGlobal _locker;
	clearBackpackCargoGlobal _locker;
	private _jail = createHashMapFromArray [
		["position", _position],
		["cell", _cell],
		["locker", _locker],
		["evidence", []]
	];
	[_locker, "LOCKER", "Envelopes", createHashMapFromArray [["jail", _jail]]] call EOT_fnc_addService;
	EOT_jails pushBack _jail
};

EOT_fnc_findJail = {
	params ["_position"];
	private _sortedJails = [EOT_jails, [], {(_x get "position") distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	_sortedJails # 0
};

// The jailhouse whose grounds this is, or an empty map
EOT_fnc_jailNear = {
	params ["_position"];
	private _jail = [_position] call EOT_fnc_findJail;
	[createHashMap, _jail] select (((_jail get "position") distance2D _position) < EOT_footEscortDistance)
};

EOT_fnc_arrest = {
	params ["_player", "_guard", "_reason"];
	private _state = [_player] call EOT_fnc_playerState;
	if (count (_state get "custody") == 0) then {
		_state set ["custody", createHashMapFromArray [["startedAt", time], ["separatedSince", -1], ["downSince", -1], ["loosened", 0], ["isWorking", false]]];
	};
	private _custody = _state get "custody";
	private _jail = [getPosATL _player] call EOT_fnc_findJail;
	_custody set ["guard", _guard];
	_custody set ["jail", _jail];
	_custody set ["phase", "ESCORT"];
	_custody set ["reason", _reason];
	_custody set ["look", [_player] call EOT_fnc_readLook];
	_state set ["isSurrendering", false];
	_state set ["isSlipping", false];
	_player setVariable ["EOT_custody", "ESCORT", true];
	[_player, _guard] call EOT_fnc_pullOut;
	[_player, _guard, format ["You are under arrest. This one %1.", _reason], true] call EOT_fnc_sayToPlayer;
	[_guard, _player, "arrested you"] call EOT_fnc_promoteWitness;
	([_player, _custody, _jail] call EOT_fnc_startManifest) params ["_container", "_envelopes"];
	[_player, _guard, _container] call EOT_fnc_confiscate;
	[_player, _envelopes] call EOT_fnc_seizePapers;
	[_player, "EOT_fnc_setCuffed", [true]] call EOT_fnc_sendToPlayer;
	[_player, _guard, _custody] spawn EOT_fnc_escortPrisoner;
};

EOT_fnc_courierEvidence = {
	params ["_hasLetter", "_channels", "_activeChannel"];
	private _isCurrent = _activeChannel in _channels;
	[_hasLetter || {_isCurrent}, _isCurrent]
};

// Everything goes into the locker. A radio also gives its channel away, if the guard gets that through
EOT_fnc_confiscate = {
	params ["_player", "_guard", "_locker"];
	private _hadRadio = "ItemRadio" in assignedItems _player;
	{
		_locker addWeaponWithAttachmentsCargoGlobal [_x, 1];
	} forEach (weaponsItems _player);
	{
		_x params ["_magazine", "_ammunition"];
		_locker addMagazineAmmoCargo [_magazine, 1, _ammunition];
	} forEach (magazinesAmmo _player);
	{
		_locker addItemCargoGlobal [_x, 1];
	} forEach (items _player + (assignedItems _player - weapons _player) + ([vest _player, headgear _player] - [""]));
	if (backpack _player != "") then {
		_locker addBackpackCargoGlobal [backpack _player, 1];
	};
	[_player, "EOT_fnc_loseGear", []] call EOT_fnc_sendToPlayer;

	private _papers = [_player] call EOT_fnc_pouchOf;
	private _hasLetter = _papers findIf {(_x get "kind") == "INTRO"} >= 0;
	private _channels = (_papers select {(_x get "kind") == "CODEBOOK"}) apply {_x get "channel"};
	if (_hadRadio) then {
		private _channel = ([_player] call EOT_fnc_prepareReceiver) get "channel";
		[_locker, [_channel] - [-1]] call EOT_fnc_storeChannels;
		_channels pushBack _channel;
	};
	private _active = call EOT_fnc_armyChannel;
	([_hasLetter, _channels, _active] call EOT_fnc_courierEvidence) params ["_isCourier", "_isCurrent"];
	if (!_isCourier || {isNull _guard}) exitWith {};
	private _text = ["We seized a letter of introduction from a prisoner.", "A prisoner had our current radio channel."] select _isCurrent;
	["LOCAL", _guard, _text, createHashMapFromArray [
		["position", [getPosATL _guard] call EOT_fnc_quantizePosition],
		["seizedChannel", [-1, _active] select _isCurrent],
		["onSent", {
			params ["_transmission"];
			["contactHeat", _transmission] call EOT_fnc_adaptDistrict;
			if ((_transmission get "seizedChannel") == (call EOT_fnc_armyChannel)) then {
				[true] call EOT_fnc_requestShift;
			};
		}]
	]] call EOT_fnc_transmit;
};

// Client
EOT_fnc_loseGear = {
	removeAllWeapons player;
	removeAllItems player;
	removeAllAssignedItems player;
	removeVest player;
	removeHeadgear player;
	removeBackpack player;
};

// --- Rule without side effects ---
// A prisoner who is ahead of his guard on the way to the cell does what he was told
EOT_fnc_hasLeftEscort = {
	params ["_guardDistance", "_cellDistance", "_closestDistance"];
	_guardDistance > 25 && {_cellDistance > _closestDistance + 15}
};

EOT_fnc_isStillEscorted = {
	params ["_player", "_custody"];
	private _currentCustody = ([_player] call EOT_fnc_playerState) get "custody";
	(_custody get "phase") in ["ESCORT", "RIDE"] && {(_currentCustody getOrDefault ["startedAt", -1]) == (_custody get "startedAt")}
};

// With a free teammate near, the whole way happens in the world, so that he can cut it off
EOT_fnc_mayCutShort = {
	params ["_player"];
	!([_player, EOT_interceptDistance] call EOT_fnc_isTeammateNear)
};

/* A short way is walked, the prisoner ahead and the guard behind him. For a long one a vehicle comes.
   When nobody could stop it, the rest is cut short. Running away on the walk counts as bolting. */
EOT_fnc_escortPrisoner = {
	params ["_player", "_guard", "_custody"];
	private _jail = _custody get "jail";
	private _cell = _jail get "cell";
	// Time to read why he was arrested
	sleep 4;
	if !([_player, _custody] call EOT_fnc_isStillEscorted) exitWith {};
	private _outcome = "ARRIVED";
	if ((_player distance (_jail get "position")) > EOT_footEscortDistance) then {
		_outcome = [_player, _guard, _custody] call EOT_fnc_ridePrisoner;
	};
	if !([_player, _custody] call EOT_fnc_isStillEscorted) exitWith {};
	if (_outcome != "STOPPED") then {
		[_custody] call EOT_fnc_unloadManifest;
	};
	private _hasBolted = false;
	if (_outcome == "ARRIVED") then {
		_custody set ["phase", "ESCORT"];
		_player setVariable ["EOT_custody", "ESCORT", true];
		_hasBolted = [_player, _guard, _custody] call EOT_fnc_walkPrisoner;
	};
	if !([_player, _custody] call EOT_fnc_isStillEscorted) exitWith {};
	if (_outcome == "STOPPED" || {!alive _guard}) exitWith {
		// Cuffed by the roadside: from here on it is the same as in a cell, with whoever is left to watch
		_custody set ["phase", "JAILED"];
		_player setVariable ["EOT_custody", "JAILED", true];
	};
	if (_hasBolted) exitWith {
		[_player] call EOT_fnc_endCustody;
		[_player, _guard] call EOT_fnc_startRunner;
	};

	if ((_player distance _cell) > 6) then {
		[_player, "EOT_fnc_playCut", ["Some time later, at the jailhouse"]] call EOT_fnc_sendToPlayer;
		sleep 2;
		[_player, _cell] remoteExec ["setPosATL", _player];
		_guard setPosATL (_cell getPos [3, random 360]);
	};
	_custody set ["phase", "JAILED"];
	_custody set ["jailedAt", time];
	_player setVariable ["EOT_custody", "JAILED", true];
	[_player, "Your things are in the locker outside. Work on the cuffs when nobody looks."] call EOT_fnc_informPlayer;
};

// Returns true when the prisoner has run away
EOT_fnc_walkPrisoner = {
	params ["_player", "_guard", "_custody"];
	private _cell = (_custody get "jail") get "cell";
	private _sayDirection = {
		params ["_format"];
		[_player, _guard, format [_format, [_player getDir _cell] call EOT_fnc_directionName, 10 * ceil ((_player distance2D _cell) / 10)]] call EOT_fnc_sayToPlayer;
	};
	["Walk ahead of me, to the %1. It's %2 metres. No tricks."] call _sayDirection;
	private _hasBolted = false;
	private _isSkipped = false;
	private _closestDistance = _player distance _cell;
	private _progressAt = time;
	private _remindAt = time + EOT_escortReminder;
	while {[_player, _custody] call EOT_fnc_isStillEscorted && {alive _guard} && {!_isSkipped} && {(_player distance _cell) > 6} && {!_hasBolted}} do {
		[_guard, _player getPos [3, _cell getDir _player]] remoteExec ["doMove", _guard];
		sleep 2;
		private _distance = _player distance _cell;
		if (_distance < _closestDistance - 1) then {
			_closestDistance = _distance;
			_progressAt = time;
			_remindAt = time + EOT_escortReminder;
		};
		if (time > _remindAt) then {
			_remindAt = time + EOT_escortReminder;
			["Keep walking! To the %1, %2 metres."] call _sayDirection;
		};
		// At the building itself the last steps are skipped in any case, because the way in can be hard to find
		_isSkipped = time > _progressAt + EOT_escortPatience && {_distance < 25 || {[_player] call EOT_fnc_mayCutShort}};
		_hasBolted = [_player distance _guard, _distance, _closestDistance] call EOT_fnc_hasLeftEscort && {!([_player] call EOT_fnc_isDown)};
	};
	_hasBolted
};

// Without this the game offers a prisoner the seats of the driver and the gunner
EOT_fnc_lockControls = {
	params ["_vehicle", "_isLocked"];
	[_vehicle, _isLocked] remoteExec ["lockDriver", 0];
	{
		[_vehicle, [_x, _isLocked]] remoteExec ["lockTurret", 0];
	} forEach (allTurrets [_vehicle, false]);
};

/* Returns ARRIVED near the jailhouse, STOPPED when somebody stopped the vehicle, or SKIPPED when nobody was
   near enough to do that. */
EOT_fnc_ridePrisoner = {
	params ["_player", "_guard", "_custody"];
	_custody set ["phase", "RIDE"];
	_player setVariable ["EOT_custody", "RIDE", true];
	private _jailPosition = (_custody get "jail") get "position";
	private _road = [getPosATL _player, 250] call EOT_fnc_findRoad;
	if (_road isEqualTo []) exitWith {
		["ARRIVED", "SKIPPED"] select ([_player] call EOT_fnc_mayCutShort)
	};
	_road params ["_roadPosition", "_roadDirection"];
	[_player, _guard, "Control, send a car for a prisoner."] call EOT_fnc_sayToPlayer;
	sleep 5;
	private _vehicle = createVehicle [selectRandom a3e_arr_Escape_ReinforcementTruck_vehicleClasses_Ind, _roadPosition, [], 0, "NONE"];
	_vehicle setDir _roadDirection;
	[_custody, _vehicle] call EOT_fnc_loadManifest;
	private _group = createGroup [side group _guard, true];
	_group setVariable ["DUO_exempt", true];
	private _driver = _group createUnit [selectRandom a3e_arr_Escape_InfantryTypes_Ind, _roadPosition, [], 5, "NONE"];
	[_driver] call DUO_fnc_setSoldierSkill;
	_driver moveInDriver _vehicle;
	[_vehicle, true] call EOT_fnc_lockControls;
	[_player, _vehicle] remoteExec ["moveInCargo", _player];
	[_guard, _vehicle] remoteExec ["moveInCargo", _guard];
	sleep 1;
	_group setBehaviour "CARELESS";
	private _place = [[_jailPosition] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	["LOCAL", _guard, format ["We have a prisoner on board. Driving to the jailhouse %1.", _place]] call EOT_fnc_transmit;

	private _outcome = [_player, _custody, _vehicle, _driver, _jailPosition] call EOT_fnc_watchRide;
	if (_outcome != "SKIPPED") exitWith {
		// Whoever stopped it may take it
		[_vehicle, false] call EOT_fnc_lockControls;
		if (_outcome == "STOPPED") then {
			[_guard, getPosATL _vehicle, _jailPosition] spawn EOT_fnc_reportLostTransport;
		};
		[_player] remoteExec ["moveOut", _player];
		[_guard] remoteExec ["moveOut", _guard];
		_group setBehaviour "AWARE";
		_group setVariable ["DUO_exempt", false];
		_outcome
	};
	[_player, "EOT_fnc_playCut", ["Some time later, at the jailhouse"]] call EOT_fnc_sendToPlayer;
	sleep 2;
	[_player] remoteExec ["moveOut", _player];
	moveOut _guard;
	sleep 0.5;
	// Before the vehicle goes, or the things would go with it
	[_custody] call EOT_fnc_unloadManifest;
	deleteVehicle _driver;
	deleteVehicle _vehicle;
	private _cell = (_custody get "jail") get "cell";
	[_player, _cell] remoteExec ["setPosATL", _player];
	_guard setPosATL (_cell getPos [3, random 360]);
	sleep 1;
	_outcome
};

// Drives until something happens
EOT_fnc_watchRide = {
	params ["_player", "_custody", "_vehicle", "_driver", "_jailPosition"];
	private _road = [_jailPosition, 250] call EOT_fnc_findRoad;
	private _destination = _road param [0, _jailPosition];
	_driver doMove _destination;
	private _startedAt = time;
	private _orderedAt = time;
	private _movedAt = time;
	private _outcome = "";
	while {_outcome == ""} do {
		sleep 1;
		if (speed _vehicle > 3) then {
			_movedAt = time;
		};
		// He does not always start again by himself after somebody stood in his way
		if (time > (_movedAt max _orderedAt) + 10) then {
			_driver doMove _destination;
			_orderedAt = time;
		};
		// The prisoner's own machine puts him into the vehicle, which takes a moment
		private _isPrisonerGone = !(_player in _vehicle) && {time > _startedAt + 5};
		private _isStopped = !alive _driver || {!canMove _vehicle} || {_isPrisonerGone} || {time > _movedAt + EOT_breakdownTime};
		private _isThere = (_vehicle distance2D _jailPosition) < EOT_arrivalDistance || {(_vehicle distance2D _destination) < 20};
		_outcome = switch (true) do {
			case (_isStopped || {!([_player, _custody] call EOT_fnc_isStillEscorted)}): {"STOPPED"};
			case (_isThere): {"ARRIVED"};
			case (time > _startedAt + EOT_departureTime && {[_player] call EOT_fnc_mayCutShort}): {"SKIPPED"};
			default {""};
		};
	};
	_outcome
};

// Client
EOT_fnc_playCut = {
	params ["_text"];
	titleText [_text, "BLACK OUT", 1.5];
	sleep 4;
	titleText ["", "BLACK IN", 2];
};
