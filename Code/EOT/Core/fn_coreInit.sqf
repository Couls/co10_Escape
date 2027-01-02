/* Loads Escape 2.0 on every machine before the mission starts. Each module file defines the functions of
   one topic. EOT_fnc_startServer and EOT_fnc_startClient set things going later on. */
call compile preprocessFileLineNumbers "EOT\config.sqf";
EOT_isActive = (toLowerANSI worldName) in EOT_worlds;
// The radio of Escape 2.0 is the only one: LAMBS must not share sightings behind its back
lambs_main_radioDisabled = true;

{
	call _x;
} forEach [
	EOT_fnc_coreNetwork,
	EOT_fnc_coreAI,
	EOT_fnc_coreClock,
	EOT_fnc_corePlacement,
	EOT_fnc_coreServices,
	EOT_fnc_economyHubs,
	EOT_fnc_economyPower,
	EOT_fnc_economyCans,
	EOT_fnc_economyShops,
	EOT_fnc_economyJobs,
	EOT_fnc_economyDrivers,
	EOT_fnc_economyRides,
	EOT_fnc_economyBuses,
	EOT_fnc_economyBrawls,
	EOT_fnc_economyTraffic,
	EOT_fnc_economyUnderworld,
	EOT_fnc_papersPouch,
	EOT_fnc_papersInspection,
	EOT_fnc_papersFerries,
	EOT_fnc_radioRules,
	EOT_fnc_radioQueue,
	EOT_fnc_radioNets,
	EOT_fnc_radioCover,
	EOT_fnc_radioReceiver,
	EOT_fnc_radioRequests,
	EOT_fnc_radioChatter,
	EOT_fnc_radioSpoof,
	EOT_fnc_combatTactics,
	EOT_fnc_combatHouses,
	EOT_fnc_combatMovement,
	EOT_fnc_combatReactions,
	EOT_fnc_memoryStore,
	EOT_fnc_memoryLooks,
	EOT_fnc_memoryObserver,
	EOT_fnc_memoryWitness,
	EOT_fnc_memoryExposure,
	EOT_fnc_opsSites,
	EOT_fnc_opsLeads,
	EOT_fnc_opsMap,
	EOT_fnc_opsPickup,
	EOT_fnc_opsExits,
	EOT_fnc_opsContacts,
	EOT_fnc_opsPursuit,
	EOT_fnc_opsSupport,
	EOT_fnc_opsTraffic,
	EOT_fnc_opsPatrol,
	EOT_fnc_opsDistrict,
	EOT_fnc_custodyChallenge,
	EOT_fnc_custodyIdCheck,
	EOT_fnc_custodyCapture,
	EOT_fnc_custodyJail,
	EOT_fnc_custodyBreakout,
	EOT_fnc_custodyClothing,
	EOT_fnc_custodyYard,
	EOT_fnc_custodyShift,
	EOT_fnc_custodyTransport,
	EOT_fnc_uiStrips,
	EOT_fnc_uiCaptions,
	EOT_fnc_uiActions,
	EOT_fnc_uiHolds,
	EOT_fnc_uiRadioPanel,
	EOT_fnc_uiDrawer,
	EOT_fnc_uiGenerator,
	EOT_fnc_uiPlate,
	EOT_fnc_uiInput
];

// The first messages can arrive before the player has finished loading
call EOT_fnc_createReceiver;
call EOT_fnc_createDrawer;

// Arma passes [entity], but some versions and callers pass the entity itself
EOT_fnc_payloadEntity = {
	private _payload = _this;
	while {_payload isEqualType []} do {
		_payload = _payload param [0, objNull];
	};
	if !(_payload isEqualType objNull) exitWith {
		objNull
	};
	_payload
};

EOT_fnc_randomBetween = {
	params ["_minimum", "_maximum"];
	_minimum + random (_maximum - _minimum)
};

EOT_fnc_repeat = {
	params ["_interval", "_code"];
	[_interval, _code] spawn {
		params ["_interval", "_code"];
		while {!(missionNamespace getVariable ["a3e_var_Escape_MissionComplete", false])} do {
			sleep _interval;
			call _code;
		};
	};
};

