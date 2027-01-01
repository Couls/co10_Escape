/* Civilians in cars who are stopped on the road. Who stands still in the road and looks at the driver asks
   him to stop, and who points a gun at him gives him no choice. He pulls over, steps on it or turns round,
   and shouts what he thinks of it. Who was threatened gets to a phone later on. Server only. */

EOT_driverLines = createHashMapFromArray [
	["PULL_OVER_THREAT", ["Don't shoot! I'm stopping, I'm stopping!", "All right, all right! Put that thing down!", "Please, I have children!"]],
	["PULL_OVER_REQUEST", ["What is it? Do you need help?", "Is the road closed, or what?", "Careful, my friend! I nearly hit you."]],
	["SPEED_UP_THREAT", ["Not my car! Get out of the way!", "Shoot if you dare! I'm not stopping!"]],
	["SPEED_UP_REQUEST", ["Out of the road, you fool!", "No time! Move!"]],
	["TURN_ROUND_THREAT", ["He has a gun! Back, back, back!", "Oh no. Not today. We turn round!"]],
	["TURN_ROUND_REQUEST", ["I don't like the look of this. I'm going back.", "Something is wrong up there. I'll take another road."]],
	["DRAGGED", ["Hey! Let go of me!", "Are you crazy? Help!", "My car! Somebody stop him!"]],
	["GET_OUT", ["Take it! Take the car, just let me go!", "I'm getting out! Don't shoot!", "Here, it's yours! Please!"]],
	["DRIVE_ON", ["I have to go. Good luck.", "That's enough. I'm off."]]
];

// --- Rules without side effects ---
/* THREAT, REQUEST or "". The place is seen from the car: metres to the side and ahead. The angle is how far
   the player would have to turn to look at the car. */
EOT_fnc_judgeStop = {
	params ["_aside", "_ahead", "_angle", "_isAiming", "_isStanding"];
	private _distance = sqrt (_aside * _aside + _ahead * _ahead);
	private _isInView = _ahead > 0 || {_distance < 12};
	if (_isAiming && {_isInView} && {_angle < 20} && {_distance < EOT_holdupDistance}) exitWith {
		"THREAT"
	};
	private _isInTheWay = abs _aside < 3.5 && {_ahead > 2} && {_ahead < EOT_stopDistance};
	if (_isStanding && {_isInTheWay} && {_angle < 60}) exitWith {
		"REQUEST"
	};
	""
};

// Chances to pull over, step on it and turn round. A gun close by leaves little choice, far away there is room
EOT_fnc_driverChances = {
	params ["_demand", "_distance", "_looksHarmless"];
	if (_demand == "THREAT") exitWith {
		[[0.35, 0.25, 0.4], [0.75, 0.2, 0.05]] select (_distance < 18)
	};
	[[0.4, 0.25, 0.35], [0.75, 0.1, 0.15]] select _looksHarmless
};

// --- Who wants something from whom ---
EOT_fnc_isAimingAt = {
	params ["_player", "_target"];
	private _angle = _player getRelDir _target;
	private _hasGunInHand = currentWeapon _player != "" && {currentWeapon _player in [primaryWeapon _player, handgunWeapon _player]} && {!weaponLowered _player};
	_hasGunInHand && {(_angle min (360 - _angle)) < 20}
};

EOT_fnc_demandOn = {
	params ["_player", "_car"];
	if (!isNull objectParent _player || {[_player] call EOT_fnc_isDown} || {(_player getVariable ["EOT_custody", ""]) != ""}) exitWith {
		""
	};
	(_car worldToModel (ASLToAGL getPosASL _player)) params ["_aside", "_ahead"];
	private _angle = _player getRelDir _car;
	private _isStanding = vectorMagnitude velocity _player < 1;
	private _demand = [_aside, _ahead, _angle min (360 - _angle), [_player, _car] call EOT_fnc_isAimingAt, _isStanding] call EOT_fnc_judgeStop;
	if (_demand != "" && {!([driver _car, _player] call EOT_fnc_hasSightline)}) then {
		_demand = "";
	};
	_demand
};

