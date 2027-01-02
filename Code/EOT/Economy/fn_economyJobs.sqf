/* Honest work, and some that is less so: a parcel, a can of fuel, a broken generator, somebody who needs a
   lift. Each job names a place in words. Its clock goes on whatever happens to whoever took it. Server only. */

EOT_fnc_createJobs = {
	EOT_jobs = createHashMap;
	EOT_lastJobNumber = 0;
};

// --- Rule without side effects ---
// OPEN, TAKEN and EXPIRED. Somebody who sits in a cell does not get more time
EOT_fnc_jobState = {
	params ["_state", "_deadline", "_currentTime"];
	if (_state == "TAKEN" && {_currentTime > _deadline}) exitWith {
		"EXPIRED"
	};
	_state
};

// A handover can come after the deadline and before the next five-second check.
EOT_fnc_canWork = {
	params ["_job", "_playerId", "_custody", "_currentTime"];
	_custody == ""
	&& {(_job get "holder") == _playerId}
	&& {([_job get "state", _job get "deadline", _currentTime] call EOT_fnc_jobState) == "TAKEN"}
};

EOT_fnc_parcelAction = {
	params ["_inPocket", "_stowed", "_sameVehicle"];
	switch (true) do {
		case (_inPocket && !_stowed): {"STOW"};
		case (!_inPocket && _stowed && _sameVehicle): {"FETCH"};
		default {""};
	}
};

// [what it pays with, euros] as the owner puts it. Next to goods there is only half of the money
EOT_fnc_describePay = {
	params ["_reward", "_pay"];
	private _extra = switch (_reward) do {
		case "GOODS": {"something from the shelf"};
		case "CLOTHES": {"a set of clothes"};
		case "PAPER": {"a travel pass"};
		case "LEAD": {"something you should know"};
		default {""};
	};
	if (_extra == "") exitWith {
		format ["%1 euros", _pay]
	};
	format ["%1 euros and %2", _pay, _extra]
};

// --- Offers ---
EOT_fnc_offerJobs = {
	params ["_hub"];
	private _openJobs = (values EOT_jobs) select {
		(_x get "origin") == (_hub get "id") && {(_x get "state") == "OPEN"}
	};
	private _wantedCount = [1, 2] select (_hub get "isLarge");
	for "_number" from count _openJobs to _wantedCount - 1 do {
		private _target = [_hub] call EOT_fnc_chooseJobTarget;
		if (count _target > 0) then {
			private _kinds = ["REPAIR", "DRIVE"];
			// In a few villages there is no room for a counter, so nobody takes anything there
			if ("COUNTER" in ([_target] call EOT_fnc_planHub)) then {
				_kinds append ["DELIVERY", "SUPPLY"];
			};
			private _reward = selectRandomWeighted EOT_jobRewards;
			private _job = [_hub, _target, selectRandom _kinds, createHashMapFromArray [["reward", _reward]]] call EOT_fnc_addJob;
			if (_reward != "CASH") then {
				_job set ["pay", round ((_job get "pay") / 2)];
			};
		};
	};
};

EOT_fnc_chooseJobTarget = {
	params ["_hub"];
	EOT_jobDistance params ["_nearest", "_farthest"];
	private _targets = (values EOT_hubs) select {
		private _distance = (_x get "position") distance2D (_hub get "position");
		_distance > _nearest && {_distance < _farthest}
	};
	if (_targets isEqualTo []) exitWith {
		createHashMap
	};
	selectRandom _targets
};

