/* Aircraft and vehicles that help the hunt. Everything that is out there gets its turn, and new
   support is called if the alert justifies it. */
{
	private _support = _x;
	[_support] call (_support get "update");
} forEach DUO_support;

DUO_support = DUO_support select {
	!(_x get "isFinished")
};

// With two armies, neither always goes first
private _headquartersCount = count DUO_headquarters;
private _firstIndex = floor random _headquartersCount;
for "_turn" from 1 to _headquartersCount do {
	private _headquarters = DUO_headquarters # ((_firstIndex + _turn) mod _headquartersCount);
	private _type = [_headquarters] call DUO_fnc_chooseSupport;
	if (_type != "") then {
		[_headquarters, _type] call DUO_fnc_callSupport;
	};
};
call DUO_fnc_sendRoutineTraffic;
