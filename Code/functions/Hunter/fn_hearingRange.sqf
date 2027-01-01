/* How far away, in metres, the enemy can hear a shot.
   Mods use different scales for "audibleFire" (RHS rifles are 6, base game rifles 35),
   so the power of the bullet sets a minimum loudness. */
params ["_weapon", "_ammo", ["_muzzleDevice", ""]];

private _ammoConfig = configFile >> "CfgAmmo" >> _ammo;
private _loudnessFromPower = ((getNumber (_ammoConfig >> "hit")) * DUO_loudnessPerHit) min DUO_maxLoudnessFromPower;
private _loudness = (getNumber (_ammoConfig >> "audibleFire")) max _loudnessFromPower;

// Weapons with a built-in suppressor, such as the AS Val, have no muzzle flash
private _isSuppressed = (getNumber (configFile >> "CfgWeapons" >> _weapon >> "fireLightIntensity")) < 0.05;

if (_muzzleDevice != "") then {
	private _deviceConfig = configFile >> "CfgWeapons" >> _muzzleDevice >> "ItemInfo" >> "AmmoCoef";
	// Flash hiders and muzzle brakes stay close to 1
	if (isNumber (_deviceConfig >> "audibleFire") && {(getNumber (_deviceConfig >> "audibleFire")) < 0.5}) then {
		_isSuppressed = true;
	};
};

if (_isSuppressed) then {
	_loudness = _loudness * DUO_suppressedLoudness;
};

(_loudness * DUO_hearingFactor) max DUO_minHearingRange min DUO_maxHearingRange
