/* Sets the weather from the lobby settings. Each setting picks a level, and -1 picks one at random
   with the weights [level, weight, level, weight, ...]. */

private _chooseLevel = {
	params ["_setting", "_weights"];
	if (_setting == -1) then {
		_setting = selectRandomWeighted _weights;
	};
	_setting
};
// 0 to 10 tenths, with a little variation in between
private _randomAmount = {
	params ["_tenths"];
	if (_tenths <= 0) exitWith {0};
	if (_tenths >= 10) exitWith {1};
	private _middle = _tenths / 10;
	random [_middle - 0.05, _middle, _middle + 0.05]
};

private _cloudLevel = [A3E_Param_WeatherOvercast, [0, 100, 1, 400, 2, 800, 3, 1000, 4, 1000, 5, 700, 6, 600, 7, 400, 8, 300, 9, 200, 10, 100]] call _chooseLevel;
private _clouds = [_cloudLevel] call _randomAmount;
if (_cloudLevel == 5) then {
	// Rain needs at least half of the sky covered
	_clouds = random [0.5, 0.525, 0.55];
};
0 setOvercast _clouds;

private _fogLevel = [A3E_Param_WeatherFog, [0, 10000, 1, 500, 2, 400, 3, 300, 4, 200, 5, 100, 6, 90, 7, 80, 8, 70, 9, 60, 10, 50]] call _chooseLevel;
0 setFog ([_fogLevel] call _randomAmount);

// Wind level 0 leaves it to the game. The others: [speed along the main axis (min, mid, max), most on the other axis]
private _windSpeeds = [
	[],
	[[0, 0, 0], 0],
	[[0, 1, 2], 2],
	[[1, 2, 3], 3],
	[[2, 3, 4], 4],
	[[3, 4, 5], 5],
	[[4, 5, 6], 6],
	[[5, 6, 7], 7],
	[[6, 7, 8], 8],
	[[7, 8, 9], 9],
	[[8, 9, 10], 10],
	[[10, 15, 20], 20],
	[[20, 40, 60], 60],
	[[60, 80, 100], 100],
	[[100, 100, 100], 100]
];
private _windLevel = [A3E_Param_WeatherWind, [1, 100, 2, 4000, 3, 2000, 4, 1000, 5, 500, 6, 400, 7, 300, 8, 200, 9, 100, 10, 50]] call _chooseLevel;
if (_windLevel > 0) then {
	(_windSpeeds # _windLevel) params ["_mainSpeed", "_otherSpeed"];
	private _wind = [(random _mainSpeed) * (selectRandom [-1, 1]), (random _otherSpeed) * (selectRandom [-1, 1])];
	if (random 1 < 0.5) then {
		reverse _wind;
	};
	setWind [_wind # 0, _wind # 1, true];
};

// Rain level 0 leaves it to the game, and 1 means no rain
private _rainLevel = [A3E_Param_WeatherRain, [1, 40000, 2, 500, 3, 500, 4, 500, 5, 500, 6, 500, 7, 500, 8, 500, 9, 500, 10, 500, 11, 500]] call _chooseLevel;
if (_rainLevel > 0) then {
	0 setRain ([_rainLevel - 1] call _randomAmount);
};
if (_rainLevel == 1) then {
	// Without this the game starts rain by itself under heavy clouds
	999999 setRain 0;
};
forceWeatherChange;