EOT_fnc_addJob = {
	params ["_hub", "_target", "_kind", ["_details", createHashMap]];
	EOT_lastJobNumber = EOT_lastJobNumber + 1;
	private _place = _target get "place";
	private _label = switch (_kind) do {
		case "DELIVERY": {format ["Take a parcel to the shop %1", _place]};
		case "SUPPLY": {format ["Bring 15 litres of fuel to the shop %1", _place]};
		case "REPAIR": {format ["Get the generator %1 running", _place]};
		case "OFFICER": {format ["Get rid of the officer who stays %1", _place]};
		default {format ["Drive somebody to the shop %1", _place]};
	};
	private _id = format ["J%1", EOT_lastJobNumber];
	private _job = createHashMapFromArray [
		["id", _id],
		["kind", _kind],
		["label", _label],
		["origin", _hub get "id"],
		["target", _target get "id"],
		["pay", round ((EOT_jobPay getOrDefault [_kind, [40, 90]]) call EOT_fnc_randomBetween)],
		["holder", ""],
		["deadline", -1],
		["state", "OPEN"],
		["reward", "CASH"],
		["passenger", objNull]
	];
	_job merge [_details, true];
	EOT_jobs set [_id, _job];
	_job
};

// Rows for the drawer of a shop: what it offers, and what somebody can hand over here
EOT_fnc_listJobs = {
	params ["_player", "_hub"];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _rows = [];
	{
		private _isOffered = (_y get "state") == "OPEN" && {(_y get "origin") == (_hub get "id")};
		if (_isOffered) then {
			_rows pushBack ["JOB:" + _x, "Work: " + (_y get "label"), [_y get "reward", _y get "pay"] call EOT_fnc_describePay, true];
		};
		private _isDueHere = (_y get "target") == (_hub get "id")
			&& {(_y get "kind") in ["DELIVERY", "SUPPLY"]}
			&& {[_y, _playerId, _player getVariable ["EOT_custody", ""], time] call EOT_fnc_canWork};
		if (_isDueHere) then {
			private _canHandOver = [_player, _y] call EOT_fnc_hasJobGoods;
			_rows pushBack ["DONE:" + _x, "Hand over: " + (_y get "label"), ["you don't have it", [_y get "reward", _y get "pay"] call EOT_fnc_describePay] select _canHandOver, _canHandOver];
		};
	} forEach EOT_jobs;
	_rows
};

EOT_fnc_hasJobGoods = {
	params ["_player", "_job"];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	if ((_job get "kind") == "SUPPLY") exitWith {
		([_player, 15, EOT_canLitres] call EOT_fnc_findCan) isNotEqualTo []
	};
	(_pocket get "cargo") findIf {(_x get "job") == (_job get "id")} >= 0
};

// The server keeps a stowed parcel with the job, tied to the actual vehicle. Arrest only takes the pocket.
EOT_fnc_parcelOffers = {
	params ["_player"];
	if (!isNull objectParent _player) exitWith {
		[]
	};
	private _vehicle = [_player, EOT_serviceReach] call EOT_fnc_findVehicleNear;
	if (isNull _vehicle || {locked _vehicle >= 2} || {abs speed _vehicle >= 3} || {!([_player, _vehicle] call EOT_fnc_hasSightline)}) exitWith {
		[]
	};
	private _state = [_player] call EOT_fnc_playerState;
	private _cargo = (_state get "pocket") get "cargo";
	private _offers = [];
	{
		private _id = _x;
		private _job = _y;
		if ((_job get "kind") != "DELIVERY") then {
			continue;
		};
		if !([_job, _state get "id", _player getVariable ["EOT_custody", ""], time] call EOT_fnc_canWork) then {
			continue;
		};
		private _index = _cargo findIf {(_x get "job") == _id};
		private _stowed = _job getOrDefault ["stowed", []];
		private _action = [_index >= 0, _stowed isNotEqualTo [], (_stowed param [0, objNull]) isEqualTo _vehicle] call EOT_fnc_parcelAction;
		if (_action != "") then {
			private _verb = ["Stow", "Retrieve"] select (_action == "FETCH");
			private _place = (EOT_hubs get (_job get "target")) get "place";
			private _key = format ["PARCEL:%1:%2:%3", _action, _id, netId _vehicle];
			private _row = [_key, format ["%1 parcel for the shop %2", _verb, _place], [_vehicle] call EOT_fnc_vehicleKey, true];
			_offers pushBack [_row, _job, _vehicle, _index];
		};
	} forEach EOT_jobs;
	_offers
};

