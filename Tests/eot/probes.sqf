/* Checks in the real game, on a dedicated server with a headless client and no player. run_server.py adds
   this to a test build and reads the results from the server log. What needs a human at the screen is in
   CHECKLIST.md. manifest.json lists every assertion in order. */
addMissionEventHandler ["ScriptError", {
	diag_log format ["EOT_ERROR|%1", _this select [0, 3]];
}];

// Both machines must load the same test package and actual addons.
private _mode = "STANDALONE";
if (!isNil "lambs_danger_fnc_brain" || {!isNil "lambs_wp_fnc_taskPatrol"}) then {
	_mode = "INCOMPLETE";
	if (!isNil "lambs_danger_fnc_brain" && {!isNil "lambs_wp_fnc_taskPatrol"} && {lambs_main_radioDisabled}) then {
		_mode = "LAMBS_ESCAPE";
	};
};
private _patches = ["ace_main", "ace_medical", "rhsusf_c_troops", "rhs_c_troops"];
private _loaded = {isClass (configFile >> "CfgPatches" >> _x)} count _patches;
private _version = ["INCOMPLETE", "Vanilla"] select (_loaded == 0);
if (_loaded == count _patches) then {
	_version = "RHS d";
};
private _runId = getMissionConfigValue ["EOT_probeId", ""];
if (!isServer) exitWith {
	if (!hasInterface) then {
		[_mode, _version, _runId] spawn {
			params ["_mode", "_version", "_runId"];
			private _deadline = diag_tickTime + 60;
			waitUntil {
				uiSleep 0.2;
				!isNull player || {diag_tickTime >= _deadline}
			};
			if (local player && {player isKindOf "HeadlessClient_F"} && {clientOwner > 2}) then {
				diag_log format ["EOT_ROLE|HC|%1|%2|%3|", _mode, _version, _runId];
			};
		};
	};
};
if (isDedicated) then {
	diag_log format ["EOT_ROLE|SERVER|%1|%2|%3|", _mode, _version, _runId];
};

private _assert = {
	params ["_probe", "_name", "_isRight", ["_details", ""]];
	diag_log format ["EOT_PROBE|%1|%2|%3|%4", ["FAIL", "PASS"] select (_isRight isEqualTo true), _probe, _name, _details];
};
// The server starts without players, and the mission waits for the first one
if (isNil "EOT_testPlayer") then {
	private _group = createGroup west;
	EOT_testPlayer = _group createUnit ["B_Soldier_F", [0, 0, 0], [], 0, "NONE"];
	EOT_testPlayer allowDamage false;
};
A3E_fnc_GetPlayers = {[EOT_testPlayer]};

