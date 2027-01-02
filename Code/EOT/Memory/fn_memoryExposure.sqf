/* How much a player without armour, helmet and weapon stands out, and the checks for missing prisoners around
   the jailhouses. Looking harmless lowers the profile. It does not make anybody invisible. Server only. */

/* Suspicion per second that one guard adds. Known is for a face or outfit that this guard, his post or
   headquarters is looking for, and a clean check does not help against that. */
EOT_fnc_scoreExposure = {
	params ["_distance", "_isRestricted", "_isSprinting", "_isNearCheck", "_hasBackpack", "_isCleared", "_isKnown"];
	if (_isKnown) exitWith {
		EOT_suspicionLimit
	};
	if (_isCleared) exitWith {
		0
	};
	private _score = 0;
	if (_distance < 15) then {
		_score = _score + 6;
	};
	if (_isRestricted) then {
		_score = _score + 15;
	};
	if (_isSprinting && {_distance < 40}) then {
		_score = _score + 10;
	};
	if (_isNearCheck) then {
		_score = _score + 15;
	};
	if (_hasBackpack) then {
		_score = _score + 2;
	};
	_score
};

// The military place around a position: [marker of its zone, type], or ["", ""]
EOT_fnc_findPost = {
	params ["_position", ["_margin", 20]];
	private _found = ["", ""];
	{
		private _isPost = !isNil "_x" && {(_x get "type") in EOT_postNames};
		if (_isPost && {((getMarkerPos (_x get "marker")) distance2D _position) < (selectMax getMarkerSize (_x get "marker")) + _margin}) exitWith {
			_found = [_x get "marker", _x get "type"];
		};
	} forEach (missionNamespace getVariable ["A3E_Zones", []]);
	_found
};

/* Somebody broke out of this jailhouse. Each one has its own check around it, with its own end. The breakout at
   the start of the mission is no lesson for the guards: everybody begins with it. */
EOT_fnc_reportBreakout = {
	params ["_position", ["_look", []], ["_isStart", false]];
	private _details = createHashMapFromArray [["look", _look]];
	private _place = [_position] call EOT_fnc_quantizePosition;
	// The jailhouse tells every army on the island
	["SECTOR", objNull, format ["Prisoners missing %1. Check everybody in the area.", [_place] call EOT_fnc_describePlace], createHashMapFromArray [
		["isBase", true],
		["position", _place],
		["details", _details],
		["isStart", _isStart],
		["onSent", {
			params ["_transmission"];
			{
				private _details = +(_transmission get "details");
				_details set ["side", (_x get "sides") # 0];
				["BREAKOUT", _transmission get "position", 0, EOT_breakoutRadius, EOT_breakoutLifetime, _details] call EOT_fnc_raiseAlert;
			} forEach DUO_headquarters;
			private _jail = [_transmission get "position"] call EOT_fnc_jailNear;
			if (!(_transmission get "isStart") && {count _jail > 0}) then {
				["jailhouse", _transmission, _jail get "position"] call EOT_fnc_adaptDistrict;
			};
			[false] call EOT_fnc_requestShift;
		}]
	]] call EOT_fnc_transmit;
};

EOT_fnc_isNearMissingCheck = {
	params ["_position", "_currentTime"];
	(EOT_memory get "alerts") findIf {
		(_x get "kind") == "BREAKOUT"
		&& {(_x get "expiresAt") > _currentTime}
		&& {(_x getOrDefault ["heldUntil", -1]) < _currentTime}
		&& {((_x get "position") distance2D _position) < (_x get "radius")}
	} >= 0
};

EOT_fnc_addSuspicion = {
	params ["_player", "_amount"];
	private _state = [_player] call EOT_fnc_playerState;
	_state set ["suspicion", ((_state get "suspicion") + _amount) min 100];
};

// Adds up what the guards make of a disguised player, and lets the closest of them step in
EOT_fnc_judgeDisguise = {
	params ["_player", "_state", "_look", "_witnesses"];
	private _isBusy = count (_state get "challenge") > 0 || {_state get "isSurrendering"};
	if (_isBusy) exitWith {};
	private _position = getPosATL _player;
	([_position] call EOT_fnc_findPost) params ["_postMarker", "_postType"];
	private _isNearCheck = [_position, time] call EOT_fnc_isNearMissingCheck;
	private _isSprinting = isNull objectParent _player && {speed _player > 16};
	private _vehicleKey = _state get "vehicleKey";

	private _suspicion = ((_state get "suspicion") - EOT_suspicionDecay) max 0;
	private _challenger = objNull;
	{
		private _guard = _x;
		private _postId = [_guard] call EOT_fnc_postOf;
		private _headquarters = [side group _guard] call EOT_fnc_headquartersOf;
		private _isKnown = [_postId, _look] call EOT_fnc_doesPostKnow
			|| {[_headquarters, _look, _position, time] call EOT_fnc_isLookWanted}
			|| {_vehicleKey != "" && {[_headquarters, _vehicleKey, time] call EOT_fnc_isVehicleWanted}};
		if (!_isKnown && {(_guard distance _player) < EOT_challengeDistance} && {[_guard, _state get "id"] call EOT_fnc_doesWitnessKnow}) then {
			_isKnown = [_guard, _player, _state] call EOT_fnc_updateDoubleTake;
		};
		private _isCleared = [_postId, _state get "id", time] call EOT_fnc_isClearedAtPost;
		private _queue = EOT_roadLines getOrDefault [_postId, createHashMap];
		if (!_isKnown && {count _queue > 0} && {[_postId, [_queue get "inspector"] call EOT_fnc_postOf, _queue get "line", _state get "id"] call EOT_fnc_inInspectionLine}) then {
			continue;
		};
		_suspicion = _suspicion + ([_guard distance _player, _postMarker != "", _isSprinting, _isNearCheck || {[_guard, _player] call EOT_fnc_isWary}, backpack _player != "", _isCleared, _isKnown] call EOT_fnc_scoreExposure);
		if (isNull _challenger && {!_isCleared || {_isKnown}}) then {
			_challenger = _guard;
		};
	} forEach _witnesses;
	// One of several people in a taxi or a bus stands out less
	if ([_player] call EOT_fnc_isRidden) then {
		_suspicion = ((_state get "suspicion") + _suspicion) / 2;
	};
	_state set ["suspicion", _suspicion min 100];

	private _isStopped = _suspicion >= EOT_suspicionLimit && {!isNull _challenger} && {(_challenger distance _player) < ([_challenger, _player] call EOT_fnc_challengeRange)};
	if (_isStopped) then {
		_state set ["suspicion", 0];
		[_challenger, _player] call EOT_fnc_startChallenge;
	};
};
