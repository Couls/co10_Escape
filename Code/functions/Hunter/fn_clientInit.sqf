/* Runs on each player's machine: tells the server how far their shots carry.
   Loudness comes from the ammo and muzzle config, so RHS suppressors and
   subsonic rounds count without any list of class names. */
if (!hasInterface) exitWith {};
waitUntil {!isNull player};
DUO_noiseNext = 0;
waitUntil {sleep 0.5; !isNil "DUO_hearingFactor"};

DUO_fnc_onFired = {
	params ["_unit", "_weapon", "_muzzle", "", "_ammo", "", "_projectile"];
	private _cfg = configFile >> "CfgAmmo" >> _ammo;

	if (getNumber (_cfg >> "explosive") > 0.3) then {
		[_projectile] spawn {
			params ["_projectile"];
			private _pos = getPosATL _projectile;
			private _end = time + 30;
			while {!isNull _projectile && {time < _end}} do { _pos = getPosATL _projectile; sleep 0.1 };
			if (isNull _projectile) then { [_pos, 900] remoteExecCall ["DUO_fnc_heard", 2] };
		};
	};
	if (_weapon == "Throw" || {_weapon == "Put"} || {time < DUO_noiseNext}) exitWith {};
	DUO_noiseNext = time + 3;

	private _loud = getNumber (_cfg >> "audibleFire");
	private _can = (_unit weaponAccessories _muzzle) param [0, ""];
	if (_can != "") then {
		private _coef = getNumber (configFile >> "CfgWeapons" >> _can >> "ItemInfo" >> "AmmoCoef" >> "audibleFire");
		if (_coef > 0) then { _loud = _loud * _coef };
	};
	private _range = (_loud * DUO_hearingFactor) max 40 min 1400;
	[getPosATL _unit, _range] remoteExecCall ["DUO_fnc_heard", 2];
};
player addEventHandler ["FiredMan", {call DUO_fnc_onFired}];
player addEventHandler ["Respawn", {
	params ["_unit"];
	_unit removeAllEventHandlers "FiredMan";
	_unit addEventHandler ["FiredMan", {call DUO_fnc_onFired}];
}];
