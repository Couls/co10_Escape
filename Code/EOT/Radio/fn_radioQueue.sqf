/* Everything the enemy says by radio takes time. Whoever stops the speaker before he has finished,
   stops the message: nobody hears it and nobody acts on it. Server only. */

EOT_fnc_createRadio = {
	EOT_radio = createHashMapFromArray [
		["transmitting", []],
		["waiting", []],
		["log", []],
		["callIndex", 0],
		["nextId", 0],
		["masts", []],
		["posts", createHashMap],
		["nets", call EOT_fnc_createNets]
	];
};

/* [net, speaker, text, options] call EOT_fnc_transmit. Options:
     position     where it is about, already rounded
     target       somebody the speaker has to keep in sight
     isBase       true for a base station, which nobody can silence
     duration     seconds it takes, if not as long as a report
     isShout      true for a call in a fight, which goes on under fire and is shown at once
     isBroken     code that gets [transmission] and returns true when something else breaks it off
     onSent       code that runs with [transmission] when the message is through
     onCancelled  code that runs with [transmission] when it is not
   Returns the transmission, whose "status" is WAITING, TRANSMITTING, SENT, CANCELLED or DROPPED */
EOT_fnc_transmit = {
	params ["_net", "_speaker", "_text", ["_options", createHashMap]];
	private _id = (EOT_radio get "nextId") + 1;
	EOT_radio set ["nextId", _id];
	private _transmission = createHashMapFromArray [
		["id", _id],
		["net", _net],
		["speaker", _speaker],
		["text", _text],
		["status", "WAITING"],
		["side", [A3E_VAR_Side_Ind, side group _speaker] select (!isNull _speaker)],
		["startedAt", -1],
		["seenAt", time]
	];
	_transmission merge [_options, true];
	if (count (EOT_radio get "transmitting") < EOT_maxTransmitting) exitWith {
		[_transmission] call EOT_fnc_startTransmission;
		_transmission
	};
	private _waiting = EOT_radio get "waiting";
	if (count _waiting >= EOT_maxWaiting) exitWith {
		_transmission set ["status", "DROPPED"];
		_transmission
	};
	_waiting pushBack _transmission;
	_transmission
};

EOT_fnc_startTransmission = {
	params ["_transmission"];
	_transmission set ["status", "TRANSMITTING"];
	_transmission set ["startedAt", time];
	_transmission set ["seenAt", time];
	(EOT_radio get "transmitting") pushBack _transmission;
	private _net = (EOT_radio get "nets") get (_transmission get "net");
	_net set ["lastCarrier", time];
	_net set ["lastSpeaker", [_transmission] call EOT_fnc_speakerPosition];

	private _speaker = _transmission get "speaker";
	if (!isNull _speaker) then {
		[_speaker] call EOT_fnc_putGrenadesAway;
		if !(_transmission getOrDefault ["isShout", false]) then {
			[_speaker] spawn EOT_fnc_coverWhileSpeaking;
		};
		[_speaker, ["RadioAmbient2", 60]] remoteExec ["say3D", 0];
		[_speaker, true] remoteExec ["setRandomLip", 0];
	};
};

EOT_fnc_isSpeaking = {
	params ["_soldier"];
	!isNil "EOT_radio" && {(EOT_radio get "transmitting") findIf {(_x get "speaker") isEqualTo _soldier} >= 0}
};

// What can be thrown by hand, with the grenades that mods add
EOT_fnc_throwableMagazines = {
	if (isNil "EOT_throwables") then {
		EOT_throwables = [];
		{
			EOT_throwables append ((getArray (_x >> "magazines")) apply {toLowerANSI _x});
		} forEach ("true" configClasses (configFile >> "CfgWeapons" >> "Throw"));
	};
	EOT_throwables
};

/* A soldier with the radio in his hand does not throw anything. Arma has no switch for that, so he has no
   grenades until he is done. He may still shoot. */
