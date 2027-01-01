/* What a squad can do in a fight besides pinning and flanking: clear a house, or push forward in turns.
   fn_fight asks here first. The places come from what the squad has seen, never from the player himself.
   Ideas from LAMBS Danger, written anew for this mission. With LAMBS loaded the soldiers it would
   otherwise steer are lent to these tactics for as long as they last. Server only. */

// --- Rules without side effects ---
// "HOUSE", "BOUND" or "" to go on as usual. _roll is between 0 and 1
EOT_fnc_chooseAssault = {
	params ["_isInHouse", "_distance", "_strength", "_roll"];
	switch (true) do {
		case (_strength < EOT_assaultStrength): {""};
		case (_isInHouse): {
			["", "HOUSE"] select (_distance < EOT_houseRange && {_roll < EOT_houseChance})
		};
		case (_distance < (EOT_boundRange # 0) || {_distance > (EOT_boundRange # 1)}): {""};
		default {
			["", "BOUND"] select (_roll < EOT_boundChance)
		};
	}
};

// Two directions that are closer than about eight degrees
EOT_fnc_isSameDirection = {
	params ["_first", "_second"];
	cos (_first - _second) > 0.99
};

// Two or more men who have come to help count together with the squads that fight there already
EOT_fnc_combinedStrength = {
	params ["_ownCount", "_friendCount"];
	if (_ownCount < 2) exitWith {
		_ownCount
	};
	_ownCount + _friendCount
};

// A patrol car brings too few for an assault of its own, so it goes in when others keep the enemy busy
EOT_fnc_assaultStrengthOf = {
	params ["_group", "_onFoot", "_enemyPosition"];
	if ((_group getVariable ["EOT_postId", ""]) == "") exitWith {
		count _onFoot
	};
	private _sides = ([side _group] call DUO_fnc_findHeadquarters) get "sides";
	private _friendCount = 0;
	{
		if (_x != _group && {[_x] call EOT_fnc_isFighting} && {((leader _x) distance2D _enemyPosition) < EOT_sameFight}) then {
			_friendCount = _friendCount + count ([_x] call DUO_fnc_ableSoldiers);
		};
	} forEach ([_sides] call DUO_fnc_enemyGroups);
	[count _onFoot, _friendCount] call EOT_fnc_combinedStrength
};

/* Tries to start an assault and returns whether it did. Few squads may do so at once, or two players
   would be overrun from all sides. */
EOT_fnc_startAssault = {
	params ["_group", "_ableSoldiers", "_enemy", "_enemyPosition"];
	if (!EOT_isActive || {!(_enemy isKindOf "CAManBase")}) exitWith {
		false
	};
	private _onFoot = _ableSoldiers select {
		isNull objectParent _x && {!(_x getVariable ["EOT_isGunner", false])}
	};
	private _house = [_enemyPosition] call EOT_fnc_houseAt;
	private _distance = (leader _group) distance2D _enemyPosition;
	private _kind = [!isNull _house, _distance, [_group, _onFoot, _enemyPosition] call EOT_fnc_assaultStrengthOf, random 1] call EOT_fnc_chooseAssault;
	if (_kind == "" || {!(call EOT_fnc_takeAssaultToken)}) exitWith {
		false
	};

	// The rest of the squad pins them, and a small squad nearby may go round the side
	_group setVariable ["DUO_tactic", "FIX"];
	_group setVariable ["DUO_tacticTime", time];
	_group setVariable ["DUO_nextTactic", time + EOT_assaultTime + 8];
	if (_kind == "HOUSE") then {
		[_group, _onFoot, _house, true] spawn EOT_fnc_clearHouse;
	} else {
		[_group, _onFoot, _enemyPosition] spawn EOT_fnc_advanceInBounds;
	};
	true
};

EOT_fnc_takeAssaultToken = {
	private _capacity = round linearConversion [2, 10, call DUO_fnc_countPlayers, EOT_maxAssaults # 0, EOT_maxAssaults # 1, true];
	([missionNamespace getVariable ["EOT_assaultTokens", []], time, EOT_assaultTime, _capacity] call EOT_fnc_takeToken) params ["_isGranted", "_tokens"];
	EOT_assaultTokens = _tokens;
	_isGranted
};

/* A squad follows one tactic at a time. Every new one gets a number, and the script of an older one stops
   when it sees that its number is out of date. */
EOT_fnc_newTactic = {
	params ["_group"];
	_group setVariable ["EOT_tacticNumber", (_group getVariable ["EOT_tacticNumber", 0]) + 1];
	_group setVariable ["EOT_searchUntil", 0];
	_group setVariable ["EOT_standDownUntil", 0];
	// Patrols are registered before their soldiers exist, and others join later
	if (EOT_isActive) then {
		[_group] call EOT_fnc_watchNearMisses;
	};
	private _lent = (units _group) select {
		_x getVariable ["EOT_isLent", false]
	};
	if (_lent isNotEqualTo []) then {
		[_group, _lent] call DUO_fnc_restoreNormalBehaviour;
	};
};

// [tactic number, order number, when to give up], for EOT_fnc_isTacticOver
EOT_fnc_tacticTicket = {
	params ["_group", "_duration"];
	[_group getVariable ["EOT_tacticNumber", 0], _group getVariable ["A3E_orderNumber", 0], time + _duration]
};

EOT_fnc_isReplaced = {
	params ["_group", "_ticket"];
	isNull _group
	|| {(_group getVariable ["EOT_tacticNumber", 0]) != (_ticket # 0)}
	|| {(_group getVariable ["DUO_fallBackUntil", 0]) > 0}
};

EOT_fnc_isTacticOver = {
	params ["_group", "_ticket"];
	time > (_ticket # 2)
	|| {[_group, _ticket] call EOT_fnc_isReplaced}
	|| {(_group getVariable ["A3E_orderNumber", 0]) != (_ticket # 1)}
};

// --- Soldiers in a tactic ---
// LAMBS leaves soldiers with this flag alone, or they would dodge and take cover in the middle of a run
EOT_fnc_lendSoldiers = {
	params ["_soldiers", "_isLent"];
	{
		_x setVariable ["EOT_isLent", _isLent];
		_x setVariable ["lambs_danger_forceMove", _isLent];
	} forEach _soldiers;
};

// Runs without looking for targets, because Arma's soldiers stop for each one
EOT_fnc_runBlind = {
	params ["_soldiers"];
	[_soldiers, true] call EOT_fnc_lendSoldiers;
	{
		_x disableAI "AUTOCOMBAT";
		_x disableAI "TARGET";
		_x disableAI "AUTOTARGET";
		_x disableAI "SUPPRESSION";
		_x setCombatBehaviour "AWARE";
		_x setUnitCombatMode "BLUE";
		_x setUnitPos "UP";
		_x doWatch objNull;
	} forEach _soldiers;
};

// Still moves as told, and shoots at what he sees
EOT_fnc_moveReady = {
	params ["_soldiers", "_stance"];
	{
		_x enableAI "TARGET";
		_x enableAI "AUTOTARGET";
		_x enableAI "SUPPRESSION";
		_x setUnitCombatMode "RED";
		_x setUnitPos _stance;
	} forEach _soldiers;
};

EOT_fnc_endTactic = {
	params ["_group", "_soldiers"];
	[_group, _soldiers] call DUO_fnc_restoreNormalBehaviour;
	_group setCombatMode "RED";
	_group setVariable ["DUO_nextTactic", time + 3];
	// The squad holds where it is now, and does not walk back to where the fight began
	_group setVariable ["DUO_holding", false];
};

// --- Covering fire ---
// Nobody of the squad stands between a soldier and the place he would shoot at
EOT_fnc_isLineClear = {
	params ["_soldier", "_position"];
	private _range = _soldier distance2D _position;
	private _direction = _soldier getDir _position;
	((units group _soldier) findIf {
		private _distance = _soldier distance2D _x;
		alive _x && {_distance > 1} && {_distance < _range + 5} && {[_direction, _soldier getDir _x] call EOT_fnc_isSameDirection}
	}) < 0
};

EOT_fnc_coverWithFire = {
	params ["_soldiers", "_position"];
	private _aimPosition = AGLToASL (_position vectorAdd [0, 0, 0.8]);
	private _blocked = objNull;
	{
		_x doWatch _position;
		if ([_x, _position] call EOT_fnc_isLineClear) then {
			_x doSuppressiveFire _aimPosition;
		} else {
			_blocked = _x;
		};
	} forEach _soldiers;
	if (!isNull _blocked) then {
		[group _blocked, "CHECK_FIRE", "", _blocked] call EOT_fnc_callOut;
	};
};
