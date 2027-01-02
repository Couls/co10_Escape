/* Starts the enemy commanders. Server only, called once from A3E_fnc_initServer. */
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "duo_config.sqf";

A3E_AmbientAIGroups = [];
DUO_contactId = 0;
DUO_lastFight = -1e6;
DUO_bodies = [];
DUO_battles = [];
DUO_support = [];
DUO_nextFlyover = time + DUO_flyoverInterval * (0.3 + random 1);
// Escape Duo: keep a separate passing aircraft available alongside the airfield patrol.
if (EOT_isActive) then {
	DUO_nextFlyover = time + (EOT_airDuty call EOT_fnc_randomBetween);
};
DUO_nextCivilianCar = time + DUO_civilianCarInterval * (0.3 + random 1);
DUO_enemySides = [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind];
DUO_isWarTorn = A3E_Param_War_Torn == 1;

DUO_headquarters = [];
if (DUO_isWarTorn) then {
	{
		[[_x]] call DUO_fnc_createHeadquarters;
	} forEach DUO_enemySides;
} else {
	[DUO_enemySides] call DUO_fnc_createHeadquarters;
};

enableDynamicSimulationSystem true;
"Group" setDynamicSimulationDistance 1300;

addMissionEventHandler ["EntityKilled", {
	params ["_victim", "_killer", "_instigator"];
	[_victim, _killer, _instigator] call DUO_fnc_rememberBody;
}];

// Thinking is spread out: one group per step, so a single frame never pays for all of them
[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		private _enemyGroups = [] call DUO_fnc_enemyGroups;
		private _pauseBetweenGroups = (4 / ((count _enemyGroups) max 1)) max 0.1;
		{
			if (!isNull _x) then {
				[_x] call DUO_fnc_updateGroup;
			};
			sleep _pauseBetweenGroups;
		} forEach _enemyGroups;
		if (_enemyGroups isEqualTo []) then {
			sleep 2;
		};
	};
};

[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		sleep 10;
		call DUO_fnc_scaleToPlayers;
		call DUO_fnc_forgetOldEvents;
		{
			[_x] call DUO_fnc_updateCommander;
			if (DUO_isWarTorn) then {
				[_x] call DUO_fnc_attackRivals;
			};
		} forEach DUO_headquarters;
	};
};

[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		sleep 3;
		call DUO_fnc_updateSupport;
	};
};

DUO_enabled = true;