EOT_fnc_putGrenadesAway = {
	params ["_speaker"];
	if (isPlayer _speaker || {!alive _speaker}) exitWith {};
	private _throwables = call EOT_fnc_throwableMagazines;
	private _grenades = (magazines _speaker) select {
		(toLowerANSI _x) in _throwables
	};
	{
		_speaker removeMagazineGlobal _x;
	} forEach _grenades;
	// He may still have some put away for another call
	_speaker setVariable ["EOT_grenadesAway", (_speaker getVariable ["EOT_grenadesAway", []]) + _grenades];
};

EOT_fnc_takeGrenadesBack = {
	params ["_speaker"];
	private _grenades = _speaker getVariable ["EOT_grenadesAway", []];
	if (_grenades isEqualTo [] || {alive _speaker && {[_speaker] call EOT_fnc_isSpeaking}}) exitWith {};
	_speaker setVariable ["EOT_grenadesAway", []];
	if (alive _speaker) exitWith {
		{
			_speaker addMagazineGlobal _x;
		} forEach _grenades;
	};
	// Whoever searches his body finds them where they were
	private _pockets = ([vestContainer _speaker, uniformContainer _speaker] select {!isNull _x}) param [0, objNull];
	if (isNull _pockets) exitWith {};
	{
		_pockets addMagazineCargoGlobal [_x, 1];
	} forEach _grenades;
};

