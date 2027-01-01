private["_group","_markername","_searchRange","_oncomplete","_destinationPos","_waypoint","_leader","_players"];
params["_group",["_markerName","noMarker"]];
// Escape Duo: the commander has this group
if ((_group getVariable ["DUO_role", ""]) != "" || {time < (_group getVariable ["DUO_fallBackUntil", 0])}) exitWith {};
if(!isserver) then {
	diag_log "Escape Warning: AI patrol script executed locally.";
};
_oncomplete = "";

if(_markerName == "noMarker") then {
	_markerName = _group getvariable ["a3e_homeMarker","noMarker"];
};


if((random 100)<=25) then {

	//Switch randomly to House Patrol
	private _houses = nearestObjects [leader _group, ["House", "Building"], 50];
	if(count(_houses) > 0) exitwith {
		[_group,_markerName] spawn A3E_fnc_PatrolBuildings;
	};
};


[_group,"PATROL"] call a3e_fnc_SetTaskState;

	private["_counter"];
	_counter = 0;
	
if(_markerName != "noMarker") then {
	_destinationPos = [_markerName] call a3e_fnc_RandomMarkerPos;
	while {surfaceIsWater [_destinationPos select 0, _destinationPos select 1]  && _counter<50} do {
		_destinationPos = [_markerName] call a3e_fnc_RandomMarkerPos;
		_counter = _counter + 1;
	};
	_oncomplete = format["if(isserver) then {[group this,""%1""] spawn a3e_fnc_Patrol;};",_markerName];
	
	_group setvariable ["a3e_homeMarker",_markerName,false];

} else {
	_leader = (leader _group);
	// Escape Duo: patrol around where the group started. Upstream centred every
	// patrol on a real player position, so enemies drifted towards you for no reason.
	_searchRange = 700;
	private _area = _group getVariable ["DUO_area", getPosATL _leader];
	_group setVariable ["DUO_area", _area];
	_destinationPos = _area getPos [_searchRange * sqrt (random 1), random 360];
	while {surfaceIsWater _destinationPos && _counter<50} do {
		_destinationPos = _area getPos [_searchRange * sqrt (random 1), random 360];
		_counter = _counter + 1;
	};
	_oncomplete = "if(isserver) then {[group this,nil] spawn a3e_fnc_Patrol;};";
};

_waypoint = [_group,_destinationPos,"MOVE","COLUMN","LIMITED","SAFE",_oncomplete] call a3e_fnc_move;
if(!isNil("_waypoint")) then {
	_waypoint setWaypointTimeout [0, 15, 30];
};