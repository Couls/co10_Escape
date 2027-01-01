// Test build only (build.py --test). Records script errors and what the enemy does.
DUO_T_log = [];
DUO_T_errors = [];
DUO_T_save = {
	// The Mac port writes no .rpt and does not save missionProfileNamespace, so use the profile.
	// Tests/run.sh restores the profile file afterwards.
	profileNamespace setVariable ["DUO_T_errors", DUO_T_errors];
	profileNamespace setVariable ["DUO_T_log", DUO_T_log];
	saveProfileNamespace;
};
addMissionEventHandler ["ScriptError", {
	params ["_text", "_file", "_line"];
	private _entry = format ["ERR|%1|%2|%3", _text, _file, _line];
	if !(_entry in DUO_T_errors) then { DUO_T_errors pushBack _entry; call DUO_T_show; call DUO_T_save };
}];
DUO_T_show = { hintSilent ((((DUO_T_errors + DUO_T_log) select [((count DUO_T_errors + count DUO_T_log) - 9) max 0, 9]) joinString "\n") select [0, 1400]) };
DUO_T_note = { DUO_T_log pushBack format ["T%1|%2", round time, _this]; call DUO_T_show; call DUO_T_save };
[] spawn compile preprocessFileLineNumbers (["Tests\scenario.sqf", "Tests\host.sqf"] select (DUO_T_phase == "host"));
