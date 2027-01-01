/* A concealed place ahead of the players, along their last known heading. */
params ["_contact", "_searchCentre", "_searchRadius", "_fallbackHeading"];

private _velocity = _contact get "velocity";
private _playerHeading = _fallbackHeading;
if (vectorMagnitude _velocity > 0.5) then {
	_playerHeading = (_velocity # 0) atan2 (_velocity # 1);
};
private _distanceAhead = (_searchRadius * 0.6 + 250) min 550;
private _positionAhead = _searchCentre getPos [_distanceAhead, _playerHeading + selectRandom [-25, 0, 25]];
[_positionAhead, 90] call DUO_fnc_findCover
