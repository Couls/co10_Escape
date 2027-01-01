/* Nobody stands in the open to use his radio when somebody with a gun is about. A soldier goes into a house
   or behind something first, and tells from there what he saw before. Server only. */

// Where he last saw a player with a weapon, above sea level, or [] when he knows of none. Nobody else tells him
EOT_fnc_knownThreat = {
	params ["_soldier"];
	private _threat = [];
	private _latest = time - 60;
	{
		(_soldier targetKnowledge vehicle _x) params ["", "", "_seenAt", "", "", "", "_position"];
		if (_seenAt > _latest && {[_x] call EOT_fnc_hasVisibleWeapon} && {_position isNotEqualTo [0, 0, 0]}) then {
			_latest = _seenAt;
			_threat = _position;
		};
	} forEach (call A3E_fnc_GetPlayers);
	_threat
};

EOT_fnc_isSpotHidden = {
	params ["_spot", "_threat", "_height"];
	([objNull, "VIEW"] checkVisibility [_threat vectorAdd [0, 0, 1.5], (AGLToASL _spot) vectorAdd [0, 0, _height]]) < 0.2
};

EOT_fnc_isOutOfSight = {
	params ["_soldier", "_threat"];
	!isNull objectParent _soldier
	|| {_threat isEqualTo []}
	|| {insideBuilding _soldier > 0.5}
	|| {([_soldier, "VIEW"] checkVisibility [_threat vectorAdd [0, 0, 1.5], eyePos _soldier]) < 0.2}
};

