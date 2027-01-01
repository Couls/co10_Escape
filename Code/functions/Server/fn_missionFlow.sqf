private ["_trigger"];

a3e_var_Escape_AllPlayersDead = false;
a3e_var_Escape_MissionComplete = false;
a3e_var_Escape_MissionFailed_LeftBehind = false;
	
if(isServer) then {


	//Win mission server
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [3, 3, 3, true];
	_trigger setTriggerStatements["a3e_var_Escape_MissionComplete && (missionNamespace getVariable [""A3E_Warcrime_Score"", 0]) <= 1000 && !a3e_var_Escape_AllPlayersDead", """end2"" call A3E_fnc_endMissionServer;", ""];
	
	
	//Mission win (but failed by killing civilians)
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [3, 3, 3, true];
	_trigger setTriggerStatements["a3e_var_Escape_MissionComplete && (missionNamespace getVariable [""A3E_Warcrime_Score"", 0]) > 1000 && !a3e_var_Escape_AllPlayersDead", """end4"" call A3E_fnc_endMissionServer;", ""];
	
	//Mission failed by MIA
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [3, 3, 3, true];
	_trigger setTriggerStatements["a3e_var_Escape_MissionFailed_LeftBehind && !a3e_var_Escape_AllPlayersDead", """end3"" call A3E_fnc_endMissionServer;", ""];

	//Mission failed
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [2, 2, 2, true];
	_trigger setTriggerStatements["a3e_var_Escape_AllPlayersDead", """end1"" call A3E_fnc_endMissionServer;", ""];
	
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [0, 0, 0, true];
	A3E_fnc_InlineEverybodyUnconscious = {
		private _playerStillUp = ([] call A3E_fnc_GetPlayers) findIf {
			// Escape 2.0: a prisoner who is knocked out comes round by himself, and a guard may take one who is down
			!(_x getVariable ["AT_Revive_isUnconscious", false]) || {(_x getVariable ["EOT_custody", ""]) != ""} || {[_x] call EOT_fnc_mayBeCaptured}
		};
		_playerStillUp < 0 && {!(call EOT_fnc_hasAnyoneEscaped)}
	};
	_trigger setTriggerStatements["A3E_EscapeHasStarted && ([] call A3E_fnc_InlineEverybodyUnconscious)", "missionNamespace setvariable [""a3e_var_Escape_AllPlayersDead"",true,true];[] spawn A3E_FNC_FailTasks;", ""];
	
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [0, 0, 0, false];
	_trigger setTriggerStatements["A3E_EscapeHasStarted && ({(_x distance A3E_StartPos) > 50} count (call BIS_fnc_listPlayers))>0", "A3E_Task_Prison_Complete = true;publicVariable ""A3E_Task_Prison_Complete"";", ""];
	
	_trigger = createTrigger["EmptyDetector", [0,0,0], false];
	_trigger setTriggerInterval 2;
	_trigger setTriggerArea[0, 0, 0, false];
	_trigger setTriggerActivation["NONE", "PRESENT", false];
	_trigger setTriggerTimeout [0, 0, 0, false];
	_trigger setTriggerStatements["A3E_EscapeHasStarted && ({""ItemMap"" in (assignedItems _x)} count playableunits)>0", "A3E_Task_Map_Complete = true; publicvariable ""A3E_Task_Map_Complete"";", ""];
};
