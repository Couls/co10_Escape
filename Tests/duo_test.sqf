// Test build only (build.py --test). Records script errors and what the enemy does.
// The Mac port writes no .rpt and does not save missionProfileNamespace, so the results go
// through the player profile. Tests/run.sh restores that file afterwards.
DUO_test_log = [];
DUO_test_errors = [];

DUO_test_save = {
	profileNamespace setVariable ["DUO_test_errors", DUO_test_errors];
	profileNamespace setVariable ["DUO_test_log", DUO_test_log];
	saveProfileNamespace;
};

DUO_test_show = {
	private _lines = DUO_test_errors + DUO_test_log;
	private _latestLines = _lines select [((count _lines) - 9) max 0, 9];
	hintSilent ((_latestLines joinString "\n") select [0, 1400]);
};

DUO_test_note = {
	DUO_test_log pushBack format ["T%1|%2", round time, _this];
	call DUO_test_show;
	call DUO_test_save;
};

addMissionEventHandler ["ScriptError", {
	params ["_message", "_file", "_line"];
	private _entry = format ["ERR|%1|%2|%3", _message, _file, _line];
	if !(_entry in DUO_test_errors) then {
		DUO_test_errors pushBack _entry;
		call DUO_test_show;
		call DUO_test_save;
	};
}];

private _script = "Tests\scenario.sqf";
if (DUO_test_phase == "host") then {
	_script = "Tests\host.sqf";
};
[] spawn compile preprocessFileLineNumbers _script;