EOT_fnc_startServer = {
	if (!isServer || {!EOT_isActive}) exitWith {};
	EOT_players = createHashMap;
	call EOT_fnc_createMemory;
	call EOT_fnc_createRadio;
	call EOT_fnc_createOperations;
	call EOT_fnc_listenToLambs;
	call EOT_fnc_createServices;
	call EOT_fnc_createJobs;
	call EOT_fnc_createPursuit;
	call EOT_fnc_createDistricts;
	[] call EOT_fnc_closePumps;

	addMissionEventHandler ["EntityDeleted", {
		[_this call EOT_fnc_payloadEntity] call EOT_fnc_dropSender;
	}];
	addMissionEventHandler ["EntityKilled", {
		private _victim = _this call EOT_fnc_payloadEntity;
		[_victim] call EOT_fnc_rememberChannels;
		[_victim] call EOT_fnc_forgetWitness;
		[_victim] call EOT_fnc_callOutLoss;
	}];

	[] spawn {
		waitUntil {
			sleep 1;
			!isNil "a3e_var_Escape_communicationCenterPositions"
		};
		call EOT_fnc_createSites;
		call EOT_fnc_createJails;
		call EOT_fnc_createHubs;
		call EOT_fnc_createPorts;
		call EOT_fnc_createContacts;
		call EOT_fnc_markTowns;
		[1, {call EOT_fnc_observePlayers}] call EOT_fnc_repeat;
		[1, {call EOT_fnc_updateCustody}] call EOT_fnc_repeat;
		[0.5, {call EOT_fnc_updateStops}] call EOT_fnc_repeat;
		[2, {call EOT_fnc_updateExits}] call EOT_fnc_repeat;
		[10, {
			call EOT_fnc_updateSites;
			call EOT_fnc_stampPlates;
			call EOT_fnc_announceDistricts;
			call EOT_fnc_checkStations;
		}] call EOT_fnc_repeat;
		[1, {
			call EOT_fnc_updateTasks;
			call EOT_fnc_updateLines;
			call EOT_fnc_updateRides;
			call EOT_fnc_updateSpoofs;
		}] call EOT_fnc_repeat;
		[5, {
			call EOT_fnc_updateZones;
			call EOT_fnc_updateHubs;
			call EOT_fnc_updateExtraGuards;
			call EOT_fnc_updateJobs;
			call EOT_fnc_updateBuses;
			call EOT_fnc_updatePorts;
			call EOT_fnc_updateContacts;
			call EOT_fnc_updateMap;
			call EOT_fnc_updateJails;
			call EOT_fnc_updatePatrols;
		}] call EOT_fnc_repeat;

		waitUntil {
			sleep 1;
			!isNil "A3E_EscapeHasStarted"
		};
		[A3E_StartPos, [], true] call EOT_fnc_reportBreakout;
	};
	[0.5, {call EOT_fnc_updateQueue}] call EOT_fnc_repeat;
	[1, {call EOT_fnc_updateNets}] call EOT_fnc_repeat;
	[10, {call EOT_fnc_updateClock}] call EOT_fnc_repeat;
	[10, {
		[time] call EOT_fnc_forgetOldMemories;
		call EOT_fnc_updateCheckIns;
	}] call EOT_fnc_repeat;
	diag_log "Escape 2.0: server ready.";
};

EOT_fnc_startClient = {
	if (!hasInterface || {!EOT_isActive}) exitWith {};
	waitUntil {
		sleep 0.5;
		!isNull player && {player getVariable ["A3E_PlayerInitializedServer", false]}
	};
	call EOT_fnc_createDiary;
	[] call EOT_fnc_closePumps;
	call EOT_fnc_initActions;
	call EOT_fnc_initInput;
	[1, {call EOT_fnc_updateCaptive}] call EOT_fnc_repeat;
	[5, {call EOT_fnc_repairActions}] call EOT_fnc_repeat;
	[player] remoteExecCall ["EOT_fnc_requestHello", 2];
};
