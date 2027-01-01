/* One group's turn to think. Fights if it sees players, hunts if it was given a role,
   otherwise carries on with its patrol and keeps its eyes open. */
params ["_grp"];
private _fit = [_grp] call DUO_fnc_fit;
if (_fit isEqualTo []) exitWith {};
private _lead = leader _grp;
if !(_lead in _fit) then { _lead = _fit # 0; _grp selectLeader _lead };
if (isNil {_grp getVariable "DUO_strength"}) then { _grp setVariable ["DUO_strength", count _fit] };

if ((_grp getVariable ["DUO_fallBackUntil", 0]) > 0) exitWith {
	[_grp, _fit] call DUO_fnc_regroup;
};

// Who can this group see or has it seen seconds ago? targetKnowledge keeps this honest
private _enemy = objNull;
private _enemyPos = [];
private _nearest = 700;
{
	private _target = vehicle _x;
	if ((_grp knowsAbout _target) > 1.5) then {
		// The best-informed man speaks for the group: seen in the last 10 s, or shot at by them in the last 15
		private _know = [];
		{
			private _k = _x targetKnowledge _target;
			if (_know isEqualTo [] || {((_k # 2) max (_k # 3)) > ((_know # 2) max (_know # 3))}) then { _know = _k };
		} forEach _fit;
		if (((_know # 2) > 0 && {time - (_know # 2) < 10}) || {(_know # 3) > 0 && {time - (_know # 3) < 15}}) then {
			private _gap = _lead distance2D (_know # 6);
			if (_gap < _nearest) then { _nearest = _gap; _enemy = _target; _enemyPos = ASLToAGL (_know # 6) };
		};
	};
} forEach ((call A3E_fnc_GetPlayers) select {!captive _x});

if (!isNull _enemy) exitWith {
	DUO_lastFight = time;
	[_grp, _fit, _enemy, _enemyPos] call DUO_fnc_fight;
};

// Finding a dead friend raises the alarm
{
	_x params ["_body"];
	if (!isNull _body && {!(_body getVariable ["DUO_found", false])} && {_lead distance _body < 45}) then {
		private _seen = [_lead, "VIEW", _body] checkVisibility [eyePos _lead, (getPosASL _body) vectorAdd [0, 0, 0.4]];
		if (_seen > 0.25) then {
			_body setVariable ["DUO_found", true];
			_grp setBehaviour "AWARE";
			[_grp, getPosATL _body] spawn {
				params ["_grp", "_pos"];
				private _reporter = leader _grp;
				sleep DUO_radioDelay;
				if (alive _reporter) then { [_pos, 160, "BODY"] call DUO_fnc_report };
			};
		};
	};
} forEach DUO_bodies;

if ((_grp getVariable ["DUO_role", ""]) != "") then { [_grp, _fit] call DUO_fnc_hunt };
