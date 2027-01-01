/* Runs on each player's machine and tells the server how far their shots carry. */
if (!hasInterface) exitWith {};
waitUntil {!isNull player};
waitUntil {sleep 0.5; !isNil "DUO_maxHearingRange"};

DUO_nextShotReport = 0;

DUO_fnc_reportExplosion = {
	params ["_projectile"];
	private _lastPosition = getPosATL _projectile;
	private _giveUpAt = time + 30;

	while {!isNull _projectile && {time < _giveUpAt}} do {
		_lastPosition = getPosATL _projectile;
		sleep 0.1;
	};

	if (isNull _projectile) then {
		[_lastPosition, DUO_explosionHearingRange] remoteExecCall ["DUO_fnc_reactToNoise", 2];
	};
};

DUO_fnc_onFired = {
	params ["_shooter", "_weapon", "_muzzle", "", "_ammo", "", "_projectile"];

	private _isExplosive = (getNumber (configFile >> "CfgAmmo" >> _ammo >> "explosive")) > 0.3;
	if (_isExplosive) then {
		[_projectile] spawn DUO_fnc_reportExplosion;
	};

	private _isGunshot = !(_weapon in ["Throw", "Put"]);
	if (!_isGunshot || {time < DUO_nextShotReport}) exitWith {};
	DUO_nextShotReport = time + 3;

	private _muzzleDevice = (_shooter weaponAccessories _muzzle) param [0, ""];
	private _hearingRange = [_weapon, _ammo, _muzzleDevice] call DUO_fnc_hearingRange;
	[getPosATL _shooter, _hearingRange] remoteExecCall ["DUO_fnc_reactToNoise", 2];
};

player addEventHandler ["FiredMan", {call DUO_fnc_onFired}];
player addEventHandler ["Respawn", {
	params ["_newBody"];
	_newBody removeAllEventHandlers "FiredMan";
	_newBody addEventHandler ["FiredMan", {call DUO_fnc_onFired}];
}];
