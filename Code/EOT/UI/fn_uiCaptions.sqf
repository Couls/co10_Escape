/* What guards say to a player, in an amber strip at the bottom centre. It has its own layer, so radio
   traffic never covers a challenge. */

// Server: [player, guard, text, is it shouted]
EOT_fnc_sayToPlayer = {
	params ["_player", "_guard", "_text", ["_isShouted", false]];
	private _name = [_guard] call EOT_fnc_guardName;
	[_player, "EOT_fnc_showCaption", [_name, _text, _isShouted]] call EOT_fnc_sendToPlayer;
	if (!isNull _guard) then {
		[_guard, true] remoteExec ["setRandomLip", _player];
		[_guard] spawn {
			params ["_guard"];
			sleep 2;
			[_guard, false] remoteExec ["setRandomLip", 0];
		};
	};
};

// Client
EOT_fnc_showCaption = {
	params ["_name", "_text", "_isShouted"];
	disableSerialization;
	if (_isShouted) then {
		call EOT_fnc_playShout;
	};
	private _display = ["EOT_GuardStrip"] call EOT_fnc_openStrip;
	if (isNull _display) exitWith {
		titleText [format ["%1: %2", _name, _text], "PLAIN DOWN", 0.3];
		systemChat format ["%1: %2", _name, _text];
	};
	(_display displayCtrl 7101) ctrlSetText toUpperANSI _name;
	(_display displayCtrl 7102) ctrlSetStructuredText parseText ([_text] call EOT_fnc_escapeMarkup);

	// A newer caption keeps the strip open
	private _number = (missionNamespace getVariable ["EOT_captionNumber", 0]) + 1;
	EOT_captionNumber = _number;
	sleep (3 + (count _text) / 20);
	if (EOT_captionNumber == _number) then {
		["EOT_GuardStrip"] call EOT_fnc_closeStrip;
	};
};

// A short sound that makes the player look up, at most every three seconds
EOT_fnc_playShout = {
	if (time < (missionNamespace getVariable ["EOT_nextShout", 0])) exitWith {};
	EOT_nextShout = time + 3;
	playSound ["FD_Start_F", true];
};
