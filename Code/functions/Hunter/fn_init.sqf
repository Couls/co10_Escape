/* Starts the enemy commander. Server only, called once from A3E_fnc_initServer. */
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "duo_config.sqf";

DUO_contacts = [];
DUO_contactId = 0;
DUO_alert = 0;
DUO_lastReport = -1e6;
DUO_lastFight = -1e6;
DUO_nextQRF = 0;
DUO_bodies = [];
DUO_enemySides = [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind];

enableDynamicSimulationSystem true;
"Group" setDynamicSimulationDistance 1300;

// Fallen enemies can be found by their friends
addMissionEventHandler ["EntityKilled", {
	params ["_dead"];
	if (_dead isKindOf "CAManBase" && {(side group _dead) in DUO_enemySides}) then {
		DUO_bodies pushBack [_dead, time];
		if (count DUO_bodies > 25) then { DUO_bodies deleteAt 0 };
	};
}];

// Thinking is spread out: one group per step, so a frame never pays for all of them
[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		private _groups = call DUO_fnc_groups;
		private _pause = (4 / ((count _groups) max 1)) max 0.1;
		{
			if (!isNull _x) then { [_x] call DUO_fnc_think };
			sleep _pause;
		} forEach _groups;
		if (_groups isEqualTo []) then { sleep 2 };
	};
};

[] spawn {
	while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
		sleep 10;
		[] call DUO_fnc_command;
	};
};

DUO_enabled = true;