EOT_fnc_isStoppable = {
	params ["_car"];
	private _driver = driver _car;
	alive _driver
	&& {!isPlayer _driver}
	&& {side group _driver == civilian}
	&& {time > (_car getVariable ["EOT_nextStop", 0])}
	&& {(crew _car) findIf {isPlayer _x} < 0}
};

// --- His reaction ---
EOT_fnc_startStop = {
	params ["_player", "_car", "_demand"];
	// Cleared when he drives on. Until then he is not stopped a second time
	_car setVariable ["EOT_nextStop", 1e9];
	private _driver = driver _car;
	private _weights = [_demand, _player distance _car, [_player] call EOT_fnc_isDisguised] call EOT_fnc_driverChances;
	private _reaction = ["PULL_OVER", "SPEED_UP", "TURN_ROUND"] selectRandomWeighted _weights;
	{
		// He has made up his mind, and shots don't change it
		_x setVariable ["A3E_IsScared", true];
	} forEach crew _car;
	private _stop = createHashMapFromArray [
		["car", _car],
		["driver", _driver],
		["reaction", _reaction],
		["startedAt", time],
		["waitsUntil", -1],
		["look", [_player] call EOT_fnc_readLook],
		["description", [_player] call EOT_fnc_describePerson],
		["hasTalked", false]
	];
	EOT_stops pushBack _stop;
	[_driver, format ["%1_%2", _reaction, _demand]] call EOT_fnc_shoutFromCar;
	private _destination = [_car, _reaction] call EOT_fnc_chooseWayOut;
	[_driver, _reaction, _destination] remoteExec ["EOT_fnc_steerDriver", _driver];
	if (_reaction != "PULL_OVER" && {_demand == "THREAT"}) then {
		[_stop, false] spawn EOT_fnc_reportStop;
	};
};

EOT_fnc_shoutFromCar = {
	params ["_driver", "_situation"];
	private _text = selectRandom (EOT_driverLines get _situation);
	{
		if ((_x distance _driver) < 60) then {
			[_x, "EOT_fnc_showCaption", ["Driver", _text, true]] call EOT_fnc_sendToPlayer;
		};
	} forEach (call A3E_fnc_GetPlayers);
};

// The edge of the road, or a road further on in front of him or behind him
EOT_fnc_chooseWayOut = {
	params ["_car", "_reaction"];
	if (_reaction == "PULL_OVER") exitWith {
		_car modelToWorld [3.5, 14, 0]
	};
	private _direction = getDir _car;
	if (_reaction == "TURN_ROUND") then {
		_direction = _direction + 180;
	};
	private _ahead = _car getPos [400, _direction];
	private _road = [_ahead, 200] call EOT_fnc_findRoad;
	_road param [0, _ahead]
};

// Runs where the driver is local
EOT_fnc_steerDriver = {
	params ["_driver", "_order", ["_destination", [0, 0, 0]]];
	private _group = group _driver;
	private _car = vehicle _driver;
	switch (_order) do {
		case "HALT": {
			_car forceSpeed 0;
			doStop _driver;
			_car engineOn false;
		};
		case "RIDE": {
			for "_index" from (count waypoints _group - 1) to 1 step -1 do {
				deleteWaypoint [_group, _index];
			};
			_car forceSpeed -1;
			_car engineOn true;
			_group setBehaviour "CARELESS";
			_group setSpeedMode "NORMAL";
			_driver doMove _destination;
		};
		case "DRIVE_ON": {
			_car forceSpeed -1;
			_group setSpeedMode "NORMAL";
			_driver doFollow leader _group;
		};
		default {
			// The first one has to stay, because A3E_fnc_move always uses the second
			for "_index" from (count waypoints _group - 1) to 1 step -1 do {
				deleteWaypoint [_group, _index];
			};
			_group setBehaviour "CARELESS";
			_group setSpeedMode (["FULL", "LIMITED"] select (_order == "PULL_OVER"));
			_driver doMove _destination;
		};
	};
};