EOT_fnc_moveParcel = {
	params ["_player", "_key"];
	private _offers = [_player] call EOT_fnc_parcelOffers;
	private _chosen = _offers findIf {((_x # 0) # 0) == _key};
	if (_chosen < 0) exitWith {};
	(_offers # _chosen) params ["", "_job", "_vehicle", "_index"];
	private _cargo = ([_player] call EOT_fnc_pocketOf) get "cargo";
	if (_index >= 0) then {
		_job set ["stowed", [_vehicle, _cargo deleteAt _index]];
	} else {
		_cargo pushBack ((_job deleteAt "stowed") # 1);
	};
};

// What the job needs is handed out with it, so nobody gets stuck for want of a can or a spare part
EOT_fnc_takeJob = {
	params ["_player", "_hub", "_id"];
	private _job = EOT_jobs getOrDefault [_id, createHashMap];
	if (count _job == 0 || {(_job get "state") != "OPEN"} || {(_job get "origin") != (_hub get "id")}) exitWith {};
	_job set ["state", "TAKEN"];
	_job set ["holder", ([_player] call EOT_fnc_playerState) get "id"];
	private _duration = EOT_jobTime call EOT_fnc_randomBetween;
	_job set ["deadline", time + _duration];
	private _pocket = [_player] call EOT_fnc_pocketOf;
	private _target = EOT_hubs get (_job get "target");
	switch (_job get "kind") do {
		case "DELIVERY": {
			(_pocket get "cargo") pushBack createHashMapFromArray [["job", _id], ["label", format ["a parcel for the shop %1", _target get "place"]]];
		};
		case "SUPPLY": {
			if (([_player, 0, EOT_canLitres] call EOT_fnc_findCan) isEqualTo []) then {
				[_player, _hub] call EOT_fnc_handOutCan;
			};
		};
		case "REPAIR": {
			_pocket set ["spares", (_pocket get "spares") + 1];
			_target set ["powerState", "FAULTY"];
			_target set ["generatorFuel", (_target get "generatorFuel") max 600];
		};
		case "DRIVE": {
			private _pad = (_hub get "plan") getOrDefault ["CRATES", [getPosATL _player, getPosATL _player]];
			private _passenger = [_pad # 1, random 360] call EOT_fnc_createCivilian;
			_job set ["passenger", _passenger];
			[_player, "He waits next to the shop. Stop a vehicle with a free seat beside him."] call EOT_fnc_informPlayer;
		};
	};
	["TOWN", "Work", _target get "place", format ["%1. %2, within %3 minutes.", _job get "label", [_job get "reward", _job get "pay"] call EOT_fnc_describePay, round (_duration / 60)], "taken", [_id, _target get "position", "Work"]] call EOT_fnc_addLead;
};

EOT_fnc_handOver = {
	params ["_player", "_hub", "_id"];
	private _job = EOT_jobs getOrDefault [_id, createHashMap];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _isDue = count _job > 0 && {(_job get "target") == (_hub get "id")}
		&& {(_job get "kind") in ["DELIVERY", "SUPPLY"]}
		&& {[_job, _playerId, _player getVariable ["EOT_custody", ""], time] call EOT_fnc_canWork}
		&& {[_player, _job] call EOT_fnc_hasJobGoods};
	if (!_isDue) exitWith {};
	if ((_job get "kind") == "SUPPLY") exitWith {
		private _can = [_player, 15, EOT_canLitres] call EOT_fnc_findCan;
		if (_can isEqualTo [] || {!([_player, _can, -15] call EOT_fnc_changeCan)}) exitWith {};
		_hub set ["tank", (_hub get "tank") + 15];
		[_player, _job] call EOT_fnc_finishJob;
	};
	[_player, _job] call EOT_fnc_finishJob;
};

// The goods of a job that is over are worth nothing, also in the locker of a jailhouse
EOT_fnc_dropCargo = {
	params ["_job"];
	_job deleteAt "stowed";
	private _pockets = (values EOT_players) apply {_x get "pocket"};
	{
		_pockets append ((_x get "evidence") apply {_x get "pocket"});
	} forEach EOT_jails;
	{
		_x set ["cargo", (_x get "cargo") select {(_x get "job") != (_job get "id")}];
	} forEach _pockets;
};

EOT_fnc_giveReward = {
	params ["_player", "_job", "_target"];
	switch (_job get "reward") do {
		case "GOODS": {
			private _classes = (EOT_goods apply {[_x # 3] call EOT_fnc_findItemClass}) - [""];
			if (_classes isNotEqualTo []) then {
				[_player, "EOT_fnc_receiveItem", [selectRandom _classes]] call EOT_fnc_sendToPlayer;
			};
		};
		case "CLOTHES": {
			[_player] call EOT_fnc_layOutClothes;
			[_player, "He has put the clothes on the ground for you."] call EOT_fnc_informPlayer;
		};
		case "PAPER": {
			[_player, ["PASS", name _player, "legit", "", createHashMapFromArray [["expiresAt", time + EOT_passLifetime]]] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
		case "LEAD": {
			[_player, _target] call EOT_fnc_tellRumour;
		};
	};
};

EOT_fnc_finishJob = {
	params ["_player", "_job"];
	_job set ["state", "DONE"];
	[_job get "id"] call EOT_fnc_removeMark;
	[_job] call EOT_fnc_dropCargo;
	[_player, _job get "pay"] call EOT_fnc_changeCash;
	private _target = EOT_hubs get (_job get "target");
	[_player, _job, _target] call EOT_fnc_giveReward;
	[_target get "position", 1] call EOT_fnc_changeReputation;
	if ("contact" in _job) then {
		private _contact = EOT_contacts get (_job get "contact");
		(_contact get "favours") pushBackUnique (_job get "holder");
		[_contact, _job get "holder", [1, 2] select ((_job get "kind") == "OFFICER")] call EOT_fnc_changeTrust;
	};
	if ((_job get "reward") == "CASH" && {random 1 < 0.35}) then {
		[_player, _target] call EOT_fnc_tellRumour;
	};
};

EOT_fnc_failJob = {
	params ["_job", "_reason"];
	_job set ["state", "FAILED"];
	[_job] call EOT_fnc_dropCargo;
	if ("contact" in _job) then {
		[EOT_contacts get (_job get "contact"), _job get "holder", -1] call EOT_fnc_changeTrust;
	};
	private _target = EOT_hubs get (_job get "target");
	[(EOT_hubs get (_job get "origin")) get "position", -1] call EOT_fnc_changeReputation;
	["TOWN", "Work", _target get "place", format ["%1: %2", _job get "label", _reason], "closed", [_job get "id", _target get "position", "Work"]] call EOT_fnc_addLead;
};

EOT_fnc_playerById = {
	params ["_playerId"];
	((call A3E_fnc_GetPlayers) select {getPlayerUID _x == _playerId}) param [0, objNull]
};

// --- Every five seconds ---
EOT_fnc_updateJobs = {
	// Not a copy of the map: a copy would also copy the jobs, and what happens to them would be lost
	{
		private _job = _x;
		private _state = [_job get "state", _job get "deadline", time] call EOT_fnc_jobState;
		private _holder = objNull;
		if (_state == "TAKEN") then {
			_holder = [_job get "holder"] call EOT_fnc_playerById;
			if (!isNull _holder && {!([_job, getPlayerUID _holder, _holder getVariable ["EOT_custody", ""], time] call EOT_fnc_canWork)}) then {
				_holder = objNull;
			};
		};
		if (_state == "EXPIRED") then {
			[_job, "too late."] call EOT_fnc_failJob;
		};
		if (_state == "TAKEN" && {(_job get "kind") == "DRIVE"} && {!isNull _holder}) then {
			[_job, _holder] call EOT_fnc_updatePassenger;
		};
		if (_state == "TAKEN" && {(_job get "kind") == "OFFICER"}) then {
			[_job, _holder] call EOT_fnc_updateOfficer;
		};
		if (_state == "TAKEN" && {(_job get "kind") == "REPAIR"} && {!isNull _holder}) then {
			private _target = EOT_hubs get (_job get "target");
			private _isNear = (_holder distance2D (_target get "position")) < 250 && {_target get "isAwake"};
			// In a few narrow villages there is no good ground for a generator. Then the trip itself is paid
			private _isImpossible = isNull (_target getOrDefault ["generator", objNull]);
			if (_isNear && {_isImpossible || {[_target] call EOT_fnc_hasMainPower}}) then {
				[_holder, _job] call EOT_fnc_finishJob;
			};
		};
		private _passenger = _job get "passenger";
		private _isOver = (_job get "state") in ["DONE", "FAILED"];
		if (_isOver && {!isNull _passenger} && {(call A3E_fnc_GetPlayers) findIf {(_x distance _passenger) < 150} < 0}) then {
			deleteVehicle _passenger;
		};
		if (_isOver && {isNull _passenger}) then {
			EOT_jobs deleteAt (_job get "id");
		};
	} forEach (values EOT_jobs);
};

// The officer and his escort are there while players are near. It does not matter who kills him
EOT_fnc_updateOfficer = {
	params ["_job", "_holder"];
	private _officer = _job get "passenger";
	if (!isNull _officer && {!alive _officer}) exitWith {
		if (!isNull _holder) then {
			_job set ["passenger", objNull];
			[_holder, _job] call EOT_fnc_finishJob;
		};
	};
	private _target = EOT_hubs get (_job get "target");
	if (isNull _officer && {_target get "hasPeople"}) exitWith {
		private _pad = [_target get "position", 15, 90, 1.5] call EOT_fnc_findPad;
		if (_pad isEqualTo []) exitWith {};
		private _squad = [_pad # 0, A3E_VAR_Side_Ind, 4] call A3E_fnc_spawnPatrol;
		_officer = leader _squad;
		_officer setRank "CAPTAIN";
		[_squad] call A3E_fnc_Guard;
		_job set ["passenger", _officer];
	};
	if (!isNull _officer && {!(_target get "hasPeople")}) then {
		{
			deleteVehicle _x;
		} forEach (units group _officer);
		_job set ["passenger", objNull];
	};
};

// The passenger gets in when his driver stops beside him, and out at the other end
EOT_fnc_updatePassenger = {
	params ["_job", "_driver"];
	private _passenger = _job get "passenger";
	if (!alive _passenger) exitWith {
		[_job, "the passenger is dead."] call EOT_fnc_failJob;
	};
	private _vehicle = objectParent _passenger;
	if (isNull _vehicle) exitWith {
		private _ride = objectParent _driver;
		private _canBoard = !isNull _ride && {(_ride distance _passenger) < 15} && {abs speed _ride < 3} && {(_ride emptyPositions "Cargo") > 0};
		if (_canBoard) then {
			[_passenger, _ride] remoteExec ["moveInCargo", _passenger];
		};
	};
	private _target = EOT_hubs get (_job get "target");
	private _hasArrived = (_vehicle distance2D (_target get "position")) < 120 && {abs speed _vehicle < 3};
	if (_hasArrived && {!isNull _driver}) then {
		[_passenger] remoteExec ["moveOut", _passenger];
		[_driver, _job] call EOT_fnc_finishJob;
	};
};
