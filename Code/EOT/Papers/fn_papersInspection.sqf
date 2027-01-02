/* Somebody looks at papers: a guard at a check, or an inspector at a desk. He reads them, asks for the
   number by radio when he has a reason to, and searches people when his district is on alert. Server only. */

// --- Rules without side effects: a line of people, the first one in front ---
EOT_fnc_leaveLine = {
	params ["_line", "_who"];
	_line select {
		!(_x isEqualTo _who)
	}
};

EOT_fnc_pushIn = {
	params ["_line", "_who"];
	[_who] + ([_line, _who] call EOT_fnc_leaveLine)
};

EOT_fnc_inInspectionLine = {
	params ["_post", "_queuePost", "_line", "_playerId"];
	_post == _queuePost && {_playerId in _line}
};

// Borrow the existing roadblock guard as an inspector. His squad still owns all his orders.
EOT_fnc_updateRoadLine = {
	params ["_marker", "_active", "_side"];
	private _centre = getMarkerPos _marker;
	private _queue = EOT_roadLines getOrDefault [_marker, createHashMap];
	private _nearby = _active && {(call A3E_fnc_GetPlayers) findIf {(_x distance2D _centre) < (EOT_peopleRange # 0)} >= 0};
	if (count _queue > 0) exitWith {
		private _guard = _queue get "inspector";
		if (!_nearby || {!alive _guard} || {(_guard distance2D (_queue get "shore")) > 25}) then {
			if (!isNull _guard) then {
				[_guard] call EOT_fnc_removeService;
			};
			{
				deleteVehicle _x;
			} forEach ((_queue get "objects") + ((_queue get "line") select {_x isEqualType objNull}));
			EOT_roadLines deleteAt _marker;
		};
	};
	if (!_nearby || {count EOT_roadLines >= (EOT_activeHubs # 1)}) exitWith {};
	private _guards = ([_centre, 35] call EOT_fnc_findGuards) select {
		side group _x == _side && {[_x] call EOT_fnc_postOf == _marker} && {isNull objectParent _x}
		&& {behaviour _x != "COMBAT"} && {!(_x getVariable ["EOT_isHeld", false])} && {(_x getVariable ["EOT_service", ""]) == ""}
	};
	if (_guards isEqualTo []) exitWith {};
	private _guard = _guards # 0;
	private _pad = [getPosATL _guard, 4, 13, 2.6] call EOT_fnc_findPad;
	if (_pad isEqualTo []) exitWith {};
	private _middle = _pad # 0;
	private _direction = _middle getDir _guard;
	private _line = [];
	private _count = 2 + floor random 3;
	for "_index" from 1 to _count do {
		private _spot = _middle getPos [1.3 * ((_count + 1) / 2 - _index), _direction];
		_line pushBack ([_spot, _direction] call EOT_fnc_createCivilian);
	};
	_queue = createHashMapFromArray [
		["isCheckpoint", true], ["inspector", _guard], ["shore", _middle], ["objects", []],
		["line", _line], ["lineMovesAt", time + (EOT_lineTime call EOT_fnc_randomBetween)]
	];
	EOT_roadLines set [_marker, _queue];
	[_guard, "INSPECTOR", "Checkpoint", createHashMapFromArray [["port", _queue]]] call EOT_fnc_addService;
};

// --- Alert ---
// While prisoners are missed close by, or when the district has learned to look out for this kind of trouble
EOT_fnc_isPostAlert = {
	params ["_position", "_category", ["_side", A3E_VAR_Side_Ind]];
	[_position, time] call EOT_fnc_isNearMissingCheck || {([_category, _position, _side] call EOT_fnc_adaptationLevel) >= 2}
};

EOT_fnc_isFaceKnown = {
	params ["_guard", "_player"];
	private _state = [_player] call EOT_fnc_playerState;
	private _headquarters = [side group _guard] call EOT_fnc_headquartersOf;
	[_guard, _state get "id"] call EOT_fnc_doesWitnessKnow
	|| {[_headquarters, [_player] call EOT_fnc_readLook, getPosATL _player, time] call EOT_fnc_isLookWanted}
};

// --- Search ---
// The weapon slot is shared by vanilla and RHS. Pistols (2) escape a pat-down.
EOT_fnc_searchFindsGun = {
	params ["_weaponTypes"];
	_weaponTypes findIf {_x in [1, 4]} >= 0
};

// Only what is on him. What he has hidden elsewhere stays hidden. Works with the items of any mod
EOT_fnc_findContraband = {
	params ["_player"];
	private _found = [];
	private _guns = [primaryWeapon _player, secondaryWeapon _player] - [""];
	{
		if (!isNull _x) then {
			_guns append (weaponCargo _x);
		};
	} forEach [uniformContainer _player, vestContainer _player, backpackContainer _player];
	private _types = _guns apply {getNumber (configFile >> "CfgWeapons" >> _x >> "type")};
	if ([_types] call EOT_fnc_searchFindsGun) then {
		_found pushBack "a weapon";
	};
	private _isDangerous = (magazines _player) findIf {
		private _ammunition = getText (configFile >> "CfgMagazines" >> _x >> "ammo");
		(toLowerANSI getText (configFile >> "CfgAmmo" >> _ammunition >> "simulation")) in EOT_explosiveKinds
	} >= 0;
	if (_isDangerous) then {
		_found pushBack "explosives";
	};
	if ("ItemRadio" in assignedItems _player) then {
		_found pushBack "an army radio";
	};
	if ((items _player) findIf {_x in ["ACE_wirecutter", "ACE_key_lockpick", "ACE_DefusalKit"]} >= 0) then {
		_found pushBack "burglar's tools";
	};
	private _pouch = [_player] call EOT_fnc_pouchOf;
	if ({(_x get "kind") == "ID"} count _pouch > 1) then {
		_found pushBack "papers with different names";
	};
	if (_pouch findIf {(_x get "kind") == "CODEBOOK"} >= 0) then {
		_found pushBack "a codebook";
	};
	if (_pouch findIf {(_x get "kind") == "INTRO"} >= 0) then {
		_found pushBack "a suspicious letter";
	};
	_found
};

/* On alert the guard searches the person before he decides. Takes a few seconds in which running or
   shooting is still possible. Returns true while that goes on. */
EOT_fnc_canSearchHere = {
	params ["_distance", "_hasSight"];
	_distance <= EOT_patDownReach && {_hasSight}
};

// Only the guard animates. The player remains free to draw, move away or interrupt the search.
EOT_fnc_animatePatDown = {
	params ["_player", "_guard", "_context", "_kind"];
	if (!scriptDone (_guard getVariable ["EOT_searchAnimation", scriptNull])) exitWith {};
	private _animation = [_player, _guard, _context, _kind] spawn {
		params ["_player", "_guard", "_context", "_kind"];
		private _state = [_player] call EOT_fnc_playerState;
		private _started = time;
		private _lastPose = "";
		private _active = {
			if (!alive _guard || {!alive _player} || {[_player] call EOT_fnc_isDown}
				|| {!isNull objectParent _guard} || {!isNull objectParent _player}
				|| {lifeState _guard == "INCAPACITATED"} || {behaviour _guard == "COMBAT"}
				|| {!([_guard distance _player, [_guard, _player] call EOT_fnc_hasSightline] call EOT_fnc_canSearchHere)}) exitWith {false};
			if (_kind == "FERRY") exitWith {
				((_state get "task") getOrDefault ["number", -1]) == (_context get "number")
				&& {[_player, _context] call EOT_fnc_isTaskPossible}
			};
			private _custody = _state get "custody";
			if ((_custody getOrDefault ["guard", objNull]) != _guard) exitWith {false};
			if (_kind == "YARD") exitWith {
				(_custody get "phase") == "JAILED" && {"yardSearchAt" in _custody}
			};
			(_custody get "phase") == "CHECK" && {_custody getOrDefault ["isSearching", false]}
		};
		if !(call _active) exitWith {};
		// An armed guard immediately draws his rifle again if given an unarmed kneeling pose.
		private _poses = [EOT_patDownPoses, EOT_unarmedPatDownPoses] select (primaryWeapon _guard == "");
		[_guard, _player] remoteExec ["doWatch", _guard];
		// Prevent the AI drawing its weapon between the two moves. Never change a
		// restriction another script already owned, or leave one behind after a knockout.
		private _restoreAnimation = _guard checkAIFeature "ANIM";
		if (_restoreAnimation) then {
			[_guard, "ANIM"] remoteExec ["disableAI", _guard];
		};
		{
			if !(call _active) exitWith {};
			if (isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x)) then {
				_lastPose = _x;
				[_guard, [_x, 0, 1, true]] remoteExec ["switchMove", _guard];
			};
			private _until = _started + EOT_patDownTime * (_forEachIndex + 1) / count _poses;
			waitUntil {
				sleep 0.2;
				time >= _until || {!(call _active)}
			};
		} forEach _poses;
		if (isNull _guard) exitWith {};
		if (_restoreAnimation) then {
			[_guard, "ANIM"] remoteExec ["enableAI", _guard];
		};
		if (!alive _guard || {lifeState _guard == "INCAPACITATED"}) exitWith {};
		if (_lastPose != "" && {animationState _guard == _lastPose}) then {
			[_guard, ""] remoteExec ["switchMove", _guard];
		};
		if (behaviour _guard != "COMBAT") then {
			[_guard, objNull] remoteExec ["doWatch", _guard];
		};
	};
	_guard setVariable ["EOT_searchAnimation", _animation];
};

EOT_fnc_searchSuspect = {
	params ["_player", "_custody"];
	private _guard = _custody get "guard";
	if (_custody getOrDefault ["isSearched", false]) exitWith {
		false
	};
	if !([_player, _guard] call EOT_fnc_needsPatDown) exitWith {
		_custody set ["isSearched", true];
		false
	};
	if !([_guard distance _player, [_guard, _player] call EOT_fnc_hasSightline] call EOT_fnc_canSearchHere) exitWith {
		if !("waitingForSearch" in _custody) then {
			_custody set ["waitingForSearch", time];
			[_player, _guard, "Step closer. Keep your hands where I can see them."] call EOT_fnc_sayToPlayer;
			if ([_guard, _player] call EOT_fnc_hasSightline) then {
				[_guard, _player] call EOT_fnc_approachPlayer;
			};
		};
		_custody set ["isSearching", false];
		_custody set ["decideAt", time + 1];
		if (time > (_custody get "waitingForSearch") + EOT_approachPatience) then {
			[_player, _guard, "refused a search"] call EOT_fnc_arrest;
		};
		true
	};
	_custody deleteAt "waitingForSearch";
	if !(_custody getOrDefault ["isSearching", false]) exitWith {
		_custody set ["isSearching", true];
		_custody set ["decideAt", time + EOT_patDownTime];
		[_player, _guard, _custody, "CHECK"] call EOT_fnc_animatePatDown;
		[_player, _guard, "Arms out. I'm going to search you."] call EOT_fnc_sayToPlayer;
		true
	};
	_custody set ["isSearching", false];
	_custody set ["isSearched", true];
	private _found = [_player] call EOT_fnc_findContraband;
	if (_found isNotEqualTo []) then {
		(_custody get "evidence") pushBack ("carries " + (_found # 0));
	};
	false
};

// --- Serial check ---
/* [guard, player, paper, what happens with the answer] call EOT_fnc_askSerial. The code runs with
   [player, is the number good, was there an answer]. Anybody who answers first is believed, so a teammate
   with a radio can do it. */
EOT_fnc_askSerial = {
	params ["_guard", "_player", "_paper", "_onAnswer"];
	private _state = [_player] call EOT_fnc_playerState;
	private _number = (EOT_radio getOrDefault ["serialNumber", 0]) + 1;
	EOT_radio set ["serialNumber", _number];
	_state set ["serialCheck", createHashMapFromArray [["number", _number], ["paper", _paper], ["onAnswer", _onAnswer], ["guard", _guard]]];
	private _text = format ["Control, I have somebody %1. Check number %2 for me.", [[getPosATL _guard] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace, _paper get "serial"];
	["LOCAL", _guard, _text, createHashMapFromArray [
		["player", _player],
		["number", _number],
		["paper", _paper],
		["position", [getPosATL _guard] call EOT_fnc_quantizePosition],
		["onSent", {
			params ["_transmission"];
			[_transmission] spawn {
				params ["_transmission"];
				sleep ([8, 14] call EOT_fnc_randomBetween);
				[_transmission] call EOT_fnc_answerSerialTruly;
			};
		}],
		["onCancelled", {
			params ["_transmission"];
			[_transmission get "player", _transmission get "number", true, false] call EOT_fnc_answerSerial;
		}]
	]] call EOT_fnc_transmit;
};

// The first answer counts
EOT_fnc_answerSerial = {
	params ["_player", "_number", "_isGood", "_isAnswered"];
	private _state = [_player] call EOT_fnc_playerState;
	private _check = _state get "serialCheck";
	if (count _check == 0 || {(_check get "number") != _number}) exitWith {
		false
	};
	_state set ["serialCheck", createHashMap];
	_state set ["clearedPaper", _check get "paper"];
	_state set ["clearedBy", _check get "guard"];
	[_player, _isGood, _isAnswered] call (_check get "onAnswer");
	true
};

// The registry itself. When somebody else has answered before, a bad number still makes trouble
EOT_fnc_answerSerialTruly = {
	params ["_question"];
	private _player = _question get "player";
	private _number = _question get "number";
	private _state = [_player] call EOT_fnc_playerState;
	private _paper = _question get "paper";
	if (count _paper == 0) exitWith {};
	private _isGood = [_paper, time] call EOT_fnc_isSerialGood;
	if ([_player, _number, _isGood, true] call EOT_fnc_answerSerial) exitWith {
		if (!_isGood) then {
			["covertCiv", _question] call EOT_fnc_adaptDistrict;
		};
	};
	if (!_isGood) then {
		private _position = _question get "position";
		["LOCAL", objNull, format ["Number %1 is not in our books. Who cleared that?", _paper get "serial"], createHashMapFromArray [
			["isBase", true],
			["position", _position],
			["onSent", {
				params ["_transmission"];
				["covertCiv", _transmission] call EOT_fnc_adaptDistrict;
				[true] call EOT_fnc_requestShift;
			}]
		]] call EOT_fnc_transmit;
	};
};

// --- Papers at an ID check ---
// Returns true when this answer is dealt with here
EOT_fnc_checkPapers = {
	params ["_player", "_custody"];
	private _guard = _custody get "guard";
	private _papers = [_player] call EOT_fnc_shownPapers;
	private _position = getPosATL _player;
	private _flagged = (_guard getVariable ["EOT_postLog", createHashMap]) getOrDefault ["serials", []];
	private _isAlert = [_position, "covertCiv", side group _guard] call EOT_fnc_isPostAlert
		|| {_papers findIf {(_x get "serial") in _flagged} >= 0}
		|| {(["covertCiv", _position, side group _guard] call EOT_fnc_adaptationLevel) > 0}
		|| {(["contactHeat", _position, side group _guard] call EOT_fnc_adaptationLevel) > 0};
	([_papers, ["ID"], [_guard, _player] call EOT_fnc_isFaceKnown, _isAlert, time, ""] call EOT_fnc_judgePapers) params ["_verdict", "_reason"];
	switch (_verdict) do {
		case "PASS": {
			[_player, _guard, "Your papers are in order. Move along."] call EOT_fnc_releaseSuspect;
		};
		case "SERIAL": {
			// Nobody decides before the answer is there
			_custody set ["decideAt", time + 90];
			[_player, _guard, "Wait here. I'm asking for this number."] call EOT_fnc_sayToPlayer;
			[_guard, _player, _papers # (_papers findIf {(_x get "kind") == "ID"}), EOT_fnc_endSerialCheck] call EOT_fnc_askSerial;
		};
		case "MISSING": {
			[_player, _guard, "has no papers"] call EOT_fnc_arrest;
		};
		default {
			if (_reason == "carries bad papers") then {
				private _bad = _papers findIf {(_x get "kind") == "ID"};
				if (_bad >= 0) then {
					_custody set ["flaggedSerial", (_papers # _bad) get "serial"];
				};
			};
			[_player, _guard, _reason] call EOT_fnc_arrest;
		};
	};
};

EOT_fnc_endSerialCheck = {
	params ["_player", "_isGood", "_isAnswered"];
	private _state = [_player] call EOT_fnc_playerState;
	private _custody = _state get "custody";
	if ((_custody getOrDefault ["phase", ""]) != "CHECK") exitWith {};
	private _guard = _custody get "guard";
	if (!_isGood) exitWith {
		_custody set ["flaggedSerial", (_state get "clearedPaper") get "serial"];
		[_player, _guard, "carries forged papers"] call EOT_fnc_arrest;
	};
	private _text = ["Nobody answers. Go, before I change my mind.", "Your number is good. Move along."] select _isAnswered;
	[_player, _guard, _text, _isAnswered] call EOT_fnc_releaseSuspect;
};

EOT_fnc_releaseSuspect = {
	params ["_player", "_guard", "_text", ["_isCleared", true]];
	if (_isCleared) then {
		private _state = [_player] call EOT_fnc_playerState;
		[[_guard] call EOT_fnc_postOf, _state get "id", time] call EOT_fnc_clearAtPost;
	};
	[_player, _guard, _text] call EOT_fnc_sayToPlayer;
	[_player] call EOT_fnc_endCustody;
};
