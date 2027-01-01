/* Known Witnesses: guards who know the face of a player. They keep their own looks and name, stay at
   their post when it sleeps and wakes, and take what they know to the grave. Server only. */

EOT_witnessNames = ["Petrou", "Samaras", "Doukas", "Kostas", "Mavros", "Nikas", "Pappas", "Stavrou", "Vlahos", "Zervas", "Lekkas", "Drakos", "Floros", "Galanis", "Karras", "Manos"];
EOT_witnessFaces = ["GreekHead_A3_01", "GreekHead_A3_02", "GreekHead_A3_03", "GreekHead_A3_04", "GreekHead_A3_05", "GreekHead_A3_06", "GreekHead_A3_07", "GreekHead_A3_08", "GreekHead_A3_09"];
EOT_witnessHeadgear = [["H_Beret_blk", "a black beret"], ["H_Cap_oli", "an olive cap"], ["H_Cap_blk_Raven", "a black cap"], ["H_Booniehat_dgtl", "a boonie hat"], ["H_MilCap_dgtl", "a patrol cap"]];
EOT_witnessGoggles = [["", ""], ["G_Shades_Black", " and dark glasses"], ["G_Aviator", " and aviators"], ["G_Spectacles", " and spectacles"], ["G_Bandanna_khk", " and a khaki bandanna"]];
EOT_witnessInsignia = ["111thID", "GryffinRegiment", "TFAegis"];

// The zone a guard belongs to, which is his post
EOT_fnc_postOf = {
	params ["_guard"];
	private _group = group _guard;
	// The crew and the passengers of a patrol car go by one name
	private _groupPost = _group getVariable ["EOT_postId", _group getVariable ["a3e_homeMarker", format ["group %1", netId _group]]];
	_guard getVariable ["EOT_postId", _groupPost]
};

// This guard has learned the face of a player. Only he knows it, until he dies
EOT_fnc_promoteWitness = {
	params ["_guard", "_player", "_event"];
	private _witnesses = EOT_memory get "witnesses";
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _witnessId = _guard getVariable ["EOT_witnessId", ""];
	if (_witnessId == "") then {
		private _number = (EOT_memory getOrDefault ["lastWitness", 0]) + 1;
		EOT_memory set ["lastWitness", _number];
		_witnessId = format ["W%1", _number];
		(selectRandom EOT_witnessHeadgear) params ["_headgear", "_headgearText"];
		(selectRandom EOT_witnessGoggles) params ["_goggles", "_gogglesText"];
		_witnesses set [_witnessId, createHashMapFromArray [
			["name", selectRandom EOT_witnessNames],
			["face", selectRandom EOT_witnessFaces],
			["headgear", _headgear],
			["goggles", _goggles],
			["insignia", selectRandom EOT_witnessInsignia],
			["caption", _headgearText + _gogglesText],
			["post", [_guard] call EOT_fnc_postOf],
			["knownPlayers", []],
			["promotedAt", time]
		]];
		[_witnesses, EOT_maxWitnesses, "promotedAt"] call EOT_fnc_limitMap;
		[_guard, _witnessId] call EOT_fnc_restoreWitness;
	};
	private _witness = _witnesses get _witnessId;
	(_witness get "knownPlayers") pushBackUnique _playerId;
	[_player, _witness, getPosATL _guard, _event] call EOT_fnc_noteContact;
	_witness
};

// Gives a guard the identity of a witness, also after his zone has slept
EOT_fnc_restoreWitness = {
	params ["_guard", "_witnessId"];
	private _witness = (EOT_memory get "witnesses") getOrDefault [_witnessId, createHashMap];
	if (count _witness == 0) exitWith {};
	_guard setVariable ["EOT_witnessId", _witnessId];
	removeHeadgear _guard;
	_guard addHeadgear (_witness get "headgear");
	removeGoggles _guard;
	if ((_witness get "goggles") != "") then {
		_guard addGoggles (_witness get "goggles");
	};
	[_guard, _witness get "face"] remoteExec ["setFace", 0, _guard];
	[_guard, _witness get "insignia"] remoteExec ["BIS_fnc_setUnitInsignia", 0, _guard];
};

EOT_fnc_forgetWitness = {
	params ["_guard"];
	private _witnessId = _guard getVariable ["EOT_witnessId", ""];
	if (_witnessId != "") then {
		(EOT_memory get "witnesses") deleteAt _witnessId;
	};
};

EOT_fnc_doesWitnessKnow = {
	params ["_guard", "_playerId"];
	private _witness = (EOT_memory get "witnesses") getOrDefault [_guard getVariable ["EOT_witnessId", ""], createHashMap];
	_playerId in (_witness getOrDefault ["knownPlayers", []])
};

// The guards around the cell of the start have seen everybody in it
EOT_fnc_knowsPrisoner = {
	params ["_guard", "_playerId"];
	private _postId = [_guard] call EOT_fnc_postOf;
	_postId == "PRISON" && {!([_postId, _playerId, time] call EOT_fnc_isClearedAtPost)}
};

// Who walks about inside may pass as harmless. Outside, they see that one of their prisoners is leaving
EOT_fnc_isMissedInPrison = {
	params ["_player", "_playerId", "_witnesses"];
	(_player distance A3E_StartPos) > EOT_prisonRadius && {
		_witnesses findIf {
			(_x distance _player) < EOT_challengeDistance && {[_x, _playerId] call EOT_fnc_knowsPrisoner}
		} >= 0
	}
};

EOT_fnc_guardName = {
	params ["_guard"];
	private _witness = (EOT_memory get "witnesses") getOrDefault [_guard getVariable ["EOT_witnessId", ""], createHashMap];
	_witness getOrDefault ["name", "Guard"]
};

// The player remembers the face as well. The note says where in words: there is no marker on the map
EOT_fnc_noteContact = {
	params ["_player", "_witness", "_position", "_event"];
	private _place = [[_position] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["%1, wears %2. He %3, %4.", _witness get "name", _witness get "caption", _event, _place];
	[_player, "EOT_fnc_showContact", [_witness get "name", _text]] call EOT_fnc_sendToPlayer;
};

EOT_fnc_showContact = {
	params ["_name", "_text"];
	player createDiaryRecord ["EOT_contacts", [_name, _text]];
};

/* A witness needs a clear look of about two seconds before he is sure. Stepping out of sight in time
   starts it again. Returns true once he is. */
EOT_fnc_updateDoubleTake = {
	params ["_guard", "_player", "_state"];
	private _stare = _guard getVariable ["EOT_stare", []];
	private _isStaring = _stare isNotEqualTo [] && {(_stare # 0) == (_state get "id")} && {(time - (_stare # 1)) < 2.5};
	if (!_isStaring) exitWith {
		private _readyAt = time + (EOT_doubleTake call EOT_fnc_randomBetween);
		_guard setVariable ["EOT_stare", [_state get "id", time, _readyAt]];
		[_guard, _player] remoteExec ["doWatch", _guard];
		[_player, _guard, "Wait... I know that face."] call EOT_fnc_sayToPlayer;
		false
	};
	_stare set [1, time];
	time >= (_stare # 2)
};
