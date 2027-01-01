/* What the enemy remembers, in three layers: witnesses (one person), posts (one garrison) and alerts
   (headquarters, after a report by radio). Plain values only, with limits. Server only, never broadcast. */

EOT_fnc_createMemory = {
	EOT_memory = createHashMapFromArray [
		["witnesses", createHashMap],
		["posts", createHashMap],
		["alerts", []],
		["vehicles", createHashMap],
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
		!(_isSameCase && {((_x get "position") distance2D _position) < 100})
	};
	_alerts pushBack _alert;
	if (count _alerts > EOT_maxAlerts) then {
		_alerts = [_alerts, [], {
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

// True when headquarters looks for somebody dressed like this, near this place
EOT_fnc_isLookWanted = {
	params ["_headquarters", "_look", "_position", "_currentTime"];
	_look isNotEqualTo [] && {
		(EOT_memory get "alerts") findIf {
			(_x get "headquarters") == _headquarters
			&& {(_x get "look") isEqualTo _look}
			&& {(_x get "expiresAt") > _currentTime}
			&& {((_x get "position") distance2D _position) < ([_x, _currentTime] call EOT_fnc_alertReach)}
		} >= 0
	}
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