EOT_fnc_speakerPosition = {
	params ["_transmission"];
	private _speaker = _transmission get "speaker";
	if (!isNull _speaker) exitWith {
		getPosATL _speaker
	};
	private _masts = (EOT_radio get "masts") select {
		_x get "isIntact"
	};
	if (_masts isEqualTo []) exitWith {
		[worldSize / 2, worldSize / 2, 0]
	};
	(_masts # 0) get "position"
};

// Why a transmission breaks off, or "" while all is well
EOT_fnc_findFault = {
	params ["_transmission"];
	if (_transmission getOrDefault ["isBase", false]) exitWith {
		""
	};
	private _speaker = _transmission get "speaker";
	private _isOut = !alive _speaker || {lifeState _speaker == "INCAPACITATED"} || {_speaker getVariable ["ACE_isUnconscious", false]};
	if (_isOut) exitWith {
		"SILENCED"
	};
	if (getSuppression _speaker > 0.5 && {!(_transmission getOrDefault ["isShout", false])}) exitWith {
		"SUPPRESSED"
	};
	if !([_transmission get "net", getPosATL _speaker] call EOT_fnc_hasUplink) exitWith {
		"NO UPLINK"
	};
	if ([_transmission] call (_transmission getOrDefault ["isBroken", {false}])) exitWith {
		"BROKEN OFF"
	};
	private _target = _transmission getOrDefault ["target", objNull];
	// On his way into cover he does not have to look back
	if (!isNull _target) then {
		if (_speaker getVariable ["EOT_isInRadioCover", false] || {[_speaker, _target] call EOT_fnc_hasSightline}) then {
			_transmission set ["seenAt", time];
		};
	};
	if (!isNull _target && {(time - (_transmission get "seenAt")) > EOT_sightlineGrace}) exitWith {
		"LOST SIGHT"
	};
	""
};

EOT_fnc_endTransmission = {
	params ["_transmission", "_status"];
	_transmission set ["status", _status];
	private _remaining = (EOT_radio get "transmitting") select {
		(_x get "id") != (_transmission get "id")
	};
	EOT_radio set ["transmitting", _remaining];
	private _speaker = _transmission get "speaker";
	if (!isNull _speaker) then {
		[_speaker, false] remoteExec ["setRandomLip", 0];
		[_speaker] call EOT_fnc_takeGrenadesBack;
	};

	private _callback = "onCancelled";
	if (_status == "SENT") then {
		_callback = "onSent";
		private _callIndex = (EOT_radio get "callIndex") + 1;
		EOT_radio set ["callIndex", _callIndex];
		private _log = EOT_radio get "log";
		_log pushBack [time, _transmission get "net", _transmission get "text"];
		if (count _log > EOT_radioLogSize) then {
			_log deleteAt 0;
		};
		[_transmission, _callIndex] call EOT_fnc_deliverIntercept;
	};
	[_transmission] call (_transmission getOrDefault [_callback, {}]);
};

EOT_fnc_updateQueue = {
	// Transmissions that end are left out of a new list, so this one does not change under the loop
	{
		private _transmission = _x;
		if ((_transmission get "status") == "TRANSMITTING") then {
			if (([_transmission] call EOT_fnc_findFault) != "") then {
				[_transmission, "CANCELLED"] call EOT_fnc_endTransmission;
			} else {
				if (time >= (_transmission get "startedAt") + (_transmission getOrDefault ["duration", EOT_transmitTime])) then {
					[_transmission, "SENT"] call EOT_fnc_endTransmission;
				};
			};
		};
	} forEach (EOT_radio get "transmitting");

	private _waiting = EOT_radio get "waiting";
	while {_waiting isNotEqualTo [] && {count (EOT_radio get "transmitting") < EOT_maxTransmitting}} do {
		[_waiting deleteAt 0] call EOT_fnc_startTransmission;
	};
};

// The speaker was deleted from the world. His message goes with him
EOT_fnc_dropSender = {
	params ["_entity"];
	if (isNull _entity) exitWith {};
	{
		if ((_x get "speaker") isEqualTo _entity) then {
			[_x, "CANCELLED"] call EOT_fnc_endTransmission;
		};
	} forEach (EOT_radio get "transmitting");
};

/* Posts answer a call now and then. When a whole garrison has fallen, silence is noticed: headquarters
   searches the area and the net changes its channel. */
EOT_fnc_updateCheckIns = {
	private _posts = EOT_radio get "posts";
	{
		private _zone = _x;
		private _isPost = !isNil "_zone" && {(_zone getOrDefault ["type", ""]) in EOT_postNames};
		if (_isPost) then {
			private _post = _posts getOrDefault [_forEachIndex, createHashMapFromArray [["wasManned", false], ["silentUntil", -1]], true];
			// A sleeping zone has no soldiers, so only one with players near can go silent. The clock goes on
			if (_zone get "active") then {
				private _livingCount = 0;
				{
					_livingCount = _livingCount + ({alive _x} count units _x);
				} forEach (_zone getOrDefault ["groups", []]);
				if (_livingCount > 0) then {
					_post set ["wasManned", true];
					_post set ["silentUntil", -1];
				} else {
					if ((_post get "wasManned") && {(_post get "silentUntil") < 0}) then {
						_post set ["silentUntil", time + (EOT_checkInDelay call EOT_fnc_randomBetween)];
					};
				};
			};
			if ((_post get "silentUntil") > 0 && {time > (_post get "silentUntil")}) then {
				_post set ["wasManned", false];
				_post set ["silentUntil", -1];
				[getMarkerPos (_zone get "marker"), _zone get "type", _zone getOrDefault ["side", A3E_VAR_Side_Ind]] call EOT_fnc_reportSilence;
			};
		};
	} forEach (missionNamespace getVariable ["A3E_Zones", []]);
};

EOT_fnc_reportSilence = {
	params ["_position", "_type", "_side"];
	private _place = [_position] call EOT_fnc_describePlace;
	private _text = format ["No answer from the %1 %2. Treat it as lost and search the area.", EOT_postNames get _type, _place];
	["SECTOR", objNull, _text, createHashMapFromArray [
		["isBase", true],
		["side", _side],
		["position", [_position] call EOT_fnc_quantizePosition],
		["post", _position],
		["onHeard", {
			params ["_transmission"];
			[_transmission get "post", "Radio"] call EOT_fnc_revealPostAt;
		}],
		["onSent", {
			params ["_transmission"];
			["MISSED", _transmission get "position", 0, 300, 600, createHashMapFromArray [["side", _transmission get "side"]]] call EOT_fnc_raiseAlert;
			[false] call EOT_fnc_requestShift;
		}]
	]] call EOT_fnc_transmit;
};
