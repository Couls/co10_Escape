/* What a player can do at once, in the ordinary action menu and with a key. Each verb says when it can be
   used and what it does. The menu, the keys and the radio window share that, and the server checks it
   again. What takes time is in uiHolds. Client only. */

EOT_fnc_isCustodyPhase = {
	params ["_phase"];
	(player getVariable ["EOT_custody", ""]) == _phase
};

EOT_fnc_createVerbs = {
	// Verb: [label, key, priority, condition, what it does]. Without a label it is not in the menu
	EOT_verbs = createHashMapFromArray [
		["explain", ["Explain yourself", "[1]", 30, {["CHECK"] call EOT_fnc_isCustodyPhase}, {[player, "explain"] remoteExecCall ["EOT_fnc_requestAnswer", 2]}]],
		["silence", ["Say nothing", "[2]", 29, {["CHECK"] call EOT_fnc_isCustodyPhase}, {[player, "silence"] remoteExecCall ["EOT_fnc_requestAnswer", 2]}]],
		["showPapers", ["Show your papers", "[3]", 28, {["CHECK"] call EOT_fnc_isCustodyPhase}, {[player, "papers"] remoteExecCall ["EOT_fnc_requestAnswer", 2]}]],
		["bribe", ["Offer him money", "[4]", 27.5, {["CHECK"] call EOT_fnc_isCustodyPhase}, {[player, "bribe"] remoteExecCall ["EOT_fnc_requestAnswer", 2]}]],
		["papers", ["Your papers >", "Ctrl+Shift+P", 4, {!isNil "A3E_EscapeHasStarted" && {call EOT_fnc_isFree || {["CHECK"] call EOT_fnc_isCustodyPhase}}}, {["POUCH"] call EOT_fnc_openPage}]],
		["submit", ["Raise your hands", "Ctrl+E", 27, {(player getVariable ["EOT_isChallenged", false]) && {!(call EOT_fnc_areHandsUp)}}, {call EOT_fnc_toggleHands}]],
		["lower", ["Lower your hands", "Ctrl+H", 26, {call EOT_fnc_areHandsUp}, {call EOT_fnc_toggleHands}]],
		["sidearm", ["Take his weapon", "", 25, {call EOT_fnc_canGrabWeapon}, {[player] remoteExecCall ["EOT_fnc_requestSidearm", 2]}]],
		["deal", ["Talk or use >", "Ctrl+E", 9, {call EOT_fnc_canDeal}, {[player] remoteExecCall ["EOT_fnc_requestService", 2]}]],
		["carry", ["What you carry >", "Ctrl+Shift+I", 5, {call EOT_fnc_isFree && {!isNil "A3E_EscapeHasStarted"}}, {["CARRY"] call EOT_fnc_openPage}]],
		["inspect", ["Look at the vehicle", "Ctrl+E", 8, {!isNull (call EOT_fnc_vehicleInView)}, {[call EOT_fnc_vehicleInView] call EOT_fnc_inspectVehicle}]],
		["spoof", ["Speak on the radio >", "Ctrl+Shift+X", 5.5, {call EOT_fnc_isFree && {[player] call EOT_fnc_hasRadio}}, {["SPOOF"] call EOT_fnc_openPage}]],
		["radio", ["Radio controls >", "Ctrl+Shift+O", 6, {call EOT_fnc_canOpenRadio}, {call EOT_fnc_openRadioPanel}]],
		["tune", ["", "", 0, {[player] call EOT_fnc_hasRadio}, {[player] remoteExecCall ["EOT_fnc_requestTune", 2]}]],
		["scan", ["", "", 0, {[player] call EOT_fnc_hasRadio}, {[player] remoteExecCall ["EOT_fnc_requestScan", 2]}]],
		["mode", ["", "", 0, {[player] call EOT_fnc_hasRadio}, {[player] remoteExecCall ["EOT_fnc_requestMode", 2]}]],
		["surrender", ["Raise your hands", "Ctrl+H", -5, {call EOT_fnc_canSurrender}, {call EOT_fnc_toggleHands}]]
	];
	EOT_aceVerbs = ["deal", "carry", "papers", "radio", "spoof", "submit", "lower", "surrender"];
};

