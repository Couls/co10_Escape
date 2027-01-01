/* Whether anybody in this vehicle has just seen a player. */
params ["_lookouts", "_vehicle"];
if (_lookouts isEqualTo []) exitWith {false};

private _groups = [];
{
	_groups pushBackUnique group _x;
} forEach _lookouts;
private _groupWithContact = _groups findIf {
	([_x, _vehicle, units _x] call DUO_fnc_findKnownPlayer) params ["_player"];
	!isNull _player
};
_groupWithContact >= 0
