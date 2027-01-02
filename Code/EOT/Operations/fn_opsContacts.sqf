/* People whom one only meets when somebody has talked about them: smugglers, cells of the resistance, and
   fences. They remember what each player has done for them, notice when they are being watched, and somebody
   else takes over when they are gone. Server only. */

EOT_contactNames = ["Yannis", "Leon", "Petros", "Andreas", "Eleni", "Markos", "Sofia", "Takis", "Irini", "Vasilis", "Thanos", "Despina", "Manolis", "Katerina", "Spyros", "Nefeli"];
EOT_contactWords = createHashMapFromArray [["SMUGGLER", "a smuggler"], ["RESISTANCE", "somebody from the resistance"], ["FENCE", "a dealer"]];

// --- Rules without side effects ---
EOT_fnc_addTrust = {
	params ["_trust", "_amount"];
	((_trust + _amount) max -4) min 4
};

// GONE, HOT, REFUSED, WARY, KNOWN or TRUSTED
EOT_fnc_contactAnswer = {
	params ["_trust", "_state", "_isHotOutside"];
	switch (true) do {
		case (_state == "BURNED"): {"GONE"};
		case (_isHotOutside): {"HOT"};
		case (_trust <= -2): {"REFUSED"};
		case (_trust >= 3): {"TRUSTED"};
		case (_trust >= 1): {"KNOWN"};
		default {"WARY"};
	}
};

EOT_fnc_nextCompromise = {
	params ["_state"];
	private _states = ["CLEAN", "WATCHED", "COMPROMISED", "BURNED"];
	_states select (((_states find _state) + 1) min 3)
};

EOT_fnc_passagePrice = {
	params ["_trust", "_state"];
	private _price = switch (true) do {
		case (_trust >= 3): {180};
		case (_trust >= 1): {260};
		default {400};
	};
	if (_state != "CLEAN") then {
		_price = _price * 1.5;
	};
	_price
};

EOT_fnc_helpedCell = {
	params ["_id", "_contact"];
	// An AI stand-in has an empty UID. An absent rescue record cannot identify its rescuer.
	_id in (_contact get "favours") || {"freedBy" in _contact && {_id != ""} && {_id == (_contact get "freedBy")}}
};

EOT_fnc_mayHandOver = {
	params ["_trust", "_hasHelped", "_pickupState", "_cooldownUntil", "_now"];
	_trust >= 3 && {_hasHelped} && {_pickupState == "IDLE"} && {_now >= _cooldownUntil}
};

