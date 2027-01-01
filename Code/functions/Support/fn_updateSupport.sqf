/* Aircraft and vehicles that help the hunt. Everything that is out there gets its turn, and new
   support is called if the alert justifies it. */
{
	private _support = _x;
	[_support] call (_support get "update");
} forEach DUO_support;

DUO_support = DUO_support select {
	!(_x get "isFinished")
};

private _type = call DUO_fnc_chooseSupport;
if (_type != "") then {
	[_type] call DUO_fnc_callSupport;
};
call DUO_fnc_sendRoutineTraffic;
