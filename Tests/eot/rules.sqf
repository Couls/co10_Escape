/* Rules of Escape 2.0 that need no world: numbers and states in, numbers and states out. Runs in SQF-VM
   with Tests/eot/run_rules.sh, and in the game together with probes.sqf. Expected values come from the
   specification. */
if (isNil "EOT_gridSize") then {
	call compile preprocessFileLineNumbers "EOT\config.sqf";
	{
		call compile preprocessFileLineNumbers _x;
	} forEach [
		"EOT\Core\fn_coreAI.sqf", "EOT\Core\fn_coreClock.sqf", "EOT\Radio\fn_radioRules.sqf", "EOT\Radio\fn_radioChatter.sqf",
		"EOT\Combat\fn_combatTactics.sqf", "EOT\Combat\fn_combatHouses.sqf", "EOT\Memory\fn_memoryStore.sqf", "EOT\Memory\fn_memoryLooks.sqf", "EOT\Memory\fn_memoryExposure.sqf",
		"EOT\Custody\fn_custodyChallenge.sqf", "EOT\Custody\fn_custodyIdCheck.sqf", "EOT\Custody\fn_custodyBreakout.sqf", "EOT\Custody\fn_custodyJail.sqf", "EOT\Custody\fn_custodyCapture.sqf",
		"EOT\UI\fn_uiStrips.sqf"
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
["small_talk_is_dropped_when_busy", ([1000, 1, 1, 3] call EOT_fnc_mayCallOut) == "NEVER"] call _check;
["polo_is_civilian", ["U_C_Poloshirt_blue"] call EOT_fnc_isCivilianUniform] call _check;
["combat_uniform_is_not_civilian", !(["U_B_CombatUniform_mcam"] call EOT_fnc_isCivilianUniform)] call _check;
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
["clean_answer_means_release", ([[], "explain", 0] call EOT_fnc_judgeCheck) == "RELEASE"] call _check;
["evidence_means_arrest", ([["carries a weapon"], "explain", 1] call EOT_fnc_judgeCheck) == "ARREST"] call _check;
["fight_comes_before_prisoners", ([true, 99, false] call EOT_fnc_judgeCapture) == "WAIT"] call _check;
["new_fight_calls_the_captor_back", ([true, 0, true] call EOT_fnc_judgeCapture) == "BREAK_OFF"] call _check;
["calm_squad_sends_a_captor", ([false, EOT_captureCalm, false] call EOT_fnc_judgeCapture) == "SEND"] call _check;
["prisoner_may_walk_ahead", !([40, 60, 60] call EOT_fnc_hasLeftEscort)] call _check;
["prisoner_who_turns_round_is_bolting", [40, 80, 60] call EOT_fnc_hasLeftEscort] call _check;
["teammate_without_fight_means_waiting", ([true, false] call EOT_fnc_chooseBreakout) == "WAIT"] call _check;
["loosening_goes_on_where_it_stopped", ([10, "WAIT"] call EOT_fnc_loosenCuffs) == 11] call _check;
["fight_loosens_five_times_as_fast", ([10, "RESCUE"] call EOT_fnc_loosenCuffs) == 15] call _check;
["circle_never_gets_more_than_full", ([22, "RESCUE"] call EOT_fnc_loosenCuffs) == EOT_cuffNotches] call _check;
["alone_means_solo_breakout", ([false, false] call EOT_fnc_chooseBreakout) == "SOLO"] call _check;
["long_text_is_split_at_spaces", (["aaa bbb ccc", 7] call EOT_fnc_paginate) isEqualTo ["aaa bbb", "ccc"]] call _check;
["day_lasts_45_minutes", ([12, 6, 18] call EOT_fnc_clockSpeed) == 16] call _check;
["night_lasts_15_minutes", ([2, 6, 18] call EOT_fnc_clockSpeed) == 48] call _check;
["small_squad_does_not_assault", ([true, 60, 3, 0] call EOT_fnc_chooseAssault) == ""] call _check;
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
diag_log "EOT_RULE|DONE|";