[_assert] spawn {
	params ["_assert"];
	private _waitFor = {
		params ["_condition", "_seconds"];
		private _giveUpAt = time + _seconds;
		waitUntil {
			sleep 0.5;
			call _condition || {time > _giveUpAt}
		};
		call _condition
	};
	private _player = EOT_testPlayer;
	private _spawnGuard = {
		params ["_position"];
		private _guard = (createGroup A3E_VAR_Side_Ind) createUnit [a3e_arr_Escape_InfantryTypes_Ind # 0, _position, [], 0, "NONE"];
		[_guard] call DUO_fnc_setSoldierSkill;
		_guard setDir (_guard getDir _player);
		_guard disableAI "MOVE";
		_guard
	};
	private _isReady = [{!isNil "EOT_contacts" && {getMarkerType "EOT_mark_JAIL0" != "" || {EOT_jails isEqualTo []}}}, 60] call _waitFor;

	// --- Start-up ---
	// diag_fpsMin covers the preceding 16 frames. Sample every 12 throughout the probes.
	EOT_probeStart = diag_tickTime;
	private _sampler = addMissionEventHandler ["EachFrame", {
		if (diag_frameNo mod 12 == 0) then {
			diag_log format ["EOT_FPS|%1|%2|%3|", diag_tickTime - EOT_probeStart, diag_fps, diag_fpsMin];
		};
	}];
	["core_boot", "escape_systems_ready", _isReady] call _assert;
	["core_boot", "roaming_systems_registered", (A3E_CronProcesses apply {_x # 0}) arrayIntersect ["A3E_fnc_RoadBlocks", "A3E_fnc_AmbientPatrols", "A3E_fnc_MilitaryTraffic"] isEqualTo ["A3E_fnc_RoadBlocks", "A3E_fnc_AmbientPatrols", "A3E_fnc_MilitaryTraffic"]] call _assert;
	["core_boot", "no_civilian_clothes_in_prison", (nearestObjects [A3E_StartPos, ["ReammoBox_F", "WeaponHolder"], 12]) findIf {([_x, _player] call EOT_fnc_uniformIn) != ""} < 0] call _assert;
	["core_boot", "deleted_payload_as_object", (_player call EOT_fnc_payloadEntity) isEqualTo _player] call _assert;
	["core_boot", "deleted_payload_as_array", ([_player] call EOT_fnc_payloadEntity) isEqualTo _player] call _assert;
	["core_boot", "lambs_radio_disabled", lambs_main_radioDisabled] call _assert;
	["core_boot", "gunships_default_to_teams_of_four", getNumber (missionConfigFile >> "Params" >> "A3E_Param_Gunships" >> "default") == 1] call _assert;
	["core_boot", "every_zone_has_its_number", A3E_Zones findIf {isNil "_x"} < 0] call _assert;

	// Exercise real cargo and animation states on a local actor without changing the test player's kit.
	[] call {
		private _spot = [];
		{
			_spot = [_x, 250, 6] call EOT_fnc_findClearGround;
			if (_spot isNotEqualTo []) exitWith {};
		} forEach [[14500, 16700, 0], [10500, 11800, 0], [19200, 15500, 0]];
		if (_spot isEqualTo []) exitWith {
			diag_log "EOT_ERROR|No dry ground for the custody probes";
		};
		private _subject = (createGroup [west, true]) createUnit ["B_Soldier_F", _spot, [], 0, "NONE"];
		// All local AI actors share the empty UID. Keep the live task tick on the subject of the test.
		EOT_testPlayer = _subject;
		_subject setPosATL _spot;
		_subject setCaptive true;
		_subject allowDamage false;
		_subject disableAI "MOVE";
		_subject disableAI "AUTOTARGET";
		_subject disableAI "TARGET";
		removeAllWeapons _subject;
		removeVest _subject;
		removeBackpack _subject;
		removeHeadgear _subject;
		_subject addBackpack "B_Carryall_oli";
		_subject addWeapon "hgun_P07_F";
		private _exitCar = createVehicle ["C_Offroad_01_F", _spot getPos [8, 180], [], 0, "CAN_COLLIDE"];
		_subject moveInDriver _exitCar;
		private _drove = driver _exitCar == _subject;
		moveOut _subject;
		sleep 0.2;
		[_subject, true] call EOT_fnc_showSurrender;
		sleep 0.7;
		["core_boot", "driver_exits_in_surrender_pose", _drove && {isNull objectParent _subject} && {"ssurwnon" in toLowerANSI animationState _subject} && {currentWeapon _subject == ""}, [animationState _subject, currentWeapon _subject]] call _assert;
		deleteVehicle _exitCar;
		_subject setPosATL _spot;
		private _inspector = [_spot getPos [1.3, 0]] call _spawnGuard;
		_inspector setPosATL (_spot getPos [1.3, 0]);
		_inspector setDir (_inspector getDir _subject);
		_inspector setBehaviour "CARELESS";
		[_inspector] call DUO_fnc_setSoldierSkill;
		sleep 1;
		private _state = [_subject] call EOT_fnc_playerState;
		private _evidence = [_subject, _inspector, _state] call EOT_fnc_collectEvidence;
		["core_boot", "holstered_sidearm_survives_id_and_search", handgunWeapon _subject == "hgun_P07_F" && {!([_subject] call EOT_fnc_hasVisibleWeapon)} && {!("carries a weapon" in _evidence)} && {!("a weapon" in ([_subject] call EOT_fnc_findContraband))}, [currentWeapon _subject, animationState _subject, _evidence]] call _assert;
		private _bag = backpackContainer _subject;
		_bag addWeaponCargoGlobal ["hgun_P07_F", 1];
		["core_boot", "bagged_sidearm_is_concealed", "hgun_P07_F" in weaponCargo _bag && {!("a weapon" in ([_subject] call EOT_fnc_findContraband))}] call _assert;
		_bag addWeaponCargoGlobal ["arifle_MX_F", 1];
		["core_boot", "bagged_rifle_only_found_on_search", !([_subject] call EOT_fnc_hasVisibleWeapon) && {"a weapon" in ([_subject] call EOT_fnc_findContraband)}, weaponCargo _bag] call _assert;
		private _task = [_subject, "Stand for a search", "search", EOT_patDownTime, _inspector, {}, createHashMapFromArray [["patDown", true]]] call EOT_fnc_offerTask;
		_task set ["startedAt", time];
		[_subject, _inspector, _task, "FERRY"] call EOT_fnc_animatePatDown;
		private _stood = [{animationState _inspector == EOT_patDownPoses # 0}, 2] call _waitFor;
		private _knelt = [{animationState _inspector == EOT_patDownPoses # 1}, 3.5] call _waitFor;
		["core_boot", "pat_down_checks_upper_and_lower_body", _stood && {_knelt}, [_stood, _knelt, animationState _inspector, _inspector distance _subject, [_inspector, _subject] call EOT_fnc_hasSightline, behaviour _inspector, count (_state get "task"), EOT_patDownPoses apply {isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x)}]] call _assert;
		[_subject, _state] call EOT_fnc_endTask;
		private _released = [{
			_inspector checkAIFeature "ANIM" && {EOT_patDownPoses findIf {animationState _inspector == _x} < 0}
		}, 2] call _waitFor;
		["core_boot", "interrupted_pat_down_releases_guard", _released, [animationState _inspector, _inspector checkAIFeature "ANIM"]] call _assert;
		private _store = +(values EOT_hubs # 0);
		_store set ["freeUntil", time + 90];
		_store set ["clerk", objNull];
		_store set ["stock", createHashMapFromArray [["MEAL", 1], ["SPARE", 1]]];
		private _service = createHashMapFromArray [["hub", _store]];
		private _rows = ([_subject, _service] call EOT_fnc_viewShop) # 2;
		[_subject, _service, "MEAL"] call EOT_fnc_useShop;
		["core_boot", "looting_never_buys_a_meal", (_rows apply {_x # 0}) isEqualTo ["SPARE"] && {((_store get "stock") get "MEAL") == 1}, _rows] call _assert;
		EOT_testPlayer = _player;
		deleteVehicle _inspector;
		deleteVehicle _subject;
	};

	private _command = DUO_headquarters # 0;
#ifdef EOT_PRESENCE_ONLY
	removeAllWeapons _player;
	removeVest _player;
	removeHeadgear _player;
	_player setPosATL (A3E_StartPos getPos [400, 0]);
	sleep 5;
	_player setCaptive true;
#ifndef EOT_INTERACTIONS_ONLY
	private _postDeadline = time + 90;
	waitUntil {
		sleep 2;
		A3E_Zones findIf {!isNil "_x" && {(_x get "type") == "ROADBLOCK"}} >= 0 || {time > _postDeadline}
	};
#endif
#else
	// --- Ways off the island ---
	private _opportunities = values (EOT_ops get "opportunities");
	private _boats = _opportunities select {(_x get "kind") == "SEA"};
	["escape_ops", "two_airfields", {(_x get "kind") == "AIR"} count _opportunities == 2] call _assert;
	["escape_ops", "two_harbours", count _boats == 2] call _assert;
	["escape_ops", "boats_float_in_deep_water", _boats findIf {!([_x get "position", EOT_harbourDepth] call EOT_fnc_isDeepWater)} < 0] call _assert;
	["escape_ops", "six_masts", count (EOT_radio get "masts") == 6, count (EOT_radio get "masts")] call _assert;
	["escape_ops", "every_centre_has_a_terminal", (EOT_radio get "masts") findIf {isNull (_x get "terminal")} < 0] call _assert;
	["escape_ops", "nothing_is_known_at_the_start", (EOT_ops get "leads") isEqualTo [], count (EOT_ops get "leads")] call _assert;
	["escape_ops", "every_town_is_on_the_map", (keys EOT_hubs) findIf {getMarkerType ("EOT_mark_" + _x) == ""} < 0] call _assert;
	private _isTold = ["Test"] call EOT_fnc_revealWay;
	["escape_ops", "papers_tell_about_a_way", _isTold && {count (EOT_ops get "leads") == 1}] call _assert;
	["escape_ops", "sailing_within_an_hour", ((EOT_ops get "vessel") get "sailAt") - time < EOT_sailingWindow # 1] call _assert;
	private _mast = (EOT_radio get "masts") # 0;
	private _supply = _mast get "supply";
	private _hasSupply = count _supply > 0;
	["escape_ops", "terminal_has_a_road_free_generator", _hasSupply && {alive (_supply get "generator")} && {!isOnRoad (getPosATL (_supply get "generator"))}] call _assert;
	_supply set ["powerState", "OFF"];
	_supply set ["powerAt", time - 175];
	["escape_ops", "terminal_works_on_backup", _hasSupply && {[_mast] call EOT_fnc_refreshTerminal} && {!([_supply] call EOT_fnc_hasMainPower)}] call _assert;
	_supply set ["powerAt", time - 10];
	["escape_ops", "terminal_stops_after_backup_expires", _hasSupply && {!([_mast] call EOT_fnc_refreshTerminal)} && {!((_mast get "terminal") getVariable ["A3E_isTerminal", true])}] call _assert;
	_supply set ["powerState", "RUNNING"];
	["escape_ops", "terminal_recovers_on_restart", _hasSupply && {[_mast] call EOT_fnc_refreshTerminal}] call _assert;
	(_mast get "object") setDamage 1;
	call EOT_fnc_updateSites;
	["escape_ops", "lost_mast_closes_its_terminal", !((_mast get "terminal") getVariable ["A3E_isTerminal", false])] call _assert;
	["escape_ops", "lost_mast_leaves_a_blind_spot", !(["SECTOR", _mast get "position"] call EOT_fnc_hasUplink)] call _assert;
	["escape_ops", "local_watch_needs_no_mast", ["LOCAL", _mast get "position"] call EOT_fnc_hasUplink] call _assert;

	// --- Clothes ---
	private _ground = [A3E_StartPos getPos [400, 0], 200, 8] call EOT_fnc_findClearGround;
	_player setPosATL _ground;
	private _pile = createVehicle ["GroundWeaponHolder", _ground, [], 0, "CAN_COLLIDE"];
	_pile addItemCargoGlobal ["U_C_Poloshirt_blue", 1];
	_pile addItemCargoGlobal ["FirstAidKit", 2];
	["clothing_swap", "clothes_are_found", ([_player] call EOT_fnc_findClothes) isNotEqualTo []] call _assert;
	[_pile, "U_C_Poloshirt_blue"] call EOT_fnc_takeFromContainer;
	["clothing_swap", "other_items_stay", (getItemCargo _pile) isEqualTo [["FirstAidKit"], [2]], getItemCargo _pile] call _assert;
	_player forceAddUniform "U_C_Poloshirt_blue";
	["clothing_swap", "west_soldier_wears_them", uniform _player == "U_C_Poloshirt_blue"] call _assert;
	private _protections = ["V_PlateCarrier1_rgr", "V_TacVest_oli", "V_Chestrig_oli", "H_HelmetB", "H_Cap_blu"] apply {[_x] call EOT_fnc_protectionOf};
	private _isArmoured = (_protections # 0) >= EOT_vestArmour && {(_protections # 1) >= EOT_vestArmour} && {(_protections # 3) >= EOT_helmetArmour};
	["clothing_swap", "protection_comes_from_the_config", _isArmoured && {(_protections # 2) < EOT_vestArmour} && {(_protections # 4) < EOT_helmetArmour}, _protections] call _assert;
	// Clearing a ground holder can queue its deletion. Use a fresh drop for the second change.
	private _armyPile = createVehicle ["GroundWeaponHolder", _ground getPos [1, 90], [], 0, "CAN_COLLIDE"];
	_armyPile addItemCargoGlobal ["U_I_CombatUniform", 1];
	private _armyUniform = [_armyPile, _player] call EOT_fnc_uniformIn;
	["clothing_swap", "army_uniform_is_found_as_well", _armyUniform == "U_I_CombatUniform", [getItemCargo _armyPile, _armyUniform, uniform _player]] call _assert;
	removeVest _player;
	removeHeadgear _player;
	removeAllWeapons _player;
	_player forceAddUniform "U_I_CombatUniform";
	["clothing_swap", "uniform_without_armour_is_harmless", uniform _player == "U_I_CombatUniform" && {[_player] call EOT_fnc_isDisguised}, uniform _player] call _assert;
	deleteVehicle _armyPile;
	deleteVehicle _pile;

	// --- Shaking them off ---
	private _changer = [_player] call EOT_fnc_playerState;
	private _oldLook = ["U_C_Poloshirt_blue", "V_PlateCarrier1_rgr", ""];
	["SIGHTING", getPosATL _player, 0, 50, 600, createHashMapFromArray [["look", _oldLook]]] call EOT_fnc_raiseAlert;
	private _districtKey = [getPosATL _player, A3E_VAR_Side_Ind] call EOT_fnc_adaptationKey;
	private _district = call EOT_fnc_createAdaptation;
	[_district, "loudMil", time] call EOT_fnc_raiseCategory;
	[_district, "fuel", time] call EOT_fnc_raiseCategory;
	(EOT_memory get "districtAdaptation") set [_districtKey, _district];
	_changer set ["look", _oldLook];
	_changer set ["hostileUntil", time + 60];
	[_player, _changer, [_player] call EOT_fnc_readLook, [_player]] call EOT_fnc_watchClothes;
	["clothing_swap", "change_in_view_changes_nothing", (_changer get "hostileUntil") > time] call _assert;
	_changer set ["look", _oldLook];
	_changer deleteAt "watchedAt";
	_changer deleteAt "usedLooks";
	[_player, _changer, [_player] call EOT_fnc_readLook, []] call EOT_fnc_watchClothes;
	["clothing_swap", "unseen_change_shakes_them_off", (_changer get "hostileUntil") < time] call _assert;
	["clothing_swap", "headquarters_keeps_the_old_look", ([0, _oldLook, time] call EOT_fnc_alertsAbout) isNotEqualTo []] call _assert;
	["clothing_swap", "district_calms_down_by_one", ((_district get "loudMil") get "level") == 0 && {((_district get "fuel") get "level") == 1}] call _assert;
	EOT_memory set ["alerts", []];
	EOT_memory set ["districtAdaptation", createHashMap];

	// --- Radio reports and memory ---
	private _guard = [_ground getPos [30, 0]] call _spawnGuard;
	private _alertCount = count (EOT_memory get "alerts");
	private _report = ["LOCAL", _guard, "Test.", createHashMapFromArray [["position", [0, 0, 0]], ["onSent", {["SIGHTING", [0, 0, 0], 0, 50, 60] call EOT_fnc_raiseAlert}]]] call EOT_fnc_transmit;
	_guard addMagazineGlobal "HandGrenade";
	[_guard] call EOT_fnc_putGrenadesAway;
	["disguise_challenge_runner", "nobody_throws_while_he_speaks", (magazines _guard) findIf {(toLowerANSI _x) in (call EOT_fnc_throwableMagazines)} < 0, magazines _guard] call _assert;
	sleep 3;
	_guard setDamage 1;
	sleep 8;
	private _oldBody = _guard;
	["disguise_challenge_runner", "killing_the_speaker_stops_the_report", (_report get "status") == "CANCELLED", _report get "status"] call _assert;
	["disguise_challenge_runner", "nobody_acts_on_a_stopped_report", count (EOT_memory get "alerts") == _alertCount] call _assert;
	_guard = [_ground getPos [30, 90]] call _spawnGuard;
	_report = ["LOCAL", _guard, "Test.", createHashMapFromArray [["compromisedNet", "OPS"], ["onSent", {params ["_transmission"]; [true] call EOT_fnc_requestShift}]]] call EOT_fnc_transmit;
	private _oldChannel = ((EOT_radio get "nets") get "OPS") get "channel";
	["disguise_challenge_runner", "everybody_is_on_one_channel", (values (EOT_radio get "nets")) findIf {(_x get "channel") != _oldChannel} < 0] call _assert;
	["disguise_challenge_runner", "captured_radio_shifts_the_net", [{(((EOT_radio get "nets") get "OPS") get "channel") != _oldChannel}, 40] call _waitFor] call _assert;
	private _armyChannel = call EOT_fnc_armyChannel;
	["disguise_challenge_runner", "nobody_can_look_for_the_new_channel", isNil "EOT_fnc_requestScan" && {count ([_oldChannel] call EOT_fnc_netOnChannel) == 0}] call _assert;
	["disguise_challenge_runner", "living_soldier_gives_no_channel_away", ([_guard] call EOT_fnc_channelsIn) isEqualTo []] call _assert;
	["disguise_challenge_runner", "radio_of_an_old_body_is_dead", [_oldBody] call EOT_fnc_holdsRadio && {!([[_oldBody] call EOT_fnc_channelsIn, [], _armyChannel] call EOT_fnc_isFreshRadio)}, [_oldBody] call EOT_fnc_channelsIn] call _assert;
	[group _guard, _ground getPos [60, 180], _ground] call EOT_fnc_callOutFlank;
	private _calls = (EOT_radio get "transmitting") select {_x getOrDefault ["isShout", false]};
	["disguise_challenge_runner", "squad_calls_out_its_flank", _calls findIf {"south" in (_x get "text")} >= 0, _calls apply {_x get "text"}] call _assert;
	private _witness = [_guard, _player, "was tested"] call EOT_fnc_promoteWitness;
	["disguise_challenge_runner", "witness_remembers_a_face", _witness isNotEqualTo createHashMap && {count (EOT_memory get "witnesses") > 0}] call _assert;
	_guard setDamage 1;
	["disguise_challenge_runner", "memory_dies_with_the_witness", [{(_guard getVariable ["EOT_witnessId", ""]) != "" && {!((_guard getVariable "EOT_witnessId") in (EOT_memory get "witnesses"))}}, 5] call _waitFor] call _assert;
	["disguise_challenge_runner", "radio_of_a_new_body_is_fresh", [_guard] call EOT_fnc_holdsRadio && {[[_guard] call EOT_fnc_channelsIn, [_oldChannel], _armyChannel] call EOT_fnc_isFreshRadio}, [_guard] call EOT_fnc_channelsIn] call _assert;
	private _radioPile = createVehicle ["GroundWeaponHolder", _player getPos [3, 90], [], 0, "CAN_COLLIDE"];
	_radioPile addItemCargoGlobal ["ItemRadio", 1];
	[_radioPile, [_armyChannel]] call EOT_fnc_storeChannels;
	["disguise_challenge_runner", "dropped_radio_keeps_its_channel", [_radioPile] call EOT_fnc_holdsRadio && {([_radioPile] call EOT_fnc_channelsIn) isEqualTo [_armyChannel]}] call _assert;
	_changer set ["channel", -1];
	_changer set ["knownChannels", []];
	private _receiver = [_player] call EOT_fnc_prepareReceiver;
	["disguise_challenge_runner", "unmarked_radio_stays_dead_after_shift", (_receiver get "channel") != _armyChannel] call _assert;
	[_player, [_oldBody] call EOT_fnc_channelsIn] call EOT_fnc_learnChannels;
	["disguise_challenge_runner", "old_handset_does_not_restore_reception", (_receiver get "channel") == _oldChannel] call _assert;
	["disguise_challenge_runner", "fresh_drop_marked_for_listener", [_player, _radioPile] call EOT_fnc_shouldMarkRadio] call _assert;
	[_player, [_radioPile] call EOT_fnc_channelsIn] call EOT_fnc_learnChannels;
	["disguise_challenge_runner", "fresh_set_restores_reception_and_clears_badge", (_receiver get "channel") == _armyChannel && {!([_player, _radioPile] call EOT_fnc_shouldMarkRadio)}] call _assert;
	deleteVehicle _radioPile;
	[0, "AB-123", "a car", "stolen", [0, 0, 0], 0, 60, time] call EOT_fnc_rememberVehicle;
	["disguise_challenge_runner", "wanted_vehicle_is_forgotten_in_time", [0, "AB-123", time] call EOT_fnc_isVehicleWanted && {!([0, "AB-123", time + 61] call EOT_fnc_isVehicleWanted)}] call _assert;
	for "_number" from 1 to 20 do {
		["SIGHTING", [_number * 500, 0, 0], 0, 50, 60] call EOT_fnc_raiseAlert;
	};
	["disguise_challenge_runner", "alerts_have_a_limit", count (EOT_memory get "alerts") == EOT_maxAlerts] call _assert;
	private _realReports = (EOT_memory get "alerts") apply {_x get "id"};
	["SIGHTING", [10000, 0, 0], 0, 200, 240, time, createHashMapFromArray [["isSpoof", true]]] call EOT_fnc_addAlert;
	private _remaining = (EOT_memory get "alerts") apply {_x get "id"};
	["disguise_challenge_runner", "decoy_cannot_evict_a_real_report", (_realReports - _remaining) isEqualTo [] && {count _remaining == 12}] call _assert;

	// --- What a district learns. Nobody lives in this corner of the map ---
	private _levelsAt = {
		params ["_place"];
		EOT_adaptationCategories apply {
			[_x, _place] call EOT_fnc_adaptationLevel
		}
	};
	private _reportAll = {
		params ["_isBase", "_categories"];
		{
			["LOCAL", objNull, "Test.", createHashMapFromArray [["isBase", _isBase], ["duration", 1], ["position", [200, 200, 0]], ["category", _x], ["onSent", {params ["_transmission"]; [_transmission get "category", _transmission] call EOT_fnc_adaptDistrict}]]] call EOT_fnc_transmit;
		} forEach _categories;
		sleep 4;
	};
	// Without a speaker and a base station the report breaks off
	[false, EOT_adaptationCategories] call _reportAll;
	["district_adaptation", "report_that_fails_teaches_nothing", ([[200, 200, 0]] call _levelsAt) isEqualTo [0, 0, 0, 0, 0, 0, 0, 0], [[200, 200, 0]] call _levelsAt] call _assert;
	[true, ["fuel"]] call _reportAll;
	["district_adaptation", "report_moves_one_category", ([[200, 200, 0]] call _levelsAt) isEqualTo [0, 0, 0, 0, 1, 0, 0, 0], [[200, 200, 0]] call _levelsAt] call _assert;
	[true, EOT_adaptationCategories] call _reportAll;
	["district_adaptation", "every_category_can_be_reported", ([[200, 200, 0]] call _levelsAt) isEqualTo [1, 1, 1, 1, 1, 1, 1, 1], [[200, 200, 0]] call _levelsAt] call _assert;
	["district_adaptation", "next_district_learns_nothing", ([[200 + EOT_districtSize, 200, 0]] call _levelsAt) isEqualTo [0, 0, 0, 0, 0, 0, 0, 0]] call _assert;
	EOT_memory set ["districtAdaptation", createHashMap];

	// Use the cleared patch itself. A guard twenty metres north can be behind a wall.
	_player setPosATL _ground;
	_guard = [_ground getPos [7, 0]] call _spawnGuard;
	private _visible = false;
	{
		private _candidate = _ground getPos [7, _x];
		if (!surfaceIsWater _candidate) then {
			_guard setPosATL _candidate;
			_guard setDir (_guard getDir _player);
			sleep 0.1;
			_visible = [_guard, _player] call EOT_fnc_hasSightline;
		};
		if (_visible) exitWith {};
	} forEach [0, 90, 180, 270];
	_player addWeaponGlobal "arifle_MX_F";
	private _surrender = [_player] call EOT_fnc_playerState;
	_surrender set ["isSurrendering", true];
	_surrender set ["challenge", createHashMapFromArray [["guard", _guard], ["phase", "DEMAND"], ["startedAt", time], ["position", getPosATL _player], ["seenAt", time]]];
	[_player, _surrender] call EOT_fnc_updateChallenge;
	["surrender", "rifle_on_the_back_does_not_end_a_surrender", ((_surrender get "challenge") getOrDefault ["phase", "ENDED"]) == "COMPLIED", _surrender get "challenge"] call _assert;
	_player setCaptive true;
	_guard setVariable ["EOT_isHeld", false];
	[group _guard, [_guard]] call EOT_fnc_callOutLost;
	["surrender", "raised_hands_are_not_lost_from_sight", _visible && {((group _guard) getVariable ["EOT_standDownUntil", 0]) > time}, [_visible, _guard distance _player, captive _player, _surrender get "isSurrendering"]] call _assert;
	_player setCaptive false;
	_player removeWeaponGlobal "arifle_MX_F";
	_surrender set ["isSurrendering", false];
	_surrender set ["challenge", createHashMap];
	deleteVehicle _guard;

	// --- Fighting ---
	private _house = objNull;
	private _approach = [];
	{
		if ([_x] call EOT_fnc_canBeCleared) then {
			private _candidate = _x;
			private _entrance = _candidate buildingExit 0;
			if (_entrance isEqualTo [0, 0, 0]) then {
				_entrance = _candidate buildingPos 0;
			};
			// A dry route with a clear line to the door keeps the test independent of the random prison.
			{
				private _start = _entrance getPos [45, _x];
				private _isDry = [0, 10, 20, 30, 40, 45] findIf {surfaceIsWater (_entrance getPos [_x, _entrance getDir _start])} < 0;
				private _eye = AGLToASL (_start vectorAdd [0, 0, 1.5]);
				private _door = AGLToASL (_entrance vectorAdd [0, 0, 1.5]);
				if (_isDry && {([_candidate, "GEOM"] checkVisibility [_eye, _door]) > 0.9}) exitWith {
					_house = _candidate;
					_approach = _start;
				};
			} forEach [0, 45, 90, 135, 180, 225, 270, 315];
		};
		if (!isNull _house) exitWith {};
	} forEach (nearestObjects [A3E_StartPos, ["House"], 3000]);
	if (isNull _house) then {
		_house = ((nearestObjects [A3E_StartPos, ["House"], 3000]) select {[_x] call EOT_fnc_canBeCleared}) # 0;
		_approach = _house getPos [45, 0];
	};
	private _rooms = _house buildingPos -1;
	["combat_tactics", "house_known_by_its_walls", ([_rooms # 0] call EOT_fnc_houseAt) isEqualTo _house && {isNull ([_house getPos [80, 0]] call EOT_fnc_houseAt) || {([_house getPos [80, 0]] call EOT_fnc_houseAt) != _house}}, typeOf _house] call _assert;
	private _squad = createGroup A3E_VAR_Side_Ind;
	_squad setVariable ["DUO_exempt", true];
	for "_number" from 1 to 6 do {
		private _soldier = _squad createUnit [a3e_arr_Escape_InfantryTypes_Ind # 0, _approach, [], 5, "NONE"];
		[_soldier] call DUO_fnc_setSoldierSkill;
	};
	_player setPosATL (_house getPos [400, 0]);
	[_squad] call EOT_fnc_newTactic;
	[_squad, units _squad, _house, false] spawn EOT_fnc_clearHouse;
	private _entered = [{(units _squad) findIf {private _soldier = _x; _rooms findIf {(_x distance _soldier) < 3} >= 0} >= 0}, EOT_assaultTime] call _waitFor;
	["combat_tactics", "rooms_are_searched", _entered, [typeOf _house, count _rooms, (units _squad) apply {_x distance2D _house}]] call _assert;
	["combat_tactics", "searchers_are_free_again", [{(units _squad) findIf {_x getVariable ["EOT_isLent", false]} < 0}, EOT_assaultTime + 10] call _waitFor] call _assert;
	["combat_tactics", "entry_is_called_out", "AT_DOOR" in (_squad getVariable ["EOT_lastCalls", createHashMap]), keys (_squad getVariable ["EOT_lastCalls", createHashMap])] call _assert;
	private _enemyPosition = _ground getPos [150, 0];
	private _corner = [_ground, _enemyPosition, _enemyPosition getPos [90, 90]] call EOT_fnc_flankCorner;
	["combat_tactics", "flankers_take_the_long_way", (_corner distance2D _enemyPosition) > 85, _corner distance2D _enemyPosition] call _assert;
	private _shooter = (units _squad) # 0;
	{
		_x disableAI "MOVE";
		_x setPosATL (_ground getPos [5 + 5 * _forEachIndex, 0]);
	} forEach units _squad;
	["combat_tactics", "friend_in_the_line_stops_fire", !([_shooter, _ground getPos [100, 0]] call EOT_fnc_isLineClear) && {[_shooter, _ground getPos [100, 90]] call EOT_fnc_isLineClear}] call _assert;
	// LAMBS has its own reactions, and then this one stays off
	_shooter setVariable ["EOT_nextReaction", 0];
	[_shooter, 1, _player] call EOT_fnc_reactToFire;
	["combat_tactics", "near_miss_makes_him_move", (_shooter getVariable "EOT_nextReaction") > time] call _assert;
	{
		deleteVehicle _x;
	} forEach units _squad;
	_player setPosATL _ground;

	private _listener = [_ground getPos [12, 0]] call _spawnGuard;
	_listener enableAI "MOVE";
	[group _listener, _listener, _player, "CLICK"] call EOT_fnc_reactToClick;
	["combat_tactics", "click_is_called_out", "CLICK" in ((group _listener) getVariable ["EOT_lastCalls", createHashMap])] call _assert;
	["combat_tactics", "somebody_goes_to_look", [{_listener getVariable ["EOT_isLent", false]}, 3] call _waitFor] call _assert;
	["combat_tactics", "and_is_free_again", [{!(_listener getVariable ["EOT_isLent", false])}, EOT_clickCheckTime + 5] call _waitFor] call _assert;
	_listener setPosATL (_house getPos [20, 0]);
	private _spot = [_listener, AGLToASL (_house getPos [200, 0])] call EOT_fnc_findRadioCover;
	["combat_tactics", "there_is_cover_to_use_a_radio", _spot isNotEqualTo [] && {[_spot # 0, AGLToASL (_house getPos [200, 0]), 1] call EOT_fnc_isSpotHidden}, _spot] call _assert;
	deleteVehicle _listener;

	// --- Custody ---
	["custody_jailhouse", "jails_have_lockers", count EOT_jails >= 3 && {EOT_jails findIf {isNull (_x get "locker")} < 0}, count EOT_jails] call _assert;
	_guard = [_ground getPos [5, 0]] call _spawnGuard;
	private _house = createVehicle ["Land_HBarrier_Big_F", _ground getPos [2.5, 0], [], 0, "CAN_COLLIDE"];
	sleep 1;
	["custody_jailhouse", "walls_block_questions", !([_guard, _player] call EOT_fnc_hasSightline)] call _assert;
	deleteVehicle _house;
	private _state = createHashMapFromArray [["isSurrendering", false], ["challenge", createHashMap], ["wasDown", false], ["custody", createHashMapFromArray [["loosened", 20], ["isWorking", true], ["separatedSince", 5], ["downSince", -1], ["guard", _guard]]]];
	_player setVariable ["AT_Revive_isUnconscious", true, true];
	[_player, _state] call EOT_fnc_watchKnockout;
	["custody_jailhouse", "knockout_stops_work_on_the_cuffs", !((_state get "custody") get "isWorking") && {((_state get "custody") get "separatedSince") < 0}] call _assert;
	_player setVariable ["AT_Revive_isUnconscious", false, true];
	["custody_jailhouse", "done_work_on_the_cuffs_is_kept", ((_state get "custody") get "loosened") == 20] call _assert;
	["custody_jailhouse", "pose_with_tied_hands_exists", (call EOT_fnc_findCuffPose) != "", call EOT_fnc_findCuffPose] call _assert;
	["custody_jailhouse", "circle_has_a_picture_for_every_notch", fileExists ([0] call EOT_fnc_circleTexture) && {fileExists ([EOT_cuffNotches] call EOT_fnc_circleTexture)}] call _assert;
	private _downed = [_player] call EOT_fnc_playerState;
	_player setCaptive true;
	_player setVariable ["AT_Revive_isUnconscious", true, true];
	_downed set ["capture", createHashMapFromArray [["isWanted", true], ["downAt", time], ["calmSince", time - EOT_captureCalm], ["guard", objNull], ["giveUpAt", -1], ["reviveAt", -1]]];
	["custody_jailhouse", "guard_goes_to_somebody_who_is_down", [{!isNull ((_downed get "capture") getOrDefault ["guard", objNull])}, 5] call _waitFor] call _assert;
	["custody_jailhouse", "everybody_down_is_not_the_end_yet", [_player] call EOT_fnc_mayBeCaptured] call _assert;
	[_downed get "capture"] call EOT_fnc_dropCapture;
	_player setVariable ["AT_Revive_isUnconscious", false, true];
	_downed set ["capture", createHashMap];
	_player setCaptive false;
	["save_return_sanity", "pose_recovery_is_loaded", !isNil "EOT_fnc_recoverPose"] call _assert;

	// --- Places, power and fuel. These also hold with RHS and ACE ---
	private _areSitesReady = [{!isNil "EOT_contacts"}, 120] call _waitFor;
	["power_fuel_placement", "hubs_and_contacts_are_ready", _areSitesReady] call _assert;
	private _towns = (values EOT_hubs) select {!(_x get "isStation")};
	private _fuelPlaces = (values EOT_hubs) select {(_x get "pumps") isNotEqualTo []};
	["power_fuel_placement", "a_town_in_each_district", count _towns == 43, count _towns] call _assert;
	["power_fuel_placement", "stations_are_found", count _fuelPlaces > 5, count _fuelPlaces] call _assert;
	["power_fuel_placement", "pumps_of_the_map_are_closed", _fuelPlaces findIf {(_x get "pumps") findIf {getFuelCargo _x > 0 || {(_x getVariable ["ace_refuel_capacity", 0]) != -1}} >= 0} < 0] call _assert;
	private _sample = (_towns select [0, 8]) + (_fuelPlaces select [0, 4]);
	private _pads = [];
	{
		private _plan = [_x] call EOT_fnc_planHub;
		{
			_pads pushBack ((_plan get _x) # 0);
		} forEach ((keys _plan) select {_x in ["COUNTER", "GENERATOR", "SIGN", "VAN"]});
	} forEach _sample;
	["power_fuel_placement", "most_places_have_room", count _pads >= 2.5 * count _sample, [count _pads, count _sample]] call _assert;
	["power_fuel_placement", "nothing_stands_on_a_road", _pads findIf {isOnRoad _x || {surfaceIsWater _x}} < 0] call _assert;
	private _hub = _fuelPlaces # 0;
	_player setPosATL (_hub get "position");
	["power_fuel_placement", "place_wakes_near_a_player", [{_hub get "isAwake" && {_hub get "hasPeople"}}, 30] call _waitFor] call _assert;
	_hub set ["powerState", "OFF"];
	["power_fuel_placement", "pump_stops_with_the_power", ([damage ((_hub get "pumps") # 0) >= 0.9, [_hub] call EOT_fnc_hasMainPower, true, false] call EOT_fnc_pumpMode) == "HAND"] call _assert;
	_hub set ["powerState", "RUNNING"];
	private _generator = _hub getOrDefault ["generator", objNull];
	private _panel = createHashMapFromArray [["hub", _hub], ["object", _generator], ["kind", "GENERATOR"]];
	private _hasBlankPanel = ["RUNNING", "OFF", "NOFUEL", "FAULTY", "DESTROYED"] findIf {
		_hub set ["powerState", _x];
		_hub set ["generatorFuel", 600];
		private _view = [_player, _panel] call EOT_fnc_viewService;
		((_view param [2, []]) findIf {(_x # 0) == "INSPECT" && {_x # 3}}) < 0
	};
	["power_fuel_placement", "generator_panel_never_blanks", !isNull _generator && {_hasBlankPanel < 0}, _hasBlankPanel] call _assert;
	_hub set ["powerState", "RUNNING"];
	private _pump = (_hub get "pumps") # 0;
	_player setPosATL (_pump getPos [1.5, 0]);
	private _pocket = [_player] call EOT_fnc_pocketOf;
	_pocket set ["cash", 100];
	_hub set ["tank", 500];
	private _emptyCan = [getPosATL _player, 0] call EOT_fnc_placeCan;
	private _pumpPanel = createHashMapFromArray [["hub", _hub], ["object", _pump], ["kind", "PUMP"]];
	[_player, _pumpPanel, "CAN"] call EOT_fnc_usePump;
	private _pumpState = [_player] call EOT_fnc_playerState;
	private _pumping = _pumpState get "task";
	_pumping set ["startedAt", time - (_pumping get "duration") / 2];
	[_player, _pumpState] call EOT_fnc_endTask;
	["power_fuel_placement", "half_a_can_costs_half", (_pocket get "cash") == 80 && {(_emptyCan getVariable "EOT_litres") == 10} && {(_hub get "tank") == 490}, [_pocket get "cash", _emptyCan getVariable "EOT_litres"]] call _assert;
	[_player, _pumpPanel, "CAN"] call EOT_fnc_usePump;
	_pumping = _pumpState get "task";
	_pumping set ["startedAt", time - (_pumping get "duration")];
	_hub set ["powerState", "OFF"];
	[_player, _pumpState] call EOT_fnc_endTask;
	["power_fuel_placement", "blackout_cancels_old_offer", (_pocket get "cash") == 80 && {(_emptyCan getVariable "EOT_litres") == 10} && {(_hub get "tank") == 490}] call _assert;
	_hub set ["powerState", "RUNNING"];
	[_emptyCan] call EOT_fnc_removeService;
	deleteVehicle _emptyCan;
	private _pumpDamage = selectMax ((_hub get "pumps") apply {damage _x});
	_generator setDamage 1;
	sleep 3;
	["power_fuel_placement", "generator_blows_up_alone", selectMax ((_hub get "pumps") apply {damage _x}) <= _pumpDamage && {alive (_hub get "clerk") || {!(_hub get "hasClerk")}}, [isNull _generator, _pumpDamage, selectMax ((_hub get "pumps") apply {damage _x})]] call _assert;

	// --- What a district does about robberies, and that it ends ---
	_hub set ["powerState", "RUNNING"];
	private _hubId = _hub get "id";
	private _hubKey = [_hub get "position", A3E_VAR_Side_Ind] call EOT_fnc_adaptationKey;
	private _lesson = call EOT_fnc_createAdaptation;
	(EOT_memory get "districtAdaptation") set [_hubKey, _lesson];
	_lesson set ["fuel", createHashMapFromArray [["level", 2], ["lastAt", time], ["expiresAt", time + 1200]]];
	_player setPosATL ((_hub get "position") getPos [450, 0]);
	[_hub get "position"] call EOT_fnc_closeStations;
	["district_effects", "owner_goes_home", [{isNull (_hub get "clerk")}, 60] call _waitFor] call _assert;
	private _guardsOf = {
		private _found = [];
		{
			_found append units (_x get "group");
		} forEach (EOT_extraGuards getOrDefault [_hubId, []]);
		_found
	};
	["district_effects", "station_gets_a_guard", [{count (call _guardsOf) == EOT_shopGuards}, 60] call _waitFor, count (call _guardsOf)] call _assert;
	["district_effects", "guard_stands_off_the_road", (call _guardsOf) findIf {isOnRoad _x} < 0, (call _guardsOf) apply {getPosATL _x}] call _assert;
	["district_effects", "radio_tells_about_it", [{(EOT_radio get "log") findIf {"A guard for every station" in (_x # 2)} >= 0}, 40] call _waitFor] call _assert;
	(EOT_memory get "districtAdaptation") deleteAt _hubKey;
	["district_effects", "guard_is_taken_back", [{(call _guardsOf) isEqualTo [] && {!(_hubId in EOT_extraGuards)}}, 240] call _waitFor, count (call _guardsOf)] call _assert;
	["district_effects", "station_opens_again", ([_hub] call EOT_fnc_closureOf) == "" && {!(_hub get "hasClerk") || {[{alive (_hub get "clerk")}, 60] call _waitFor}}] call _assert;
	_player setPosATL (_hub get "position");

	// --- Fuel cans. The count decides how finely a can keeps its litres, so it is logged for both versions ---
	_hub set ["powerState", "RUNNING"];
	private _canRounds = call EOT_fnc_canRounds;
	["fuel_can_inventory", "can_has_a_round_for_each_litre", _canRounds >= EOT_canLitres, [EOT_canItem, _canRounds, getText (configFile >> "CfgMagazines" >> EOT_canItem >> "displayName"), isClass (configFile >> "CfgPatches" >> "ace_main")]] call _assert;
	_player addBackpack "B_AssaultPack_khk";
	[_player, [7]] call EOT_fnc_setCarriedCans;
	sleep 3;
	["fuel_can_inventory", "can_keeps_its_litres_in_the_inventory", ([_player] call EOT_fnc_carriedCans) isEqualTo [7], magazinesAmmo [_player, true]] call _assert;
	// DropMagazine on self creates a real holder. An empty one can disappear during the animation.
	private _nearbyPiles = {
		nearestObjects [_player, ["WeaponHolder", "WeaponHolderSimulated"], 5]
	};
	private _oldPiles = call _nearbyPiles;
	private _canPile = objNull;
	private _countCans = {
		params ["_cargo"];
		(_cargo select {(_x # 0) == EOT_canItem}) apply {_x # 1}
	};
	_player action ["DropMagazine", _player, EOT_canItem];
	private _isDropped = [{
		private _dropped = ((call _nearbyPiles) - _oldPiles) select {
			([magazinesAmmoCargo _x] call _countCans) isNotEqualTo []
		};
		_canPile = _dropped param [0, objNull];
		count _dropped == 1
		&& {([magazinesAmmoCargo _canPile] call _countCans) isEqualTo [[7, _canRounds] call EOT_fnc_roundsOfLitres]}
		&& {([_player] call EOT_fnc_carriedCans) isEqualTo []}
	}, 10] call _waitFor;
	private _cargoAfterDrop = ((call _nearbyPiles) - _oldPiles) apply {[typeOf _x, magazinesAmmoCargo _x]};
	["fuel_can_inventory", "can_survives_being_dropped", _isDropped, [_cargoAfterDrop, magazinesAmmo [_player, true]]] call _assert;
	private _recovered = false;
	if (_isDropped && {!isNull _canPile}) then {
		_player action ["TakeMagazine", _canPile, EOT_canItem];
		_recovered = [{
			([_player] call EOT_fnc_carriedCans) isEqualTo [7]
			&& {isNull _canPile || {([magazinesAmmoCargo _canPile] call _countCans) isEqualTo []}}
		}, 10] call _waitFor;
	};
	["fuel_can_inventory", "can_survives_being_picked_up", _recovered, magazinesAmmo [_player, true]] call _assert;
	_canPile = createVehicle ["GroundWeaponHolder", getPosATL _player, [], 0, "CAN_COLLIDE"];
	_canPile addMagazineAmmoCargo [EOT_canItem, 1, [13, _canRounds] call EOT_fnc_roundsOfLitres];
	[_canPile] call EOT_fnc_unpackCans;
	sleep 1;
	private _canObject = EOT_cans param [count EOT_cans - 1, objNull];
	["fuel_can_inventory", "dropped_can_is_a_fuel_can", typeOf _canObject == EOT_canObject && {(_canObject getVariable ["EOT_litres", -1]) == 13} && {([magazinesAmmoCargo _canPile] call _countCans) isEqualTo []}, [typeOf _canObject, magazinesAmmoCargo _canPile]] call _assert;
	// Only a measurement: an empty can does not depend on it
	_player addMagazine [EOT_canItem, 0];
	sleep 1;
	diag_log format ["EOT_MEASURE|can without rounds|%1", magazinesAmmo [_player, true]];
	[_player, []] call EOT_fnc_setCarriedCans;
	{
		[_x] call EOT_fnc_removeService;
		deleteVehicle _x;
	} forEach EOT_cans;

	// --- Shops, contacts and dealers ---
	["hubs_economy_underworld", "shop_sells_things_that_exist", count (_hub get "stock") > 6, keys (_hub get "stock")] call _assert;
	["hubs_economy_underworld", "every_kind_of_contact", ["SMUGGLER", "RESISTANCE", "FENCE"] findIf {private _kind = _x; (values EOT_contacts) findIf {(_x get "kind") == _kind} < 0} < 0] call _assert;
	private _cell = ((values EOT_contacts) select {(_x get "kind") == "RESISTANCE"}) # 0;
	private _member = ([_player] call EOT_fnc_playerState) get "id";
	private _unearned = [_player, _cell, 4] call EOT_fnc_listResistance;
	(_cell get "favours") pushBack _member;
	private _earned = [_player, _cell, 3] call EOT_fnc_listResistance;
	_cell set ["favours", (_cell get "favours") - [_member]];
	["hubs_economy_underworld", "cell_requires_help_and_offers_allied_pickup", _unearned findIf {(_x # 0) == "HANDOVER" && {_x # 3}} < 0 && {_earned findIf {(_x # 0) == "HANDOVER" && {_x # 3} && {"allied pickup" in (_x # 1)}} >= 0} && {_earned findIf {(_x # 0) in ["PASSAGE", "BARTER"]} < 0}] call _assert;
	private _fence = ((values EOT_contacts) select {(_x get "kind") == "FENCE"}) # 0;
	["hubs_economy_underworld", "fence_sells_things_that_exist", (_fence get "stock") findIf {(_x # 1) != "" && {([[_x # 1]] call EOT_fnc_findItemClass) == ""}} < 0, (_fence get "stock") apply {_x # 1}] call _assert;
	["hubs_economy_underworld", "launchers_can_be_sent", ([A3E_VAR_Side_Ind] call EOT_fnc_launcherTypes) isNotEqualTo []] call _assert;
	private _officer = [_ground] call _spawnGuard;
	_officer setVariable ["EOT_isCorrupt", true];
	_officer setBehaviour "SAFE";
	private _peer = [_ground getPos [9, 0]] call _spawnGuard;
	private _walletBefore = _pocket get "cash";
	_pocket set ["cash", 1000];
	private _refusal = [_player, _officer, "MINOR", false, true] call EOT_fnc_offerBribe;
	["hubs_economy_underworld", "nearby_peer_prevents_bribe", _refusal == "WITNESSED" && {(_pocket get "cash") == 1000}] call _assert;
	_peer setPosATL (_ground getPos [30, 0]);
	private _sale = [_player, _officer, "MINOR", false, true] call EOT_fnc_offerBribe;
	private _paid = 1000 - (_pocket get "cash");
	_officer setDamage 1;
	["hubs_economy_underworld", "cash_stays_on_fallen_officer", _sale == "TAKEN" && {_paid > 0} && {(_officer getVariable ["EOT_bribeCash", 0]) == _paid}] call _assert;
	_pocket set ["cash", _walletBefore];
	deleteVehicle _peer;
	deleteVehicle _officer;

	["hubs_economy_underworld", "interceptor_is_available_to_this_army", ([_command] call EOT_fnc_interceptorTypes) isNotEqualTo [] && {[_command] call EOT_fnc_canIntercept}] call _assert;
	["hubs_economy_underworld", "patrol_cars_have_no_weapons", ([_command] call EOT_fnc_patrolTypes) isNotEqualTo [] && {([_command] call EOT_fnc_patrolTypes) findIf {[_x] call EOT_fnc_isArmedType} < 0}, [_command] call EOT_fnc_patrolTypes] call _assert;

	// --- Calls in a fight, and the patrol car ---
	_command set ["contacts", []];
	EOT_radio deleteAt "localCalls";
	private _alertBeforeCall = _command get "alert";
	private _standingMast = ((EOT_radio get "masts") select {_x get "isIntact"}) # 0;
	_guard = [(_standingMast get "position") getPos [300, 0]] call _spawnGuard;
	private _place = [(_standingMast get "position") getPos [450, 0]] call EOT_fnc_quantizePosition;
	[createHashMapFromArray [["position", _place], ["speaker", _guard], ["side", side group _guard]]] call EOT_fnc_hearCall;
	private _heard = _command get "contacts";
	["calls_patrol", "shout_stays_local_even_near_mast", count _heard == 0, _heard] call _assert;
	["calls_patrol", "call_is_no_sighting", count ([_command] call DUO_fnc_findLatestSighting) == 0] call _assert;
	["calls_patrol", "shout_does_not_raise_alert", (_command get "alert") == _alertBeforeCall] call _assert;
	deleteVehicle _guard;
	_command set ["contacts", []];
	[_command, _place, 30, "SIGHT"] call DUO_fnc_reportContact;
	private _wasSent = [_command, (_command get "contacts") # 0] call EOT_fnc_sendPatrol;
	["calls_patrol", "patrol_is_sent", _wasSent] call _assert;
	private _patrol = (DUO_support select {(_x get "type") == "PATROL"}) param [0, createHashMap];
	private _members = _patrol getOrDefault ["members", []];
	private _car = _patrol getOrDefault ["vehicle", objNull];
	// Nobody has heard of the enemy for a long time, and the drive has taken too long
	_command set ["contacts", []];
	_patrol set ["target", _car getPos [200, 0]];
	_patrol set ["targetAt", -1e6];
	_patrol set ["unloadAt", 0];
	["calls_patrol", "everybody_gets_out_on_a_cold_trail", _wasSent && {[{(_patrol get "state") == "ON_FOOT"}, 30] call _waitFor} && {_members findIf {alive _x && {!isNull objectParent _x}} < 0}, [_patrol getOrDefault ["state", ""], count _members]] call _assert;
	["calls_patrol", "commander_leads_them", _wasSent && {(_patrol get "group") in ([] call DUO_fnc_enemyGroups)}] call _assert;
	sleep 20;
	["calls_patrol", "they_look_around_on_foot", _wasSent && {(_patrol get "state") == "ON_FOOT"} && {_members findIf {alive _x && {!isNull objectParent _x}} < 0}, _patrol getOrDefault ["state", ""]] call _assert;
	_patrol set ["lookUntil", 0];
	_patrol set ["hotAt", -1e6];
	["calls_patrol", "they_drive_home_together", _wasSent && {[{(_patrol get "state") == "LEAVING"}, 150] call _waitFor} && {_members findIf {alive _x && {objectParent _x != _car}} < 0}, _patrol getOrDefault ["state", ""]] call _assert;
	deleteVehicleCrew _car;
	deleteVehicle _car;

	// --- Papers, ferries and the radio ---
	["papers_ferry_spoof", "ports_are_in_deep_water", count EOT_ports == EOT_portCount && {(values EOT_ports) findIf {!([_x get "mooring", EOT_harbourDepth] call EOT_fnc_isDeepWater)} < 0}, count EOT_ports] call _assert;
	private _evidence = [];
	private _deliveryCar = createVehicle ["C_Offroad_01_F", _ground, [], 0, "CAN_COLLIDE"];
	_deliveryCar setDir 0;
	_player setPosATL (_ground getPos [3, 90]);
	private _firstJob = [_hub, _towns # 0, "DELIVERY"] call EOT_fnc_addJob;
	private _secondJob = [_hub, _towns # 1, "DELIVERY"] call EOT_fnc_addJob;
	[_player, _hub, _firstJob get "id"] call EOT_fnc_takeJob;
	private _moveParcel = {
		params ["_prefix"];
		private _rows = ([_player] call EOT_fnc_viewCarry) # 2;
		private _index = _rows findIf {((_x # 0) select [0, count _prefix]) == _prefix};
		if (_index < 0) exitWith {
			false
		};
		[_player, createHashMap, (_rows # _index) # 0] call EOT_fnc_useCarry;
		true
	};
	private _stowed = ["PARCEL:STOW:"] call _moveParcel;
	[_player, _hub, _secondJob get "id"] call EOT_fnc_takeJob;
	[_player, ["ID", "Test", "legit"] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
	private _wallet = [_player, [_player, "CARRY"] call EOT_fnc_personalService] call EOT_fnc_viewService;
	private _money = format ["%1 euros", ([_player] call EOT_fnc_pocketOf) get "cash"];
	["papers_ferry_spoof", "wallet_shows_money_and_id", (_wallet # 0) == "Open wallet" && {((_wallet # 1) # 0) == _money} && {(_wallet # 2) findIf {"Identity card" in (_x # 1)} >= 0}] call _assert;
	[_player, _evidence] call EOT_fnc_seizePapers;
	["papers_ferry_spoof", "arrest_takes_money_and_papers", ([_player] call EOT_fnc_pouchOf) isEqualTo [] && {count _evidence == 1} && {(([_player] call EOT_fnc_pocketOf) get "cash") == 0}] call _assert;
	_player setPosATL (_ground getPos [12, 90]);
	private _fetchedAway = ["PARCEL:FETCH:"] call _moveParcel;
	_player setPosATL (_ground getPos [3, 90]);
	private _fetchedHere = ["PARCEL:FETCH:"] call _moveParcel;
	["papers_ferry_spoof", "vehicle_parcel_stays_with_car", _stowed && {!_fetchedAway} && {_fetchedHere} && {[_player, _firstJob] call EOT_fnc_hasJobGoods} && {!([_player, _secondJob] call EOT_fnc_hasJobGoods)}] call _assert;
	[_player, _evidence, 0] call EOT_fnc_takeEvidence;
	["papers_ferry_spoof", "locker_returns_only_carried_parcel", [_player, _secondJob] call EOT_fnc_hasJobGoods && {count (([_player] call EOT_fnc_pocketOf) get "cargo") == 2}] call _assert;
	private _cashBefore = ([_player] call EOT_fnc_pocketOf) get "cash";
	_firstJob set ["deadline", time - 1];
	[_player, _towns # 0, _firstJob get "id"] call EOT_fnc_handOver;
	[_player, _towns # 1, _secondJob get "id"] call EOT_fnc_handOver;
	[_player, _towns # 1, _secondJob get "id"] call EOT_fnc_handOver;
	["papers_ferry_spoof", "only_unexpired_delivery_pays_once", (([_player] call EOT_fnc_pocketOf) get "cash") == _cashBefore + (_secondJob get "pay")] call _assert;
	call EOT_fnc_updateJobs;
	deleteVehicle _deliveryCar;
	["papers_ferry_spoof", "locker_gives_them_back", count ([_player] call EOT_fnc_pouchOf) == 1 && {_evidence isEqualTo []}] call _assert;
	[_player] call EOT_fnc_giveCodebook;
	private _book = ([_player] call EOT_fnc_pouchOf) # 1;
	private _wasValid = count ([_player] call EOT_fnc_validCodebook) > 0;
	private _question = createHashMapFromArray [["speaker", _player], ["channel", call EOT_fnc_armyChannel]];
	private _challenge = createHashMapFromArray [["transmission", _question], ["until", time - 1]];
	private _expired = createHashMapFromArray [["callback", _challenge]];
	private _choices = ([_player, _expired] call EOT_fnc_viewCallback) # 2;
	private _labels = _choices apply {_x # 1};
	["papers_ferry_spoof", "radio_shows_word_stall_and_cut", _labels isEqualTo [format ["Read Codebook Word (%1)", _book get "word"], "Stall (""Say again?"")", "Stay Silent / Cut Link"], _labels] call _assert;
	[_player, _expired, "WORD"] call EOT_fnc_answerCallback;
	["papers_ferry_spoof", "late_word_cannot_authorize_spoof", "callback" in _expired && {!((_choices # 0) # 3)}] call _assert;
	_book set ["channel", (_book get "channel") + 1];
	["papers_ferry_spoof", "codebook_dies_with_the_channel", _wasValid && {count ([_player] call EOT_fnc_validCodebook) == 0}] call _assert;
	([_player] call EOT_fnc_playerState) set ["pouch", []];

	// --- Rides and fists ---
	private _townIndex = (values EOT_hubs) findIf {!(_x get "isStation") && {((_x get "position") nearRoads 100) isNotEqualTo []}};
	private _town = (values EOT_hubs) # _townIndex;
	_player setPosATL (_town get "position");
	private _ready = [{
		alive (_town get "clerk") && {!isNull (_town getOrDefault ["busStop", objNull])}
	}, 60] call _waitFor;
	private _food = _town getOrDefault ["food", []];
	["rides", "seller_has_visible_stock", _ready && {count _food > 0} && {count _food == ((_town get "stock") get "MEAL")} && {_food findIf {isNull _x || {_x distance (_town get "clerk") > 3}} < 0}, count _food] call _assert;
	private _serviceAt = {
		params ["_object"];
		if (isNull _object) exitWith {""};
		_player setPosATL (getPosATL _object);
		private _service = [_player, _object] call EOT_fnc_findService;
		if (count _service == 0) exitWith {""};
		([_player, _service] call EOT_fnc_viewService) param [0, ""]
	};
	["rides", "sign_gives_local_directions", ([_town getOrDefault ["sign", objNull]] call _serviceAt) == (_town get "place")] call _assert;
	["rides", "shelter_shows_timetable", ([_town getOrDefault ["busStop", objNull]] call _serviceAt) == "Bus timetable"] call _assert;
	private _fleet = [A3E_Param_UseDLCLaws] call EOT_fnc_busFleet;
	private _busType = [_fleet] call EOT_fnc_pickClass;
	["rides", "bus_has_usable_passenger_seats", getNumber (configFile >> "CfgVehicles" >> _busType >> "transportSoldier") > 0 && {A3E_Param_UseDLCLaws == 1 || {_busType == "C_Van_01_transport_F"}}, _busType] call _assert;
	// Wait in town like a caller. Leaving the district causes distant traffic to be deleted.
	private _phone = _town getOrDefault ["phone", objNull];
	private _pickupPoint = _town get "position";
	if (!isNull _phone) then {
		_pickupPoint = getPosATL _phone;
	};
	_player setPosATL (_pickupPoint getPos [2, 0]);
	private _taxi = ["TAXI", EOT_taxiTypes, _pickupPoint] call EOT_fnc_sendRide;
	private _taxiCar = _taxi getOrDefault ["car", objNull];
	private _taxiDriver = _taxi getOrDefault ["driver", objNull];
	private _taxiActive = {
		alive _taxiCar && {alive _taxiDriver} && {driver _taxiCar == _taxiDriver} && {!(_taxi getOrDefault ["isOver", false])}
	};
	["rides", "taxi_finds_a_road", call _taxiActive, typeOf _taxiCar] call _assert;
	private _taxiStart = getPosATL _taxiCar;
	private _travelled = -1;
	private _departed = [{
		if !(call _taxiActive) exitWith {true};
		_travelled = _taxiCar distance2D _taxiStart;
		_travelled > 60
	}, 60] call _waitFor;
	["rides", "taxi_sets_off", _departed && {call _taxiActive} && {_travelled > 60}, _travelled] call _assert;
	private _arrived = [{
		!(call _taxiActive) || {(_taxi get "phase") == "WAITING" && {(_taxiCar distance2D (_taxi get "pickup")) < EOT_rideStopRange}}
	}, 240] call _waitFor;
	["rides", "taxi_gets_there", _arrived && {call _taxiActive} && {(_taxiCar getVariable ["EOT_service", ""]) == "Taxi"}, _taxi getOrDefault ["phase", "NO CAR"]] call _assert;
	if (call _taxiActive) then {
		[_taxi] call EOT_fnc_endRide;
	};
	_player setPosATL _ground;
	private _civilian = [_ground getPos [6, 0], 0] call EOT_fnc_createCivilian;
	private _crimes = missionNamespace getVariable ["A3E_Warcrime_Score", 0];
	[_civilian, 15, EOT_fnc_reportBeating, createHashMapFromArray [["look", []], ["description", "nobody"]]] call EOT_fnc_knockOut;
	sleep 5;
	["rides", "beaten_civilian_lives", alive _civilian && {lifeState _civilian == "INCAPACITATED"} && {(missionNamespace getVariable ["A3E_Warcrime_Score", 0]) == _crimes}, lifeState _civilian] call _assert;
	["rides", "beaten_civilian_wakes_up", [{lifeState _civilian != "INCAPACITATED"}, 40] call _waitFor, lifeState _civilian] call _assert;
	deleteVehicle _civilian;

	// --- Traffic on a side road ---
	// Somebody waits beside a side road, and every car that comes past him is counted
	private _sideRoads = [];
	{
		_sideRoads append ((_x nearRoads 400) select {
			((getRoadInfo _x) # 0) in ["TRACK", "ROAD"] && {[_x] call EOT_fnc_isDrivable} && {count (roadsConnectedTo _x) == 2}
		});
	} forEach ([0, 60, 120, 180, 240, 300] apply {A3E_StartPos getPos [2000, _x]});
	_sideRoads = _sideRoads call BIS_fnc_arrayShuffle;
	private _plan = [];
	private _sideRoad = objNull;
	{
		_player setPosATL (_x getPos [7, (_x getDir ((roadsConnectedTo _x) # 0)) + 90]);
		_plan = [_x, 0, [_player]] call EOT_fnc_planPass;
		if (_plan isNotEqualTo [] && {([getPosATL _player] call EOT_fnc_roadOf) == _x}) exitWith {
			_sideRoad = _x;
		};
	} forEach (_sideRoads select [0, 60]);
	["traffic", "side_road_has_a_route", !isNull _sideRoad, [count _sideRoads, count _plan]] call _assert;
	diag_log format ["EOT_MEASURE|side road|%1|%2", getPosATL _player, _plan apply {[_x get "kind", _x get "width", round (_x get "travelled")]}];
	private _planStart = diag_tickTime;
	[_sideRoad, 0, [_player]] call EOT_fnc_planPass;
	diag_log format ["EOT_MEASURE|seconds to plan one route|%1", diag_tickTime - _planStart];
	_player setCaptive true;
	_player setVariable ["EOT_custody", nil];
	_player setVariable ["EOT_nextCarAt", 0];
	private _knownCars = +EOT_passers;
	["traffic", "car_is_sent", [{(EOT_passers - _knownCars) isNotEqualTo []}, 60] call _waitFor, count EOT_passers] call _assert;
	private _newGroup = (EOT_passers - _knownCars) param [0, grpNull];
	["traffic", "car_starts_far_away", !isNull _newGroup && {(leader _newGroup distance2D _player) > EOT_passStart # 0 - 50}, leader _newGroup distance2D _player] call _assert;
	private _passedCars = [];
	private _passedAt = [];
	private _watchUntil = time + 300;
	while {time < _watchUntil} do {
		{
			if (side group driver _x == civilian && {_passedCars pushBackUnique _x >= 0}) then {
				_passedAt pushBack round (time - (_watchUntil - 300));
			};
		} forEach (_player nearEntities ["Car", 30]);
		sleep 0.5;
	};
	diag_log format ["EOT_MEASURE|cars within 30 m of a side road in 300 s|%1|%2", _passedAt, _passedCars apply {typeOf _x}];
	["traffic", "cars_pass_within_30_metres", count _passedCars >= 1, _passedAt] call _assert;
	private _carCount = {!isNull objectParent leader _x} count (A3E_CivilianCommuterGroups + EOT_passers);
	["traffic", "traffic_keeps_to_its_limit", _carCount <= A3E_MaxCivilianCommutersGroups, _carCount] call _assert;
	_player setCaptive false;

	// --- Guards who are knocked out, and things that travel with a prisoner ---
	_player setPosATL _ground;
	_guard = [_ground getPos [40, 0]] call _spawnGuard;
	[_guard, 20] call EOT_fnc_knockOut;
	sleep 5;
	["contacts_custody", "knocked_out_guard_lives", alive _guard && {lifeState _guard == "INCAPACITATED"}, [alive _guard, lifeState _guard]] call _assert;
	["contacts_custody", "he_wakes_up_again", [{alive _guard && {lifeState _guard != "INCAPACITATED"}}, 40] call _waitFor, lifeState _guard] call _assert;
	deleteVehicle _guard;
	private _yards = EOT_jails select {([_x] call EOT_fnc_yardOf) isNotEqualTo []};
	["contacts_custody", "most_jailhouses_have_a_yard", count _yards >= count EOT_jails - 1, [count _yards, count EOT_jails]] call _assert;
	private _jail = _yards # 0;
	[_jail] call EOT_fnc_mendFence;
	["contacts_custody", "yard_is_fenced", count (_jail get "fence") == count (call EOT_fnc_layFence), (_jail get "fence") apply {typeOf _x}] call _assert;
	private _yardCentre = AGLToASL (_jail get "yard");
	private _openSides = [0, 90, 180, 270] select {
		private _outside = AGLToASL ((_jail get "yard") getPos [EOT_yardHalf + 2, (_jail get "yardDirection") + _x + 15]);
		(lineIntersectsSurfaces [_yardCentre vectorAdd [0, 0, 1], _outside vectorAdd [0, 0, 1], objNull, objNull, true, 1, "GEOM", "NONE"]) isEqualTo []
	};
	["contacts_custody", "nobody_walks_through_the_fence", _openSides isEqualTo [], _openSides] call _assert;
	private _gateRay = {
		private _outside = ((_jail get "yard") getPos [EOT_yardHalf + 2, (_jail get "yardDirection") + 285]);
		lineIntersectsSurfaces [_yardCentre vectorAdd [0, 0, 1], (AGLToASL _outside) vectorAdd [0, 0, 1], objNull, objNull, true, 1, "GEOM", "NONE"]
	};
	[_jail] call EOT_fnc_openGate;
	["contacts_custody", "unlocking_opens_west_gate", [{(call _gateRay) isEqualTo []}, 6] call _waitFor, call _gateRay] call _assert;
	[_jail] call EOT_fnc_mendFence;
	["contacts_custody", "locking_restores_west_gate", [{(call _gateRay) isNotEqualTo []}, 3] call _waitFor] call _assert;
	private _inmate = [_jail get "yard", 0] call EOT_fnc_createCivilian;
	sleep 2;
	["contacts_custody", "prisoners_stand", stance _inmate == "STAND", stance _inmate] call _assert;
	deleteVehicle _inmate;
	[_jail] call EOT_fnc_lowerFence;
	private _truck = createVehicle [a3e_arr_Escape_ReinforcementTruck_vehicleClasses_Ind # 0, _ground getPos [60, 90], [], 0, "NONE"];
	private _box = createVehicle ["Box_NATO_Equip_F", _ground getPos [70, 90], [], 0, "NONE"];
	[_truck] call EOT_fnc_emptyCargo;
	[_box] call EOT_fnc_emptyCargo;
	_truck addItemCargoGlobal ["FirstAidKit", 3];
	[_truck, _box] call EOT_fnc_moveCargo;
	["contacts_custody", "gear_moves_from_truck_to_locker", (getItemCargo _box) isEqualTo [["FirstAidKit"], [3]] && {(getItemCargo _truck) isEqualTo [[], []]}] call _assert;
	_truck addItemCargoGlobal ["ToolKit", 1];
	private _wreck = createHashMapFromArray [["manifest", _truck], ["envelopes", []], ["jail", _jail]];
	private _salvage = [_wreck, _truck, _truck getPos [6, 90]] call EOT_fnc_salvageManifest;
	private _twice = [_wreck, _truck, _truck getPos [6, 90]] call EOT_fnc_salvageManifest;
	[_wreck] call EOT_fnc_unloadManifest;
	["contacts_custody", "wreck_can_only_be_salvaged_once", !isNull _salvage && {isNull _twice} && {(itemCargo _salvage) isEqualTo ["ToolKit"]} && {itemCargo _truck isEqualTo []} && {count itemCargo _box == 3}] call _assert;
	[_salvage] call EOT_fnc_removeService;
	deleteVehicle _salvage;
	private _route = _jail get "position";
	private _routeKey = [_route, A3E_VAR_Side_Ind] call EOT_fnc_adaptationKey;
	private _driver = [_truck getPos [6, 180]] call _spawnGuard;
	_driver moveInDriver _truck;
	private _districts = EOT_memory get "districtAdaptation";
	private _previous = _districts getOrDefault [_routeKey, createHashMap];
	_districts set [_routeKey, call EOT_fnc_createAdaptation];
	private _routes = EOT_memory getOrDefault ["ambushedRoutes", createHashMap, true];
	_routes set [_routeKey, time + 120];
	private _before = [_truck, _driver, _route] call EOT_fnc_armTransport;
	[_districts get _routeKey, "jailhouse", time] call EOT_fnc_raiseCategory;
	private _escorts = [_truck, _driver, _route] call EOT_fnc_armTransport;
	["contacts_custody", "reported_ambush_adds_two_armed_escorts", _before isEqualTo [] && {count _escorts == 2} && {_escorts findIf {!alive driver _x || {!([typeOf _x] call EOT_fnc_isArmedType)}} < 0}, _escorts apply {typeOf _x}] call _assert;
	{
		deleteVehicleCrew _x;
		deleteVehicle _x;
	} forEach (_before + _escorts);
	deleteVehicle _driver;
	_routes deleteAt _routeKey;
	_districts deleteAt _routeKey;
	if (count _previous > 0) then {
		_districts set [_routeKey, _previous];
	};
	[_truck] call EOT_fnc_burstTyres;
	sleep 1;
	["contacts_custody", "wire_bursts_tyres_of_this_version", ((getAllHitPointsDamage _truck) # 0) findIf {"wheel" in toLowerANSI _x && {(_truck getHitPointDamage _x) >= 1}} >= 0, typeOf _truck] call _assert;
	deleteVehicle _truck;
	deleteVehicle _box;

#endif
	// --- Locality and secrets ---
	private _headlessClients = entities "HeadlessClient_F";
	["mp_hc_locality", "headless_client_is_connected", _headlessClients findIf {owner _x > 2} >= 0] call _assert;
	EOT_foreignRequest = nil;
	[[], {
		if (!isServer && {!hasInterface}) then {
			[objNull] remoteExecCall ["EOT_fnc_requestTune", 2];
			missionNamespace setVariable ["EOT_foreignRequest", isNil "EOT_memory" && {isNil "EOT_ops"}, 2];
		};
	}] remoteExec ["call", -2];
	["mp_hc_locality", "memory_never_leaves_the_server", [{!isNil "EOT_foreignRequest"}, 10] call _waitFor && {EOT_foreignRequest}] call _assert;
	["mp_hc_locality", "foreign_requests_are_rejected", !([_player] call EOT_fnc_isFromOwner)] call _assert;

#ifndef EOT_INTERACTIONS_ONLY
	// A registered scheduler entry alone says nothing about what a traveller will actually meet.
	private _posts = A3E_Zones select {!isNil "_x" && {(_x get "type") == "ROADBLOCK"}};
	["world_guards", "co10_roadblock_exists", _posts isNotEqualTo [], count _posts] call _assert;
	// Earlier travel can leave the first checkpoint depleted. Prefer a first visit, then a return.
	private _checkpointIndex = A3E_Zones findIf {
		!isNil "_x" && {(_x get "type") == "ROADBLOCK"} && {!(_x get "initialized")}
	};
	if (_checkpointIndex < 0) then {
		_checkpointIndex = A3E_Zones findIf {
			!isNil "_x" && {(_x get "type") == "ROADBLOCK"} && {!(_x get "active")}
		};
	};
	if (_checkpointIndex < 0) then {
		_checkpointIndex = A3E_Zones findIf {!isNil "_x" && {(_x get "type") == "ROADBLOCK"}};
	};
	private _checkpointReady = false;
	private _checkpointDetails = [];
	if (_checkpointIndex >= 0) then {
		private _checkpoint = A3E_Zones # _checkpointIndex;
		private _returning = _checkpoint get "initialized";
		private _centre = getMarkerPos (_checkpoint get "marker");
		private _roads = (_centre nearRoads 300) select {
			(_x distance2D _centre) >= 200 && {[_x] call EOT_fnc_isDrivable} && {!surfaceIsWater getPosATL _x}
		};
		private _approachRoad = _roads param [0, objNull];
		private _start = _centre getPos [250, 90];
		if (!isNull _approachRoad) then {
			_start = getPosATL _approachRoad;
		};
		_player setPosATL _start;
		private _patrols = [];
		_checkpointReady = [{
			private _post = A3E_Zones # _checkpointIndex;
			_patrols = (_post getOrDefault ["groups", []]) select {
				alive leader _x && {isNull objectParent leader _x} && {(_x getVariable ["a3e_homeMarker", ""]) == (_post get "marker")}
			};
			(_post get "active") && {count _patrols >= ([2, 1] select _returning)}
		}, 20] call _waitFor;
		_checkpointDetails = [_checkpointIndex, _returning, _checkpoint get "active", _player distance2D _centre, count _patrols, count (_checkpoint getOrDefault ["groups", []])];
	};
	["world_guards", "approaching_roadblock_wakes_guard_patrols", _checkpointReady, _checkpointDetails] call _assert;
	["world_guards", "upstream_roaming_budgets", A3E_MaxAmbientAIGroups == 15 && {A3E_MaxMilitaryTrafficGroups >= 3} && {A3E_MinSpawnCircleDistance == 800} && {A3E_MaxSpawnCircleDistance == 1500} && {call DUO_fnc_isArmourAllowed}, [A3E_MaxAmbientAIGroups, A3E_MaxMilitaryTrafficGroups, A3E_MinSpawnCircleDistance, A3E_MaxSpawnCircleDistance]] call _assert;
	private _roadCrews = [];
	private _roaming = [{
		_roadCrews = (missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []]) select {
			private _car = _x getVariable ["A3E_groupVehicle", objNull];
			canMove _car && {alive driver _car} && {group driver _car == _x} && {!(_x getVariable ["DUO_exempt", false])}
		};
		_roadCrews isNotEqualTo [] && {A3E_AmbientAIGroups findIf {alive leader _x && {isNull objectParent leader _x}} >= 0}
	}, 45] call _waitFor;
	["world_guards", "foot_patrols_and_military_traffic_coexist", _roaming, [count A3E_AmbientAIGroups, _roadCrews apply {typeOf (_x getVariable ["A3E_groupVehicle", objNull])}]] call _assert;
	private _armouredTraffic = [{
		(missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []]) findIf {
			private _vehicle = _x getVariable ["A3E_groupVehicle", objNull];
			canMove _vehicle && {alive driver _vehicle} && {alive gunner _vehicle} && {_vehicle isKindOf "Tank" || {_vehicle isKindOf "Wheeled_APC_F"}}
		} >= 0
	}, 45] call _waitFor;
	["world_guards", "armour_roams_without_a_dispatch", _armouredTraffic, (missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []]) apply {typeOf (_x getVariable ["A3E_groupVehicle", objNull])}] call _assert;
	private _fields = A3E_Zones select {!isNil "_x" && {(_x get "type") == "AIRFIELD"}};
	private _field = _fields param [0, createHashMap];
	if (_fields isNotEqualTo []) then {
		_player setPosATL ((getMarkerPos (_field get "marker")) getPos [300, 0]);
	};
	private _fieldReady = [{
		_field getOrDefault ["active", false]
		&& {{alive leader _x && {isNull objectParent leader _x}} count (_field get "groups") >= 4}
	}, 20] call _waitFor;
	["world_guards", "main_airfield_has_infantry", _fieldReady] call _assert;
	private _armour = (_field getOrDefault ["groups", []]) apply {vehicle leader _x};
	private _manned = (_armour select {alive _x && {alive gunner _x}}) apply {typeOf _x};
	["world_guards", "main_airfield_has_manned_apc", (_manned arrayIntersect a3e_arr_ComCenDefence_lightArmorClasses) isNotEqualTo [], _manned] call _assert;
	["world_guards", "main_airfield_has_manned_tank", (_manned arrayIntersect a3e_arr_ComCenDefence_heavyArmorClasses) isNotEqualTo [], _manned] call _assert;

	// A moving aircraft outruns a road patrol. This earns escalation through a real alert,
	// without setting a support flag or bypassing the radio queue.
	private _beforeFlight = (DUO_support select {!(_x get "isRoutine")}) apply {_x get "vehicle"};
	private _availableFlights = (DUO_support select {
		(_x get "type") == "AIR_PATROL" && {(_x get "state") != "LEAVING"}
		&& {[_command, "SEARCH_HELICOPTER", _x get "group", _x get "vehicle"] call EOT_fnc_availableCrew}
	}) apply {_x get "vehicle"};
	private _reportVehicle = {
		params ["_plate", "_category", "_grid", "_armed"];
		private _details = createHashMapFromArray [
			["vehicleKey", _plate],
			["side", (_command get "sides") # 0],
			["category", _category],
			["isArmed", _armed],
			["moving", true]
		];
		["VEHICLE", _grid, 90, 300, 300, _details] call EOT_fnc_raiseAlert
	};
	private _orderWasHeard = {
		params ["_since", "_phrase"];
		(EOT_radio get "log") findIf {(_x # 0) >= _since && {_phrase in (_x # 2)}} >= 0
	};
	private _findFlight = {
		params ["_type", "_class", "_task", "_destination"];
		private _found = DUO_support select {
			private _craft = _x get "vehicle";
			(_x get "type") == _type
			&& {!(_craft in _beforeFlight)}
			&& {_craft isKindOf _class}
			&& {alive driver _craft}
			&& {side driver _craft in (_command get "sides")}
			&& {waypoints (_x get "group") findIf {
				waypointType _x == _task && {(waypointPosition _x distance2D _destination) < 100}
			} >= 0}
		};
		_found param [0, createHashMap]
	};
	private _flightAt = time;
	private _priorSupportTime = _command get "nextSupport";
	private _groundBeforeFlight = _command getOrDefault ["escalatedUntil", -1];
	private _firstGrid = [10000, 14500, 0];
	private _airAlert = ["PROBE-AIR", "AIR", _firstGrid, false] call _reportVehicle;
	private _flightLogged = (EOT_memory get "alerts") findIf {(_x get "id") == (_airAlert get "id") && {(_x get "vehicleKey") == "PROBE-AIR"}} >= 0;
	["reported_pursuit", "moving_flight_report_reaches_headquarters", _flightLogged && {(_command getOrDefault ["airTrail", []]) isNotEqualTo []}] call _assert;
	private _helicopter = createHashMap;
	private _loitering = [{
		_helicopter = ["SEARCH_HELICOPTER", "Helicopter", "LOITER", [12200, 14500, 0]] call _findFlight;
		count _helicopter > 0 && {[_flightAt, "Send the helicopter"] call _orderWasHeard}
	}, 40] call _waitFor;
	["reported_pursuit", "search_helicopter_loiters_ahead_of_report", _loitering, typeOf (_helicopter getOrDefault ["vehicle", objNull])] call _assert;
	private _used = _helicopter getOrDefault ["vehicle", objNull];
	private _unique = {(_x get "vehicle") == _used} count DUO_support == 1;
	["reported_pursuit", "one_controller_reuses_available_search_flight", _loitering && {_unique} && {_availableFlights isEqualTo [] || {_used in _availableFlights}}, [count _availableFlights, _used in _availableFlights]] call _assert;
	private _jetAt = time;
	["PROBE-AIR", "AIR", [11500, 14500, 0], false] call _reportVehicle;
	private _jet = createHashMap;
	private _intercepting = [{
		_jet = ["INTERCEPT", "Plane", "SAD", [14500, 14500, 0]] call _findFlight;
		count _jet > 0 && {[_jetAt, "Scramble an intercept jet"] call _orderWasHeard}
	}, 40] call _waitFor;
	["reported_pursuit", "second_report_sends_jet_ahead", _intercepting, typeOf (_jet getOrDefault ["vehicle", objNull])] call _assert;
	["reported_pursuit", "jet_relieves_search_helicopter", _intercepting && {_loitering} && {(_helicopter get "state") == "LEAVING"}] call _assert;
	["reported_pursuit", "air_reports_never_unlock_ground_support", (_command getOrDefault ["escalatedUntil", -1]) == _groundBeforeFlight, [_groundBeforeFlight, _command getOrDefault ["escalatedUntil", -1]]] call _assert;
	// End the air fixture before asking the same two-player headquarters for a road response.
	if (_intercepting) then {
		[_jet] call DUO_fnc_sendHome;
	};
	_command set ["nextSupport", _priorSupportTime];

	// Choose a real road clear of the test actor and all previous probes.
	private _roadGrid = [];
	private _wirePoint = [];
	private _rammerPoint = [];
	{
		private _ahead = [_x, 90] call EOT_fnc_findRoadAhead;
		private _farther = [_x, 90, 550] call EOT_fnc_findRoadAhead;
		if (_ahead isNotEqualTo [] && {_farther isNotEqualTo []} && {((_ahead # 0) distance2D (_farther # 0)) > 200}) exitWith {
			_roadGrid = _x;
			_wirePoint = _ahead # 0;
			_rammerPoint = _farther # 0;
		};
	} forEach [[10500, 11800, 0], [19200, 15500, 0], [9000, 20500, 0], [11800, 14500, 0]];
	private _usable = _roadGrid isNotEqualTo [];
	["reported_pursuit", "road_intercept_has_two_usable_approaches", _usable, _roadGrid] call _assert;
	private _posted = false;
	private _wired = false;
	private _pursuing = false;
	private _outpaced = false;
	private _patrolDetails = [];
	if (_usable) then {
		// Dispatch by radio near existing traffic and give the actual patrol time to respond.
		private _cars = (missionNamespace getVariable ["A3E_MilitaryTrafficGroups", []]) select {
			[_command, "PATROL", _x, _x getVariable ["A3E_groupVehicle", objNull]] call EOT_fnc_availableCrew
		};
		private _availableCars = _cars apply {_x getVariable ["A3E_groupVehicle", objNull]};
		private _firstRoad = _roadGrid getPos [2200, 270];
		if (_cars isNotEqualTo []) then {
			private _startCar = (_cars # 0) getVariable "A3E_groupVehicle";
			_firstRoad = _startCar getPos [1100, _roadGrid getDir _startCar];
		};
		private _patrolAt = time;
		["PROBE-LAND", "LAND", [_firstRoad] call EOT_fnc_quantizePosition, true] call _reportVehicle;
		private _choices = [_command, [["PATROL", 35], ["ARMOUR", 70]]] call EOT_fnc_limitSupport;
		private _patrolOnly = _choices isEqualTo [["PATROL", 35]];
		if (_patrolOnly) then {
			[_command, "PATROL"] call DUO_fnc_callSupport;
		};
		private _roadPatrol = createHashMap;
		private _answered = [{
			_roadPatrol = _command getOrDefault ["patrol", createHashMap];
			(_roadPatrol getOrDefault ["sentAt", -1]) >= _patrolAt && {[_patrolAt, "Send a patrol car"] call _orderWasHeard}
		}, 30] call _waitFor;
		if (_answered) then {
			sleep EOT_patrolChanceTime;
		};
		private _support = _roadPatrol getOrDefault ["support", createHashMap];
		private _responseCar = _support getOrDefault ["vehicle", objNull];
		private _gap = _responseCar distance2D _roadGrid;
		private _borrowedCar = _support getOrDefault ["fromTraffic", false];
		private _onRoad = _patrolOnly && {_answered} && {alive _responseCar} && {_gap >= EOT_patrolGap} && {(_command getOrDefault ["escalatedUntil", -1]) <= time}
			&& {_availableCars isEqualTo [] || {_borrowedCar && {_responseCar in _availableCars}}};
		private _previousUnits = allUnits;
		private _beforeWire = nearestObjects [_wirePoint, ["Land_Razorwire_F"], 10];
		private _reportedAt = time;
		["PROBE-LAND", "LAND", _roadGrid, true] call _reportVehicle;
		_outpaced = _onRoad && {_support getOrDefault ["stoodDown", false]} && {(_command getOrDefault ["escalatedUntil", -1]) > time};
		_patrolDetails = [_answered, typeOf _responseCar, _gap, count _cars, _borrowedCar, _support getOrDefault ["state", ""]];
		_posted = [{
			private _newSoldiers = (_wirePoint nearEntities ["CAManBase", 100]) - _previousUnits;
			private _carriers = _newSoldiers select {alive _x && {side group _x in (_command get "sides")} && {secondaryWeapon _x != ""}};
			(count _carriers >= 3) && {[_reportedAt, "Send an anti-tank team"] call _orderWasHeard}
		}, 35] call _waitFor;
		_wired = [{
			private _newWire = (nearestObjects [_wirePoint, ["Land_Razorwire_F"], 10]) - _beforeWire;
			_newWire findIf {alive _x && {isOnRoad (getPosATL _x)}} >= 0 && {[_reportedAt, "Put wire across the road"] call _orderWasHeard}
		}, 35] call _waitFor;
		private _beforeCars = vehicles select {(_x getVariable ["EOT_chasing", ""]) == "PROBE-LAND"};
		_reportedAt = time;
		["PROBE-LAND", "LAND", _roadGrid, true] call _reportVehicle;
		_pursuing = [{
			private _newCars = (vehicles - _beforeCars) select {(_x getVariable ["EOT_chasing", ""]) == "PROBE-LAND"};
			_newCars findIf {
				private _driver = driver _x;
				alive _driver && {local _driver} && {side group _driver in (_command get "sides")}
				&& {speedMode group _driver == "FULL"} && {abs speed _x > 2}
				&& {((expectedDestination _driver # 0) distance2D _roadGrid) < 100}
			} >= 0 && {[_reportedAt, "Send a pursuit car"] call _orderWasHeard}
		}, 35] call _waitFor;
	};
	["reported_pursuit", "second_ground_report_outpaces_real_patrol", _outpaced, _patrolDetails] call _assert;
	["reported_pursuit", "armed_report_posts_three_launcher_carriers", _posted, _wirePoint] call _assert;
	["reported_pursuit", "second_report_puts_wire_on_the_road", _wired, _wirePoint] call _assert;
	["reported_pursuit", "third_report_sends_a_rammer_to_the_grid", _pursuing, _rammerPoint] call _assert;

#endif
	sleep 10;
	removeMissionEventHandler ["EachFrame", _sampler];
	diag_log "EOT_DONE|";
};
call compile preprocessFileLineNumbers "Tests\eot\rules.sqf";
