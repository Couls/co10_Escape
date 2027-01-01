params[["_group",grpNull]];

if(isNull _group) exitwith {};

private _MinSpawnCircleDistance = 0;
private _MaxSpawnCircleDistance = missionNamespace getvariable ["A3E_MaxSpawnCircleDistance",1500];

private _movePos = [getpos (leader _group), 500,_MaxSpawnCircleDistance,"ROAD"] call A3E_fnc_GetRandomCirclePosition;

// Escape Duo: most drivers have something to do on the other side of the players, so that their roads are not empty
private _players = call A3E_fnc_GetPlayers;
if (_players isNotEqualTo [] && {random 1 < 0.65}) then {
	private _player = selectRandom _players;
	private _direction = ((leader _group) getDir _player) + random 50 - 25;
	private _roads = (_player getPos [500 + random 700, _direction]) nearRoads 200;
	_roads = _roads select {[_x] call EOT_fnc_isDrivable};
	if (_roads isNotEqualTo []) then {
		_movePos = getPosATL (selectRandom _roads);
	};
};

if(count(_movePos)==0) exitwith {
	[_group] spawn {
		sleep 10;
		[_this select 0] spawn A3E_fnc_CivilianCommuter;
	};
};

private _waypoint = [_group,_movePos,"MOVE","COLUMN","NORMAL","AWARE","[group this] spawn A3E_fnc_CivilianCommuter"] call A3E_FNC_Move;

if(!isNil("_waypoint")) then {
	_waypoint setWaypointTimeout [0, 10, 30];
};

[_group,"COMMUTE"] call a3e_fnc_SetTaskState;