// --- Who and where ---
EOT_fnc_createContacts = {
	EOT_contacts = createHashMap;
	EOT_passages = [];
	private _towns = (values EOT_hubs) select {
		!(_x get "isStation")
	};
	private _ports = values EOT_ports;
	private _byCoast = [_towns, [], {
		private _position = _x get "position";
		selectMin ((_ports apply {(_x get "shore") distance2D _position}) + [1e6])
	}, "ASCEND"] call BIS_fnc_sortBy;
	// Smugglers live where the boats are. The others can be anywhere, and one of each kind near the prison
	private _others = (_towns - (_byCoast select [0, EOT_contactCounts # 0])) call BIS_fnc_arrayShuffle;
	private _nearStart = [_others, [], {(_x get "position") distance2D A3E_StartPos}, "ASCEND"] call BIS_fnc_sortBy;
	{
		[_x, "SMUGGLER"] call EOT_fnc_addContact;
	} forEach (_byCoast select [0, EOT_contactCounts # 0]);
	private _taken = [];
	{
		_x params ["_kind", "_count"];
		private _places = [];
		{
			if (count _places < _count && {!(_x in _taken)}) then {
				_places pushBack _x;
				_taken pushBack _x;
			};
		} forEach ([_nearStart param [_forEachIndex, _others # 0]] + _others);
		{
			[_x, _kind] call EOT_fnc_addContact;
		} forEach _places;
	} forEach [["RESISTANCE", EOT_contactCounts # 1], ["FENCE", EOT_contactCounts # 2]];
	diag_log format ["Escape 2.0: %1 contacts.", count EOT_contacts];
};

EOT_fnc_addContact = {
	params ["_hub", "_kind"];
	private _id = format ["C%1", count EOT_contacts + 1];
	private _contact = createHashMapFromArray [
		["id", _id],
		["kind", _kind],
		["hub", _hub get "id"],
		["name", selectRandom EOT_contactNames],
		["state", "CLEAN"],
		["trust", createHashMap],
		["favours", []],
		["isRumoured", false],
		["isMet", false],
		["person", objNull],
		["pad", []],
		["goneAt", -1],
		["noticedAt", -1e6],
		["till", round ([150, 600] call EOT_fnc_randomBetween)],
		["stock", []]
	];
	EOT_contacts set [_id, _contact];
	if (_kind == "FENCE") then {
		[_contact] call EOT_fnc_stockFence;
	};
	_contact
};

EOT_fnc_contactsOf = {
	params ["_hub"];
	(values EOT_contacts) select {
		(_x get "hub") == (_hub get "id")
	}
};

// Somebody tells about the closest contact that the squad has not heard of. Returns false when there is none
EOT_fnc_revealContact = {
	params ["_position", "_source"];
	private _unknown = (values EOT_contacts) select {
		!(_x get "isRumoured") && {(_x get "state") != "BURNED"}
	};
	if (_unknown isEqualTo []) exitWith {
		false
	};
	_unknown = [_unknown, [], {((EOT_hubs get (_x get "hub")) get "position") distance2D _position}, "ASCEND"] call BIS_fnc_sortBy;
	private _contact = _unknown # 0;
	_contact set ["isRumoured", true];
	private _place = (EOT_hubs get (_contact get "hub")) get "place";
	["CONTACT", _source, _place, format ["Ask for %1, away from the main street. They say it is %2.", _contact get "name", EOT_contactWords get (_contact get "kind")], "unconfirmed", [_contact] call EOT_fnc_markOfContact] call EOT_fnc_addLead;
	true
};

EOT_fnc_markOfContact = {
	params ["_contact"];
	private _position = (EOT_hubs get (_contact get "hub")) get "position";
	// His door is only known to those who have been there
	if (_contact get "isMet" && {(_contact get "pad") isNotEqualTo []}) then {
		_position = (_contact get "pad") # 0;
	};
	[_contact get "id", _position, format ["%1, %2", _contact get "name", EOT_contactWords get (_contact get "kind")]]
};

EOT_fnc_meetContact = {
	params ["_contact"];
	if (_contact get "isMet") exitWith {};
	_contact set ["isMet", true];
	_contact set ["isRumoured", true];
	private _place = (EOT_hubs get (_contact get "hub")) get "place";
	["CONTACT", "Own eyes", _place, format ["%1 is %2.", _contact get "name", EOT_contactWords get (_contact get "kind")], "observed", [_contact] call EOT_fnc_markOfContact] call EOT_fnc_addLead;
};

// --- Trust ---
EOT_fnc_trustOf = {
	params ["_contact", "_player"];
	private _trust = (_contact get "trust") getOrDefault [([_player] call EOT_fnc_playerState) get "id", 0];
	// A letter opens the door a little, and no more than that
	private _hasLetter = ([_player] call EOT_fnc_pouchOf) findIf {
		(_x get "kind") == "INTRO" && {(_x get "contact") == (_contact get "id")}
	} >= 0;
	if (_hasLetter) then {
		_trust = [_trust, 1] call EOT_fnc_addTrust;
	};
	_trust
};

EOT_fnc_changeTrust = {
	params ["_contact", "_playerId", "_amount"];
	private _trust = _contact get "trust";
	_trust set [_playerId, [_trust getOrDefault [_playerId, 0], _amount] call EOT_fnc_addTrust];
};

/* Something has happened near him: soldiers saw the meeting, his street is on alert, or a prisoner has
   talked. Smugglers start to look for a way out, and the resistance goes dark. */
EOT_fnc_worsenContact = {
	params ["_contact"];
	private _state = [_contact get "state"] call EOT_fnc_nextCompromise;
	_contact set ["state", _state];
	if (_state == "BURNED") then {
		[_contact] call EOT_fnc_loseContact;
	};
};

EOT_fnc_loseContact = {
	params ["_contact"];
	if ((_contact get "goneAt") >= 0) exitWith {};
	_contact set ["state", "BURNED"];
	_contact set ["goneAt", time];
	private _place = (EOT_hubs get (_contact get "hub")) get "place";
	if (_contact get "isRumoured") then {
		["CONTACT", "Talk in the street", _place, format ["%1 is not there any more. Somebody else may take over.", _contact get "name"], "closed", [_contact] call EOT_fnc_markOfContact] call EOT_fnc_addLead;
	};
};

// Somebody else takes over what was written down: the goods and the money. What he only knew by heart is lost
EOT_fnc_replaceContact = {
	params ["_contact"];
	_contact set ["name", selectRandom (EOT_contactNames - [_contact get "name"])];
	_contact set ["state", "CLEAN"];
	_contact set ["trust", createHashMap];
	_contact deleteAt "stingRoll";
	_contact deleteAt "hasStung";
	_contact set ["favours", []];
	_contact deleteAt "freedBy";
	_contact set ["goneAt", -1];
	_contact set ["isRumoured", false];
	_contact set ["isMet", false];
	_contact set ["pad", []];
};

// --- Waking and sleeping, together with the town ---
EOT_fnc_wakeContacts = {
	params ["_hub"];
	{
		private _contact = _x;
		private _isReplaced = (_contact get "goneAt") >= 0 && {time > (_contact get "goneAt") + EOT_successorTime};
		if (_isReplaced) then {
			[_contact] call EOT_fnc_replaceContact;
		};
		if ((_contact get "pad") isEqualTo []) then {
			_contact set ["pad", [_hub get "position", 30, 110, 1] call EOT_fnc_findPad];
		};
		private _pad = _contact get "pad";
		if ((_contact get "state") != "BURNED" && {_pad isNotEqualTo []}) then {
			_pad params ["_position", "_stand"];
			private _person = [_position, _position getDir _stand] call EOT_fnc_createCivilian;
			_contact set ["person", _person];
			(_hub get "people") pushBack _person;
			[_person, "CONTACT", _contact get "name", createHashMapFromArray [["contact", _contact]]] call EOT_fnc_addService;
		};
	} forEach ([_hub] call EOT_fnc_contactsOf);
};

EOT_fnc_updateContacts = {
	{
		private _person = _y get "person";
		if (!isNull _person && {!alive _person}) then {
			[_y] call EOT_fnc_loseContact;
		};
		private _hub = EOT_hubs get (_y get "hub");
		private _level = ["underworld", _hub get "position"] call EOT_fnc_adaptationLevel;
		if ([_y get "kind", _y get "state", _level] call EOT_fnc_shouldRelocate && {isNull _person || {[getPosATL _person] call EOT_fnc_isUnseen}}) then {
			private _district = [_hub get "position"] call EOT_fnc_districtName;
			private _safe = (values EOT_hubs) select {
				!(_x get "isStation") && {!(_x get "hasPeople")} && {([_x get "position"] call EOT_fnc_districtName) != _district}
				&& {([_x] call EOT_fnc_contactsOf) isEqualTo []}
			};
			if (_safe isNotEqualTo []) then {
				[_y] call EOT_fnc_loseContact;
				if (!isNull _person) then {
					[_person] call EOT_fnc_removeService;
					deleteVehicle _person;
				};
				_y set ["hub", (selectRandom _safe) get "id"];
				_y set ["person", objNull];
				_y set ["pad", []];
			};
		};
	} forEach EOT_contacts;
	call EOT_fnc_updatePassages;
};

// --- Talking ---
// Nobody wants an army truck or a car from the wanted list at his door
EOT_fnc_isHotOutside = {
	params ["_player"];
	private _headquarters = [A3E_VAR_Side_Ind] call EOT_fnc_headquartersOf;
	(nearestObjects [_player, ["LandVehicle", "Air"], 60]) findIf {
		private _isArmy = (getNumber (configOf _x >> "side")) in [0, 1, 2] && {!(_x isKindOf "StaticWeapon")};
		_isArmy || {[_headquarters, [_x] call EOT_fnc_vehicleKey, time] call EOT_fnc_isVehicleWanted}
	} >= 0
};

// A soldier who watches the two of them remembers it
EOT_fnc_noticeMeeting = {
	params ["_player", "_contact"];
	if (time < (_contact get "noticedAt") + 300) exitWith {};
	private _isSeen = (([_player, 70] call EOT_fnc_findGuards) select [0, 6]) findIf {
		[_x, _player] call EOT_fnc_canSee
	} >= 0;
	if (_isSeen) then {
		_contact set ["noticedAt", time];
		[_contact] call EOT_fnc_worsenContact;
	};
};

EOT_fnc_viewContact = {
	params ["_player", "_service"];
	private _contact = _service get "contact";
	[_player, _contact] call EOT_fnc_noticeMeeting;
	private _trust = [_contact, _player] call EOT_fnc_trustOf;
	private _state = _contact get "state";
	private _answer = [_trust, _state, [_player] call EOT_fnc_isHotOutside] call EOT_fnc_contactAnswer;
	private _greeting = switch (_answer) do {
		case "GONE": {"Nobody answers."};
		case "HOT": {"Are you mad? Get that vehicle away from my door first."};
		case "REFUSED": {"I don't know you, and I don't want to."};
		case "TRUSTED": {"Good to see you, my friend."};
		case "KNOWN": {"You again. Come in."};
		default {"Who sent you?"};
	};
	private _lines = [_greeting];
	if ((_contact get "kind") == "FENCE") then {
		_lines pushBack [(_contact get "till") == 0] call EOT_fnc_describeTill;
	};
	// What can be seen is all the warning there is
	if (_state == "WATCHED") then {
		_lines pushBack "There is a fresh chalk mark on the wall. He keeps his voice down.";
	};
	if (_state == "COMPROMISED") then {
		_lines pushBack "The boy who always stands at the corner is not there. He looks past you while he talks.";
	};
	private _rows = [];
	if (_answer in ["WARY", "KNOWN", "TRUSTED"]) then {
		[_contact] call EOT_fnc_meetContact;
		_rows = switch (_contact get "kind") do {
			case "SMUGGLER": {[_player, _contact, _trust] call EOT_fnc_listSmuggling};
			case "RESISTANCE": {[_player, _contact, _trust] call EOT_fnc_listResistance};
			default {[_player, _contact, _trust] call EOT_fnc_listFencing};
		};
	};
	if (_answer != "GONE" && {[_player] call EOT_fnc_hasVisibleWeapon}) then {
		_rows pushBack ["ROB", "Take what he has", "", true];
	};
	[_contact get "name", _lines, _rows]
};

EOT_fnc_listFavours = {
	params ["_player", "_contact"];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _isBusy = (values EOT_jobs) findIf {
		(_x getOrDefault ["contact", ""]) == (_contact get "id") && {(_x get "holder") == _playerId} && {(_x get "state") == "TAKEN"}
	} >= 0;
	[["FAVOUR", "What can I do for you?", ["", "you have not finished"] select _isBusy, !_isBusy]]
};

EOT_fnc_listSmuggling = {
	params ["_player", "_contact", "_trust"];
	private _cash = ([_player] call EOT_fnc_pocketOf) get "cash";
	private _price = [_trust, _contact get "state"] call EOT_fnc_passagePrice;
	private _hasRadio = "ItemRadio" in assignedItems _player;
	private _rows = [
		["PASSAGE", "A boat off the island, tonight", format ["%1 euros", _price], _cash >= _price],
		["BARTER", "The same for your army radio", ["you have none", ""] select _hasRadio, _hasRadio && {_trust >= 1}],
		["ROUGH", "An identity card, quick work", "180 euros", _cash >= 180],
		["CLEAN", "An identity card, good work", ["not for strangers", "420 euros"] select (_trust >= 1), _trust >= 1 && {_cash >= 420}]
	];
	private _id = ([_player] call EOT_fnc_playerState) get "id";
	if (_id in (_contact get "favours")) then {
		_rows pushBack ["OWED", "Collect the passage you owe me", "one favour", true];
	};
	_rows + ([_player, _contact] call EOT_fnc_listFavours)
};

EOT_fnc_listResistance = {
	params ["_player", "_contact", "_trust"];
	private _rows = [_player, _contact] call EOT_fnc_listFavours;
	private _medicine = [_player] call EOT_fnc_findMedicine;
	_rows pushBack ["MEDICINE", "Hand over bandages for the wounded", ["you need 3", ""] select (count _medicine >= 3), count _medicine >= 3];
	_rows pushBack ["RADIO", "Hand over an army radio", "", "ItemRadio" in assignedItems _player];
	if (_trust >= 1) then {
		_rows pushBack ["RUMOUR", "What do you hear?", "", true];
	};
	private _id = ([_player] call EOT_fnc_playerState) get "id";
	private _helped = [_id, _contact] call EOT_fnc_helpedCell;
	private _pickup = EOT_ops get "pickup";
	private _ready = [_trust, _helped, _pickup get "state", _pickup get "cooldownUntil", time] call EOT_fnc_mayHandOver;
	private _hint = switch (true) do {
		case (!_helped): {"finish a favour or rescue this contact first"};
		case (_trust < 3): {"earn more trust first"};
		case (!_ready): {"allied pickup unavailable"};
		default {"choose a landing zone and signal with smoke"};
	};
	_rows pushBack ["HANDOVER", "Arrange an allied pickup", _hint, _ready];
	if (_trust >= 3) then {
		_rows pushBack ["INTRO", "Do you know somebody else?", "a letter", true];
	};
	_rows
};

// First aid kits of Arma, and bandages of ACE
EOT_fnc_findMedicine = {
	params ["_player"];
	(items _player) select {
		_x in ["FirstAidKit", "ACE_fieldDressing", "ACE_elasticBandage", "ACE_packingBandage", "ACE_quikclot"]
	}
};

EOT_fnc_useContact = {
	params ["_player", "_service", "_row"];
	private _contact = _service get "contact";
	private _hub = EOT_hubs get (_contact get "hub");
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	private _trust = [_contact, _player] call EOT_fnc_trustOf;
	private _pay = {
		params ["_price"];
		[_player, -_price] call EOT_fnc_changeCash;
		_contact set ["till", (_contact get "till") + _price];
	};
	switch (_row) do {
		case "PASSAGE": {
			[[_trust, _contact get "state"] call EOT_fnc_passagePrice] call _pay;
			[_contact] call EOT_fnc_openPassage;
		};
		case "BARTER": {
			[_player, "ItemRadio"] remoteExec ["unlinkItem", _player];
			[_contact] call EOT_fnc_openPassage;
		};
		case "ROUGH": {
			[180] call _pay;
			[_player, ["ID", name _player, "forged", "rough"] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
		case "CLEAN": {
			[420] call _pay;
			[_player, ["ID", name _player, "forged", "clean"] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
		};
		case "FAVOUR": {
			[_player, _contact, _hub] call EOT_fnc_askFavour;
		};
		case "MEDICINE": {
			{
				[_player, _x] remoteExec ["removeItem", _player];
			} forEach (([_player] call EOT_fnc_findMedicine) select [0, 3]);
			[_contact, _playerId, 1] call EOT_fnc_changeTrust;
		};
		case "RADIO": {
			[_player, "ItemRadio"] remoteExec ["unlinkItem", _player];
			[_contact, _playerId, 1] call EOT_fnc_changeTrust;
		};
		case "RUMOUR": {
			if !([_hub get "position", _contact get "name"] call EOT_fnc_tellNews) then {
				[_player, "He has nothing new."] call EOT_fnc_informPlayer;
			};
		};
		case "OWED": {
			_contact set ["favours", (_contact get "favours") - [_playerId]];
			[_contact] call EOT_fnc_openPassage;
		};
		case "HANDOVER": {
			[getPosATL (_contact get "person")] call EOT_fnc_offerPickup;
		};
		case "INTRO": {
			[_player, _contact] call EOT_fnc_writeLetter;
		};
		case "ROB": {
			[_player, _contact, _hub] call EOT_fnc_robContact;
		};
		default {
			[_player, _contact, _row] call EOT_fnc_useFence;
		};
	};
};

// A favour comes instead of money, and it is how the resistance gets to know somebody
EOT_fnc_askFavour = {
	params ["_player", "_contact", "_hub"];
	private _target = [_hub] call EOT_fnc_chooseJobTarget;
	if (count _target == 0) exitWith {};
	private _isResistance = (_contact get "kind") == "RESISTANCE";
	private _kind = "DELIVERY";
	if (_isResistance) then {
		_kind = selectRandom ["DELIVERY", "OFFICER"];
	};
	private _details = createHashMapFromArray [["contact", _contact get "id"]];
	if (_isResistance) then {
		_details set ["pay", 0];
	};
	private _job = [_hub, _target, _kind, _details] call EOT_fnc_addJob;
	[_player, _hub, _job get "id"] call EOT_fnc_takeJob;
};

EOT_fnc_writeLetter = {
	params ["_player", "_contact"];
	private _others = (values EOT_contacts) select {
		(_x get "id") != (_contact get "id") && {(_x get "state") != "BURNED"}
	};
	if (_others isEqualTo []) exitWith {};
	private _other = selectRandom _others;
	private _place = (EOT_hubs get (_other get "hub")) get "place";
	[_player, ["INTRO", format ["for %1, %2", _other get "name", _place], "legit", "", createHashMapFromArray [["contact", _other get "id"]]] call EOT_fnc_makePaper] call EOT_fnc_givePaper;
};

/* He has a gun under the table himself, and friends who talk. The police hears nothing of it, but nobody of
   this kind opens his door any more. */
EOT_fnc_robContact = {
	params ["_player", "_contact", "_hub"];
	private _playerId = ([_player] call EOT_fnc_playerState) get "id";
	[_player, _contact get "till"] call EOT_fnc_changeCash;
	_contact set ["till", 0];
	{
		if ((_x get "kind") == (_contact get "kind")) then {
			[_x, _playerId, -2] call EOT_fnc_changeTrust;
		};
	} forEach (values EOT_contacts);
	[_hub get "position", -1] call EOT_fnc_changeReputation;
	[_contact] call EOT_fnc_loseContact;
	private _person = _contact get "person";
	[_person] call EOT_fnc_removeService;
	_person enableAI "MOVE";
	if ((_contact get "kind") == "FENCE") then {
		[_contact, _player] spawn EOT_fnc_defendTill;
	};
	_person doMove ((getPosATL _person) getPos [200, _player getDir _person]);
};

// --- Passages off the island ---
/* A smuggler's boat waits at the shore for a short time, and sails with whoever
   is on board. Somebody who was sold out finds soldiers there. */
EOT_fnc_openPassage = {
	params ["_contact"];
	private _hub = EOT_hubs get (_contact get "hub");
	private _ports = [values EOT_ports, [], {(_x get "shore") distance2D (_hub get "position")}, "ASCEND"] call BIS_fnc_sortBy;
	if (_ports isEqualTo []) exitWith {};
	private _port = _ports # 0;
	// A little way along the shore from the ferry
	private _mooring = [(_port get "shore") getPos [250, (_port get "lane") + 90], 250] call EOT_fnc_findMooring;
	if (_mooring isEqualTo []) then {
		_mooring = [_port get "mooring", _port get "lane"];
	};
	_mooring params ["_position", "_lane"];
	private _wait = EOT_passageWait call EOT_fnc_randomBetween;
	EOT_passageCount = (missionNamespace getVariable ["EOT_passageCount", 0]) + 1;
	private _id = format ["PASSAGE%1", EOT_passageCount];
	EOT_passages pushBack createHashMapFromArray [
		["id", _id],
		["position", _position],
		["lane", _lane],
		["sailAt", time + _wait],
		["state", "WAITING"],
		["boat", objNull],
		["pilot", objNull]
	];
	(EOT_ops get "corridors") pushBack [_position, _lane];
	private _place = [_position] call EOT_fnc_describePlace;
	["SEA", _contact get "name", _place, format ["A boat waits at the shore %1. It sails in %2 minutes, heading %3, with whoever is on board.", _place, round (_wait / 60), [_lane] call EOT_fnc_compassName], "arranged", [_id, _position, "Boat for you"]] call EOT_fnc_addLead;

	if ((_contact get "state") == "COMPROMISED" && {(_contact get "kind") == "SMUGGLER"}) then {
		["LOCAL", objNull, format ["Our friend says that somebody wants to leave by boat %1. Be there.", _place], createHashMapFromArray [
			["isBase", true],
			["position", [_position] call EOT_fnc_quantizePosition],
			["onSent", {
				params ["_transmission"];
				["MISSED", _transmission get "position", 0, 200, 900] call EOT_fnc_raiseAlert;
			}]
		]] call EOT_fnc_transmit;
	};
};

EOT_fnc_updatePassages = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _passage = _x;
		private _position = _passage get "position";
		private _isNear = _players findIf {(_x distance2D _position) < 900} >= 0;
		private _boat = _passage get "boat";
		if (isNull _boat && _isNear && {(_passage get "state") == "WAITING"}) then {
			_boat = createVehicle [[EOT_vesselTypes] call EOT_fnc_pickClass, _position, [], 0, "NONE"];
			_boat setDir (_passage get "lane");
			private _pilot = [_position, 0] call EOT_fnc_createCivilian;
			_pilot moveInDriver _boat;
			(group _pilot) enableDynamicSimulation false;
			_passage set ["boat", _boat];
			_passage set ["pilot", _pilot];
		};
		private _isAboard = _players findIf {_x in _boat} >= 0;
		private _isMissing = _players findIf {!(_x in _boat) && {(_x distance2D _position) < 120}} >= 0;
		if ((_passage get "state") == "WAITING" && {[_passage get "sailAt", time, _isMissing] call EOT_fnc_shouldCastOff}) then {
			_passage set ["state", "GONE"];
			[_passage get "id"] call EOT_fnc_removeMark;
			private _pilot = _passage get "pilot";
			if (_isAboard && {alive _pilot}) then {
				_boat setFuel 1;
				_pilot enableAI "MOVE";
				_pilot doMove (_position getPos [6000, _passage get "lane"]);
			};
		};
	} forEach EOT_passages;
	EOT_passages = EOT_passages select {
		private _boat = _x get "boat";
		private _isOver = (_x get "state") == "GONE" && {_players findIf {_x in _boat || {(_x distance _boat) < 600}} < 0};
		if (_isOver) then {
			deleteVehicle (_x get "pilot");
			deleteVehicle _boat;
		};
		!_isOver
	};
};
