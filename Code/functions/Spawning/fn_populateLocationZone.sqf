/* First visit to a military place: adds its guards. */
params ["_zoneIndex"];

private _zone = A3E_Zones select _zoneIndex;
private _marker = _zone get "marker";
private _side = _zone getOrDefault ["side", A3E_VAR_Side_Ind];
private _squadCounts = createHashMapFromArray [
	// Escape Duo: use co10's regular garrisons on Altis.
	["COMCENTER", [4, 6] select EOT_isActive],
	["AMMODEPOT", [3, 4] select EOT_isActive],
	["MOTORPOOL", [3, 5] select EOT_isActive],
	["MORTAR", 2],
	["ROADBLOCK", 2],
	["AIRFIELD", 4],
	["AIRSTRIP", 2],
	["HARBOUR", 2],
	["JAILHOUSE", 1]
];
private _squadCount = _squadCounts getOrDefault [_zone get "type", 3];

// Roadblocks already have the crews of their guns and vehicles
private _groups = _zone getOrDefault ["groups", []];
for "_squadNumber" from 1 to _squadCount do {
	private _position = [_marker] call BIS_fnc_randomPosTrigger;
	private _squad = [_position, _side, [] call A3E_fnc_getDynamicSquadSize] call A3E_fnc_spawnPatrol;
	_groups pushBack _squad;
	// Half of them start inside a building
	[_squad, "GUARD", _marker, 50] call A3E_fnc_followRoutine;
	// Escape Duo: spread an entire post's first visit over several server frames.
	if (EOT_isActive && {canSuspend}) then {
		uiSleep 0.001;
	};
};
if ((_zone get "type") == "COMCENTER") then {
	_groups append ([getMarkerPos _marker] call A3E_fnc_addCentreArmour);
};
// Escape Duo: the main runway has armoured sentries. The smaller strip stays lightly held.
if (EOT_isActive) then {
	{
		_groups append ([_zone, _x] call EOT_fnc_postArmour);
	} forEach ([_zone get "type", A3E_Param_EnemyFrequency] call EOT_fnc_airfieldDefence);
};
_zone set ["groups", _groups];
