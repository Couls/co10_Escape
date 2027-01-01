/* Knocking civilians down, for those who want things their own way without killing anybody. It is no war crime.
   He sleeps for a while, and afterwards he tells what he knows: nothing, if it came from behind. Others who
   see it call for help, and a guard does not wait for an explanation. Server only, except for the first
   function. */

// Works on every machine: a civilian on foot within reach. Unlike a soldier he may look at the player
EOT_fnc_brawlTarget = {
	params ["_player"];
	private _targets = (nearestObjects [_player, ["CAManBase"], 1.8]) select {
		!isPlayer _x
		&& {alive _x}
		&& {side group _x == civilian}
		&& {lifeState _x != "INCAPACITATED"}
		&& {isNull objectParent _x}
	};
	_targets param [0, objNull]
};

// --- Rule without side effects ---
// The roll is between 0 and 1. Somebody who sees it coming gets away now and then, unless there is a tool in the hand
EOT_fnc_judgePunch = {
	params ["_isFromBehind", "_hasTool", "_roll"];
	_isFromBehind || {_hasTool} || {_roll > EOT_punchMissShare}
};

// --- Server ---
EOT_fnc_requestPunch = {
	params [["_player", objNull, [objNull]]];
	if !([_player, "punch", 1] call EOT_fnc_acceptRequest) exitWith {};
	private _mayAct = (_player getVariable ["EOT_custody", ""]) in ["", "YARD"] && {!([_player] call EOT_fnc_isDown)} && {isNull objectParent _player};
	private _victim = [_player] call EOT_fnc_brawlTarget;
	if (!_mayAct || {isNull _victim}) exitWith {};
	private _state = [_player] call EOT_fnc_playerState;
	private _angle = _victim getRelDir _player;
	private _isFromBehind = _angle > 105 && _angle < 255;
	private _hasTool = _state getOrDefault ["hasTool", false] || {[_player] call EOT_fnc_hasToolKit};
	private _attack = createHashMapFromArray [["look", []], ["description", "nobody, it came from behind"]];
	if (!_isFromBehind) then {
		_attack set ["look", [_player] call EOT_fnc_readLook];
		_attack set ["description", [_player] call EOT_fnc_describePerson];
	};
	[_victim, _player] call EOT_fnc_angerContact;
	if ([_isFromBehind, _hasTool, random 1] call EOT_fnc_judgePunch) then {
		[_victim, EOT_civilianSleep call EOT_fnc_randomBetween, EOT_fnc_reportBeating, _attack] call EOT_fnc_knockOut;
	} else {
		[_player, "EOT_fnc_showCaption", ["Civilian", "Ow! Help! He hit me!", true]] call EOT_fnc_sendToPlayer;
		_victim enableAI "MOVE";
		[_victim, "RUN", _victim getPos [200, _player getDir _victim]] remoteExec ["EOT_fnc_steerDriver", _victim];
		[_victim, _attack] spawn EOT_fnc_reportBeating;
	};
	[_player, _victim] call EOT_fnc_noticeBrawl;
};

// What he was told in confidence stays with him, and his friendship too
EOT_fnc_angerContact = {
	params ["_victim", "_player"];
	private _index = (values EOT_contacts) findIf {(_x get "person") isEqualTo _victim};
	if (_index >= 0) then {
		[(values EOT_contacts) # _index, ([_player] call EOT_fnc_playerState) get "id", -3] call EOT_fnc_changeTrust;
	};
};

EOT_fnc_noticeBrawl = {
	params ["_player", "_victim"];
	private _isSeenByGuard = ([_player, 60] call EOT_fnc_findGuards) findIf {
		[_x, _player] call EOT_fnc_canSee
	} >= 0;
	if (_isSeenByGuard) then {
		private _state = [_player] call EOT_fnc_playerState;
		_state set ["hostileUntil", time + EOT_hostileTime];
		private _custody = _state get "custody";
		if ((_custody getOrDefault ["phase", ""]) == "YARD") then {
			[_player, _custody, true] call EOT_fnc_leaveYard;
		};
	};
	private _witnesses = (_player nearEntities ["CAManBase", 40]) select {
		_x != _victim
		&& {side group _x == civilian}
		&& {!isPlayer _x}
		&& {lifeState _x != "INCAPACITATED"}
		&& {[_x, _player] call EOT_fnc_canSee}
	};
	if (_witnesses isEqualTo []) exitWith {};
	[_player, "EOT_fnc_showCaption", ["Somebody", "Stop it! I'm calling the police!", true]] call EOT_fnc_sendToPlayer;
	private _place = [[getPosATL _player] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["Somebody is beating people %1. He is described as %2.", _place, [_player] call EOT_fnc_describePerson];
	[_witnesses # 0, getPosATL _player, _text, [_player] call EOT_fnc_readLook] spawn EOT_fnc_phoneIn;
};

// After he has come round, or at once when he got away
EOT_fnc_reportBeating = {
	params ["_victim", "_attack"];
	private _position = getPosATL _victim;
	[_position, -1] call EOT_fnc_changeReputation;
	private _place = [[_position] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["A civilian was beaten up %1. He saw %2.", _place, _attack get "description"];
	[_victim, _position, _text, _attack get "look"] call EOT_fnc_phoneIn;
};
