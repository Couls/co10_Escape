/* The check before anybody is taken away, the questions, and what happens to a prisoner from one second
   to the next. Server only. */

// What the player is heard to say when he picks an answer
EOT_answerLines = createHashMapFromArray [
	["explain", ["I'm on my way home. I don't want any trouble.", "I work on a farm near here.", "I'm visiting my family. Is something wrong?", "I got lost. I'm just looking for the road."]],
	["papers", ["Here. Everything is in there.", "Of course. Here you are.", "One moment... here."]],
	["bribe", ["Life is expensive these days, isn't it?", "Perhaps we can settle this between us.", "You look like a man who could use a little help."]],
	["silence", ["...", "I have nothing to say.", "(You look away and say nothing.)"]]
];

// --- Rule without side effects ---
// Evidence always means arrest. Silence alone is a risk, an explanation is not
EOT_fnc_judgeCheck = {
	params ["_evidence", "_answer", "_luck"];
	if (_evidence isNotEqualTo []) exitWith {
		"ARREST"
	};
	if (_answer == "silence" && {_luck < 0.5}) exitWith {
		"ARREST"
	};
	"RELEASE"
};

EOT_fnc_collectEvidence = {
	params ["_player", "_guard", "_state"];
	private _evidence = [];
	if (([_player] call EOT_fnc_readArmour) isNotEqualTo ["", ""]) then {
		_evidence pushBack "wears armour";
	};
	// Arma can briefly restore the last weapon as a surrendering driver gets out.
	if (!(_state get "isSurrendering") && {[_player] call EOT_fnc_hasVisibleWeapon}) then {
		_evidence pushBack "carries a weapon";
	};
	private _headquarters = [side group _guard] call EOT_fnc_headquartersOf;
	if ([_headquarters, [_player] call EOT_fnc_readLook, getPosATL _player, time] call EOT_fnc_isLookWanted) then {
		_evidence pushBack "fits a description";
	};
	private _isRecognised = [_guard, _state get "id"] call EOT_fnc_doesWitnessKnow || {[_guard, _state get "id"] call EOT_fnc_knowsPrisoner};
	if (_isRecognised) then {
		_evidence pushBack "was recognised";
	};
	private _vehicleKey = _state get "vehicleKey";
	if (_vehicleKey != "" && {[_headquarters, _vehicleKey, time] call EOT_fnc_isVehicleWanted}) then {
		_evidence pushBack "drives a wanted vehicle";
	};
	_evidence
};

EOT_fnc_startIdCheck = {
	params ["_player", "_guard"];
	private _state = [_player] call EOT_fnc_playerState;
	private _evidence = [_player, _guard, _state] call EOT_fnc_collectEvidence;
	_state set ["isSurrendering", false];
	_state set ["custody", createHashMapFromArray [
		["guard", _guard],
		["phase", "CHECK"],
		["startedAt", time],
		["decideAt", time + ([_player, _guard] call EOT_fnc_answerTime)],
		["evidence", _evidence],
		["separatedSince", -1],
		["downSince", -1],
		["loosened", 0],
		["isWorking", false]
	]];
	_player setVariable ["EOT_custody", "CHECK", true];
	private _question = ["What are you doing here? Who are you?", "Out of the vehicle! Who are you, and where are you going?"] select (!isNull objectParent _player);
	[_player, _guard] call EOT_fnc_pullOut;
	[_player, _guard, _question] call EOT_fnc_sayToPlayer;
};

/* The answer only counts while the guard sees who gives it. Shouting through a wall does not help. The
   player sees his own words first, and the guard thinks about them for a moment. */
