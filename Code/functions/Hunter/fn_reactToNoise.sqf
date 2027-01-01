/* A player made a noise. Groups in earshot react at once, but the commander only finds out
   if someone who heard it lives long enough to use the radio. */
params ["_noisePosition", "_hearingRange"];
if (!isServer || {isNil "DUO_contacts"}) exitWith {};

private _listeners = (call DUO_fnc_enemyGroups) select {
	((leader _x) distance _noisePosition) < _hearingRange
};
if (_listeners isEqualTo []) exitWith {};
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

private _closestListener = _listeners # 0;
if (time < (_closestListener getVariable ["DUO_nextCall", 0])) exitWith {};
_closestListener setVariable ["DUO_nextCall", time + 20];

[_closestListener, _noisePosition] spawn {
	params ["_group", "_noisePosition"];
	private _reporter = leader _group;
	private _error = 20 + (_reporter distance _noisePosition) * DUO_hearingError;
	sleep DUO_radioDelay;

	private _canReport = !isNull _group && {alive _reporter} && {!(_reporter getVariable ["ACE_isUnconscious", false])};
	if (_canReport) then {
		private _guessedPosition = _noisePosition getPos [random _error, random 360];
		[_guessedPosition, _error, "SOUND"] call DUO_fnc_reportContact;
	};
};
