/* Rules of Escape 2.0 that need no world: numbers and states in, numbers and states out. Runs in SQF-VM
   with Tests/eot/run_rules.sh, and in the game together with probes.sqf. Expected values come from the
   specification. */
if (isNil "EOT_gridSize") then {
	call compile preprocessFileLineNumbers "EOT\config.sqf";
	{
		call compile preprocessFileLineNumbers _x;
	} forEach [
		"EOT\Operations\fn_opsTraffic.sqf",
		"EOT\Core\fn_coreAI.sqf", "EOT\Core\fn_coreClock.sqf", "EOT\Radio\fn_radioRules.sqf", "EOT\Radio\fn_radioNets.sqf", "EOT\Radio\fn_radioChatter.sqf",
		"EOT\Combat\fn_combatTactics.sqf", "EOT\Combat\fn_combatHouses.sqf", "EOT\Memory\fn_memoryStore.sqf", "EOT\Memory\fn_memoryLooks.sqf", "EOT\Memory\fn_memoryExposure.sqf",
		"EOT\Custody\fn_custodyChallenge.sqf", "EOT\Custody\fn_custodyIdCheck.sqf", "EOT\Custody\fn_custodyBreakout.sqf", "EOT\Custody\fn_custodyJail.sqf", "EOT\Custody\fn_custodyCapture.sqf", "EOT\Custody\fn_custodyClothing.sqf",
		"EOT\UI\fn_uiStrips.sqf",
		"EOT\UI\fn_uiInput.sqf",
		"EOT\Core\fn_corePlacement.sqf", "EOT\Economy\fn_economyHubs.sqf", "EOT\Economy\fn_economyPower.sqf", "EOT\Economy\fn_economyCans.sqf", "EOT\Economy\fn_economyShops.sqf", "EOT\Economy\fn_economyJobs.sqf", "EOT\Core\fn_coreServices.sqf", "EOT\Papers\fn_papersPouch.sqf", "EOT\Papers\fn_papersInspection.sqf", "EOT\Papers\fn_papersFerries.sqf", "EOT\Operations\fn_opsContacts.sqf", "EOT\Operations\fn_opsPursuit.sqf", "EOT\Economy\fn_economyUnderworld.sqf",
		"EOT\Custody\fn_custodyYard.sqf", "EOT\Custody\fn_custodyShift.sqf", "EOT\Custody\fn_custodyTransport.sqf", "EOT\Radio\fn_radioSpoof.sqf", "EOT\Operations\fn_opsSupport.sqf", "EOT\Operations\fn_opsPatrol.sqf", "EOT\Operations\fn_opsDistrict.sqf", "EOT\Combat\fn_combatReactions.sqf",
		"EOT\Operations\fn_opsMap.sqf", "EOT\Operations\fn_opsLeads.sqf", "EOT\Economy\fn_economyDrivers.sqf",
		"EOT\Economy\fn_economyRides.sqf", "EOT\Economy\fn_economyBuses.sqf", "EOT\Economy\fn_economyBrawls.sqf",
		"EOT\Economy\fn_economyTraffic.sqf"
	];
};