EOT_fnc_requestAnswer = {
	params [["_player", objNull, [objNull]], ["_answer", "", [""]]];
	if !([_player, "answer"] call EOT_fnc_acceptRequest) exitWith {};
	private _custody = ([_player] call EOT_fnc_playerState) get "custody";
	private _isQuestioned = (_custody getOrDefault ["phase", ""]) == "CHECK" && {_answer in EOT_answerLines} && {!("answer" in _custody)};
	if (!_isQuestioned) exitWith {};
	private _guard = _custody get "guard";
	if !([_guard, _player] call EOT_fnc_hasSightline) exitWith {
		[_player, _guard, "Come out where I can see you!"] call EOT_fnc_sayToPlayer;
	};
	_custody set ["answer", _answer];
	_custody set ["decideAt", time + EOT_answerPause];
	// Takes the two answers out of the menu
	_player setVariable ["EOT_custody", "ANSWERED", true];
	[_player, "EOT_fnc_showCaption", ["You", selectRandom (EOT_answerLines get _answer), false]] call EOT_fnc_sendToPlayer;
};

EOT_fnc_endIdCheck = {
	params ["_player", "_answer"];
	private _state = [_player] call EOT_fnc_playerState;
	private _custody = _state get "custody";
	private _guard = _custody get "guard";
	if (_answer == "bribe") exitWith {
		[_player, _custody] call EOT_fnc_bribeGuard;
	};
	if ([_player, _custody] call EOT_fnc_searchSuspect) exitWith {};
	[_player, _custody] call EOT_fnc_searchVehicle;
	private _evidence = _custody get "evidence";
	// Papers are worth nothing next to evidence
	if (_answer == "papers" && {_evidence isEqualTo []}) exitWith {
		[_player, _custody] call EOT_fnc_checkPapers;
	};
	if (([_evidence, _answer, random 1] call EOT_fnc_judgeCheck) == "ARREST") exitWith {
		private _reason = _evidence param [0, "does not say who he is"];
		[_player, _guard, _reason] call EOT_fnc_arrest;
	};
	[[_guard] call EOT_fnc_postOf, _state get "id", time] call EOT_fnc_clearAtPost;
	[_player, _guard, "All right. Move along."] call EOT_fnc_sayToPlayer;
	[_player] call EOT_fnc_endCustody;
};

// Back to freedom, in whatever way
EOT_fnc_endCustody = {
	params ["_player"];
	private _state = [_player] call EOT_fnc_playerState;
	private _guard = (_state get "custody") getOrDefault ["guard", objNull];
	_state set ["custody", createHashMap];
	_state set ["suspicion", 0];
	_player setVariable ["EOT_custody", "", true];
	[_guard, false] call EOT_fnc_holdGuard;
	[_player, "EOT_fnc_setCuffed", [false]] call EOT_fnc_sendToPlayer;
};

// --- Once a second for every player ---
EOT_fnc_updateCustody = {
	{
		private _player = _x;
		private _state = [_player] call EOT_fnc_playerState;
		[_player, _state] call EOT_fnc_watchKnockout;
		private _isDown = [_player] call EOT_fnc_isDown;
		switch (true) do {
			case (count (_state get "custody") > 0): {
				[_player, _state get "custody", _isDown] call EOT_fnc_updatePrisoner;
			};
			case (_isDown): {
				[_player, _state] call EOT_fnc_updateCapture;
			};
			case (count (_state get "challenge") > 0): {
				[_player, _state] call EOT_fnc_updateChallenge;
			};
			case (_state get "isSurrendering"): {
				[_player, _state] call EOT_fnc_answerSurrender;
			};
		};
	} forEach (call A3E_fnc_GetPlayers);
};

// Work on the cuffs stops when somebody is knocked out, or he would go on with it while he lies there
EOT_fnc_watchKnockout = {
	params ["_player", "_state"];
	private _isDown = [_player] call EOT_fnc_isDown;
	if (_isDown isEqualTo (_state get "wasDown")) exitWith {};
	_state set ["wasDown", _isDown];
	private _custody = _state get "custody";
	if (_isDown) then {
		_state set ["isSurrendering", false];
		[_player, "ENEMY_DOWN"] call EOT_fnc_callOutSeen;
		if (count (_state get "challenge") > 0) then {
			[_player] call EOT_fnc_endChallenge;
		};
		if (count _custody > 0) then {
			_custody set ["isWorking", false];
			_custody set ["separatedSince", -1];
			_custody set ["downSince", time];
		};
	} else {
		[_state getOrDefault ["capture", createHashMap]] call EOT_fnc_dropCapture;
		_state set ["capture", createHashMap];
		if (count _custody == 0) then {
			[_player, "EOT_fnc_wake", [false, objNull]] call EOT_fnc_sendToPlayer;
		} else {
			[_player, _custody] call EOT_fnc_sendWake;
		};
	};
};

