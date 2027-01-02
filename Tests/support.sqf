// Support called by the commander: what comes at which alert, where it searches, and how it leaves.
// The player stays hidden (captive) 600 m from every reported position. Time runs faster.
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
A3E_EscapeHasStarted = true;
// The mission makes everybody visible half a second after the escape starts
sleep 2;
player allowDamage false;
player setCaptive true;
private _playerPosition = [[11000, 13000, 0], 0, 800, 5, 0, 0.3] call BIS_fnc_findSafePos;
_playerPosition = [_playerPosition # 0, _playerPosition # 1, 0];
player setPosATL _playerPosition;
private _reportedPosition = _playerPosition getPos [600, 90];
setAccTime 4;

private _report = {
	params ["_position", "_count"];
	for "_index" from 1 to _count do {
		[DUO_test_headquarters, _position, 30, "SIGHT"] call DUO_fnc_reportContact;
	};
};
private _forgetEverything = {
	DUO_test_headquarters set ["contacts", []];
	DUO_test_headquarters set ["alert", 0];
	DUO_test_headquarters set ["nextSupport", 0];
	// This test is about aircraft, which on Altis wait until a patrol car does not answer
	DUO_test_headquarters set ["escalatedUntil", 1e6];
	DUO_test_headquarters set ["supportAvailableAt", createHashMap];
};
private _waitForSupport = {
	params ["_seconds"];
	private _giveUpAt = time + _seconds;
	waitUntil {sleep 1; DUO_support isNotEqualTo [] || {time > _giveUpAt}};
};
private _listSupport = {
	(DUO_support apply {
		format ["%1 (%2, %3)", _x get "type", typeOf (_x get "vehicle"), _x get "state"]
	}) joinString " + "
};
private _noteSearch = {
	params ["_moment", "_reportPosition"];
	if (DUO_support isEqualTo []) exitWith {
		(format ["%1: nothing there", _moment]) call DUO_test_note;
	};
	private _support = DUO_support # 0;
	private _vehicle = _support get "vehicle";
	private _destination = _support getOrDefault ["destination", [0, 0, 0]];
	(format ["%1: %2 flies %3 m from the report and %4 m from the player, heading for %5 m from the report, height %6 m", _moment, _support get "type", round (_vehicle distance2D _reportPosition), round (_vehicle distance2D player), round (_destination distance2D _reportPosition), round ((getPosATL _vehicle) # 2)]) call DUO_test_note;
	private _contactNotes = (DUO_test_headquarters get "contacts") apply {
		format ["%1 %2 s ago, %3 m from the report, %4 m from the player", _x get "source", round (time - (_x get "time")), round ((_x get "position") distance2D _reportPosition), round ((_x get "position") distance2D player)]
	};
	(format ["   contacts: %1", _contactNotes joinString "; "]) call DUO_test_note;
};

// --- No alert ---
DUO_supportTypes = DUO_supportTypes select {
	// The truck and the other helicopters have their own test, vehicles.sqf
	(_x # 0) in ["DRONE", "SEARCH_HELICOPTER"]
};
call _forgetEverything;
sleep 30;
(format ["no alert for 30 s: support=%1", count DUO_support]) call DUO_test_note;

// --- One sighting ---
[_reportedPosition, 1] call _report;
[40] call _waitForSupport;
(format ["one sighting, alert %1: %2", round (DUO_test_headquarters get "alert"), call _listSupport]) call DUO_test_note;
sleep 90;
["drone after 90 s", _reportedPosition] call _noteSearch;
DUO_test_headquarters set ["contacts", []];
DUO_test_headquarters set ["alert", 0];
private _leftAt = time;
waitUntil {sleep 1; DUO_support isEqualTo [] || {time - _leftAt > 240}};
(format ["trail cold: support left=%1 after %2 s", DUO_support isEqualTo [], round (time - _leftAt)]) call DUO_test_note;

// --- High alert ---
call _forgetEverything;
[_reportedPosition, 2] call _report;
[40] call _waitForSupport;
(format ["two sightings, alert %1: %2", round (DUO_test_headquarters get "alert"), call _listSupport]) call DUO_test_note;
sleep 110;
["helicopter", _reportedPosition] call _noteSearch;

// --- The report moves ---
private _newPosition = _playerPosition getPos [1300, 270];
[_newPosition, 1] call _report;
sleep 70;
["helicopter after the report moved", _newPosition] call _noteSearch;

// --- Can the crew report what it sees? ---
DUO_test_reporters = [];
private _recordSighting = A3E_fnc_recordSighting;
A3E_fnc_recordSighting = {
	params ["_reporter"];
	DUO_test_reporters pushBack (typeOf vehicle _reporter);
};
setAccTime 1;
private _helicopter = (DUO_support param [0, createHashMap]) getOrDefault ["vehicle", objNull];
if (!isNull _helicopter) then {
	player setPosATL [(getPosATL _helicopter # 0) + 60, (getPosATL _helicopter # 1) + 60, 0];

	// First as somebody who is down: known to the crew, but left alone
	(group driver _helicopter) reveal [player, 4];
	sleep 25;
	(format ["captive player below the helicopter: captive=%1, crew knows=%2, reported by %3", captive player, (group driver _helicopter) knowsAbout player, DUO_test_reporters]) call DUO_test_note;

	// Then standing in the open, in the middle of the circle it flies
	private _crewGroup = group driver _helicopter;
	_crewGroup forgetTarget player;
	private _circleCentre = (DUO_support # 0) getOrDefault ["destination", getPosATL _helicopter];
	private _openSpot = [_circleCentre, 0, 150, 3, 0, 0.6] call BIS_fnc_findSafePos;
	player setPosATL [_openSpot # 0, _openSpot # 1, 0];
	player setCaptive false;
	setAccTime 4;
	private _shownAt = time;
	private _spottedAfter = -1;
	private _clearLooks = 0;
	private _looks = 0;
	waitUntil {
		sleep 1;
		private _visibility = [_helicopter, "VIEW", player] checkVisibility [getPosASL _helicopter vectorAdd [0, 0, -3], eyePos player];
		_looks = _looks + 1;
		if (_visibility > 0.5) then {
			_clearLooks = _clearLooks + 1;
		};
		if (_spottedAfter < 0 && {(_crewGroup knowsAbout player) > 2.5}) then {
			_spottedAfter = round (time - _shownAt);
		};
		DUO_test_reporters isNotEqualTo [] || {time - _shownAt > 180}
	};
	(format ["player in the open: in clear view %1 of %2 looks, spotted after %3 s, reported by %4 after %5 s, helicopter state=%6, distance %7 m", _clearLooks, _looks, _spottedAfter, DUO_test_reporters, round (time - _shownAt), (DUO_support param [0, createHashMap]) getOrDefault ["state", "-"], round (_helicopter distance player)]) call DUO_test_note;
	setAccTime 1;
	player setCaptive true;
};
A3E_fnc_recordSighting = _recordSighting;

// --- Shooting one down ---
if (!isNull _helicopter) then {
	_helicopter setDamage 1;
	sleep 12;
	private _availableAt = (DUO_test_headquarters get "supportAvailableAt") getOrDefault ["SEARCH_HELICOPTER", 0];
	(format ["shot down: support=%1, next helicopter in %2 min", count DUO_support, round ((_availableAt - time) / 60)]) call DUO_test_note;
};
"scenario finished" call DUO_test_note;
