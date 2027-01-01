/* A squad has arrived on the ground. It starts hunting at once if the players' trail is still warm,
   and is a normal roaming squad otherwise. */
params ["_squad", "_role", "_contactId"];

private _survivors = (units _squad) select {
	alive _x
};
if (_survivors isEqualTo []) exitWith {};

_squad setVariable ["DUO_exempt", false];
_squad setVariable ["DUO_strength", count _survivors];
A3E_AmbientAIGroups pushBack _squad;

private _contacts = ([side _squad] call DUO_fnc_findHeadquarters) get "contacts";
private _contactIndex = _contacts findIf {(_x get "id") == _contactId};
if (_contactIndex < 0 && {_contacts isNotEqualTo []}) then {
	_contactIndex = 0;
};
if (_contactIndex >= 0) then {
	[_squad, _role, (_contacts # _contactIndex) get "id"] call DUO_fnc_assignRole;
} else {
	[_squad] call A3E_fnc_Patrol;
};
