/* Starts the enemy commander. Server only, called once from A3E_fnc_initServer. */
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "duo_config.sqf";

A3E_AmbientAIGroups = [];
DUO_contacts = [];
DUO_contactId = 0;
DUO_alert = 0;
DUO_lastReport = -1e6;
DUO_lastFight = -1e6;
DUO_bodies = [];
DUO_support = [];
DUO_nextSupport = 0;
DUO_supportAvailableAt = createHashMap;
DUO_nextFlyover = time + DUO_flyoverInterval * (0.3 + random 1);
DUO_nextCivilianCar = time + DUO_civilianCarInterval * (0.3 + random 1);
DUO_enemySides = [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind];

enableDynamicSimulationSystem true;
"Group" setDynamicSimulationDistance 1300;

addMissionEventHandler ["EntityKilled", {
	params ["_victim"];
	private _isEnemySoldier = _victim isKindOf "CAManBase" && {(side group _victim) in DUO_enemySides};
	if (_isEnemySoldier) then {
		DUO_bodies pushBack [_victim, time];
		if (count DUO_bodies > 25) then {
			DUO_bodies deleteAt 0;
		};
	};
}];

// Thinking is spread out: one group per step, so a single frame never pays for all of them
[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		private _enemyGroups = call DUO_fnc_enemyGroups;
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
		call DUO_fnc_updateCommander;
	};
};

[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		sleep 3;
		call DUO_fnc_updateSupport;
	};
};

DUO_enabled = true;
