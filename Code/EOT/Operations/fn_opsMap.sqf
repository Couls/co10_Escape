/* The map that the squad draws for itself. Shops, fuel stations and jailhouses are on it from the start,
   because every map of the island has them. Everything else comes onto it once somebody has heard of it or
   seen it: ways off the island, contacts, work, and the posts of the army. People are never on it. The
   markers are global, so who joins later sees them too. Server only. */

// --- Rule without side effects ---
// What was only heard of is orange and has a question mark
EOT_fnc_markLook = {
	params ["_kind", "_status", "_label"];
	private _type = EOT_markTypes getOrDefault [_kind, "mil_dot"];
	if (_status == "unconfirmed") exitWith {
		[_type, "ColorOrange", _label + "?"]
	};
	[_type, "ColorGreen", _label]
};

// --- Marks ---
EOT_fnc_markName = {
	params ["_id"];
	"EOT_mark_" + _id
};

EOT_fnc_setMark = {
	params ["_id", "_position", "_type", "_colour", "_text"];
	// The lobby can switch all markers off
	if (A3E_Param_RevealMarkers == 3) exitWith {};
	private _name = [_id] call EOT_fnc_markName;
	if (getMarkerType _name == "") then {
		createMarker [_name, _position];
	};
	// The last one is global and sends the whole marker, so the others can stay local
	_name setMarkerPosLocal _position;
	_name setMarkerTypeLocal _type;
	_name setMarkerColorLocal _colour;
	_name setMarkerSizeLocal [0.7, 0.7];
	_name setMarkerText _text;
};

EOT_fnc_removeMark = {
	params ["_id"];
	deleteMarker ([_id] call EOT_fnc_markName);
};

// --- From the start ---
EOT_fnc_markTowns = {
	{
		private _hasPumps = (_y get "pumps") isNotEqualTo [];
		private _position = _y get "position";
		if (_hasPumps) then {
			_position = getPosATL ((_y get "pumps") # 0);
		};
		private _label = switch (true) do {
			case (_y get "isStation"): {"Fuel"};
			case (_hasPumps): {"Shop, fuel"};
			default {"Shop"};
		};
		[_x, _position, "mil_dot", "ColorWhite", _label] call EOT_fnc_setMark;
	} forEach EOT_hubs;
	{
		[format ["JAIL%1", _forEachIndex], _x get "position", "mil_box", "ColorWhite", "Jailhouse"] call EOT_fnc_setMark;
	} forEach EOT_jails;
};

// --- Posts of the army ---
// Centres, depots, motor pools, mortars and roadblocks have a marker of co10 that waits to be shown. Wrecks are not posts
EOT_fnc_unknownPosts = {
	if (A3E_Param_RevealMarkers == 3) exitWith {
		[]
	};
	(missionNamespace getVariable ["A3E_POIs", []]) select {
		(_x # 5) && {(_x # 2) != "ColorGreen"}
	}
};

EOT_fnc_postLabel = {
	params ["_markerType"];
	EOT_postMarkers getOrDefault [_markerType, "post"]
};

EOT_fnc_revealPost = {
	params ["_post", "_source"];
	_post params ["_marker", "_markerType", "", "_position"];
	[_marker, true] call A3E_fnc_UpdateLocationMarker;
	if (_source != "") then {
		private _text = format ["%1: a %2 %3. It is on your map now.", _source, [_markerType] call EOT_fnc_postLabel, [_position] call EOT_fnc_describePlace];
		{
			[_x, _text] call EOT_fnc_informPlayer;
		} forEach (call A3E_fnc_GetPlayers);
	};
};

// Somebody has named a place, and there is a post that nobody has found yet
EOT_fnc_revealPostAt = {
	params ["_position", "_source"];
	private _index = (call EOT_fnc_unknownPosts) findIf {
		((_x # 3) distance2D _position) < 150
	};
	if (_index >= 0) then {
		[(call EOT_fnc_unknownPosts) # _index, _source] call EOT_fnc_revealPost;
	};
};

// A paper or a talkative soldier gives away the closest one. Returns false when all are known
EOT_fnc_revealClosestPost = {
	params ["_from", "_source"];
	private _posts = [call EOT_fnc_unknownPosts, [], {(_x # 3) distance2D _from}, "ASCEND"] call BIS_fnc_sortBy;
	if (_posts isEqualTo []) exitWith {
		false
	};
	[_posts # 0, _source] call EOT_fnc_revealPost;
	true
};

// --- Every five seconds ---
EOT_fnc_updateMap = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _post = _x;
		private _height = (AGLToASL (_post # 3)) vectorAdd [0, 0, 4];
		private _isSeen = _players findIf {
			private _distance = _x distance2D (_post # 3);
			_distance < 80 || {_distance < EOT_postSight && {([vehicle _x, "VIEW"] checkVisibility [eyePos _x, _height]) > 0.2}}
		} >= 0;
		if (_isSeen) then {
			[_post, ""] call EOT_fnc_revealPost;
		};
	} forEach (call EOT_fnc_unknownPosts);

	// Who has found a communications centre sees what its terminal is good for
	private _hasCentre = (missionNamespace getVariable ["A3E_POIs", []]) findIf {
		(_x # 1) == "o_hq" && {!(_x # 5)}
	} >= 0;
	if (_hasCentre && {!((EOT_ops get "pickup") getOrDefault ["isHeard", false])}) then {
		["Own eyes"] call EOT_fnc_revealPickup;
	};
};
