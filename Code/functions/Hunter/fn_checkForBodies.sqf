/* Finding a dead friend raises the alarm. */
params ["_group", "_leader"];

private _headquarters = [side _group] call DUO_fnc_findHeadquarters;
private _friendlySides = _headquarters get "sides";
{
	_x params ["_body", "_timeOfDeath", "_side"];
	private _isNewAndClose = !isNull _body
		&& {_side in _friendlySides}
		&& {!(_body getVariable ["DUO_found", false])}
		&& {_leader distance _body < 45};
	if (_isNewAndClose) then {
		private _bodyHeight = (getPosASL _body) vectorAdd [0, 0, 0.4];
		private _visibility = [_leader, "VIEW", _body] checkVisibility [eyePos _leader, _bodyHeight];
		if (_visibility > 0.25) then {
			_body setVariable ["DUO_found", true];
			_group setBehaviour "AWARE";

			[_headquarters, _leader, getPosATL _body] spawn {
				params ["_headquarters", "_reporter", "_bodyPosition"];
				sleep DUO_radioDelay;
				if (alive _reporter) then {
					[_headquarters, _bodyPosition, 160, "BODY"] call DUO_fnc_reportContact;
				};
			};
		};
	};
} forEach DUO_bodies;
