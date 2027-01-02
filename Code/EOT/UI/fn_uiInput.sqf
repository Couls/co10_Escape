/* Keys, raised hands and cuffs, and getting back to a normal pose after being down, leaving a vehicle or
   loading a save. Client only. */

EOT_fnc_initInput = {
	EOT_isCuffed = false;
	EOT_hasHandsUp = false;
	EOT_handsRevision = 0;
	// Everybody can sprint for as long as he likes
	player enableStamina false;
	player addEventHandler ["Respawn", {
		EOT_isCuffed = false;
		EOT_hasHandsUp = false;
		EOT_handsRevision = EOT_handsRevision + 1;
		player forceWalk false;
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
		// Who gets out with his hands up keeps them up
		if (call EOT_fnc_shouldRaiseHands) then {
			[true] call EOT_fnc_raiseHands;
		} else {
			[] spawn EOT_fnc_recoverPose;
		};
	}];
	player addEventHandler ["GetInMan", {
		params ["", "", "_vehicle"];
		EOT_handsRevision = EOT_handsRevision + 1;
		// Getting in takes both hands
		if (call EOT_fnc_areHandsUp) then {
			EOT_hasHandsUp = false;
			[player, false] remoteExecCall ["EOT_fnc_requestHands", 2];
		};
		[_vehicle] call EOT_fnc_inspectVehicle;
		[_vehicle] call EOT_fnc_leaveControls;
	}];
	player addEventHandler ["SeatSwitchedMan", {
		params ["", "", "_vehicle"];
		[_vehicle] call EOT_fnc_leaveControls;
	}];
	addUserActionEventHandler ["DefaultAction", "Activate", {
		call EOT_fnc_watchTrigger;
	}];
	player addEventHandler ["FiredMan", {
		EOT_lastShotAt = time;
		call EOT_fnc_watchThrow;
		// Whoever shoots has not surrendered
		if (call EOT_fnc_areHandsUp) then {
			EOT_hasHandsUp = false;
			[player, false] remoteExecCall ["EOT_fnc_requestHands", 2];
		};
	}];
	player addEventHandler ["Take", {
		params ["", "_container", "_item"];
		if (_item == "ItemRadio") then {
			[player, _container] remoteExecCall ["EOT_fnc_requestRadioChannels", 2];
			// Another one in the same place may be old news by now
			[missionNamespace getVariable ["EOT_openHolders", []]] call EOT_fnc_askAboutRadios;
		};
		if (_item == EOT_canItem) then {
			call EOT_fnc_explainCan;
		};
	}];
	player addEventHandler ["Put", {
		params ["", "_container", "_item"];
		if (_item == "ItemRadio") then {
			[player, _container] remoteExecCall ["EOT_fnc_requestStoreRadio", 2];
		};
		if (_item == EOT_canItem && {[_container] call EOT_fnc_isPile}) then {
			[_container] spawn EOT_fnc_reportPile;
		};
	}];
	player addEventHandler ["InventoryOpened", {
		params ["", "_opened", ["_ground", objNull]];
		if (!EOT_isCuffed) then {
			[[_opened, _ground]] call EOT_fnc_askAboutRadios;
			[] spawn EOT_fnc_watchInventory;
		};
		// Hands in cuffs do not open bags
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

// The first verb of a key that can be used now. DIK codes: 35 H, 18 E, 20 T, 50 M, 24 O, 23 I, 45 X, 2 to 5 the numbers
EOT_fnc_onKeyDown = {
	params ["", "_key", "_isShift", "_isControl", "_isAlt"];
	if (_isAlt) exitWith {
		false
	};
	private _verbs = switch (true) do {
		case (_isControl && _isShift): {
			switch (_key) do {
				case 20: {["tune"]};
				case 50: {["mode"]};
				case 24: {["radio"]};
				case 23: {["carry"]};
				case 45: {["radio"]};
				default {[]};
			}
		};
		case (_isControl): {
			switch (_key) do {
				case 35: {["lower", "submit", "surrender"]};
				case 18: {["submit", "deal", "inspect"]};
				default {[]};
			}
		};
		case (!_isShift): {
			switch (_key) do {
				case 2: {["explain"]};
				case 3: {["silence"]};
				case 4: {["showPapers"]};
				case 5: {["bribe"]};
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

EOT_fnc_keepSurrender = {
	params ["_raised", "_cuffed", "_phase"];
	_raised && {!_cuffed} && {_phase in ["", "CHECK", "ANSWERED"]}
};

EOT_fnc_shouldRaiseHands = {
	alive player && {!([player] call EOT_fnc_isDown)}
	&& {[call EOT_fnc_areHandsUp, EOT_isCuffed, player getVariable ["EOT_custody", ""]] call EOT_fnc_keepSurrender}
};

EOT_fnc_toggleHands = {
	EOT_hasHandsUp = !(call EOT_fnc_areHandsUp);
	[player, EOT_hasHandsUp] remoteExecCall ["EOT_fnc_requestHands", 2];
	private _vehicle = objectParent player;
	if (!isNull _vehicle) exitWith {
		// There is no pose for it in a seat. The engine is off, and the guard comes to the door
		if (EOT_hasHandsUp && {driver _vehicle == player}) then {
			_vehicle engineOn false;
		};
		private _note = ["Hands down.", "Hands up. Step out when stopped. Keep your hands raised."] select EOT_hasHandsUp;
		[_note] call EOT_fnc_inform;
	};
	if (EOT_hasHandsUp) then {
		[false] call EOT_fnc_raiseHands;
	} else {
		player switchMove "";
	};
};

// --- Cuffs ---
EOT_fnc_setCuffed = {
	params ["_isCuffed"];
	if (_isCuffed && {EOT_isCuffed}) exitWith {};
	EOT_isCuffed = _isCuffed;
	player forceWalk _isCuffed;
	[0] call EOT_fnc_setLoosened;
	// Nobody can walk with raised hands, so a prisoner must not stay in that pose
	[] spawn EOT_fnc_recoverPose;
	if (_isCuffed && {isNil "EOT_cuffWorker" || {scriptDone EOT_cuffWorker}}) then {
		EOT_cuffWorker = [] spawn EOT_fnc_keepHandsTied;
	};
};

// Nobody drives or shoots in cuffs, in whatever vehicle. He may still be taken along as a passenger
EOT_fnc_leaveControls = {
	params ["_vehicle"];
	if (!EOT_isCuffed) exitWith {};
	private _turret = _vehicle unitTurret player;
	private _isGunner = !(_turret in [[], [-1]]) && {(_vehicle weaponsTurret _turret) isNotEqualTo []};
	if (player == driver _vehicle || {_isGunner}) then {
		moveOut player;
		["You can't do that with your hands tied."] call EOT_fnc_inform;
	};
};

// Hands together behind the back. The second one comes with ACE. A mission cannot add poses of its own
EOT_cuffPoses = ["AmovPercMstpSnonWnonDnon_Ease", "ACE_AmovPercMstpScapWnonDnon"];

EOT_fnc_findCuffPose = {
	(EOT_cuffPoses select {isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x)}) param [0, ""]
};

// A negative timestamp means the pose was already requested for this stop. Arma can
// transition to another idle state without the prisoner taking a step.
EOT_fnc_cuffPoseStep = {
	params ["_stillSince", "_now", "_onFoot", "_walking", "_posed"];
	if (!_onFoot) exitWith {
		[_now, ""]
	};
	if (_walking) exitWith {
		[_now, ["", "CLEAR"] select _posed]
	};
	if (_posed || {_stillSince < 0}) exitWith {
		[-1, ""]
	};
	if (_now - _stillSince < EOT_cuffSettleTime) exitWith {
		[_stillSince, ""]
	};
	[-1, "APPLY"]
};

EOT_fnc_keepHandsTied = {
	private _pose = call EOT_fnc_findCuffPose;
	if (_pose == "") exitWith {};
	private _stillSince = time;
	while {EOT_isCuffed && {alive player}} do {
		// A revive takes him out of captivity, and somebody would shoot him before the next regular check
		call EOT_fnc_updateCaptive;
		private _isOnFoot = isNull objectParent player && {!([player] call EOT_fnc_isDown)};
		private _isWalking = ["MoveForward", "MoveFastForward", "MoveSlowForward", "MoveBack", "TurnLeft", "TurnRight"] findIf {inputAction _x > 0} >= 0;
		private _step = [_stillSince, time, _isOnFoot, _isWalking, animationState player == _pose] call EOT_fnc_cuffPoseStep;
		_stillSince = _step # 0;
		switch (_step # 1) do {
			case "CLEAR": {
				player switchMove "";
			};
			case "APPLY": {
				player switchMove [_pose, 0, 1, true];
			};
		};
		sleep 0.05;
	};
	if (alive player && {isNull objectParent player} && {!([player] call EOT_fnc_isDown)} && {animationState player == _pose}) then {
		player switchMove "";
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
// Clears raised hands and a forced lying pose that were left over
EOT_fnc_recoverPose = {
	if ([player] call EOT_fnc_isDown || {!isNull objectParent player}) exitWith {};
	private _animation = toLowerANSI animationState player;
	private _isStuck = ["ssur", "unconscious", "ainjppne", "acts_"] findIf {_x in _animation} >= 0;
	if (call EOT_fnc_areHandsUp && {!_isStuck}) then {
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
