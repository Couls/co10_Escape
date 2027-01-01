// War-torn mode over a longer time: do the armies meet by themselves, close enough to notice, without blaming the players?
call compile preprocessFileLineNumbers "Tests\prepare_player.sqf";
// Without a lobby, Arma fills the other slots with soldiers who would start a war of their own
{
	if (!isPlayer _x) then {
		deleteVehicle _x;
	};
} forEach units group player;
DUO_test_deaths = [];
addMissionEventHandler ["EntityKilled", {
	params ["_victim", "_killer", "_instigator"];
	private _culprit = [_instigator, _killer] select (isNull _instigator);
	private _isEnemy = _victim isKindOf "CAManBase" && {(side group _victim) in DUO_enemySides};
	if (_isEnemy) then {
		DUO_test_deaths pushBack [side group _victim, side group _culprit, round (_victim distance2D player)];
	};
}];
DUO_test_reports = [];
DUO_test_reportContact = DUO_fnc_reportContact;
DUO_fnc_reportContact = {
	params ["_headquarters", "", "", "_source"];
	DUO_test_reports pushBack format ["%1 %2", (_headquarters get "sides") # 0, _source];
	_this call DUO_test_reportContact;
};
DUO_test_attacks = 0;
DUO_test_setTaskState = A3E_fnc_SetTaskState;
A3E_fnc_SetTaskState = {
	params ["", "_state"];
	if (_state == "ATTACK") then {
		DUO_test_attacks = DUO_test_attacks + 1;
	};
	_this call DUO_test_setTaskState;
};
player setPosATL [14900, 17100, 0];
setAccTime 4;
private _slowestFrameRate = diag_fps;
for "_period" from 1 to 6 do {
	private _periodEnd = time + 120;
	while {time < _periodEnd} do {
		sleep 2;
		_slowestFrameRate = _slowestFrameRate min diag_fps;
	};
	private _squadsNearby = DUO_enemySides apply {
		private _side = _x;
		{side _x == _side && {((leader _x) distance2D player) < 1500}} count allGroups
	};
	private _killedByRivals = DUO_test_deaths select {
		_x params ["_victimSide", "_culpritSide"];
		_culpritSide in DUO_enemySides && {_culpritSide != _victimSide}
	};
	private _distances = _killedByRivals apply {
		_x # 2
	};
	_distances sort true;
	private _alerts = DUO_headquarters apply {
		round (_x get "alert")
	};
	(format ["after %1 min: squads near %2, killed by the other army=%3 of %4, distances %5, battles=%6, attack marches=%7, alerts=%8 after reports %11, enemies=%9, lowest fps=%10", _period * 2, _squadsNearby, count _killedByRivals, count DUO_test_deaths, _distances, count DUO_battles, DUO_test_attacks, _alerts, call DUO_fnc_countNearbyEnemies, round _slowestFrameRate, DUO_test_reports]) call DUO_test_note;
	_slowestFrameRate = diag_fps;
};
setAccTime 1;
"scenario finished" call DUO_test_note;
