/* A side has detected players: one group that knows about them tries to report it. The triggers from
   A3E_fnc_PlayerDetection start this, and a headquarters takes only one report at a time. */
params ["_sideName"];

private _side = [A3E_VAR_Side_Opfor, A3E_VAR_Side_Ind] select (_sideName == str A3E_VAR_Side_Ind);
private _headquarters = [_side] call DUO_fnc_findHeadquarters;
if (_headquarters get "isReporting") exitWith {};
_headquarters set ["isReporting", true];
private _knowledgeThreshold = missionNamespace getVariable ["A3E_var_DetectionKnowledgeThreshold", 2.5];

// Players who are down count as captive, and nobody reports them
private _knownPlayers = (call A3E_fnc_GetPlayers) select {
	!captive _x && {(_side knowsAbout (vehicle _x)) >= _knowledgeThreshold}
};

private _result = "NOBODY";
{
	private _group = _x;
	{
		if ((_group knowsAbout (vehicle _x)) >= _knowledgeThreshold) then {
			_result = [_group, _x] call A3E_fnc_reportPlayer;
		};
		if (_result != "NOBODY") exitWith {};
	} forEach _knownPlayers;
	if (_result != "NOBODY") exitWith {};
} forEach (allGroups select {side _x == _side});

// After a report, A3E_fnc_recordSighting starts the detection again a minute later
switch (_result) do {
	case "NOBODY": {
		sleep 5;
		[_headquarters] call A3E_fnc_PlayerDetection;
	};
	case "STOPPED": {
		sleep 2;
		[_headquarters] call A3E_fnc_PlayerDetection;
	};
};
