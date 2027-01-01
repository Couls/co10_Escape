/* The two enemy sides are fighting each other here. Keeps one entry per battle. */
params ["_position"];

private _battleIndex = DUO_battles findIf {
	(_position distance2D (_x # 0)) < 150
};
if (_battleIndex < 0) then {
	DUO_battles pushBack [_position, time];
} else {
	(DUO_battles # _battleIndex) set [1, time];
};
