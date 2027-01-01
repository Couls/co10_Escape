/* Blocks negative scores for killing civilians, and scores below zero. */
params ["_unit", "_object", "_score"];

private _isPenalty = _score < 0;
private _isBlocked = _isPenalty && {side _object == civilian || {score _unit <= 0}};
!_isBlocked
