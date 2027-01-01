/* Keys, raised hands and cuffs, and getting back to a normal pose after being down, leaving a vehicle or
   loading a save. Client only. */

EOT_fnc_initInput = {
	EOT_isCuffed = false;
	// Everybody can sprint for as long as he likes
	player enableStamina false;
	player addEventHandler ["Respawn", {
		player enableStamina false;
	}];
	[] spawn {
		waitUntil {
			sleep 0.2;
			!isNull findDisplay 46
		};
		(findDisplay 46) displayAddEventHandler ["KeyDown", {call EOT_fnc_onKeyDown}];
	};
	player addEventHandler ["GetOutMan", {
		[] spawn EOT_fnc_recoverPose;
	}];
	player addEventHandler ["GetInMan", {
		params ["", "", "_vehicle"];
		[_vehicle] call EOT_fnc_inspectVehicle;
	}];
	player addEventHandler ["FiredMan", {
		call EOT_fnc_watchThrow;
		// Whoever shoots has not surrendered
		if (call EOT_fnc_areHandsUp) then {
			EOT_hasHandsUp = false;
			[player, false] remoteExecCall ["EOT_fnc_requestHands", 2];
		};
	}];
	// Hands in cuffs do not open bags
	player addEventHandler ["InventoryOpened", {
		EOT_isCuffed
	}];
	addMissionEventHandler ["Loaded", {
		[] spawn {
			sleep 1;
			call EOT_fnc_repairActions;
			call EOT_fnc_recoverPose;
		};
	}];
};

// The first verb of a key that can be used now. DIK codes: 35 H, 18 E, 20 T, 19 R, 50 M, 24 O, 2 and 3 the numbers
EOT_fnc_onKeyDown = {
	params ["", "_key", "_isShift", "_isControl", "_isAlt"];
	if (_isAlt) exitWith {
		false
	};
	private _verbs = switch (true) do {
		case (_isControl && _isShift): {
			switch (_key) do {
				case 20: {["tune"]};
				case 19: {["scan"]};
				case 50: {["mode"]};
				case 24: {["radio"]};
				default {[]};
			}
		};
		case (_isControl): {
			switch (_key) do {
				case 35: {["lower", "submit", "surrender"]};
				case 18: {["submit", "inspect"]};
				default {[]};
			}
		};
		case (!_isShift): {
			switch (_key) do {
				case 2: {["explain"]};
				case 3: {["silence"]};
				default {[]};
			}
		};
		default {[]};
	};
	private _index = _verbs findIf {
		[_x] call EOT_fnc_canUseVerb
	};
	if (_index < 0) exitWith {
		false
	};
	[_verbs # _index, "key"] call EOT_fnc_useVerb;
	true
};

// --- Hands ---
EOT_fnc_areHandsUp = {
	missionNamespace getVariable ["EOT_hasHandsUp", false]
};

EOT_fnc_toggleHands = {
	EOT_hasHandsUp = !(call EOT_fnc_areHandsUp);
	[player, EOT_hasHandsUp] remoteExecCall ["EOT_fnc_requestHands", 2];
	if (!isNull objectParent player) exitWith {};
	if (EOT_hasHandsUp) then {
		player action ["SwitchWeapon", player, player, 100];
		player playActionNow "Surrender";
	} else {
		[player, ""] remoteExec ["switchMove", 0];
	};
};

// --- Cuffs ---
EOT_fnc_setCuffed = {
	params ["_isCuffed"];
	EOT_isCuffed = _isCuffed;
	EOT_hasHandsUp = false;
	player forceWalk _isCuffed;
	if (!_isCuffed) exitWith {
		[] spawn EOT_fnc_recoverPose;
	};
	[] spawn {
		while {EOT_isCuffed && {alive player}} do {
			private _needsPose = isNull objectParent player && {!([player] call EOT_fnc_isDown)} && {speed player < 1};
			if (_needsPose) then {
				player playActionNow "Surrender";
			};
			sleep 2;
		};
	};
};

// --- Captivity ---
/* Arma's AI leaves captives alone. This is the one place where Escape 2.0 sets the flag: for prisoners,
   and for people whom the guards take for civilians. While somebody is down, the revive scripts own it. */
EOT_fnc_updateCaptive = {
	private _isOwnedByOthers = isNil "A3E_EscapeHasStarted" || {[player] call EOT_fnc_isDown} || {player getVariable ["EOT_escaped", false]};
	if (_isOwnedByOthers) exitWith {};
	private _isCaptive = (player getVariable ["EOT_custody", ""]) != "" || {player getVariable ["EOT_isCovered", false]};
	if ((captive player) isNotEqualTo _isCaptive) then {
		player setCaptive _isCaptive;
	};
};

// --- Back to a normal pose ---
// Clears raised hands and a forced lying pose that were left over. Real cuffs stay on
EOT_fnc_recoverPose = {
	if (EOT_isCuffed || {[player] call EOT_fnc_isDown} || {!isNull objectParent player}) exitWith {};
	private _animation = toLowerANSI animationState player;
	private _isStuck = ["ssur", "unconscious", "ainjppne", "acts_"] findIf {_x in _animation} >= 0;
	if (EOT_hasHandsUp && {!_isStuck}) then {
		[player, false] remoteExecCall ["EOT_fnc_requestHands", 2];
	};
	EOT_hasHandsUp = false;
	if (_isStuck) then {
		[player, ""] remoteExec ["switchMove", 0];
	};
};

/* The player is conscious again. The camera turns to a guard only when the server has confirmed one, the
   body has come to rest, and the guard is still there after that. */
EOT_fnc_wake = {
	params ["_isConfirmed", "_guard"];
	private _giveUpAt = time + 12;
	waitUntil {
		sleep 0.2;
		private _animation = toLowerANSI animationState player;
		private _isMoving = vectorMagnitude velocity player > 0.3 || {["unconscious", "ainjppne", "_trans"] findIf {_x in _animation} >= 0};
		time > _giveUpAt || {!([player] call EOT_fnc_isDown) && {!_isMoving}}
	};
	call EOT_fnc_recoverPose;
	if (!_isConfirmed) exitWith {};
	sleep EOT_wakeSettleTime;
	private _isStillThere = alive _guard && {(_guard distance player) <= EOT_wakeGuardDistance} && {[_guard, player] call EOT_fnc_hasSightline};
	if (!_isStillThere) exitWith {};
	player setDir (player getDir _guard);
	["Guard", "You come to under guard.", false] call EOT_fnc_showCaption;
};
