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
	EOT_jails pushBack createHashMapFromArray [
		["position", _position],
		["cell", _cell],
		["locker", _locker]
	]
};

EOT_fnc_findJail = {
	params ["_position"];
	private _sortedJails = [EOT_jails, [], {(_x get "position") distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	_sortedJails # 0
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
	_state set ["isSurrendering", false];
	_state set ["isSlipping", false];
	_player setVariable ["EOT_custody", "ESCORT", true];
	if (!isNull objectParent _player) then {
		[_player] remoteExec ["moveOut", _player];
	};
	[_player, _guard, format ["You are under arrest. This one %1.", _reason], true] call EOT_fnc_sayToPlayer;
	[_guard, _player, "arrested you"] call EOT_fnc_promoteWitness;
	[_player, _guard, _jail get "locker"] call EOT_fnc_confiscate;
	[_player, "EOT_fnc_setCuffed", [true]] call EOT_fnc_sendToPlayer;
	[_player, _guard, _custody] spawn EOT_fnc_escortPrisoner;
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

	if (!_hadRadio) exitWith {};
	private _net = [([_player] call EOT_fnc_playerState) get "channel"] call EOT_fnc_netOnChannel;
	["LOCAL", _guard, "We took a radio from a prisoner. They have been listening.", createHashMapFromArray [
		["compromisedNet", _net getOrDefault ["id", "LOCAL"]],
		["onSent", {
			params ["_transmission"];
			[_transmission get "compromisedNet", true] call EOT_fnc_requestShift;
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

/* A short way is walked, the prisoner ahead and the guard behind him. For a long one a vehicle comes,
   drives off, and the rest is cut short. Running away on the walk counts as bolting. */
EOT_fnc_escortPrisoner = {
	params ["_player", "_guard", "_custody"];
	private _jail = _custody get "jail";
	private _cell = _jail get "cell";
	private _isStillEscorted = {
		(_custody get "phase") in ["ESCORT", "RIDE"] && {((([_player] call EOT_fnc_playerState) get "custody") getOrDefault ["startedAt", -1]) == (_custody get "startedAt")}
	};
	private _hasBolted = false;
	private _wasStopped = false;
	// Time to read why he was arrested
	sleep 4;
	if !(call _isStillEscorted) exitWith {};
	if ((_player distance (_jail get "position")) <= EOT_footEscortDistance) then {
		private _sayDirection = {
			params ["_format"];
			[_player, _guard, format [_format, [_player getDir _cell] call EOT_fnc_directionName, 10 * ceil ((_player distance2D _cell) / 10)]] call EOT_fnc_sayToPlayer;
		};
		["Walk ahead of me, to the %1. It's %2 metres. No tricks."] call _sayDirection;
		private _closestDistance = _player distance _cell;
		private _progressAt = time;
		private _remindAt = time + EOT_escortReminder;
		while {call _isStillEscorted && {alive _guard} && {time < _progressAt + EOT_escortPatience} && {(_player distance _cell) > 6} && {!_hasBolted}} do {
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
			_hasBolted = [_player distance _guard, _distance, _closestDistance] call EOT_fnc_hasLeftEscort && {!([_player] call EOT_fnc_isDown)};
		};
	} else {
		_wasStopped = !([_player, _guard, _custody] call EOT_fnc_ridePrisoner);
	};
	if !(call _isStillEscorted) exitWith {};
	if (_wasStopped || {!alive _guard}) exitWith {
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

// Without this the game offers a prisoner the seats of the driver and the gunner
EOT_fnc_lockControls = {
	params ["_vehicle", "_isLocked"];
	[_vehicle, _isLocked] remoteExec ["lockDriver", 0];
	{
		[_vehicle, [_x, _isLocked]] remoteExec ["lockTurret", 0];
	} forEach (allTurrets [_vehicle, false]);
};

// Returns false when somebody stopped the vehicle before it was on its way
EOT_fnc_ridePrisoner = {
	params ["_player", "_guard", "_custody"];
	_custody set ["phase", "RIDE"];
	_player setVariable ["EOT_custody", "RIDE", true];
	private _road = [getPosATL _player, 250] call EOT_fnc_findRoad;
	if (_road isEqualTo []) exitWith {
		true
	};
	_road params ["_roadPosition", "_roadDirection"];
	[_player, _guard, "Control, send a car for a prisoner."] call EOT_fnc_sayToPlayer;
	sleep 5;
	private _vehicle = createVehicle [selectRandom a3e_arr_Escape_ReinforcementTruck_vehicleClasses_Ind, _roadPosition, [], 0, "NONE"];
	_vehicle setDir _roadDirection;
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
	_driver doMove ((_custody get "jail") get "position");
	sleep EOT_departureTime;

	private _hasBeenStopped = !alive _driver || {!canMove _vehicle} || {!(_player in _vehicle)};
	if (_hasBeenStopped) exitWith {
		// Whoever stopped it may take it
		[_vehicle, false] call EOT_fnc_lockControls;
		[_player] remoteExec ["moveOut", _player];
		moveOut _guard;
		false
	};
	[_player, "EOT_fnc_playCut", ["Some time later, at the jailhouse"]] call EOT_fnc_sendToPlayer;
	sleep 2;
	[_player] remoteExec ["moveOut", _player];
	moveOut _guard;
	sleep 0.5;
	deleteVehicle _driver;
	deleteVehicle _vehicle;
	private _cell = (_custody get "jail") get "cell";
	[_player, _cell] remoteExec ["setPosATL", _player];
	_guard setPosATL (_cell getPos [3, random 360]);
	sleep 1;
	true
};

// Client
EOT_fnc_playCut = {
	params ["_text"];
	titleText [_text, "BLACK OUT", 1.5];
	sleep 4;
	titleText ["", "BLACK IN", 2];
};