// [place, is it in a house], or [] when there is nothing near. A room is better than a tree
EOT_fnc_findRadioCover = {
	params ["_soldier", "_threat"];
	private _rooms = [];
	{
		_rooms append ((_x buildingPos -1) select {([_x] call EOT_fnc_floorOf) == 0});
	} forEach (((nearestObjects [_soldier, ["House"], EOT_radioCoverRange]) select {[_x] call EOT_fnc_canBeCleared}) select [0, 4]);
	_rooms = _rooms select {
		(_x distance _soldier) < EOT_radioCoverRange && {[_x, _threat, 1.5] call EOT_fnc_isSpotHidden}
	};
	if (_rooms isNotEqualTo []) exitWith {
		[([_rooms, [], {_x distance _soldier}, "ASCEND"] call BIS_fnc_sortBy) # 0, true]
	};

	private _found = [];
	{
		private _object = _x;
		private _away = (ASLToAGL _threat) getDir _object;
		{
			private _spot = _object getPos [_x, _away];
			if (!surfaceIsWater _spot && {[_spot, _threat, 1] call EOT_fnc_isSpotHidden}) exitWith {
				_found = [[_spot # 0, _spot # 1, 0], false];
			};
		} forEach [1.5, 4, 8];
		if (_found isNotEqualTo []) exitWith {};
	} forEach ((nearestTerrainObjects [_soldier, ["HOUSE", "WALL", "ROCK", "ROCKS", "TREE", "HIDE"], EOT_radioCoverRange, true]) select [0, 30]);
	_found
};

// Those who need not move come first, then those with cover near, and then the one who is farthest away
EOT_fnc_chooseSpeaker = {
	params ["_soldiers"];
	private _ranked = _soldiers apply {
		private _threat = [_x] call EOT_fnc_knownThreat;
		private _rank = switch (true) do {
			case ([_x, _threat] call EOT_fnc_isOutOfSight): {0};
			case (([_x, _threat] call EOT_fnc_findRadioCover) isNotEqualTo []): {1000};
			default {2000 - ((_x distance (ASLToAGL _threat)) min 900)};
		};
		[_rank, _x]
	};
	_ranked = [_ranked, [], {_x # 0}, "ASCEND"] call BIS_fnc_sortBy;
	(_ranked param [0, [0, objNull]]) # 1
};

/* Sends him there. Runs while others wait for him, and gives up after some seconds. Returns CALM when nobody
   threatens him, HIDDEN when he was already out of sight, INSIDE, BEHIND, or OPEN when there was nothing: then
   at least he kneels. Whoever is out of sight need not look at his target any more. */
EOT_fnc_takeRadioCover = {
	params ["_soldier"];
	private _threat = [_soldier] call EOT_fnc_knownThreat;
	if (_threat isEqualTo []) exitWith {
		"CALM"
	};
	if ([_soldier, _threat] call EOT_fnc_isOutOfSight) exitWith {
		_soldier setVariable ["EOT_isInRadioCover", true];
		"HIDDEN"
	};
	private _cover = [_soldier, _threat] call EOT_fnc_findRadioCover;
	if (_cover isEqualTo []) exitWith {
		_soldier setUnitPos "MIDDLE";
		"OPEN"
	};
	_cover params ["_spot", "_isInside"];
	_soldier setVariable ["EOT_isInRadioCover", true];
	_soldier setVariable ["EOT_hasLeftForCover", true];
	[[_soldier]] call EOT_fnc_runBlind;
	_soldier doMove _spot;
	private _giveUpAt = time + EOT_radioCoverTime;
	waitUntil {
		sleep 0.5;
		!alive _soldier || {(_soldier distance _spot) < 1.5} || {time > _giveUpAt}
	};
	if (!alive _soldier) exitWith {
		"OPEN"
	};
	doStop _soldier;
	if (!_isInside) then {
		_soldier setUnitPos "MIDDLE";
	};
	["BEHIND", "INSIDE"] select _isInside
};

EOT_fnc_leaveRadioCover = {
	params ["_soldier"];
	_soldier setVariable ["EOT_isInRadioCover", false];
	if (!alive _soldier || {!isNull objectParent _soldier}) exitWith {};
	_soldier setUnitPos "AUTO";
	if !(_soldier getVariable ["EOT_hasLeftForCover", false]) exitWith {};
	_soldier setVariable ["EOT_hasLeftForCover", false];
	[group _soldier, [_soldier]] call DUO_fnc_restoreNormalBehaviour;
	_soldier doFollow leader _soldier;
};

// For reports that cannot wait: he goes into cover while he speaks. Not somebody who has other orders
EOT_fnc_coverWhileSpeaking = {
	params ["_soldier"];
	private _isBusy = isPlayer _soldier
		|| {!(side group _soldier in DUO_enemySides)}
		|| {!isNull objectParent _soldier}
		|| {_soldier getVariable ["EOT_isHeld", false]}
		|| {_soldier getVariable ["EOT_isLent", false]};
	if (_isBusy || {([_soldier] call EOT_fnc_takeRadioCover) == "CALM"}) exitWith {};
	private _giveUpAt = time + 30;
	waitUntil {
		sleep 1;
		!alive _soldier || {!([_soldier] call EOT_fnc_isSpeaking)} || {time > _giveUpAt}
	};
	[_soldier] call EOT_fnc_leaveRadioCover;
};

// --- What he has seen ---
/* Written down before he looks for cover. His report holds nothing that happened behind his back. */
EOT_fnc_noteSighting = {
	params ["_reporter", "_player"];
	private _position = (_reporter targetKnowledge vehicle _player) # 6;
	if (_position isEqualTo [0, 0, 0]) then {
		_position = getPosASL _player;
	};
	_reporter setVariable ["EOT_sighting", createHashMapFromArray [
		["player", _player],
		["position", _position],
		["suspect", [_player] call EOT_fnc_describeSuspect],
		["look", [_player] call EOT_fnc_readLook],
		["isFighting", behaviour _reporter == "COMBAT" && {[_player] call EOT_fnc_hasVisibleWeapon}],
		["heading", [getDir vehicle _player] call EOT_fnc_quantizeHeading],
		["vehicle", objectParent _player]
	]];
};

EOT_fnc_sightingOf = {
	params ["_reporter", "_player"];
	private _sighting = _reporter getVariable ["EOT_sighting", createHashMap];
	if (count _sighting == 0 || {(_sighting get "player") != _player}) then {
		[_reporter, _player] call EOT_fnc_noteSighting;
		_sighting = _reporter getVariable "EOT_sighting";
	};
	_sighting
};