// --- Twice a second ---
EOT_fnc_updateStops = {
	private _players = call A3E_fnc_GetPlayers;
	{
		private _player = _x;
		if (isNull objectParent _player) then {
			{
				if ([_x] call EOT_fnc_isStoppable) then {
					private _demand = [_player, _x] call EOT_fnc_demandOn;
					// A gun works on a parked car too. Standing in the way only stops one that moves
					if (_demand == "THREAT" || {_demand == "REQUEST" && {abs speed _x > 5}}) then {
						[_player, _x, _demand] call EOT_fnc_startStop;
					};
				};
			} forEach (_player nearEntities ["Car", EOT_holdupDistance]);
		};
	} forEach _players;
	{
		[_x, _players] call EOT_fnc_updateStop;
	} forEach EOT_stops;
	EOT_stops = EOT_stops select {
		!(_x getOrDefault ["isOver", false])
	};
};

EOT_fnc_updateStop = {
	params ["_stop", "_players"];
	private _car = _stop get "car";
	private _driver = _stop get "driver";
	// Somebody has just dealt with him, between two rounds
	if (_stop getOrDefault ["isOver", false]) exitWith {};
	if (!alive _driver || {lifeState _driver == "INCAPACITATED"} || {!alive _car} || {driver _car != _driver}) exitWith {
		[_car] call EOT_fnc_removeService;
		_stop set ["isOver", true];
	};
	private _elapsed = time - (_stop get "startedAt");
	if ((_stop get "reaction") != "PULL_OVER") exitWith {
		if (_elapsed > 40) then {
			[_stop] call EOT_fnc_driveOn;
		};
	};
	if ((_stop get "waitsUntil") < 0) exitWith {
		if (_elapsed > 2 && {abs speed _car < 3 || {_elapsed > 7}}) then {
			[_driver, "HALT"] remoteExec ["EOT_fnc_steerDriver", _driver];
			_stop set ["waitsUntil", time + EOT_driverPatience];
			[_car, "DRIVER", "Driver", createHashMapFromArray [["stop", _stop]]] call EOT_fnc_addService;
		};
	};

	private _robber = _players findIf {
		(_x distance _car) < 25 && {([_x, _car] call EOT_fnc_demandOn) == "THREAT"}
	};
	if (_robber >= 0) exitWith {
		_stop set ["look", [_players # _robber] call EOT_fnc_readLook];
		_stop set ["description", [_players # _robber] call EOT_fnc_describePerson];
		[_stop, _players # _robber, "GET_OUT"] call EOT_fnc_giveUpCar;
	};
	private _isSomebodyTalking = _players findIf {(_x distance _car) < 6} >= 0 && {_elapsed < 4 * EOT_driverPatience};
	if (time > (_stop get "waitsUntil") && {!_isSomebodyTalking}) then {
		[_driver, "DRIVE_ON"] call EOT_fnc_shoutFromCar;
		[_stop] call EOT_fnc_driveOn;
	};
};

// Back to his errands
EOT_fnc_driveOn = {
	params ["_stop"];
	private _car = _stop get "car";
	private _driver = _stop get "driver";
	_stop set ["isOver", true];
	[_car] call EOT_fnc_removeService;
	_car setVariable ["EOT_nextStop", time + EOT_stopPause];
	{
		_x setVariable ["A3E_IsScared", false];
	} forEach crew _car;
	[_driver, "DRIVE_ON"] remoteExec ["EOT_fnc_steerDriver", _driver];
	[group _driver] spawn A3E_fnc_CivilianCommuter;
};

// Everybody out. The car is the robber's now, so it does not vanish together with its driver
EOT_fnc_giveUpCar = {
	params ["_stop", "_player", "_reason"];
	private _car = _stop get "car";
	private _driver = _stop get "driver";
	_stop set ["isOver", true];
	[_car] call EOT_fnc_removeService;
	[_driver, _reason] call EOT_fnc_shoutFromCar;
	(group _driver) setVariable ["A3E_groupVehicle", objNull];
	[_car, -1] remoteExec ["forceSpeed", _car];
	{
		[_x, _player] spawn EOT_fnc_fleeCar;
	} forEach ((crew _car) select {!isPlayer _x});
	[_stop, true] spawn EOT_fnc_reportStop;
};

// He stands there with raised hands while the gun points at him, and runs as soon as he dares
EOT_fnc_fleeCar = {
	params ["_civilian", "_player"];
	[_civilian] remoteExec ["unassignVehicle", _civilian];
	[[_civilian], false] remoteExec ["orderGetIn", _civilian];
	[_civilian, ["GetOut", objectParent _civilian]] remoteExec ["action", _civilian];
	private _giveUpAt = time + 4;
	waitUntil {
		sleep 0.5;
		isNull objectParent _civilian || {time > _giveUpAt}
	};
	if (!alive _civilian) exitWith {};
	if (!isNull objectParent _civilian) then {
		[_civilian] remoteExec ["moveOut", _civilian];
	};
	[_civilian, "AmovPercMstpSsurWnonDnon"] remoteExec ["switchMove", 0];
	_giveUpAt = time + 12;
	sleep 2;
	waitUntil {
		sleep 0.5;
		!alive _civilian || {lifeState _civilian == "INCAPACITATED"} || {time > _giveUpAt} || {!([_civilian] call EOT_fnc_isUnderControl)}
	};
	if (!alive _civilian || {lifeState _civilian == "INCAPACITATED"}) exitWith {};
	[_civilian, ""] remoteExec ["switchMove", 0];
	[_civilian, "RUN", _civilian getPos [300, _player getDir _civilian]] remoteExec ["EOT_fnc_steerDriver", _civilian];
	sleep 40;
	_civilian setVariable ["A3E_IsScared", false];
};

/* He tells what he saw when it happened: the place, the clothes, and his own car. Where anybody is by now
   he does not know. */
EOT_fnc_reportStop = {
	params ["_stop", "_isRobbed"];
	private _car = _stop get "car";
	private _position = getPosATL _car;
	private _place = [[_position] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
	private _text = format ["A driver saw somebody with a gun on the road %1. He describes %2.", _place, _stop get "description"];
	private _details = createHashMap;
	if (_isRobbed) then {
		private _vehicleKey = [_car] call EOT_fnc_vehicleKey;
		private _carDescription = [_car] call EOT_fnc_describeVehicle;
		_text = format ["A driver was robbed %1. They took his car: %2, plate %3. He describes %4.", _place, _carDescription, _vehicleKey, _stop get "description"];
		_details = createHashMapFromArray [["vehicleKey", _vehicleKey], ["description", _carDescription]];
	};
	[_stop get "driver", _position, _text, _stop get "look", _details] call EOT_fnc_phoneIn;
};

/* A civilian who has seen something gets to a phone after a while. Stopping him before that, or keeping a gun
   on him, keeps it quiet. Without a look he cannot say who it was. */
EOT_fnc_phoneIn = {
	params ["_caller", "_position", "_text", "_look", ["_details", createHashMap]];
	// His car is not removed before he has told what he saw
	(group _caller) setVariable ["EOT_callsUntil", time + (EOT_driverCallDelay # 1) + 60];
	sleep (EOT_driverCallDelay call EOT_fnc_randomBetween);
	private _canCall = alive _caller && {lifeState _caller != "INCAPACITATED"} && {!([_caller] call EOT_fnc_isUnderControl)};
	if (!_canCall) exitWith {};
	private _call = createHashMapFromArray [
		["position", [_position] call EOT_fnc_quantizePosition],
		["look", _look],
		["isBroken", {
			params ["_transmission"];
			[_transmission get "speaker"] call EOT_fnc_isUnderControl
		}],
		["onSent", {
			params ["_transmission"];
			[_transmission] call EOT_fnc_receivePhoneCall;
		}]
	];
	_call merge [_details, true];
	["LOCAL", _caller, _text, _call] call EOT_fnc_transmit;
};

EOT_fnc_receivePhoneCall = {
	params ["_transmission"];
	private _position = _transmission get "position";
	["SIGHTING", _position, 0, 150, EOT_lookLifetime call EOT_fnc_randomBetween, createHashMapFromArray [["look", _transmission get "look"]]] call EOT_fnc_raiseAlert;
	[(_transmission get "look") call EOT_fnc_loudCategory, _transmission] call EOT_fnc_adaptDistrict;
	if ("vehicleKey" in _transmission) then {
		private _headquarters = [A3E_VAR_Side_Ind] call EOT_fnc_headquartersOf;
		private _lifetime = EOT_vehicleLifetime call EOT_fnc_randomBetween;
		[_headquarters, _transmission get "vehicleKey", _transmission get "description", "robbed", _position, 0, _lifetime, time] call EOT_fnc_rememberVehicle;
		[_position, -1] call EOT_fnc_changeReputation;
	};
};

// --- Talking to him through the window ---
EOT_fnc_viewDriver = {
	params ["_player", "_service"];
	private _stop = _service get "stop";
	private _hasTalked = _stop get "hasTalked";
	private _ride = createHashMapFromArray [["kind", "HITCH"], ["car", _stop get "car"]];
	private _rows = [["ROAD", "What is on the road ahead?", ["", "he has told you"] select _hasTalked, !_hasTalked]];
	_rows append ([_player, _ride] call EOT_fnc_listRides);
	_rows pushBack ["DRAG", "Drag him out of the car", "", true];
	["Driver", ["Make it quick, I have to be somewhere."], _rows]
};

EOT_fnc_useDriver = {
	params ["_player", "_service", "_row"];
	private _stop = _service get "stop";
	private _position = getPosATL _player;
	switch (true) do {
		case (_row == "ROAD"): {
			_stop set ["hasTalked", true];
			if !([_position, "A driver"] call EOT_fnc_revealClosestPost || {[_position, "A driver"] call EOT_fnc_tellNews}) then {
				[_player, "Nothing that you don't know already."] call EOT_fnc_informPlayer;
			};
		};
		case (_row == "DRAG"): {
			[_player, "EOT_fnc_closeDrawer", []] call EOT_fnc_sendToPlayer;
			_stop set ["look", [_player] call EOT_fnc_readLook];
			_stop set ["description", [_player] call EOT_fnc_describePerson];
			// Now and then he is quicker
			if (random 1 < 0.25) exitWith {
				[_stop get "driver", "DRAGGED"] call EOT_fnc_shoutFromCar;
				[_stop] call EOT_fnc_driveOn;
				private _place = [[_position] call EOT_fnc_quantizePosition] call EOT_fnc_describePlace;
				private _text = format ["Somebody tried to drag a driver out of his car %1. He describes %2.", _place, _stop get "description"];
				[_stop get "driver", _position, _text, _stop get "look"] spawn EOT_fnc_phoneIn;
			};
			[_player, "PutDown"] remoteExec ["playActionNow", _player];
			[_stop, _player, "DRAGGED"] call EOT_fnc_giveUpCar;
		};
		default {
			_stop set ["isOver", true];
			[_stop get "car"] call EOT_fnc_removeService;
			[_player, ["HITCH", _stop get "car"] call EOT_fnc_newRide, _row select [5]] call EOT_fnc_boardRide;
		};
	};
};