// Searching the surroundings in every frame would cost too much, so the result is kept for a moment
EOT_fnc_nearbyClothes = {
	if (time > (missionNamespace getVariable ["EOT_clothesCheckedAt", -1]) + 0.7) then {
		EOT_clothesCheckedAt = time;
		EOT_clothesFound = [];
		if (isNull objectParent player && {(player getVariable ["EOT_custody", ""]) == ""}) then {
			EOT_clothesFound = [player] call EOT_fnc_findClothes;
		};
	};
	EOT_clothesFound
};

EOT_fnc_canGrabWeapon = {
	if (time > (missionNamespace getVariable ["EOT_fallenCheckedAt", -1]) + 0.7) then {
		EOT_fallenCheckedAt = time;
		EOT_isFallenNear = weapons player isEqualTo [] && {!isNull ([player, 3] call EOT_fnc_findFallenGuard)};
	};
	EOT_isFallenNear
};

EOT_fnc_vehicleInView = {
	private _vehicle = cursorObject;
	private _isVehicle = ["LandVehicle", "Air", "Ship"] findIf {_vehicle isKindOf _x} >= 0;
	if (!_isVehicle || {(_vehicle distance player) > 8}) exitWith {
		objNull
	};
	_vehicle
};

// Plain facts. Whether the enemy is looking for it is for the player to work out
EOT_fnc_inspectVehicle = {
	params ["_vehicle"];
	if (!isNull _vehicle) then {
		[[_vehicle] call EOT_fnc_describeVehicle] call EOT_fnc_inform;
	};
};

EOT_fnc_canCallPickup = {
	!isNil "A3E_EscapeHasStarted"
	&& {[player] call EOT_fnc_hasLongRangeRadio}
	&& {speed vehicle player < 2}
};

EOT_fnc_canSurrender = {
	!isNil "A3E_EscapeHasStarted"
	&& {(player getVariable ["EOT_custody", ""]) == ""}
	&& {!(player getVariable ["EOT_isChallenged", false])}
	&& {!(call EOT_fnc_areHandsUp)}
};

EOT_fnc_canUseVerb = {
	params ["_verb"];
	!([player] call EOT_fnc_isDown)
	&& {!(player getVariable ["EOT_escaped", false])}
	&& {call ((EOT_verbs get _verb) # 3)}
};

// _source is "wheel", "key", "panel" or "ace". A key press must never count as proof that the menu showed the entry
EOT_fnc_useVerb = {
	params ["_verb", "_source"];
	if (EOT_traceInput) then {
		diag_log format ["EOT_INPUT source=%1 verb=%2 time=%3", _source, _verb, time toFixed 1];
	};
	call ((EOT_verbs get _verb) # 4);
};

// --- The menu entries ---
EOT_fnc_initActions = {
	call EOT_fnc_createVerbs;
	call EOT_fnc_createHolds;
	EOT_actionIds = [];
	call EOT_fnc_addActions;
	call EOT_fnc_addAceActions;
	player addEventHandler ["Respawn", {
		EOT_actionIds = [];
		call EOT_fnc_addActions;
		// ACE keeps its actions with the body, and this is a new one
		call EOT_fnc_addAceActions;
	}];
};

EOT_fnc_addActions = {
	{
		player removeAction _x;
	} forEach EOT_actionIds;
	EOT_actionIds = call EOT_fnc_addHolds;
	EOT_actionIds pushBack (call EOT_fnc_addCuffsAction);
	{
		_y params ["_label", "_key", "_priority"];
		if (_label == "") then {
			continue;
		};
		private _title = format ["<t color='#e0b050'>%1</t>", _label];
		if (_key != "") then {
			_title = format ["%1 <t color='#a0a0a0'>%2</t>", _title, _key];
		};
		private _isUrgent = _priority >= 20;
		private _condition = format ["_this == player && {['%1'] call EOT_fnc_canUseVerb}", _x];
		private _actionId = player addAction [_title, {
			params ["", "", "", "_arguments"];
			_arguments call EOT_fnc_useVerb;
		}, [_x, "wheel"], _priority, _isUrgent, true, "", _condition];
		EOT_actionIds pushBack _actionId;
	} forEach EOT_verbs;
};

// Other scripts sometimes remove all actions of a player. Missing ones come back
EOT_fnc_repairActions = {
	private _present = actionIDs player;
	if (EOT_actionIds findIf {!(_x in _present)} >= 0) then {
		call EOT_fnc_addActions;
	};
};
