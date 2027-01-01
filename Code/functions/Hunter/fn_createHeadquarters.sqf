/* A headquarters holds everything its sides know about the players, and what it can send after them.
   Normally both enemy sides share one. In the war-torn mode each side has its own. The first side
   provides the reinforcements. */
params ["_sides"];

private _headquarters = createHashMapFromArray [
	["id", count DUO_headquarters],
	["sides", _sides],
	["contacts", []],
	["alert", 0],
	["lastReport", -1e6],
	["isReporting", false],
	["detectionTriggers", []],
	["nextSupport", 0],
	["supportAvailableAt", createHashMap],
	["nextStrike", diag_tickTime + 300 + a3e_var_artillery_cooldown],
	["nextAttack", time + DUO_attackInterval * (0.3 + random 0.5)]
];
DUO_headquarters pushBack _headquarters;
[_headquarters] call A3E_fnc_PlayerDetection;
