/* What the enemy remembers, in three layers: witnesses (one person), posts (one garrison) and alerts
   (headquarters, after a report by radio). Besides that, each district adapts to what is reported from it.
   Plain values only, with limits. Server only, never broadcast. */

EOT_fnc_createMemory = {
	EOT_memory = createHashMapFromArray [
		["witnesses", createHashMap],
		["posts", createHashMap],
		["alerts", []],
		["vehicles", createHashMap],
		["districtAdaptation", createHashMap],
		["revision", 0]
	];
};

// In the war-torn mode each army has its own headquarters, and neither learns what the other knows
EOT_fnc_headquartersOf = {
	params ["_side"];
	([_side] call DUO_fnc_findHeadquarters) get "id"
};

/* Adds an alert, or renews one of the same kind close by. When there are too many, the least important
   and then the oldest is forgotten. Returns the alert. */
EOT_fnc_addAlert = {
	params ["_kind", "_position", "_heading", "_radius", "_lifetime", "_currentTime", ["_details", createHashMap]];
	private _alerts = EOT_memory get "alerts";
	private _revision = (EOT_memory get "revision") + 1;
	EOT_memory set ["revision", _revision];

	private _alert = createHashMapFromArray [
		["id", _revision],
		["kind", _kind],
		["position", _position],
		["heading", _heading],
		["radius", _radius],
		["createdAt", _currentTime],
		["expiresAt", _currentTime + _lifetime],
		["look", []],
		["vehicleKey", ""],
		["headquarters", 0],
		["revision", _revision]
	];
	_alert merge [_details, true];

	_alerts = _alerts select {
		private _isSameCase = (_x get "kind") == _kind && {(_x get "headquarters") == (_alert get "headquarters")} && {(_x get "look") isEqualTo (_alert get "look")} && {(_x get "vehicleKey") == (_alert get "vehicleKey")};
		private _sameSource = (_alert getOrDefault ["isSpoof", false]) == (_x getOrDefault ["isSpoof", false]);
		!(_isSameCase && {_sameSource} && {((_x get "position") distance2D _position) < 100})
	};
	_alerts pushBack _alert;
	if (count _alerts > EOT_maxAlerts) then {
		_alerts = [_alerts, [], {
			if (_x getOrDefault ["isSpoof", false]) exitWith {
				(_x get "createdAt") - 1e6
			};
			(EOT_alertPriority getOrDefault [_x get "kind", 0]) * 1e6 + (_x get "createdAt")
		}, "DESCEND"] call BIS_fnc_sortBy;
		_alerts resize EOT_maxAlerts;
	};
	EOT_memory set ["alerts", _alerts];
	_alert
};

EOT_fnc_forgetOldMemories = {
	params ["_currentTime"];
	private _alerts = (EOT_memory get "alerts") select {
		(_x get "expiresAt") > _currentTime
	};
	EOT_memory set ["alerts", _alerts];
	private _vehicles = EOT_memory get "vehicles";
	{
		if ((_y get "expiresAt") <= _currentTime) then {
			_vehicles deleteAt _x;
		};
	} forEach +_vehicles;
	{
		private _cleared = _y get "cleared";
		{
			if (_y <= _currentTime) then {
				_cleared deleteAt _x;
			};
		} forEach +_cleared;
	} forEach (EOT_memory get "posts");
	private _districts = EOT_memory get "districtAdaptation";
	{
		private _record = _districts get _x;
		[_record, _currentTime] call EOT_fnc_fadeAdaptation;
		if ((values _record) findIf {(_x get "level") > 0} < 0) then {
			_districts deleteAt _x;
		};
	} forEach (keys _districts);
};

// --- How a district adapts ---
/* Eight categories, each with a level from 0 to 2, and none of them touches another:
     loudCiv      people who look harmless and then rob, threaten or beat others
     covertCiv    false papers and failed number checks
     covertMil    men knocked out, posts that don't answer, false radio calls that were found out
     loudMil      gunfights and robberies with body armour or a helmet, stolen vehicles
     fuel         trouble at fuel stations and with the power of their pumps
     underworld   bribes that were found out, and what is missing when somebody checks the books
     jailhouse    breakouts, guards knocked out at a jailhouse, stopped transports
     contactHeat  caught couriers and what leads to smugglers and the resistance */