// Only a guard who is alive, close and in sight is there when the prisoner opens his eyes
EOT_fnc_isGuardPresent = {
	params ["_guard", "_player"];
	alive _guard
	&& {lifeState _guard != "INCAPACITATED"}
	&& {(_guard distance _player) <= EOT_wakeGuardDistance}
	&& {[_guard, _player] call EOT_fnc_hasSightline}
};

EOT_fnc_sendWake = {
	params ["_player", "_custody"];
	private _guard = _custody get "guard";
	private _isConfirmed = [_guard, _player] call EOT_fnc_isGuardPresent;
	[_player, "EOT_fnc_wake", [_isConfirmed, _guard]] call EOT_fnc_sendToPlayer;
};

EOT_fnc_updatePrisoner = {
	params ["_player", "_custody", "_isDown"];
	if (_isDown) exitWith {
		// Nobody in the cell revives a prisoner, so he comes round by himself
		private _downSince = _custody get "downSince";
		if (_downSince > 0 && {time > _downSince + EOT_wakeUnderGuardTime}) then {
			_custody set ["downSince", -1];
			[_player] call EOT_fnc_bringRound;
		};
	};

	private _phase = _custody get "phase";
	private _guard = _custody get "guard";
	if (_phase in ["JAILED", "YARD"] && {!alive _guard || {(_guard distance _player) > EOT_wakeGuardDistance}}) then {
		_guard = ([_player, EOT_wakeGuardDistance] call EOT_fnc_findGuards) param [0, objNull];
		_custody set ["guard", _guard];
	};
	// The clock starts when the guard is gone, not when the custody began
	private _isGuarded = alive _guard && {lifeState _guard != "INCAPACITATED"} && {(_guard distance _player) <= 60 || {_phase == "RIDE"}};
	if (_isGuarded) then {
		_custody set ["separatedSince", -1];
	} else {
		if ((_custody get "separatedSince") < 0) then {
			_custody set ["separatedSince", time];
		};
	};
	private _separatedSince = _custody get "separatedSince";
	private _patience = [EOT_separationTime, 5] select (_phase == "CHECK");
	if (_separatedSince > 0 && {time > _separatedSince + _patience}) exitWith {
		[_player, "Nobody is watching you any more."] call EOT_fnc_informPlayer;
		[_player] call EOT_fnc_endCustody;
	};

	switch (_phase) do {
		case "CHECK": {
			private _hasLeft = (_guard distance _player) > EOT_boltDistance;
			if (_hasLeft) exitWith {
				[_player] call EOT_fnc_endCustody;
				[_player, _guard] spawn EOT_fnc_startRunner;
			};
			// His hands were empty when the check began, so a weapon in them means that he has drawn it
			private _hasDrawn = time > (_custody get "startedAt") + 3 && {[_player] call EOT_fnc_hasVisibleWeapon} && {!weaponLowered _player};
			if (_hasDrawn) exitWith {
				[_player, _guard, "He has a gun!", true] call EOT_fnc_sayToPlayer;
				[_player] call EOT_fnc_endCustody;
				([_player] call EOT_fnc_playerState) set ["hostileUntil", time + EOT_hostileTime];
			};
			if (_custody getOrDefault ["isSearching", false] && {!([_guard distance _player, [_guard, _player] call EOT_fnc_hasSightline] call EOT_fnc_canSearchHere)}) then {
				_custody set ["isSearching", false];
				_custody set ["decideAt", time - 1];
			};
			if (time > (_custody get "decideAt")) then {
				[_player, _custody getOrDefault ["answer", "silence"]] call EOT_fnc_endIdCheck;
			};
		};
		case "JAILED": {
			if !([_player, _custody] call EOT_fnc_updateStay) then {
				[_player, _custody] call EOT_fnc_updateLoosening;
			};
		};
		case "YARD": {
			[_player, _custody] call EOT_fnc_updateYard;
		};
	};
};
