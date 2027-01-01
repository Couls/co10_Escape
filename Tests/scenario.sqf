waitUntil {!isNil "DUO_enabled" && {!isNull player}};
"commander started" call DUO_T_note;
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
player allowDamage false;
{ if (_x != player) then { deleteVehicle _x } } forEach units group player;

// Which mods are really loaded, and does every class name in the mission exist in them?
(format ["mods ace=%1 cba=%2 rhs=%3 usaf=%4 gref=%5 saf=%6 medical=%7", isClass (configFile >> "CfgPatches" >> "ace_main"), isClass (configFile >> "CfgPatches" >> "cba_main"), isClass (configFile >> "CfgPatches" >> "rhs_main"), isClass (configFile >> "CfgPatches" >> "rhsusf_main"), isClass (configFile >> "CfgPatches" >> "rhsgref_main"), isClass (configFile >> "CfgPatches" >> "rhssaf_main"), missionNamespace getVariable ["ace_medical_enabled", "?"]]) call DUO_T_note;
private _bad = [];
private _seen = 0;
private _walk = {
	params ["_name", "_value"];
	if (_value isEqualType []) exitWith { { [_name, _x] call _walk } forEach _value };
	if (!(_value isEqualType "") || {!("_" in _value)} || {" " in _value} || {"\\" in _value} || {"." in _value}) exitWith {};
	_seen = _seen + 1;
	if ((["CfgVehicles", "CfgWeapons", "CfgMagazines", "CfgGlasses", "CfgAmmo"] findIf {isClass (configFile >> _x >> _value)}) == -1) then { _bad pushBackUnique format ["%1:%2", _name select [8], _value] };
};
{ if ((toLower _x) find "a3e_arr_" == 0) then { [_x, missionNamespace getVariable _x] call _walk } } forEach allVariables missionNamespace;
(format ["names checked=%1 missing=%2", _seen, count _bad]) call DUO_T_note;
for "_i" from 0 to (count _bad - 1) step 8 do { (format ["missing %1", (_bad select [_i, 8]) joinString " "]) call DUO_T_note };