EOT_fnc_createAdaptation = {
	createHashMapFromArray (EOT_adaptationCategories apply {
		[_x, createHashMapFromArray [["level", 0], ["lastAt", -1], ["expiresAt", -1]]]
	})
};

// Time lowers the levels one by one
EOT_fnc_fadeAdaptation = {
	params ["_record", "_currentTime"];
	{
		while {(_x get "level") > 0 && {_currentTime >= (_x get "expiresAt")}} do {
			_x set ["level", (_x get "level") - 1];
			_x set ["expiresAt", (_x get "expiresAt") + EOT_adaptationTime];
		};
	} forEach (values _record);
};

// Several people tell about one fight. That makes it last longer, and not worse
EOT_fnc_raiseCategory = {
	params ["_record", "_category", "_currentTime"];
	[_record, _currentTime] call EOT_fnc_fadeAdaptation;
	private _entry = _record get _category;
	private _isSameIncident = (_entry get "level") > 0 && {(_currentTime - (_entry get "lastAt")) < EOT_adaptationPause};
	if (!_isSameIncident) then {
		_entry set ["level", ((_entry get "level") + 1) min 2];
	};
	_entry set ["lastAt", _currentTime];
	_entry set ["expiresAt", _currentTime + EOT_adaptationTime];
};

// What a loud offence counts as follows from the armour that was reported. "" when nobody saw who it was
EOT_fnc_loudCategory = {
	params ["", ["_vest", ""], ["_helmet", ""]];
	if (_this isEqualTo []) exitWith {
		""
	};
	["loudMil", "loudCiv"] select ([_vest, _helmet] isEqualTo ["", ""])
};

// Each army learns for itself. Civilians tell the one of their own country
EOT_fnc_adaptationKey = {
	params ["_position", "_side"];
	format ["%1/%2", [_side] call EOT_fnc_headquartersOf, [_position] call EOT_fnc_districtName]
};

/* [category, transmission] call EOT_fnc_adaptDistrict, in onSent of the report. This is the only way to raise a
   level: a report that did not get through does nothing. The district is that of the place in the report,
   unless another place is given. */
EOT_fnc_adaptDistrict = {
	params ["_category", "_transmission", ["_place", []]];
	// Without a category the report does not tell what kind of people to look out for
	if ((_transmission get "status") != "SENT" || {_category == ""}) exitWith {};
	private _position = [_place, _transmission get "position"] select (_place isEqualTo []);
	private _key = [_position, _transmission get "side"] call EOT_fnc_adaptationKey;
	private _districts = EOT_memory get "districtAdaptation";
	if !(_key in _districts) then {
		_districts set [_key, call EOT_fnc_createAdaptation];
	};
	[_districts get _key, _category, time] call EOT_fnc_raiseCategory;
};

// One level less, and never less than none. The rest of the time until the next step stays as it was
EOT_fnc_lowerCategory = {
	params ["_record", "_category", "_currentTime"];
	[_record, _currentTime] call EOT_fnc_fadeAdaptation;
	private _entry = _record get _category;
	_entry set ["level", ((_entry get "level") - 1) max 0];
};

/* [position, side] call EOT_fnc_calmDistrict: nobody there knows any more what the man they look for wears.
   This concerns people only, so the other categories stay. */
EOT_fnc_calmDistrict = {
	params ["_position", "_side"];
	private _record = (EOT_memory get "districtAdaptation") getOrDefault [[_position, _side] call EOT_fnc_adaptationKey, createHashMap];
	if (count _record == 0) exitWith {};
	{
		[_record, _x, time] call EOT_fnc_lowerCategory;
	} forEach ["loudCiv", "loudMil", "covertCiv"];
};

// 0, 1 or 2
EOT_fnc_adaptationLevel = {
	params ["_category", "_position", ["_side", A3E_VAR_Side_Ind]];
	private _key = [_position, _side] call EOT_fnc_adaptationKey;
	private _record = (EOT_memory get "districtAdaptation") getOrDefault [_key, createHashMap];
	if (count _record == 0) exitWith {
		0
	};
	[_record, time] call EOT_fnc_fadeAdaptation;
	(_record get _category) get "level"
};

