/* The contact that gets the next hunting group: the latest one that has fewer than three groups on it.
   A large team that splits up is therefore hunted in several places. */
params ["_contacts", "_hunters"];

private _contactsInNeed = _contacts select {
	private _contactId = _x get "id";
	private _groupsOnTrail = {
		(_x getVariable ["DUO_contact", -1]) == _contactId
	} count _hunters;
	_groupsOnTrail < 3
};
_contactsInNeed param [0, _contacts # 0]
