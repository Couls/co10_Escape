waitUntil {!isNil "DUO_enabled" && {!isNull player}};
"commander started" call DUO_T_note;
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
player allowDamage false;
{ if (_x != player) then { deleteVehicle _x } } forEach units group player;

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
// Loudness of real weapons, to check the hearing ranges
{
	private _l = getNumber (configFile >> "CfgAmmo" >> _x >> "audibleFire");
	(format ["ammo %1 loud=%2 range=%3", _x, _l, round ((_l * DUO_hearingFactor) max 40 min 1400)]) call DUO_T_note;
} forEach ["B_9x21_Ball", "B_556x45_Ball", "B_65x39_Caseless", "B_762x51_Ball", "B_408_Ball", "B_9x39_Ball_F", "rhs_ammo_545x39_7N10_Ball", "rhs_ammo_9x39mm_SP5", "rhs_ammo_762x54R_7N1_Ball"];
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
_g reveal [player, 4];
for "_i" from 1 to 9 do { sleep 5; "fight" call _state };
{ if (_forEachIndex > 1) then { _x setDamage 1 } } forEach units _g;
_g setVariable ["DUO_nextTactic", 0];
for "_i" from 1 to 5 do { sleep 8; "beaten" call _state };
"scenario finished" call DUO_T_note;
call DUO_T_save;