// Out of the prison, onto open ground, with one enemy squad 350 m away and another 700 m away
A3E_EscapeHasStarted = true;
private _pos = [getPosATL player, 600, 1500, 5, 0, 0.2] call BIS_fnc_findSafePos;
player setPosATL [_pos # 0, _pos # 1, 0];
sleep 1;
player setCaptive false;
private _spawn = {
	params ["_from", "_range", "_dir", "_count"];
	private _p = [_from getPos [_range, _dir], 0, 80, 3, 0, 0.5] call BIS_fnc_findSafePos;
	private _g = [[_p # 0, _p # 1, 0], A3E_VAR_Side_Opfor, _count] call A3E_fnc_spawnPatrol;
	[_g] call A3E_fnc_Patrol;
	_g
};
private _a = [_pos, 350, 0, 5] call _spawn;
private _b = [_pos, 700, 120, 4] call _spawn;
private _c = [_pos, 900, 240, 4] call _spawn;
DUO_T_squads = [_a, _b, _c];
DUO_T_shots = 0;
{ { _x addEventHandler ["FiredMan", {DUO_T_shots = DUO_T_shots + 1}] } forEach units _x } forEach DUO_T_squads;
(format ["squads %1, skill aim=%2 general=%3", DUO_T_squads apply {count units _x}, leader _a skill "aimingAccuracy", leader _a skill "general"]) call DUO_T_note;

if (DUO_T_phase != "fight") then {
// Loudness of every gun the mission can hand out, to check the hearing ranges
private _ammos = createHashMap;
{
	{
		if (_x isEqualType [] && {(_x param [0, ""]) isEqualType ""} && {isClass (configFile >> "CfgWeapons" >> (_x param [0, ""]) >> "WeaponSlotsInfo")}) then {
			private _mag = (compatibleMagazines (_x # 0)) param [0, ""];
			private _a = getText (configFile >> "CfgMagazines" >> _mag >> "ammo");
			if (_a != "") then { _ammos set [_a, _x # 0] };
		};
	} forEach _x;
} forEach [a3e_arr_PrisonBackpackWeapons, a3e_arr_CivilianCarWeapons, a3e_arr_AmmoDepotBasicWeapons, a3e_arr_AmmoDepotSpecialWeapons, a3e_arr_CrashSiteWeapons];
private _ranges = [];
{ _ranges pushBack [getNumber (configFile >> "CfgAmmo" >> _x >> "audibleFire"), _x, _y] } forEach _ammos;
_ranges sort true;
for "_i" from 0 to (count _ranges - 1) step 6 do {
	((_ranges select [_i, 6]) apply {format ["ammo %1 (%2) loud=%3 range=%4", _x # 1, _x # 2, _x # 0, round (((_x # 0) * DUO_hearingFactor) max 40 min 1400)]} joinString "; ") call DUO_T_note;
};
(format ["suppressor coef=%1", getNumber (configFile >> "CfgWeapons" >> "muzzle_snds_H" >> "ItemInfo" >> "AmmoCoef" >> "audibleFire")]) call DUO_T_note;

};
private _state = {
	private _now = [];
	{
		if (!isNull _x) then {
			_now pushBack format ["%1:%2/%3/%4m/%5", _forEachIndex, _x getVariable ["DUO_role", ""], _x getVariable ["DUO_tactic", ""], round ((leader _x) distance2D player), count ([_x] call DUO_fnc_fit)];
			if ((leader _x) distance2D player < 300) then {
				private _l = leader _x;
				_now pushBack format ["bearings %1", ([_x] call DUO_fnc_fit) apply {format ["%1/%2", round (player getDir _x), round (player distance2D _x)]}];
				{
					_now pushBack format ["flanker%1 %2 cmd=%3 v=%4 to=%5m ready=%6 stance=%7 anim=%8", _forEachIndex, round (player getDir _x), currentCommand _x, round speed _x, round (_x distance2D (expectedDestination _x # 0)), unitReady _x, stance _x, (animationState _x) select [0, 22]];
				} forEach (_x getVariable ["DUO_flankers", []]);
			};
		};
	} forEach DUO_T_squads;
	(format ["%1 alert=%2 contacts=%3 enemies=%4 fps=%5 :: %6", _this, round DUO_alert, count DUO_contacts, {alive _x && {side group _x in DUO_enemySides}} count allUnits, round diag_fps, _now joinString "  "] + format [" shots=%1", DUO_T_shots]) call DUO_T_note;
	call DUO_T_save;
};

if (DUO_T_phase != "fight") then {
// Who are all these people?
{
	_x params ["_label", "_test"];
	private _men = allUnits select {alive _x && {side group _x in DUO_enemySides}} select _test;
	(format ["population %1=%2", _label, count _men]) call DUO_T_note;
} forEach [
	["<1km", {_x distance2D player < 1000}], ["1-2km", {_x distance2D player >= 1000 && {_x distance2D player < 2000}}], [">2km", {_x distance2D player >= 2000}],
	["static", {!isNull objectParent _x}], ["roaming", {(group _x getVariable ["a3e_homeMarker", "noMarker"]) == "noMarker"}]
];
{
	private _z = _x;
	if (_z get "active") then {
		private _m = _z get "marker";
		private _n = 0; { if (!isNull _x) then { _n = _n + count units _x } } forEach (_z getOrDefault ["groups", []]);
		(format ["zone %1 type=%2 size=%3 men=%4 dist=%5", _forEachIndex, _z getOrDefault ["type", "?"], getMarkerSize _m, _n, round (getMarkerPos _m distance2D player)]) call DUO_T_note;
	};
} forEach A3E_Zones;

// 1. A shot is heard, then called in
player addWeapon "arifle_MX_F";
[getPosATL player, 800] call DUO_fnc_heard;
sleep 15;
{
	_x params ["_label", "_test"];
	(format ["settled %1=%2", _label, {alive _x && {side group _x in DUO_enemySides} && _test} count allUnits]) call DUO_T_note;
} forEach [["crew", {!isNull objectParent _x}], ["foot<2km", {isNull objectParent _x && {_x distance2D player < 2000}}], ["foot>2km", {isNull objectParent _x && {_x distance2D player >= 2000}}], ["asleep", {!simulationEnabled _x}], ["foot>2km with home", {isNull objectParent _x && {_x distance2D player >= 2000} && {(group _x getVariable ["a3e_homeMarker", "noMarker"]) != "noMarker"}}]];
for "_i" from 1 to 4 do { sleep 8; "heard" call _state };

// 2. Players slip away west: does the search follow the trail without knowing where they are?
private _old = getPosATL player;
private _far = [_old getPos [420, 270], 0, 100, 3, 0, 0.5] call BIS_fnc_findSafePos;
player setPosATL [_far # 0, _far # 1, 0];
for "_i" from 1 to 6 do { sleep 10; "hidden" call _state };
};

// 3. Open fight: put the nearest squad in contact and wound it
// On the main runway, so nobody can hide in the grass. Two squads, to see whether they work together
if (DUO_T_phase == "fight") then {
	player setPosATL [14470, 16270, 0];
	sleep 2;
	{ _x setPosATL ((player getPos [140, 90]) getPos [random 8, random 360]) } forEach units (DUO_T_squads # 0);
	{ _x setPosATL ((player getPos [230, 40]) getPos [random 8, random 360]) } forEach units (DUO_T_squads # 1);
	[DUO_T_squads # 1] call A3E_fnc_Patrol;
};
private _near = [DUO_T_squads select {!isNull _x && {count units _x > 0}}, [], {(leader _x) distance player}, "ASCEND"] call BIS_fnc_sortBy;
private _g = _near # 0;
private _p = player getPos [140, 90];
{ _x setPosATL (_p getPos [random 8, random 360]); _x setDir (_x getDir player); _x doWatch player } forEach units _g;
// The squad is already walking to an old search point 500 m the other way: it must drop that and fight
[_p getPos [500, 90], 60, "SOUND"] call DUO_fnc_report;
_g setVariable ["DUO_role", "TRACK"];
_g setVariable ["DUO_contact", (DUO_contacts select (count DUO_contacts - 1)) get "id"];
_g setVariable ["DUO_orderTime", -1];
[_g, [_g] call DUO_fnc_fit] call DUO_fnc_hunt;
private _from = getPosATL leader _g;
(format ["orders before contact: %1 m away, %2", round ((waypointPosition [_g, 1]) distance2D leader _g), waypointType [_g, 1]]) call DUO_T_note;
_g reveal [player, 4];
DUO_T_fps = [];
for "_i" from 1 to 9 do { sleep 5; DUO_T_fps pushBack diag_fps; "fight" call _state };
(format ["held=%1 m from where the fight began, waypoint=%2, resume=%3", round ((leader _g) distance2D _from), waypointType [_g, 1], _g getVariable ["DUO_resume", false]]) call DUO_T_note;
(format ["fps lowest=%1 average=%2 scripts=%3", round selectMin DUO_T_fps, round ((DUO_T_fps call BIS_fnc_arithmeticMean)), diag_activeScripts]) call DUO_T_note;
{ if (_forEachIndex > 1) then { _x setDamage 1 } } forEach units _g;
_g setVariable ["DUO_nextTactic", 0];
for "_i" from 1 to 5 do { sleep 8; "beaten" call _state };
// 4. Going down with ACE: the mission must wait for help, not end at once
if (isClass (configFile >> "CfgPatches" >> "ace_medical")) then {
	{ if (side group _x in DUO_enemySides && {_x distance2D player < 1500}) then { deleteVehicle _x } } forEach allUnits;
	player allowDamage true;
	[player, true, 20, true] call ace_medical_fnc_setUnconscious;
	sleep 6;
	(format ["down: unconscious=%1 state=%2 alive=%3 ended=%4", player getVariable ["ACE_isUnconscious", false], lifeState player, alive player, missionNamespace getVariable ["a3e_var_Escape_MissionComplete", "?"]]) call DUO_T_note;
	sleep 18;
	(format ["later: unconscious=%1 state=%2 alive=%3", player getVariable ["ACE_isUnconscious", false], lifeState player, alive player]) call DUO_T_note;
};
"scenario finished" call DUO_T_note;
call DUO_T_save;
