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
// Only what is on him. What he has hidden elsewhere stays hidden. Works with the items of any mod
EOT_fnc_findContraband = {
	params ["_player"];
	private _found = [];
	if (weapons _player select {!(_x isKindOf ["Binocular", configFile >> "CfgWeapons"])} isNotEqualTo []) then {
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
	if !(_custody getOrDefault ["isSearching", false]) exitWith {
		_custody set ["isSearching", true];
		_custody set ["decideAt", time + EOT_patDownTime];
		[_guard, "Gesture_Point"] remoteExec ["playActionNow", _guard];
		[_player, _guard, "Arms out. I'm going to search you."] call EOT_fnc_sayToPlayer;
		true
	};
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
	private _check = _state get "serialCheck";
	private _paper = _check getOrDefault ["paper", _state getOrDefault ["clearedPaper", createHashMap]];
	if (count _paper == 0) exitWith {};
	private _isGood = [_paper, time] call EOT_fnc_isSerialGood;
	if ([_player, _number, _isGood, true] call EOT_fnc_answerSerial) exitWith {
		if (!_isGood) then {
			["covertCiv", _question] call EOT_fnc_adaptDistrict;
		};
	};
	if (!_isGood) then {
		private _position = [getPosATL (_state getOrDefault ["clearedBy", _player])] call EOT_fnc_quantizePosition;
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
	private _isAlert = [_position, "covertCiv", side group _guard] call EOT_fnc_isPostAlert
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
