/* A player made a noise. Groups in earshot react at once, but their headquarters only finds out if
   someone who heard it lives long enough to use the radio. */
params ["_noisePosition", "_hearingRange"];
if (!isServer || {isNil "DUO_enabled"} || {[_noisePosition] call DUO_fnc_isBattleNearby}) exitWith {};

{
	private _headquarters = _x;
	private _listeners = ([_headquarters get "sides"] call DUO_fnc_enemyGroups) select {
		((leader _x) distance _noisePosition) < _hearingRange
	};
	_listeners = [_listeners, [], {(leader _x) distance _noisePosition}, "ASCEND"] call BIS_fnc_sortBy;
	{
		private _listenerLeader = leader _x;
		if ((behaviour _listenerLeader) in ["CARELESS", "SAFE"]) then {
			_x setBehaviour "AWARE";
			_x setFormDir (_listenerLeader getDir _noisePosition);
			{
				_x doWatch _noisePosition;
			} forEach units _x;
		};
	} forEach _listeners;

	private _closestListener = _listeners param [0, grpNull];
	if (!isNull _closestListener && {time >= (_closestListener getVariable ["DUO_nextCall", 0])}) then {
		_closestListener setVariable ["DUO_nextCall", time + 20];
		[_headquarters, _closestListener, _noisePosition] spawn DUO_fnc_reportNoise;
	};
} forEach DUO_headquarters;