// A full map drops its oldest entry. _timeKey names the field that tells the age
EOT_fnc_limitMap = {
	params ["_map", "_maximum", "_timeKey"];
	while {count _map > _maximum} do {
		private _oldestKey = "";
		private _oldestTime = 1e9;
		{
			if ((_y get _timeKey) < _oldestTime) then {
				_oldestTime = _y get _timeKey;
				_oldestKey = _x;
			};
		} forEach _map;
		_map deleteAt _oldestKey;
	};
};

// Somebody saw a vehicle being used for an offence
EOT_fnc_rememberVehicle = {
	params ["_headquarters", "_vehicleKey", "_description", "_offence", "_position", "_heading", "_lifetime", "_currentTime"];
	private _vehicles = EOT_memory get "vehicles";
	_vehicles set [format ["%1/%2", _headquarters, _vehicleKey], createHashMapFromArray [
		["description", _description],
		["offence", _offence],
		["position", _position],
		["heading", _heading],
		["seenAt", _currentTime],
		["expiresAt", _currentTime + _lifetime]
	]];
	[_vehicles, EOT_maxVehicles, "seenAt"] call EOT_fnc_limitMap;
};

EOT_fnc_isVehicleWanted = {
	params ["_headquarters", "_vehicleKey", "_currentTime"];
	private _entry = (EOT_memory get "vehicles") getOrDefault [format ["%1/%2", _headquarters, _vehicleKey], createHashMap];
	(_entry getOrDefault ["expiresAt", -1]) > _currentTime
};

// What headquarters was told about somebody dressed like this, wherever that was
EOT_fnc_alertsAbout = {
	params ["_headquarters", "_look", "_currentTime"];
	if (_look isEqualTo []) exitWith {
		[]
	};
	(EOT_memory get "alerts") select {
		(_x get "headquarters") == _headquarters
		&& {(_x get "look") isEqualTo _look}
		&& {(_x get "expiresAt") > _currentTime}
	}
};

// True when headquarters looks for somebody dressed like this, near this place
EOT_fnc_isLookWanted = {
	params ["_headquarters", "_look", "_position", "_currentTime"];
	([_headquarters, _look, _currentTime] call EOT_fnc_alertsAbout) findIf {
		((_x get "position") distance2D _position) < ([_x, _currentTime] call EOT_fnc_alertReach)
	} >= 0
};

// How far from its place an alert still matters. A runner gets further with every second
EOT_fnc_alertReach = {
	params ["_alert", "_currentTime"];
	private _age = _currentTime - (_alert get "createdAt");
	switch (_alert get "kind") do {
		case "RUNNER": {
			EOT_runnerRadius params ["_start", "_growth", "_maximum"];
			(_start + _growth * _age) min _maximum
		};
		case "SIGHTING": {2000};
		default {_alert get "radius"};
	}
};

// A clean check counts for this person at this post, and nowhere else
EOT_fnc_clearAtPost = {
	params ["_postId", "_playerId", "_currentTime"];
	private _post = (EOT_memory get "posts") getOrDefault [_postId, createHashMapFromArray [["cleared", createHashMap], ["looks", []]], true];
	(_post get "cleared") set [_playerId, _currentTime + EOT_clearedTime];
};

EOT_fnc_isClearedAtPost = {
	params ["_postId", "_playerId", "_currentTime"];
	private _post = (EOT_memory get "posts") getOrDefault [_postId, createHashMap];
	private _cleared = _post getOrDefault ["cleared", createHashMap];
	(_cleared getOrDefault [_playerId, -1]) > _currentTime
};

// The guards of a post tell each other what somebody dangerous looks like
EOT_fnc_tellPost = {
	params ["_postId", "_look"];
	private _post = (EOT_memory get "posts") getOrDefault [_postId, createHashMapFromArray [["cleared", createHashMap], ["looks", []]], true];
	private _looks = _post get "looks";
	_looks pushBackUnique _look;
	if (count _looks > 10) then {
		_looks deleteAt 0;
	};
};

EOT_fnc_doesPostKnow = {
	params ["_postId", "_look"];
	private _post = (EOT_memory get "posts") getOrDefault [_postId, createHashMap];
	_look in (_post getOrDefault ["looks", []])
};
