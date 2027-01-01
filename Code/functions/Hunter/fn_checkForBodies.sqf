/* Finding a dead friend raises the alarm. */
params ["_group", "_leader"];

{
	_x params ["_body"];
	private _isNewAndClose = !isNull _body && {!(_body getVariable ["DUO_found", false])} && {_leader distance _body < 45};
	if (_isNewAndClose) then {
		private _bodyHeight = (getPosASL _body) vectorAdd [0, 0, 0.4];
		private _visibility = [_leader, "VIEW", _body] checkVisibility [eyePos _leader, _bodyHeight];
		if (_visibility > 0.25) then {
			_body setVariable ["DUO_found", true];
			_group setBehaviour "AWARE";

			[_leader, getPosATL _body] spawn {
				params ["_reporter", "_bodyPosition"];
				sleep DUO_radioDelay;
				if (alive _reporter) then {
					[_bodyPosition, 160, "BODY"] call DUO_fnc_reportContact;
				};
			};
		};
	};
} forEach DUO_bodies;