private _check = {
	params ["_name", "_isRight"];
	diag_log format ["EOT_RULE|%1|%2", ["FAIL", "PASS"] select _isRight, _name];
};
["full_signal_next_to_sender", ([0, 3000] call EOT_fnc_signalBars) == 5] call _check;
["three_bars_at_half_range", ([1500, 3000] call EOT_fnc_signalBars) == 3] call _check;
["no_signal_at_end_of_range", ([3000, 3000] call EOT_fnc_signalBars) == 0] call _check;
["lost_mast_costs_two_bars", ([1500, 3000, true] call EOT_fnc_signalBars) == 1] call _check;
["two_bars_are_partial", ([2] call EOT_fnc_readability) == "PARTIAL"] call _check;
["partial_message_has_gaps", (["one two three four", 1, 2, 90, true] call EOT_fnc_projectMessage) isEqualTo ["one two [...] four", "Unknown", "PARTIAL"]] call _check;
["clear_message_without_finder_has_no_origin", (["hello", 1, 4, 90, false] call EOT_fnc_projectMessage) isEqualTo ["hello", "", "CLEAR"]] call _check;
["clear_message_with_finder_has_origin", (["hello", 1, 4, 225, true] call EOT_fnc_projectMessage) isEqualTo ["hello", "SW", "CLEAR"]] call _check;
["north_wraps_around", ([350] call EOT_fnc_compassName) == "N"] call _check;
["call_index_has_two_digits", ([47, 103] call EOT_fnc_formatCall) == "CH47 · 03"] call _check;
["net_shift_waits_for_cooldown", !([500, 0, false] call EOT_fnc_mayShift)] call _check;
["compromised_net_shifts_at_once", [500, 400, true] call EOT_fnc_mayShift] call _check;
["vehicle_radio_needs_fuel", !([true, 0, true] call EOT_fnc_isVehicleRadioUsable)] call _check;
["squad_does_not_repeat_itself", ([5, 100, 4, 1] call EOT_fnc_mayCallOut) == "NEVER"] call _check;
["flank_call_waits_behind_contact", ([1000, 0, 3, 3] call EOT_fnc_mayCallOut) == "WAIT"] call _check;
["retreat_interrupts_lesser_calls", ([1000, 2.5, 4, 1] call EOT_fnc_mayCallOut) == "NOW"] call _check;
["combat_pause_between_routine_calls", ([100, 4, 1, 1] call EOT_fnc_mayCallOut) == "NEVER"] call _check;
["combat_observation_needs_visible_target", ([false, true, true, [5, 0, 0], 180] call EOT_fnc_observedDeed) isEqualTo ["", ""]] call _check;
["combat_movement_follows_travel_not_aim", ([true, false, false, [-5, 0, 0], 180] call EOT_fnc_observedDeed) isEqualTo ["RUNNING", "west"]] call _check;
["small_talk_is_dropped_when_busy", ([1000, 1, 1, 3] call EOT_fnc_mayCallOut) == "NEVER"] call _check;
["polo_is_civilian", ["U_C_Poloshirt_blue"] call EOT_fnc_isCivilianUniform] call _check;
["combat_uniform_is_not_civilian", !(["U_B_CombatUniform_mcam"] call EOT_fnc_isCivilianUniform)] call _check;
["uniform_alone_alarms_nobody", [["", ""], false] call EOT_fnc_looksHarmless] call _check;
["armour_helmet_or_weapon_does", !([["V_PlateCarrier1_rgr", ""], false] call EOT_fnc_looksHarmless) && {!([["", "H_HelmetB"], false] call EOT_fnc_looksHarmless)} && {!([["", ""], true] call EOT_fnc_looksHarmless)}] call _check;
["changing_unseen_shakes_them_off", ([false, true, false] call EOT_fnc_judgeChange) == "LOST"] call _check;
["changing_in_view_gains_nothing", ([true, true, false] call EOT_fnc_judgeChange) == "SEEN"] call _check;
["changing_into_a_wanted_look_gains_nothing", ([false, true, true] call EOT_fnc_judgeChange) == "NOTHING"] call _check;
["nobody_hunted_has_nothing_to_gain", ([false, false, false] call EOT_fnc_judgeChange) == "NOTHING"] call _check;
["plate_is_the_same_everywhere", (["2:45"] call EOT_fnc_makePlate) == (["2:45"] call EOT_fnc_makePlate)] call _check;
["plate_differs_between_vehicles", (["2:45"] call EOT_fnc_makePlate) != (["2:46"] call EOT_fnc_makePlate)] call _check;
["place_is_rounded", ([[1013, 1037, 9]] call EOT_fnc_quantizePosition) isEqualTo [1025, 1025, 0]] call _check;
["heading_is_rounded", ([350] call EOT_fnc_quantizeHeading) == 0] call _check;
["third_order_token_is_the_last", !(([[10, 20, 30], 5, 60, 3] call EOT_fnc_takeToken) # 0)] call _check;
["order_token_comes_back", ([[10, 20, 30], 15, 60, 3] call EOT_fnc_takeToken) isEqualTo [true, [20, 30, 75]]] call _check;
["runner_reach_grows", ([createHashMapFromArray [["kind", "RUNNER"], ["createdAt", 0]], 100] call EOT_fnc_alertReach) == 295] call _check;
["runner_reach_has_a_limit", ([createHashMapFromArray [["kind", "RUNNER"], ["createdAt", 0]], 1000] call EOT_fnc_alertReach) == 500] call _check;
["clean_check_calms_the_post", ([10, true, true, true, true, true, false] call EOT_fnc_scoreExposure) == 0] call _check;
["known_face_beats_a_clean_check", ([100, false, false, false, false, true, true] call EOT_fnc_scoreExposure) >= 60] call _check;
["last_warning_after_three_seconds", (["DEMAND", 3, false, false, false] call EOT_fnc_nextChallengePhase) == "LAST_WARNING"] call _check;
["refusal_five_seconds_later", (["LAST_WARNING", 8, false, false, false] call EOT_fnc_nextChallengePhase) == "REFUSED"] call _check;
["running_is_bolting_and_not_refusing", (["LAST_WARNING", 9, false, true, false] call EOT_fnc_nextChallengePhase) == "BOLTED"] call _check;
["driver_gets_time_to_step_out", !([true, 4] call EOT_fnc_canBeginCheck) && {[true, 5] call EOT_fnc_canBeginCheck} && {[false, 0] call EOT_fnc_canBeginCheck}] call _check;
["pat_down_needs_close_continuous_sight", [1.9, true] call EOT_fnc_canSearchHere && {!([2.4, true] call EOT_fnc_canSearchHere)} && {!([1.9, false] call EOT_fnc_canSearchHere)}] call _check;
private _gunsCarried = ["rifle", "launcher", "pistol"];
["sidearm_hidden_in_holster", !([_gunsCarried, "", "AmovPercMstpSnonWnonDnon"] call EOT_fnc_weaponShows)] call _check;
["sidearm_in_hand_is_visible", [_gunsCarried, "pistol", "AmovPercMstpSlowWpstDnon"] call EOT_fnc_weaponShows] call _check;
["holster_key_conceals_long_gun", !([_gunsCarried, "", ""] call EOT_fnc_weaponShows) && {!([_gunsCarried, "rifle", "AmovPercMstpSnonWnonDnon"] call EOT_fnc_weaponShows)}] call _check;
["redrawing_rifle_ends_concealment", [_gunsCarried, "rifle", "AmovPercMstpSrasWrflDnon"] call EOT_fnc_weaponShows] call _check;
["pat_down_misses_sidearms", !([[2, 2, 4096]] call EOT_fnc_searchFindsGun)] call _check;
["pat_down_finds_packed_long_guns", [[2, 1]] call EOT_fnc_searchFindsGun && {[[4]] call EOT_fnc_searchFindsGun}] call _check;
["surrender_exit_keeps_hands_during_check", [true, false, "CHECK"] call EOT_fnc_keepSurrender && {[true, false, "ANSWERED"] call EOT_fnc_keepSurrender}] call _check;
["surrender_exit_stops_on_release_or_cuffs", !([false, false, ""] call EOT_fnc_keepSurrender) && {!([true, true, ""] call EOT_fnc_keepSurrender)} && {!([true, false, "ESCORT"] call EOT_fnc_keepSurrender)}] call _check;
["clean_answer_means_release", ([[], "explain", 0] call EOT_fnc_judgeCheck) == "RELEASE"] call _check;
["evidence_means_arrest", ([["carries a weapon"], "explain", 1] call EOT_fnc_judgeCheck) == "ARREST"] call _check;
["fight_comes_before_prisoners", ([true, 99, false] call EOT_fnc_judgeCapture) == "WAIT"] call _check;
["new_fight_calls_the_captor_back", ([true, 0, true] call EOT_fnc_judgeCapture) == "BREAK_OFF"] call _check;
["calm_squad_sends_a_captor", ([false, EOT_captureCalm, false] call EOT_fnc_judgeCapture) == "SEND"] call _check;
["prisoner_may_walk_ahead", !([40, 60, 60] call EOT_fnc_hasLeftEscort)] call _check;
["prisoner_who_turns_round_is_bolting", [40, 80, 60] call EOT_fnc_hasLeftEscort] call _check;
["ambush_needs_a_completed_report", ([2, -1, 10] call EOT_fnc_escortCount) == 0] call _check;
["ambushed_route_gets_two_armed_escorts", ([1, 200, 100] call EOT_fnc_escortCount) == 2 && {([1, 200, 200] call EOT_fnc_escortCount) == 0} && {([0, 200, 100] call EOT_fnc_escortCount) == 0}] call _check;
["overdue_search_uses_departure_and_jail", ([[1028, 2028, 0], [4000, 5000, 0]] call EOT_fnc_overdueGrid) isEqualTo [2525, 3525, 0]] call _check;
["no_guard_survives_to_report", ([false, false, false, false] call EOT_fnc_transportAlarm) == "OVERDUE"] call _check;
["broken_truck_alone_is_not_an_ambush", ([true, false, false, false] call EOT_fnc_transportAlarm) == "STOPPED" && {([true, true, false, false] call EOT_fnc_transportAlarm) == "AMBUSH"}] call _check;
["lost_driver_counts_as_an_ambush", ([true, false, true, false] call EOT_fnc_transportAlarm) == "AMBUSH"] call _check;
["teammate_without_fight_means_waiting", ([true, false] call EOT_fnc_chooseBreakout) == "WAIT"] call _check;
["loosening_goes_on_where_it_stopped", ([10, "WAIT"] call EOT_fnc_loosenCuffs) == 11] call _check;
["fight_loosens_five_times_as_fast", ([10, "RESCUE"] call EOT_fnc_loosenCuffs) == 15] call _check;
["circle_never_gets_more_than_full", ([22, "RESCUE"] call EOT_fnc_loosenCuffs) == EOT_cuffNotches] call _check;
private _restAt = 0;
private _poses = 0;
for "_tick" from 1 to 80 do {
	private _step = [_restAt, _tick / 20, true, false, false] call EOT_fnc_cuffPoseStep;
	_restAt = _step # 0;
	if ((_step # 1) == "APPLY") then {
		_poses = _poses + 1;
	};
};
["cuff_pose_once_per_stop", _poses == 1] call _check;
["cuff_pose_releases_on_step", ([-1, 5, true, true, true] call EOT_fnc_cuffPoseStep) isEqualTo [5, "CLEAR"]] call _check;
["cuff_pose_returns_after_walking", ([5, 6, true, false, false] call EOT_fnc_cuffPoseStep) isEqualTo [-1, "APPLY"]] call _check;
["cuff_pose_leaves_seated_or_downed_alone", ([-1, 7, false, false, true] call EOT_fnc_cuffPoseStep) isEqualTo [7, ""]] call _check;
["alone_means_solo_breakout", ([false, false] call EOT_fnc_chooseBreakout) == "SOLO"] call _check;
["long_text_is_split_at_spaces", (["aaa bbb ccc", 7] call EOT_fnc_paginate) isEqualTo ["aaa bbb", "ccc"]] call _check;
["day_lasts_45_minutes", ([12, 6, 18] call EOT_fnc_clockSpeed) == 16] call _check;
["night_lasts_15_minutes", ([2, 6, 18] call EOT_fnc_clockSpeed) == 48] call _check;
["small_squad_does_not_assault", ([true, 60, 3, 0] call EOT_fnc_chooseAssault) == ""] call _check;
["entry_proceeds_without_stuck_soldier", ([3, 2, 8] call EOT_fnc_entryReady) isEqualTo true && {([3, 2, 1] call EOT_fnc_entryReady) isEqualTo false}] call _check;
["no_door_call_until_arrival", ([3, 0, 90] call EOT_fnc_entryReady) isEqualTo false && {([3, 3, 0] call EOT_fnc_entryReady) isEqualTo true}] call _check;
["house_is_cleared_and_not_rushed", ([true, 60, 6, 0] call EOT_fnc_chooseAssault) == "HOUSE"] call _check;
["far_house_is_left_alone", ([true, 300, 6, 0] call EOT_fnc_chooseAssault) == ""] call _check;
["open_ground_is_crossed_in_turns", ([false, 120, 6, 0] call EOT_fnc_chooseAssault) == "BOUND"] call _check;
["nobody_bounds_at_close_range", ([false, 20, 6, 0] call EOT_fnc_chooseAssault) == ""] call _check;
["ground_floor_comes_first", ([[[0, 0, 3], [9, 0, 0], [5, 0, 0]], [0, 0, 0]] call EOT_fnc_orderRooms) isEqualTo [[5, 0, 0], [9, 0, 0], [0, 0, 3]]] call _check;
["directions_meet_at_north", [358, 3] call EOT_fnc_isSameDirection && {!([0, 20] call EOT_fnc_isSameDirection)}] call _check;
["only_enemy_is_he", ([1, 1] call EOT_fnc_callForm) == 0] call _check;
["one_of_several_is_one_of_them", ([1, 4] call EOT_fnc_callForm) == 1] call _check;
["several_are_counted", ([3, 4] call EOT_fnc_callForm) == 2] call _check;
["split_team_is_described", ([[0, 5, 90]] call EOT_fnc_describeSpread) == "two north, one east"] call _check;
["team_in_one_place_is_not_split", ([[20, 25, 30]] call EOT_fnc_describeSpread) == ""] call _check;
["several_enemies_allow_earlier_repeats", ([15, 15, 2, 2, EOT_callRepeatTimeMany] call EOT_fnc_mayCallOut) == "NOW"] call _check;

// --- Places, power and fuel ---
private _road = [[[0, 0, 0], [20, 0, 0], 6]];
["pad_on_a_road_is_refused", !([[10, 2, 0], 1, _road] call EOT_fnc_isClearOfRoads)] call _check;
["pad_reaching_onto_the_shoulder_is_refused", !([[10, 4, 0], 2, _road] call EOT_fnc_isClearOfRoads)] call _check;
["pad_beside_the_road_is_fine", [[10, 9, 0], 2, _road] call EOT_fnc_isClearOfRoads] call _check;
["pad_rejects_a_drop_at_the_centre", !([1, [6, 6, 6.5], 1] call EOT_fnc_isPadLevel)] call _check;
["pad_relaxes_only_on_second_pass", !([0.97, [5, 5.4], 0] call EOT_fnc_isPadLevel) && {[0.97, [5, 5.4], 1] call EOT_fnc_isPadLevel}] call _check;
["road_ends_where_it_ends", [[32, 0, 0], 2, _road] call EOT_fnc_isClearOfRoads] call _check;
["running_generator_burns_fuel", (["RUNNING", 100, 180, 40] call EOT_fnc_stepPower) isEqualTo ["RUNNING", 60, 180]] call _check;
["battery_takes_over_when_fuel_runs_out", (["RUNNING", 30, 180, 90] call EOT_fnc_stepPower) isEqualTo ["NOFUEL", 0, 120]] call _check;
["battery_lasts_three_minutes", ((["OFF", 500, 180, 179] call EOT_fnc_stepPower) # 2) == 1 && {((["OFF", 500, 180, 181] call EOT_fnc_stepPower) # 2) == 0}] call _check;
["battery_charges_a_fifth_as_fast", (["RUNNING", 500, 0, 100] call EOT_fnc_stepPower) isEqualTo ["RUNNING", 400, 20]] call _check;
private _terminalSupply = createHashMapFromArray [["powerState", "OFF"], ["battery", 1]];
["terminal_uses_last_second_of_backup", [true, false, _terminalSupply] call EOT_fnc_terminalOnline] call _check;
_terminalSupply set ["battery", 0];
["flat_battery_stops_fixed_devices", !([true, false, _terminalSupply] call EOT_fnc_terminalOnline) && {!([_terminalSupply] call EOT_fnc_hasPhonePower)}] call _check;
_terminalSupply set ["powerState", "RUNNING"];
["power_cannot_bypass_lost_mast_or_used_terminal", [true, false, _terminalSupply] call EOT_fnc_terminalOnline && {!([false, false, _terminalSupply] call EOT_fnc_terminalOnline)} && {!([true, true, _terminalSupply] call EOT_fnc_terminalOnline)}] call _check;
["every_generator_can_be_inspected", ["RUNNING", "OFF", "NOFUEL", "FAULTY", "DESTROYED"] findIf {!("INSPECT" in ([_x] call EOT_fnc_generatorVerbs))} < 0] call _check;
["broken_generator_offers_a_repair", "REPAIR" in (["FAULTY"] call EOT_fnc_generatorVerbs) && {!("REPAIR" in (["DESTROYED"] call EOT_fnc_generatorVerbs))}] call _check;
["fuel_is_limited_by_the_wallet", ([50, 1000, 31, 2] call EOT_fnc_litresForSale) == 15] call _check;
["fuel_is_limited_by_the_tank", ([50, 12, 500, 2] call EOT_fnc_litresForSale) == 12] call _check;
["free_fuel_needs_no_money", ([50, 1000, 0, 0] call EOT_fnc_litresForSale) == 50] call _check;
["interrupted_pump_bills_only_whole_litres", (["PAID", 2, ["PAID", 2], 20, 0.43, 10, 80, 22] call EOT_fnc_pumpDelivery) == 8] call _check;
["outage_stops_motorised_pumping", (["PAID", 2, ["HAND", 2], 20, 1, 20, 80, 55] call EOT_fnc_pumpDelivery) == 0] call _check;
["expired_holdup_cannot_drain_tank", (["FREE", 0, ["PAID", 2], 20, 1, 20, 80, 55] call EOT_fnc_pumpDelivery) == 0] call _check;
["can_reads_as_it_was_filled", ([0, 1, 2, 7, 13, 19, 20] apply {[[_x, 30] call EOT_fnc_roundsOfLitres, 30] call EOT_fnc_litresOfRounds}) isEqualTo [0, 1, 2, 7, 13, 19, 20]] call _check;
["full_can_has_every_round", ([20, 30] call EOT_fnc_roundsOfLitres) == 30 && {([1, 30] call EOT_fnc_roundsOfLitres) > 0}] call _check;
["packing_cans_together_creates_no_fuel", ([3 * ([1, 30] call EOT_fnc_roundsOfLitres), 30] call EOT_fnc_litresOfRounds) <= 3 && {([2 * ([7, 30] call EOT_fnc_roundsOfLitres), 30] call EOT_fnc_litresOfRounds) <= 14}] call _check;
private _litres = 7;
for "_number" from 1 to 200 do {
	_litres = [[_litres + 5, 30] call EOT_fnc_roundsOfLitres, 30] call EOT_fnc_litresOfRounds;
	_litres = [[_litres - 5, 30] call EOT_fnc_roundsOfLitres, 30] call EOT_fnc_litresOfRounds;
};
["filling_and_pouring_creates_no_fuel", _litres == 7] call _check;
["full_tank_leaves_the_rest_in_the_can", ([20, 1, 7.9] call EOT_fnc_litresPoured) == 7 && {([20, 1, 0.4] call EOT_fnc_litresPoured) == 0}] call _check;
["breaking_off_keeps_the_rest_in_the_can", ([20, 0.5, 100] call EOT_fnc_litresPoured) == 10 && {([20, 0, 100] call EOT_fnc_litresPoured) == 0}] call _check;
["part_of_a_litre_is_neither_sold_nor_paid", ([9.7, 1000, 100, 2] call EOT_fnc_litresForSale) == 9 && {([9.7, 1000, 1, 2] call EOT_fnc_litresForSale) == 0}] call _check;
["broken_generator_takes_no_fuel", (["FAULTY", 0] call EOT_fnc_generatorRoom) == 0 && {(["NOFUEL", 0] call EOT_fnc_generatorRoom) == 20} && {(["RUNNING", 1350] call EOT_fnc_generatorRoom) == 10}] call _check;
["blown_pump_gives_nothing", ([true, true, true, false] call EOT_fnc_pumpMode) == "BROKEN"] call _check;
["pump_without_power_is_worked_by_hand", ([false, false, true, false] call EOT_fnc_pumpMode) == "HAND"] call _check;
["attendant_wants_money", ([false, true, true, false] call EOT_fnc_pumpMode) == "PAID"] call _check;
["unstaffed_pump_is_locked", ([false, true, false, false] call EOT_fnc_pumpMode) == "LOCKED"] call _check;
["forced_pump_is_free", ([false, true, true, true] call EOT_fnc_pumpMode) == "FREE"] call _check;
["near_place_wakes", ([[["a", 340, false], ["b", 360, false]], [350, 500], [8, 10]] call EOT_fnc_chooseAwake) isEqualTo ["a"]] call _check;
["place_stays_awake_for_a_while", ([[["a", 490, true], ["b", 510, true]], [350, 500], [8, 10]] call EOT_fnc_chooseAwake) isEqualTo ["a"]] call _check;
["new_places_stop_at_the_target", count ([[["a", 1, false], ["b", 2, false], ["c", 3, false]], [350, 500], [2, 3]] call EOT_fnc_chooseAwake) == 2] call _check;
["farthest_place_is_dropped_first", ([[["d", 100, true], ["c", 200, true], ["b", 300, true], ["a", 400, true]], [350, 500], [2, 3]] call EOT_fnc_chooseAwake) isEqualTo ["d", "c", "b"]] call _check;
["one_hub_for_each_district", count ([[[[100, 100, 0], 0, "RECTANGLE", [30, 30]], [[200, 100, 0], 0, "RECTANGLE", [90, 30]], [[3100, 100, 0], 0, "RECTANGLE", [10, 10]]]] call EOT_fnc_groupDistricts) == 2] call _check;

// --- Shops, jobs and tasks ---
["wanted_customer_is_sent_away", ([true, false, true] call EOT_fnc_shopAnswer) == "REFUSED"] call _check;
["market_sign_points_inside", (["SERVE", true, 9, "north"] call EOT_fnc_counterNotice) == "Shop inside, 9 m north. Use Ctrl+E at the counter."] call _check;
["market_sign_explains_empty_stall", (["ALONE", false, 4, "east"] call EOT_fnc_counterNotice) == "No seller on duty. Goods outside, 4 m east."] call _check;
["closed_shop_serves_nobody", ([true, true, false] call EOT_fnc_shopAnswer) == "CLOSED"] call _check;
private _loot = [true] call EOT_fnc_listGoods;
["shop_loot_excludes_meal", _loot findIf {(_x # 0) == "MEAL"} < 0] call _check;
["shop_loot_keeps_supplies", _loot findIf {(_x # 0) == "SPARE"} >= 0] call _check;
["meal_requires_normal_sale", ([false] call EOT_fnc_listGoods) findIf {(_x # 0) == "MEAL" && {(_x # 2) == EOT_mealPrice}} >= 0] call _check;
["till_does_not_tell_its_contents", ([false] call EOT_fnc_describeTill) == "Till: locked (unknown)"] call _check;
["deadline_goes_on_in_a_cell", (["TAKEN", 100, 101] call EOT_fnc_jobState) == "EXPIRED"] call _check;
private _parcelJob = createHashMapFromArray [["state", "TAKEN"], ["holder", "A"], ["deadline", 100]];
["owner_can_finish_before_deadline", [_parcelJob, "A", "", 99] call EOT_fnc_canWork] call _check;
["arrest_blocks_work_but_not_the_deadline", !([_parcelJob, "A", "YARD", 99] call EOT_fnc_canWork) && {!([_parcelJob, "A", "", 101] call EOT_fnc_canWork)}] call _check;
["unassigned_player_cannot_cash_in", !([_parcelJob, "B", "", 99] call EOT_fnc_canWork)] call _check;
["parcel_can_be_stowed_from_pocket", ([true, false, false] call EOT_fnc_parcelAction) == "STOW"] call _check;
["parcel_in_locker_cannot_be_stowed", ([false, false, false] call EOT_fnc_parcelAction) == ""] call _check;
["parcel_stays_in_the_same_vehicle", ([false, true, false] call EOT_fnc_parcelAction) == "" && {([false, true, true] call EOT_fnc_parcelAction) == "FETCH"}] call _check;
["offer_does_not_run_out", (["OPEN", -1, 5000] call EOT_fnc_jobState) == "OPEN"] call _check;
["half_the_time_is_half_the_work", ([5, 10] call EOT_fnc_taskShare) == 0.5] call _check;
["message_may_arrive_a_little_early", ([9.5, 10] call EOT_fnc_taskShare) == 1] call _check;

// --- Papers and ferries ---
private _paper = {
	params ["_kind", "_origin", "_quality", ["_expiresAt", -1], ["_port", ""]];
	createHashMapFromArray [["kind", _kind], ["origin", _origin], ["quality", _quality], ["expiresAt", _expiresAt], ["port", _port], ["revokedAt", -1]]
};
private _genuine = ["ID", "legit", ""] call _paper;
private _stolen = ["ID", "borrowed", ""] call _paper;
private _fake = ["ID", "forged", "clean"] call _paper;
private _pass = ["PASS", "legit", "", 1000] call _paper;
private _ticket = ["TICKET", "legit", "", -1, "PORT1"] call _paper;
["genuine_papers_have_no_flaw", ([_genuine] call EOT_fnc_paperTells) isEqualTo []] call _check;
["wallet_explains_clean_forgery", "serial check" in ([_fake, 0] call EOT_fnc_walletTells)] call _check;
["wallet_explains_borrowed_photo", "somebody else" in ([_stolen, 0] call EOT_fnc_walletTells)] call _check;
private _revokedCard = ["ID", "borrowed", ""] call _paper;
_revokedCard set ["revokedAt", 50];
["wallet_explains_revoked_card", "revoked" in ([_revokedCard, 51] call EOT_fnc_walletTells)] call _check;
["wallet_displays_money_and_papers", ([123, 2, ["Travel pass"], ["Fuel can"], []] call EOT_fnc_walletLines) isEqualTo ["123 euros", "Travel pass", "Spare parts: 2", "Fuel can"]] call _check;
["rough_forgery_shows", ([["ID", "forged", "rough"] call _paper] call EOT_fnc_paperTells) isNotEqualTo []] call _check;
["genuine_id_passes", (([[_genuine], ["ID"], false, false, 0, ""] call EOT_fnc_judgePapers) # 0) == "PASS"] call _check;
["known_face_beats_genuine_papers", (([[_genuine], ["ID"], true, false, 0, ""] call EOT_fnc_judgePapers) # 0) == "FAIL"] call _check;
["rough_forgery_fails_at_a_glance", (([[["ID", "forged", "rough"] call _paper], ["ID"], false, false, 0, ""] call EOT_fnc_judgePapers) # 0) == "FAIL"] call _check;
["clean_forgery_passes_a_glance", (([[_fake], ["ID"], false, false, 0, ""] call EOT_fnc_judgePapers) # 0) == "PASS"] call _check;
["alert_post_checks_the_serial", (([[_fake], ["ID"], false, true, 0, ""] call EOT_fnc_judgePapers) # 0) == "SERIAL"] call _check;
["borrowed_id_is_always_checked", (([[_stolen], ["ID"], false, false, 0, ""] call EOT_fnc_judgePapers) # 0) == "SERIAL"] call _check;
["forged_serial_is_unknown", !([_fake, 0] call EOT_fnc_isSerialGood) && {[_stolen, 0] call EOT_fnc_isSerialGood}] call _check;
["reported_id_is_revoked", !([createHashMapFromArray [["origin", "borrowed"], ["revokedAt", 50]], 60] call EOT_fnc_isSerialGood)] call _check;
["missing_paper_is_named", ([[_genuine, _pass], ["ID", "PASS", "TICKET"], false, false, 0, "PORT1"] call EOT_fnc_judgePapers) isEqualTo ["MISSING", "TICKET"]] call _check;
["ticket_for_another_port_is_no_ticket", (([[_genuine, _ticket], ["ID", "TICKET"], false, false, 0, "PORT2"] call EOT_fnc_judgePapers) # 0) == "MISSING"] call _check;
["old_pass_fails", (([[_genuine, _pass], ["ID", "PASS"], false, false, 1001, ""] call EOT_fnc_judgePapers) # 0) == "FAIL"] call _check;
["all_papers_get_you_on_board", (([[_genuine, _pass, _ticket], ["ID", "PASS", "TICKET"], false, false, 0, "PORT1"] call EOT_fnc_judgePapers) # 0) == "PASS"] call _check;
["boat_waits_twenty_seconds", ([100, 110, true] call EOT_fnc_shouldCastOff) isEqualTo false && {[100, 121, true] call EOT_fnc_shouldCastOff} && {[100, 101, false] call EOT_fnc_shouldCastOff}] call _check;
["line_moves_up_when_somebody_leaves", ([["a", "me"], "a"] call EOT_fnc_leaveLine) isEqualTo ["me"]] call _check;
["only_cleared_ticketed_riders_pay", ([true, true, 130, "EXIT"] call EOT_fnc_departureFare) == 120 && {([false, true, 130, "EXIT"] call EOT_fnc_departureFare) == 0}] call _check;
["bribe_cannot_replace_a_ticket", ([true, false, 130, "EXIT"] call EOT_fnc_departureFare) == 0] call _check;
["short_fare_takes_no_cash", ([true, true, 29, "HOP"] call EOT_fnc_departureFare) == 0 && {([true, true, 30, "HOP"] call EOT_fnc_departureFare) == 30}] call _check;
private _receipt = createHashMapFromArray [["cash", 7]];
private _lostFerry = createHashMapFromArray [["receipts", [[_receipt, 30]]]];
[_lostFerry] call EOT_fnc_refundFerry;
[_lostFerry] call EOT_fnc_refundFerry;
["lost_ferry_refunds_once", (_receipt get "cash") == 37] call _check;
["pushing_in_puts_you_first", ([["a", "b", "me"], "me"] call EOT_fnc_pushIn) isEqualTo ["me", "a", "b"]] call _check;
["waiting_is_allowed_at_this_post_only", ["POST1", "POST1", ["first", "me"], "me"] call EOT_fnc_inInspectionLine && {!(["POST2", "POST1", ["first", "me"], "me"] call EOT_fnc_inInspectionLine)}] call _check;
["leaving_line_ends_permission_to_wait", !(["POST1", "POST1", ["first"], "me"] call EOT_fnc_inInspectionLine)] call _check;

// --- Contacts and pursuit ---
["trust_has_a_floor_and_a_ceiling", ([3, 2] call EOT_fnc_addTrust) == 4 && {([-3, -4] call EOT_fnc_addTrust) == -4}] call _check;
["stranger_is_met_with_caution", ([0, "CLEAN", false] call EOT_fnc_contactAnswer) == "WARY"] call _check;
["enemy_is_turned_away", ([-2, "CLEAN", false] call EOT_fnc_contactAnswer) == "REFUSED"] call _check;
["trusted_friend_is_trusted", ([3, "WATCHED", false] call EOT_fnc_contactAnswer) == "TRUSTED"] call _check;
["hot_car_at_the_door_ends_the_talk", ([4, "CLEAN", true] call EOT_fnc_contactAnswer) == "HOT"] call _check;
["burned_contact_is_gone", ([4, "BURNED", false] call EOT_fnc_contactAnswer) == "GONE"] call _check;
["contact_gets_worse_step_by_step", (["CLEAN"] call EOT_fnc_nextCompromise) == "WATCHED" && {(["BURNED"] call EOT_fnc_nextCompromise) == "BURNED"}] call _check;
["friend_pays_less_for_the_passage", ([1, "CLEAN"] call EOT_fnc_passagePrice) < ([0, "CLEAN"] call EOT_fnc_passagePrice) && {([1, "WATCHED"] call EOT_fnc_passagePrice) > ([1, "CLEAN"] call EOT_fnc_passagePrice)}] call _check;
private _cellRecord = createHashMapFromArray [["favours", []]];
["missing_rescuer_is_not_an_empty_player_id", !(["", _cellRecord] call EOT_fnc_helpedCell)] call _check;
_cellRecord set ["freedBy", "member"];
["rescue_only_counts_for_the_rescuer", ["member", _cellRecord] call EOT_fnc_helpedCell && {!(["stranger", _cellRecord] call EOT_fnc_helpedCell)}] call _check;
_cellRecord set ["favours", ["helper"]];
["completed_favour_also_counts", ["helper", _cellRecord] call EOT_fnc_helpedCell] call _check;
["resistance_needs_shared_action", !([4, false, "IDLE", 0, 30] call EOT_fnc_mayHandOver) && {[3, true, "IDLE", 0, 30] call EOT_fnc_mayHandOver} && {!([4, true, "INBOUND", 0, 30] call EOT_fnc_mayHandOver)} && {!([3, true, "IDLE", 40, 30] call EOT_fnc_mayHandOver)}] call _check;
["jet_after_second_aircraft_report", (["AIR", false, 2, true] call EOT_fnc_choosePursuit) isEqualTo ["INTERCEPT"]] call _check;
["no_heavy_dispatch_before_patrol_failure", (["LAND", true, 3, false] call EOT_fnc_choosePursuit) isEqualTo [] && {(["SEA", false, 1, false] call EOT_fnc_choosePursuit) isEqualTo []}] call _check;
["pursuit_scales_to_support_capacity", ([2, 1] call EOT_fnc_pursuitCapacity) == 1 && {([2, 3] call EOT_fnc_pursuitCapacity) == 2} && {([1, 3] call EOT_fnc_pursuitCapacity) == 1}] call _check;
["seized_letter_raises_only_contact_heat", ([true, [], 44] call EOT_fnc_courierEvidence) isEqualTo [true, false]] call _check;
["seized_stale_radio_never_changes_channel", ([false, [43], 44] call EOT_fnc_courierEvidence) isEqualTo [false, false]] call _check;
["seized_active_codebook_compromises_net", ([false, [43, 44], 44] call EOT_fnc_courierEvidence) isEqualTo [true, true]] call _check;
["first_report_sends_nobody", (["LAND", false, 1] call EOT_fnc_choosePursuit) isEqualTo []] call _check;
["second_report_closes_the_road", (["LAND", false, 2] call EOT_fnc_choosePursuit) isEqualTo ["SPIKES"]] call _check;
["third_report_sends_a_chase", "RAMMER" in (["LAND", false, 3] call EOT_fnc_choosePursuit)] call _check;
["armed_vehicle_meets_launchers", "LAUNCHERS" in (["LAND", true, 1] call EOT_fnc_choosePursuit)] call _check;
["boat_is_hunted_by_boats", (["SEA", false, 1] call EOT_fnc_choosePursuit) isEqualTo ["BOAT"]] call _check;
["aircraft_is_hunted_from_the_air", (["AIR", false, 1] call EOT_fnc_choosePursuit) isEqualTo ["AIRCRAFT"]] call _check;

// --- Dealers and bribes ---
["hot_goods_are_refused", ([100, "ARMY", true, 2] call EOT_fnc_fenceOffer) == 0] call _check;
["army_goods_bring_less_than_clean_ones", ([100, "ARMY", false, 0] call EOT_fnc_fenceOffer) < ([100, "CLEAN", false, 0] call EOT_fnc_fenceOffer)] call _check;
["nervous_dealer_pays_a_fifth_less", ([100, "CLEAN", true, 0] call EOT_fnc_fenceOffer) == 40] call _check;
["dealer_never_pays_the_full_price", ([100, "CLEAN", false, 0] call EOT_fnc_fenceOffer) == 50] call _check;
["honest_guard_takes_offence", ([false, false, false, 500, 100] call EOT_fnc_judgeBribe) == "REPORTED"] call _check;
["nobody_takes_money_in_front_of_a_colleague", ([true, true, false, 500, 100] call EOT_fnc_judgeBribe) == "WITNESSED"] call _check;
["known_face_cannot_be_bought", ([true, false, true, 500, 100] call EOT_fnc_judgeBribe) == "REPORTED"] call _check;
["greedy_guard_wants_more", ([true, false, false, 50, 100] call EOT_fnc_judgeBribe) == "TOO_LITTLE"] call _check;
["enough_money_buys_a_favour", ([true, false, false, 100, 100] call EOT_fnc_judgeBribe) == "TAKEN"] call _check;
private _livePatrol = createHashMapFromArray [["nextCallAt", 178], ["isWaiting", false], ["name", "Delta 7"]];
["patrol_time_comes_from_dispatch", ([_livePatrol, 101] call EOT_fnc_patrolTip) == "Delta 7 checks in about 77 seconds from now."] call _check;
["no_sale_without_a_patrol", ([createHashMap, 101] call EOT_fnc_patrolTip) == ""] call _check;
_livePatrol set ["isWaiting", true];
["overdue_patrol_gives_no_future_tip", ([_livePatrol, 101] call EOT_fnc_patrolTip) == ""] call _check;
["body_holds_all_bribes", ([25, 70 + 170] call EOT_fnc_bodyCash) == 265] call _check;
private _ledger = createHashMapFromArray [["BACKPAPER", 1]];
["back_room_shares_last_item", [_ledger, "BACKPAPER", true] call EOT_fnc_takeBackStock && {!([_ledger, "BACKPAPER", true] call EOT_fnc_takeBackStock)}] call _check;
_ledger set ["AMMO", 1];
["blackout_preserves_back_stock", !([_ledger, "AMMO", false] call EOT_fnc_takeBackStock) && {(_ledger get "AMMO") == 1}] call _check;
["second_report_increases_sting_risk", !(["COMPROMISED", 1, 0.75] call EOT_fnc_isSting) && {["COMPROMISED", 2, 0.75] call EOT_fnc_isSting} && {!(["CLEAN", 2, 0.01] call EOT_fnc_isSting)}] call _check;
["exposed_fence_moves_after_second_report", ["FENCE", "WATCHED", 2] call EOT_fnc_shouldRelocate && {!(["FENCE", "CLEAN", 2] call EOT_fnc_shouldRelocate)} && {!(["FENCE", "WATCHED", 1] call EOT_fnc_shouldRelocate)}] call _check;
["second_bribe_costs_more", (["MINOR", 1, 0] call EOT_fnc_bribePrice) > (["MINOR", 0, 0] call EOT_fnc_bribePrice) && {(["MINOR", 0, 2] call EOT_fnc_bribePrice) > (["MINOR", 0, 0] call EOT_fnc_bribePrice)}] call _check;
["paired_guard_only_after_report", ([0, true, false, true] call EOT_fnc_inspectorAction) == "NONE" && {([1, true, false, true] call EOT_fnc_inspectorAction) == "PAIR"}] call _check;
["bent_officer_rotates_only_when_safe", ([2, true, false, true] call EOT_fnc_inspectorAction) == "ROTATE" && {([2, true, true, true] call EOT_fnc_inspectorAction) == "PAIR"} && {([2, false, false, true] call EOT_fnc_inspectorAction) == "PAIR"}] call _check;

// --- Yard, shifts and false radio calls ---
["yard_is_for_quiet_days", [true, false, false] call EOT_fnc_mayUseYard && {!([false, false, false] call EOT_fnc_mayUseYard)} && {!([true, true, false] call EOT_fnc_mayUseYard)} && {!([true, false, true] call EOT_fnc_mayUseYard)}] call _check;
["yard_closes_early_after_a_report", [0, 17.5, 18] call EOT_fnc_yardHours && {!([1, 17.5, 18] call EOT_fnc_yardHours)} && {[1, 12, 18] call EOT_fnc_yardHours} && {!([2, 12, 18] call EOT_fnc_yardHours)}] call _check;
["yard_tools_restricted_after_report", [0, true] call EOT_fnc_hasYardTool && {!([1, true] call EOT_fnc_hasYardTool)} && {!([0, false] call EOT_fnc_hasYardTool)}] call _check;
private _fence = call EOT_fnc_layFence;
private _sideLength = {
	params ["_direction"];
	private _length = 0;
	{
		if ((_x # 4) == _direction) then {
			_length = _length + (_x # 1);
		};
	} forEach _fence;
	_length
};
["fence_closes_every_side", [0, 90, 180, 270] findIf {([_x] call _sideLength) < 2 * EOT_yardHalf - 0.6} < 0] call _check;
["fence_has_one_gate", {(_x # 0) == "GATE"} count _fence == 1] call _check;
private _west = _fence select {(_x # 4) == 270 && {(_x # 0) != "GATE"}};
private _westGap = [-7.5, -3, 0, 2.08, 5, 7.5] findIf {
	private _offset = _x;
	_west findIf {abs ((_x # 3) - _offset) <= ((_x # 1) / 2)} < 0
};
["west_side_has_continuous_wire_when_locked", _westGap < 0] call _check;
["unlocking_removes_wire_at_west_exit", _west findIf {(_x # 0) != "LEAF" && {abs ((_x # 3) - 2.08) <= ((_x # 1) / 2)}} < 0] call _check;
["corner_of_a_turned_yard_is_inside", [[7, 7, 0], [0, 0, 0], 0] call EOT_fnc_isInYard && {!([[9.8, 0, 0], [0, 0, 0], 0] call EOT_fnc_isInYard)} && {[[9.8, 0, 0], [0, 0, 0], 45] call EOT_fnc_isInYard}] call _check;
["denial_against_a_fact_is_a_lie", (["DENY", true] call EOT_fnc_judgeStory) == "CAUGHT"] call _check;
["silence_gives_nothing_away", (["SILENT", true] call EOT_fnc_judgeStory) == "HOLDS" && {(["DENY", false] call EOT_fnc_judgeStory) == "HOLDS"}] call _check;
["shift_changes_at_dusk_and_dawn", [true, false, true, 2] call EOT_fnc_isShiftDue && {!([true, true, true, 2] call EOT_fnc_isShiftDue)}] call _check;
["no_shift_change_in_a_fight", !([true, false, false, 2] call EOT_fnc_isShiftDue)] call _check;
["garrison_does_not_grow_back", !([true, false, true, 0] call EOT_fnc_isShiftDue)] call _check;
["missing_envelope_is_noticed", [2, 1] call EOT_fnc_isLogWrong && {!([1, 1] call EOT_fnc_isLogWrong)}] call _check;
private _booked = createHashMapFromArray [["prisoners", ["A"]], ["envelopes", 1], ["inventory", ["ToolKit", "Map", "Map"]], ["serials", ["123"]], ["knownPlayers", ["private"]]];
private _alertsAtDesk = [[1, 150, "RUNNER", "north"], [1, 99, "BREAKOUT", "north"], [2, 200, "MISSED", "north"], [1, 190, "VEHICLE", "south"]];
private _handed = [_booked, _alertsAtDesk, 1, "north", 100] call EOT_fnc_handoverNotes;
["post_log_has_open_local_alerts_only", (_handed get "alerts") isEqualTo [["RUNNER", 150]]] call _check;
["post_log_keeps_serials_and_no_faces", (_handed get "serials") isEqualTo ["123"] && {!("knownPlayers" in _handed)} && {(_handed get "prisoners") isEqualTo ["A"]}] call _check;
["post_log_can_detect_one_missing_item", [_handed get "inventory", ["Map", "ToolKit"]] call EOT_fnc_inventoryMissing && {!([_handed get "inventory", ["Map", "Map", "ToolKit", "Note"]] call EOT_fnc_inventoryMissing)}] call _check;
["code_word_needs_book_before_timeout", ["WORD", 19, 20, true, false] call EOT_fnc_validReply && {!(["WORD", 20, 20, true, false] call EOT_fnc_validReply)} && {!(["WORD", 10, 20, false, false] call EOT_fnc_validReply)}] call _check;
["callback_stall_is_once_only", ["STALL", 5, 20, false, false] call EOT_fnc_validReply && {!(["STALL", 6, 20, false, true] call EOT_fnc_validReply)}] call _check;
private _eyewitness = createHashMapFromArray [["headquarters", 0], ["kind", "VEHICLE"], ["createdAt", 10], ["expiresAt", 90]];
["fresh_vehicle_report_beats_decoy", [[_eyewitness], 0, 15] call EOT_fnc_conflictsWithReport && {!([[_eyewitness], 1, 15] call EOT_fnc_conflictsWithReport)} && {!([[_eyewitness], 0, 91] call EOT_fnc_conflictsWithReport)}] call _check;
_eyewitness set ["isSpoof", true];
["decoy_cannot_become_its_own_witness", !([[_eyewitness], 0, 15] call EOT_fnc_conflictsWithReport)] call _check;
["dead_post_can_be_played", (["KNOWN", false, false, false, 0] call EOT_fnc_judgeSpoof) == "BELIEVED"] call _check;
["living_post_protests", (["KNOWN", true, false, false, 0] call EOT_fnc_judgeSpoof) == "BLOWN"] call _check;
["fresh_sighting_beats_the_radio", (["KNOWN", false, true, false, 0] call EOT_fnc_judgeSpoof) == "BLOWN"] call _check;
["unknown_station_is_asked_back", (["UNKNOWN", false, false, false, 0] call EOT_fnc_judgeSpoof) == "CALLBACK"] call _check;
["second_call_can_still_be_challenged", (["KNOWN", false, false, true, 1] call EOT_fnc_judgeSpoof) == "CALLBACK"] call _check;
["third_call_cannot_be_saved_by_a_codebook", (["KNOWN", false, false, false, 2] call EOT_fnc_judgeSpoof) == "LIMIT"] call _check;
["spoof_needs_an_active_channel_and_cooldown", [10, 10, 47, 47, "EARPIECE"] call EOT_fnc_canTransmitSpoof && {!([9, 10, 47, 47, "EARPIECE"] call EOT_fnc_canTransmitSpoof)} && {!([10, 10, 47, 48, "EARPIECE"] call EOT_fnc_canTransmitSpoof)} && {!([10, 10, 47, 47, "OFF"] call EOT_fnc_canTransmitSpoof)}] call _check;
["no_mast_no_bearing", ([0] call EOT_fnc_bearingError) < 0 && {([1] call EOT_fnc_bearingError) == 40} && {([3] call EOT_fnc_bearingError) == 22}] call _check;

// --- Support and what is said about the suspect ---
["suspect_on_foot_is_described", (["a military uniform", [], "", false, ""] call EOT_fnc_phraseSuspect) == "Prison escapee wearing a military uniform"] call _check;
["suspect_in_a_car_is_described", (["civilian clothes", ["a weapon"], "white pickup truck", true, "north"] call EOT_fnc_phraseSuspect) == "Escapee is driving a white pickup truck north"] call _check;
["passenger_is_not_the_driver", (["civilian clothes", [], "armoured car", false, ""] call EOT_fnc_phraseSuspect) == "Escapee is in an armoured car"] call _check;
["what_he_carries_is_mentioned", (["civilian clothes", ["a backpack", "a weapon"], "", false, "west"] call EOT_fnc_phraseSuspect) == "Prison escapee wearing civilian clothes, with a backpack and a weapon, moving west"] call _check;
["armour_and_helmet_are_mentioned", (["a military uniform", ["body armour", "a helmet", "a weapon"], "", false, ""] call EOT_fnc_phraseSuspect) == "Prison escapee wearing a military uniform, with body armour, a helmet and a weapon"] call _check;
["no_car_chases_an_air_report", (["AIR", false, 0, 0] call EOT_fnc_needsPursuit)] call _check;
["no_car_chases_a_boat_report", (["SEA", true, 20, 50] call EOT_fnc_needsPursuit)] call _check;
["truck_needs_loaded_reinforcements", !(["TRUCK", "TRUCK", false, false, true] call EOT_fnc_canDivert)] call _check;
["offroad_response_stays_with_that_vehicle", (["AIR", false] call EOT_fnc_pursuitScope) isEqualTo "VEHICLE" && {(["SEA", false] call EOT_fnc_pursuitScope) isEqualTo "VEHICLE"} && {(["LAND", false] call EOT_fnc_pursuitScope) isEqualTo "PATROL"} && {(["LAND", true] call EOT_fnc_pursuitScope) isEqualTo "GROUND"}] call _check;
["knocked_driver_ends_visible_chase", ([true, true, true, true] call EOT_fnc_judgeDriver) isEqualTo "ABORT" && {([false, true, true, true] call EOT_fnc_judgeDriver) isEqualTo "LOST"} && {([true, false, true, true] call EOT_fnc_judgeDriver) isEqualTo "CHASE"}] call _check;
["at_team_holds_sector_beyond_token_expiry", !([true, -1, 650] call EOT_fnc_mayPostLaunchers) && {!([false, 2100, 2099] call EOT_fnc_mayPostLaunchers)} && {[false, 2100, 2100] call EOT_fnc_mayPostLaunchers}] call _check;
["stood_down_patrol_cannot_redirect", !([true, false, false, "MOUNTING"] call EOT_fnc_mayRedirectPatrol) && {[false, false, false, "MOUNTING"] call EOT_fnc_mayRedirectPatrol}] call _check;
["ground_patrol_must_have_a_chance", !(["LAND", true, 5, 1500] call EOT_fnc_needsPursuit)] call _check;
["outpaced_ground_patrol_calls_interceptors", (["LAND", true, 55, 1250] call EOT_fnc_needsPursuit)] call _check;
["close_patrol_keeps_the_chase", !(["LAND", true, 55, 150] call EOT_fnc_needsPursuit)] call _check;
["blocked_pursuit_returns_only_its_own_slot", ([[61, 61, 90], 61] call EOT_fnc_releasePursuitSlot) isEqualTo [61, 90]] call _check;
["expired_pursuit_does_not_cancel_new_dispatch", ([[105], 45] call EOT_fnc_releasePursuitSlot) isEqualTo [105]] call _check;
["rammer_aims_ahead_of_a_visible_car", ([[100, 50, 0], [10, 0, 0], 30] call EOT_fnc_ramPoint) isEqualTo [110, 50, 0]] call _check;
["patrol_uses_unarmed_traffic", (["PATROL", "CAR", false, false, true] call EOT_fnc_canDivert)] call _check;
["armed_car_cannot_answer_as_patrol", !(["PATROL", "CAR", true, false, true] call EOT_fnc_canDivert)] call _check;
["armour_uses_an_available_patrol", (["ARMOUR", "ARMOUR", true, false, true] call EOT_fnc_canDivert)] call _check;
["commander_leaves_busy_traffic_alone", !(["ARMOUR", "ARMOUR", true, true, true] call EOT_fnc_canDivert)] call _check;
["traffic_of_the_other_army_is_unavailable", !(["PATROL", "CAR", false, false, false] call EOT_fnc_canDivert)] call _check;
["search_uses_a_helicopter_already_flying", (["SEARCH_HELICOPTER", "HELICOPTER", false, false, true] call EOT_fnc_canDivert)] call _check;
["interceptor_cannot_take_a_drone", !(["INTERCEPT", "DRONE", true, false, true] call EOT_fnc_canDivert)] call _check;
["patrol_car_comes_first", ([[["PATROL", 35], ["TRUCK", 35], ["GUNSHIP", 95]], false, false] call EOT_fnc_supportStep) isEqualTo [["PATROL", 35]]] call _check;
["nothing_else_comes_while_it_answers", ([[["PATROL", 35], ["TRUCK", 35]], true, false] call EOT_fnc_supportStep) isEqualTo []] call _check;
["silence_brings_the_rest", ([[["PATROL", 35], ["TRUCK", 35], ["GUNSHIP", 95]], false, true] call EOT_fnc_supportStep) isEqualTo [["TRUCK", 35], ["GUNSHIP", 95]]] call _check;

// --- The click of an empty gun ---
["click_far_away_is_not_heard", ([25, true, true] call EOT_fnc_judgeClick) == ""] call _check;
["wall_swallows_the_click", ([15, false, true] call EOT_fnc_judgeClick) == "" && {([5, false, true] call EOT_fnc_judgeClick) != ""}] call _check;
["squad_in_a_fight_rushes_the_empty_gun", ([15, true, true] call EOT_fnc_judgeClick) == "EMPTY"] call _check;
["unaware_squad_wonders_about_the_noise", ([15, true, false] call EOT_fnc_judgeClick) == "CLICK"] call _check;

// --- World activation and roadblocks ---
private _zoneShape = [[900, 1200, 0], 35, "RECTANGLE", [75, 100]];
["zone_keeps_its_rotation_and_spawn_distance", ([_zoneShape, 800, false] call EOT_fnc_zoneArea) isEqualTo [[900, 1200, 0], 875, 900, 35, true]] call _check;
["active_zone_keeps_a_hundred_metre_margin", ([_zoneShape, 800, true] call EOT_fnc_zoneArea) isEqualTo [[900, 1200, 0], 975, 1000, 35, true]] call _check;
["roadblock_favours_through_traffic", (["MAIN ROAD", 8, 2, false, false] call EOT_fnc_roadblockScore) > (["ROAD", 5, 2, false, false] call EOT_fnc_roadblockScore)] call _check;
["roadblock_rejects_dead_end_junction_bridge_and_trail", [[1, false, false], [3, false, false], [2, true, false], [2, false, true]] findIf {(["ROAD", 8, _x # 0, _x # 1, _x # 2] call EOT_fnc_roadblockScore) > 0} < 0] call _check;

["main_airfield_gets_apc_and_tank", (["AIRFIELD", 2] call EOT_fnc_airfieldDefence) isEqualTo ["APC", "TANK"]] call _check;
["light_setting_keeps_the_apc", (["AIRFIELD", 1] call EOT_fnc_airfieldDefence) isEqualTo ["APC"]] call _check;
["secondary_strip_stays_light", (["AIRSTRIP", 3] call EOT_fnc_airfieldDefence) isEqualTo []] call _check;
["no_armoured_patrol_during_grace", !([false, false] call EOT_fnc_needsArmourPatrol)] call _check;
["empty_traffic_starts_with_patrol_car", ([false, false, true] call EOT_fnc_trafficNeed) isEqualTo "CAR"] call _check;
["next_traffic_slot_adds_armour", ([true, false, true] call EOT_fnc_trafficNeed) isEqualTo "ARMOUR"] call _check;
["traffic_keeps_random_vehicle_mix", ([true, true, true] call EOT_fnc_trafficNeed) isEqualTo ""] call _check;
["war_torn_traffic_respects_local_army", ([true, false, false] call EOT_fnc_trafficNeed) isEqualTo ""] call _check;
["roaming_pressure_preserves_light_and_heavy_traffic", ([1, 18] call EOT_fnc_roamingDelay) isEqualTo 0] call _check;
["roaming_pressure_slows_replacements_without_stopping", ([3, 22] call EOT_fnc_roamingDelay) isEqualTo 15 && {([3, 30] call EOT_fnc_roamingDelay) isEqualTo 0}] call _check;
["free_patrol_slot_can_bring_armour", [true, false] call EOT_fnc_needsArmourPatrol] call _check;
["no_second_armour_preference", !([true, true] call EOT_fnc_needsArmourPatrol)] call _check;

// --- Channels ---
private _nets = call EOT_fnc_createNets;
private _oldChannel = (_nets get "LOCAL") get "channel";
["every_net_has_the_same_channel", (values _nets) findIf {(_x get "channel") != _oldChannel} < 0] call _check;
private _listener = createHashMapFromArray [["channel", _oldChannel], ["knownChannels", [_oldChannel, 95, 99]]];
[_nets, [_listener], 99] call EOT_fnc_changeChannel;
["the_whole_army_changes_together", (values _nets) findIf {(_x get "channel") != 99} < 0] call _check;
["old_radio_stays_on_the_dead_channel", (_listener get "channel") == _oldChannel && {!(_oldChannel in (_listener get "knownChannels"))}] call _check;
["warning_never_unlocks_the_replacement_channel", (_listener get "knownChannels") isEqualTo [95]] call _check;
private _retiredChannels = [];
for "_number" from 10 to 89 do {
	_retiredChannels pushBack _number;
};
["later_shift_never_reactivates_old_sets", ([_retiredChannels] call EOT_fnc_nextArmyChannel) >= 90] call _check;
["fresh_radio_is_news", [[47], [], 47] call EOT_fnc_isFreshRadio && {[[12, 47], [12], 47] call EOT_fnc_isFreshRadio}] call _check;
["known_channel_is_no_news", !([[47], [47], 47] call EOT_fnc_isFreshRadio)] call _check;
["radio_from_before_the_change_is_no_news", !([[12], [47], 47] call EOT_fnc_isFreshRadio) && {!([[12], [], 47] call EOT_fnc_isFreshRadio)}] call _check;
["body_without_a_radio_is_no_news", !([[], [], 47] call EOT_fnc_isFreshRadio)] call _check;
["mixed_pile_tunes_to_the_active_set", ([12, [13, 47], 47] call EOT_fnc_tuneLootedRadio) == 47] call _check;
["dead_set_cannot_retune_a_working_radio", ([47, [13], 47] call EOT_fnc_tuneLootedRadio) == 47] call _check;
["empty_box_does_not_restore_reception", ([-1, [], 47] call EOT_fnc_tuneLootedRadio) == -1] call _check;

// --- What a district has learned. One step lasts 1200 seconds, and reports within 120 seconds are about one incident ---
private _levels = {
	params ["_record"];
	["loudCiv", "covertCiv", "covertMil", "loudMil", "fuel", "underworld", "jailhouse", "contactHeat"] apply {(_record get _x) get "level"}
};
private _district = call EOT_fnc_createAdaptation;
["quiet_district_has_learned_nothing", count _district == 8 && {([_district] call _levels) isEqualTo [0, 0, 0, 0, 0, 0, 0, 0]}] call _check;
[_district, "fuel", 100] call EOT_fnc_raiseCategory;
["report_moves_only_its_own_category", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 1, 0, 0, 0]] call _check;
["record_holds_plain_values", ((_district get "fuel") get "lastAt") == 100 && {((_district get "fuel") get "expiresAt") == 1300} && {count (_district get "fuel") == 3}] call _check;
[_district, "fuel", 150] call EOT_fnc_raiseCategory;
["second_report_of_one_incident_only_renews", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 1, 0, 0, 0] && {((_district get "fuel") get "expiresAt") == 1350}] call _check;
[_district, "fuel", 400] call EOT_fnc_raiseCategory;
[_district, "fuel", 800] call EOT_fnc_raiseCategory;
["level_has_a_limit", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 2, 0, 0, 0]] call _check;
[_district, "covertMil", 1000] call EOT_fnc_raiseCategory;
[_district, 1999] call EOT_fnc_fadeAdaptation;
["level_lasts_until_it_runs_out", ([_district] call _levels) isEqualTo [0, 0, 1, 0, 2, 0, 0, 0]] call _check;
[_district, 2000] call EOT_fnc_fadeAdaptation;
["level_falls_by_one_step", ([_district] call _levels) isEqualTo [0, 0, 1, 0, 1, 0, 0, 0]] call _check;
[_district, 2200] call EOT_fnc_fadeAdaptation;
["each_category_fades_by_itself", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 1, 0, 0, 0]] call _check;
[_district, 9000] call EOT_fnc_fadeAdaptation;
["everything_is_forgotten_in_the_end", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 0, 0, 0, 0]] call _check;
private _eachAlone = (keys _district) select {
	private _fresh = call EOT_fnc_createAdaptation;
	[_fresh, _x, 10] call EOT_fnc_raiseCategory;
	private _sum = 0;
	{
		_sum = _sum + _x;
	} forEach ([_fresh] call _levels);
	_sum == 1 && {((_fresh get _x) get "level") == 1}
};
["no_category_leaks_into_another", count _eachAlone == 8] call _check;
[_district, "loudCiv", 10000] call EOT_fnc_raiseCategory;
[_district, "loudCiv", 10200] call EOT_fnc_raiseCategory;
[_district, "fuel", 10200] call EOT_fnc_raiseCategory;
[_district, "loudCiv", 10300] call EOT_fnc_lowerCategory;
["change_of_clothes_lowers_by_one_step", ([_district] call _levels) isEqualTo [1, 0, 0, 0, 1, 0, 0, 0]] call _check;
[_district, "loudCiv", 10300] call EOT_fnc_lowerCategory;
[_district, "loudCiv", 10300] call EOT_fnc_lowerCategory;
["level_never_falls_below_nothing", ([_district] call _levels) isEqualTo [0, 0, 0, 0, 1, 0, 0, 0]] call _check;
["armour_tells_the_loud_ones_apart", (["U_B_CombatUniform_mcam", "", ""] call EOT_fnc_loudCategory) == "loudCiv" && {(["U_C_Poloshirt_blue", "V_PlateCarrier1_rgr", ""] call EOT_fnc_loudCategory) == "loudMil"} && {(["U_C_Poloshirt_blue", "", "H_HelmetB"] call EOT_fnc_loudCategory) == "loudMil"}] call _check;
["attacker_nobody_saw_has_no_category", ([] call EOT_fnc_loudCategory) == ""] call _check;
["station_is_about_fuel_and_a_shop_is_not", ([true, true, false, ["U_C_Poloshirt_blue"]] call EOT_fnc_crimeCategory) == "fuel" && {([false, true, false, ["U_C_Poloshirt_blue"]] call EOT_fnc_crimeCategory) == "loudCiv"}] call _check;
["cut_power_is_about_fuel_where_there_are_pumps", ([false, true, true, ["U_B_CombatUniform_mcam", "V_PlateCarrier1_rgr", ""]] call EOT_fnc_crimeCategory) == "fuel" && {([false, false, true, ["U_B_CombatUniform_mcam", "V_PlateCarrier1_rgr", ""]] call EOT_fnc_crimeCategory) == "loudMil"}] call _check;

// --- What a district does with its lessons ---
// [car wanted, armed, clothes wanted, face known, reputation, station, fuel, army vehicle, loudCiv, bag or hat]
private _customer = {
	params ["_changes"];
	private _facts = [false, false, false, false, 0, true, 0, false, 0, false];
	{
		_facts set _x;
	} forEach _changes;
	_facts call EOT_fnc_judgeCustomer
};
["quiet_station_serves_everybody", ([[]] call _customer) == "" && {([[[9, true]]] call _customer) == ""} && {([[[7, true]]] call _customer) == ""} && {([[[4, -2]]] call _customer) == ""}] call _check;
["robbed_station_is_strict", ([[[6, 1], [7, true]]] call _customer) != "" && {([[[6, 1], [4, -1]]] call _customer) != ""} && {([[[6, 1]]] call _customer) == ""}] call _check;
["shop_does_not_care_about_fuel", ([[[5, false], [6, 2], [7, true]]] call _customer) == ""] call _check;
["careful_owner_wants_to_see_no_bags", ([[[8, 1], [9, true]]] call _customer) != "" && {([[[8, 1]]] call _customer) == ""}] call _check;
["wanted_car_is_named_as_the_reason", "plate" in ([[[0, true], [1, true]]] call _customer)] call _check;
["station_opens_when_the_district_is_calm", ([100, 900, "shut", true, 1, 0, false] call EOT_fnc_closureReason) == "shut" && {([100, 900, "shut", true, 0, 0, false] call EOT_fnc_closureReason) == ""}] call _check;
["other_closures_run_their_time", ([100, 900, "shut", false, 0, 0, false] call EOT_fnc_closureReason) == "shut" && {([901, 900, "shut", false, 0, 0, false] call EOT_fnc_closureReason) == ""}] call _check;
["careful_shops_close_at_night", ([100, -1, "", false, 0, 2, true] call EOT_fnc_closureReason) != "" && {([100, -1, "", false, 0, 2, false] call EOT_fnc_closureReason) == ""} && {([100, -1, "", false, 0, 1, true] call EOT_fnc_closureReason) == ""}] call _check;
["till_without_a_key_does_not_tell_its_contents", ([false, true] call EOT_fnc_describeTill) == "Till: locked (unknown). The owner has no key."] call _check;
["guard_at_the_station_from_the_second_level", ([false, true, 0, 1] call EOT_fnc_extraSquads) == 0 && {([false, true, 0, 2] call EOT_fnc_extraSquads) == 1} && {([false, false, 0, 2] call EOT_fnc_extraSquads) == 0}] call _check;
["gunfights_bring_soldiers_to_towns_and_roadblocks", ([false, false, 1, 0] call EOT_fnc_extraSquads) == 1 && {([true, false, 2, 0] call EOT_fnc_extraSquads) == 2} && {([true, true, 0, 2] call EOT_fnc_extraSquads) == 0}] call _check;
["guards_appear_only_unseen", ([false, true, true, 2, true, false] call EOT_fnc_judgeSquad) == "SPAWN" && {([false, true, true, 2, false, false] call EOT_fnc_judgeSquad) == "WAIT"}] call _check;
["fallen_guards_do_not_come_back", ([false, true, true, 0, true, false] call EOT_fnc_judgeSquad) == "WAIT"] call _check;
["guards_leave_when_the_level_falls", ([true, true, false, 2, true, false] call EOT_fnc_judgeSquad) == "REMOVE" && {([true, true, false, 2, false, false] call EOT_fnc_judgeSquad) == "LEAVE"}] call _check;
["guards_sleep_with_their_place", ([true, false, true, 2, true, false] call EOT_fnc_judgeSquad) == "REMOVE" && {([true, true, true, 2, true, false] call EOT_fnc_judgeSquad) == "WAIT"}] call _check;
["guard_with_a_prisoner_stays", ([true, false, false, 2, true, true] call EOT_fnc_judgeSquad) == "WAIT"] call _check;
["checkpoints_get_wary_first", [1, true, 90, 0, false] call EOT_fnc_judgeWariness && {!([1, false, 10, 0, false] call EOT_fnc_judgeWariness)} && {[2, false, 10, 0, false] call EOT_fnc_judgeWariness} && {!([2, false, 90, 0, false] call EOT_fnc_judgeWariness)}] call _check;
["guard_of_a_station_checks_its_customers", [0, false, 30, 2, true] call EOT_fnc_judgeWariness && {!([0, false, 30, 1, true] call EOT_fnc_judgeWariness)} && {!([0, false, 30, 2, false] call EOT_fnc_judgeWariness)}] call _check;
["bags_are_searched_first", [false, 1, true, 0, false] call EOT_fnc_judgePatDown && {!([false, 1, false, 0, false] call EOT_fnc_judgePatDown)} && {!([false, 0, true, 0, false] call EOT_fnc_judgePatDown)}] call _check;
["calls_follow_the_level", ([0, 1] call EOT_fnc_districtCallOf) == 0 && {([1, 2] call EOT_fnc_districtCallOf) == 1} && {([2, 1] call EOT_fnc_districtCallOf) == -1} && {([1, 0] call EOT_fnc_districtCallOf) == 2} && {([0, 0] call EOT_fnc_districtCallOf) == -1}] call _check;
["work_names_all_that_it_pays", (["CASH", 60] call EOT_fnc_describePay) == "60 euros" && {(["PAPER", 30] call EOT_fnc_describePay) == "30 euros and a travel pass"}] call _check;

// --- What is known, and what is on the map ---
["hearsay_is_marked_as_such", (["AIR", "unconfirmed", "Aircraft"] call EOT_fnc_markLook) isEqualTo ["c_air", "ColorOrange", "Aircraft?"]] call _check;
["what_was_seen_is_marked_as_sure", (["SEA", "observed", "Boat"] call EOT_fnc_markLook) isEqualTo ["c_ship", "ColorGreen", "Boat"]] call _check;
private _ways = [createHashMapFromArray [["id", 1], ["state", "OPEN"]], createHashMapFromArray [["id", 2], ["state", "CLOSED"]], createHashMapFromArray [["id", 3], ["state", "OPEN"], ["isHeard", true]]];
["rumours_are_about_what_is_new_and_possible", (([_ways, ["OPEN"]] call EOT_fnc_selectUnheard) apply {_x get "id"}) isEqualTo [1]] call _check;

// --- Stopping cars ---
["gun_from_the_roadside_is_a_threat", ([8, 25, 5, true, false] call EOT_fnc_judgeStop) == "THREAT"] call _check;
["gun_that_points_elsewhere_is_not", ([8, 25, 90, true, false] call EOT_fnc_judgeStop) == ""] call _check;
["standing_in_the_road_asks_to_stop", ([1, 20, 10, false, true] call EOT_fnc_judgeStop) == "REQUEST"] call _check;
["crossing_the_road_does_not", ([1, 20, 10, false, false] call EOT_fnc_judgeStop) == "" && {([8, 20, 10, false, true] call EOT_fnc_judgeStop) == ""}] call _check;
["nobody_is_stopped_from_behind", ([0, -30, 5, true, true] call EOT_fnc_judgeStop) == ""] call _check;
["gun_close_by_leaves_little_choice", ((["THREAT", 10, false] call EOT_fnc_driverChances) # 0) > ((["THREAT", 40, false] call EOT_fnc_driverChances) # 0)] call _check;

// --- Rides and brawls ---
["drivers_take_harmless_people", ([false, true, 2] call EOT_fnc_judgeRider) == "" && {([true, true, 2] call EOT_fnc_judgeRider) != ""} && {([false, false, 2] call EOT_fnc_judgeRider) != ""}] call _check;
["full_car_takes_nobody", ([false, true, 0] call EOT_fnc_judgeRider) != ""] call _check;
["bus_is_cheaper_than_a_lift_and_a_taxi", (["BUS", 5000] call EOT_fnc_ridePrice) < (["HITCH", 5000] call EOT_fnc_ridePrice) && {(["HITCH", 5000] call EOT_fnc_ridePrice) < (["TAXI", 5000] call EOT_fnc_ridePrice)}] call _check;
["ride_halts_for_a_check_and_goes_on", (["DRIVING", true, false, false] call EOT_fnc_nextRidePhase) == "HALTED" && {(["HALTED", false, false, false] call EOT_fnc_nextRidePhase) == "DRIVING"}] call _check;
["check_comes_before_arriving", (["DRIVING", true, true, false] call EOT_fnc_nextRidePhase) == "HALTED"] call _check;
["passenger_can_ask_to_get_out", (["DRIVING", false, false, true] call EOT_fnc_nextRidePhase) == "ARRIVED"] call _check;
["waiting_bus_stays_where_it_is", (["WAITING", false, true, false] call EOT_fnc_nextRidePhase) == "WAITING"] call _check;
["bus_fleet_without_laws_of_war", ([0] call EOT_fnc_busFleet) isEqualTo ["C_Van_01_transport_F"]] call _check;
["bus_fleet_with_laws_of_war", ([1] call EOT_fnc_busFleet) isEqualTo ["C_Van_02_transport_F"]] call _check;
["bus_comes_by_the_clock", ([1000, 420, 97] call EOT_fnc_nextDeparture) == 1357] call _check;
["bus_line_goes_round", ([["A", "B", "C", "D"], "C", 2] call EOT_fnc_followLine) isEqualTo ["D", "A"] && {([["A", "B"], "A", 6] call EOT_fnc_followLine) isEqualTo ["B"]}] call _check;
["punch_from_behind_always_works", [true, false, 0] call EOT_fnc_judgePunch && {[false, true, 0] call EOT_fnc_judgePunch} && {!([false, false, 0] call EOT_fnc_judgePunch)}] call _check;
// --- What others make of a call ---
["far_enemy_is_placed_less_exactly", ([100] call EOT_fnc_callErrorAt) == 40 && {([0] call EOT_fnc_callErrorAt) == 25} && {([2000] call EOT_fnc_callErrorAt) == 120}] call _check;
["patrol_leaves_a_cold_search_for_a_call", (["ON_FOOT", false, false, false] call EOT_fnc_judgeNews) == "GO" && {(["ON_FOOT", true, false, false] call EOT_fnc_judgeNews) == "ANSWER"}] call _check;
["patrol_turns_round_on_its_way_home", (["LEAVING", true, true, false] call EOT_fnc_judgeNews) == "GO"] call _check;
["patrol_on_its_way_answers_once", (["INBOUND", true, false, true] call EOT_fnc_judgeNews) == "ANSWER" && {(["INBOUND", true, true, true] call EOT_fnc_judgeNews) == "STAY"}] call _check;
["patrol_does_not_leave_one_fight_for_another", (["INBOUND", false, false, true] call EOT_fnc_judgeNews) == "STAY" && {(["ON_FOOT", false, false, true] call EOT_fnc_judgeNews) == "STAY"}] call _check;
["patrol_follows_players_who_have_moved_on", (["INBOUND", false, true, false] call EOT_fnc_judgeNews) == "GO"] call _check;
["fighting_patrol_has_something_to_report", !("Nothing" in (["ON_FOOT", true, true, "in Kavala"] call EOT_fnc_patrolReport)) && {"in Kavala" in (["INBOUND", true, true, "in Kavala"] call EOT_fnc_patrolReport)}] call _check;
["patrol_on_a_cold_trail_says_so", "Nothing so far" in (["ON_FOOT", false, false, "in Kavala"] call EOT_fnc_patrolReport) && {!("Nothing" in (["ON_FOOT", false, true, "in Kavala"] call EOT_fnc_patrolReport))}] call _check;
["helpers_count_with_those_they_help", ([3, 4] call EOT_fnc_combinedStrength) == 7 && {([1, 6] call EOT_fnc_combinedStrength) == 1}] call _check;

// --- The queue of the radio strip ---
// 128 letters are what four lines hold at 4:3, measured with the font and the longest reports of the mission
["page_fits_the_narrow_screen", ([4 / 3] call EOT_fnc_pageLength) <= 128 && {([5 / 4] call EOT_fnc_pageLength) <= 120}] call _check;
["long_report_fits_on_one_wide_page", ([16 / 9] call EOT_fnc_pageLength) >= 165 && {([16 / 9] call EOT_fnc_pageLength) <= 182}] call _check;
["every_word_of_a_long_report_is_on_a_page", (((["Prison escapee wearing a military uniform. Last seen NE of Pyrgos.", 20] call EOT_fnc_paginate) joinString " ") == "Prison escapee wearing a military uniform. Last seen NE of Pyrgos.")] call _check;
private _queued = {
	params ["_name", "_kind", "_receivedAt"];
	[_name, "", 5, "", "", [_name], _kind, _receivedAt]
};
// Which one is next out of those that wait, and which ones wait on
private _pick = {
	params ["_waiting", "_currentTime", ["_callsInARow", 0]];
	([_waiting apply {_x call _queued}, _currentTime, _callsInARow] call EOT_fnc_pickMessage) params ["_next", "_remaining"];
	[_next param [0, ""], _remaining apply {_x # 0}]
};
["call_goes_before_waiting_reports", ([[["report", "REPORT", 100], ["first", "CALL", 101], ["second", "CALL", 102]], 103] call _pick) isEqualTo ["first", ["report", "second"]]] call _check;
["call_from_a_minute_ago_is_not_shown", ([[["old", "CALL", 40], ["new", "CALL", 99]], 100] call _pick) isEqualTo ["new", []]] call _check;
["report_outlasts_a_busy_minute", ([[["report", "REPORT", 40]], 100] call _pick) isEqualTo ["report", []]] call _check;
["queue_never_runs_minutes_behind", ([[["old", "REPORT", 100], ["new", "REPORT", 290]], 300] call _pick) isEqualTo ["new", []]] call _check;
["calls_do_not_lock_out_a_report", ([[["report", "REPORT", 100], ["call", "CALL", 101]], 103, 2] call _pick) isEqualTo ["report", ["call"]]] call _check;
["calls_go_on_when_no_report_waits", ([[["call", "CALL", 101]], 103, 5] call _pick) isEqualTo ["call", []]] call _check;
["own_radio_answers_first_and_always", ([[["call", "CALL", 299], ["answer", "ANSWER", 100]], 300] call _pick) isEqualTo ["answer", ["call"]]] call _check;
["empty_queue_shows_nothing", ([[], 100] call _pick) isEqualTo ["", []]] call _check;

// --- Cars on the road a player is on ---
["a_third_of_the_cars_passes_players", ([9] call EOT_fnc_splitTraffic) isEqualTo [6, 3] && {([14] call EOT_fnc_splitTraffic) isEqualTo [9, 5]} && {([0] call EOT_fnc_splitTraffic) isEqualTo [0, 0]}] call _check;
["cars_come_less_often_in_the_wild", ([10, true] call EOT_fnc_passFactor) > ([10, false] call EOT_fnc_passFactor) && {([120, false] call EOT_fnc_passFactor) > 1}] call _check;
["no_car_without_a_road", ([EOT_passRoadReach + 1, false] call EOT_fnc_passFactor) == 0] call _check;
["who_waited_longest_gets_the_next_car", ([[90, 40, 200], 100] call EOT_fnc_longestWaiting) == 1 && {([[190, 140], 100] call EOT_fnc_longestWaiting) == -1} && {([[], 100] call EOT_fnc_longestWaiting) == -1}] call _check;
["car_never_appears_in_sight", !([500, false, 0] call EOT_fnc_mayAppear) && {[500, true, 0] call EOT_fnc_mayAppear} && {[EOT_passOpen, false, 0] call EOT_fnc_mayAppear}] call _check;
["car_never_appears_close_by", !([300, true, 0] call EOT_fnc_mayAppear) && {!([500, true, 25] call EOT_fnc_mayAppear)}] call _check;
["car_goes_straight_on_at_a_crossing", ([350, "TRACK", [[80, "TRACK"], [5, "TRACK"], [270, "TRACK"]]] call EOT_fnc_chooseRoad) == 1] call _check;
["track_goes_on_as_a_track", ([0, "TRACK", [[10, "MAIN ROAD"], [30, "TRACK"]]] call EOT_fnc_chooseRoad) == 1] call _check;
["nobody_turns_round_at_a_dead_end", ([0, "TRACK", [[175, "TRACK"]]] call EOT_fnc_chooseRoad) == -1 && {([0, "TRACK", []] call EOT_fnc_chooseRoad) == -1}] call _check;
["trucks_stay_on_wide_roads", !([true, ["ROAD", "TRACK"], 8] call EOT_fnc_fitsRoad) && {!([true, ["ROAD"], 4] call EOT_fnc_fitsRoad)} && {[true, ["ROAD", "MAIN ROAD"], 8] call EOT_fnc_fitsRoad} && {[false, ["TRACK"], 3] call EOT_fnc_fitsRoad}] call _check;
["route_keeps_its_end", ([[[0, 0, 0], [0, 50, 0], [0, 130, 0], [0, 160, 0]], 100] call EOT_fnc_thinRoute) isEqualTo [[0, 130, 0], [0, 160, 0]]] call _check;
["driver_slows_down_for_people", ([1, 15, false] call EOT_fnc_passSpeed) < ([6, 50, false] call EOT_fnc_passSpeed) && {([6, 50, false] call EOT_fnc_passSpeed) < ([0, 300, false] call EOT_fnc_passSpeed)} && {([0, -10, false] call EOT_fnc_passSpeed) == ([0, 300, false] call EOT_fnc_passSpeed)}] call _check;
["driver_takes_a_track_slowly", ([0, 300, true] call EOT_fnc_passSpeed) < ([0, 300, false] call EOT_fnc_passSpeed)] call _check;
["way_is_measured_along_its_bends", ([[10, 100, 0], [[0, 0, 0], [0, 100, 0], [500, 100, 0]]] call EOT_fnc_distanceToWay) == 0] call _check;
["car_that_has_passed_vanishes_unseen", [600, 0, true, true] call EOT_fnc_mayVanish && {!([600, 0, true, false] call EOT_fnc_mayVanish)} && {!([300, 0, true, true] call EOT_fnc_mayVanish)}] call _check;
["car_on_its_way_to_players_stays", !([1000, 200, false, true] call EOT_fnc_mayVanish) && {[1000, EOT_wayTooFar + 100, false, true] call EOT_fnc_mayVanish}] call _check;
diag_log "EOT_RULE|DONE|";
