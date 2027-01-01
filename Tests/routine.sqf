// Flyovers and civilian cars, which come without any alert. The player stays hidden (captive) until
// the car is tested. Time runs faster.
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
A3E_EscapeHasStarted = true;
// The mission makes everybody visible half a second after the escape starts
sleep 2;
player allowDamage false;
player setCaptive true;
private _playerPosition = [[11000, 13000, 0], 0, 800, 5, 0, 0.3] call BIS_fnc_findSafePos;
_playerPosition = [_playerPosition # 0, _playerPosition # 1, 0];
player setPosATL _playerPosition;
setAccTime 4;

DUO_test_headquarters set ["contacts", []];
DUO_nextFlyover = 0;
DUO_nextCivilianCar = 0;
sleep 8;
(format ["routine: %1", DUO_support apply {format ["%1 (%2)", _x get "type", typeOf (_x get "vehicle")]}]) call DUO_test_note;
private _carIndex = DUO_support findIf {(_x get "type") == "CIVILIAN_CAR"};
if (_carIndex >= 0) then {
	private _carSupport = DUO_support # _carIndex;
	private _car = _carSupport get "vehicle";
	private _carSquad = _carSupport get "group";
	private _carStart = getPosATL _car;
	sleep 60;
	private _driven = round (_car distance2D _carStart);
	setAccTime 1;
	player setPosATL (_car getPos [40, getDir _car]);
	player setCaptive false;
	_carSquad reveal [player, 4];
	sleep 14;
	(format ["civilian car: %1 inside, drove %2 m, got out on seeing the player=%3", count units _carSquad, _driven, ({alive _x && {isNull objectParent _x}} count units _carSquad) > 0]) call DUO_test_note;
	player setCaptive true;
	player setPosATL _playerPosition;
	setAccTime 4;
};
private _flyoverFrom = time;
waitUntil {sleep 1; (DUO_support findIf {(_x get "type") == "FLYOVER"}) < 0 || {time - _flyoverFrom > 400}};
(format ["flyover gone=%1 after %2 s", (DUO_support findIf {(_x get "type") == "FLYOVER"}) < 0, round (time - _flyoverFrom)]) call DUO_test_note;
"scenario finished" call DUO_test_note;
