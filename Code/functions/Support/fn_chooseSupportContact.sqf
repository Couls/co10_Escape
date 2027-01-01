/* The most recent contact that no other support is already working on. */
params ["_support"];

private _vehicle = _support get "vehicle";
private _otherSupport = DUO_support select {
	(_x get "vehicle") != _vehicle
};
private _takenContactIds = _otherSupport apply {
	_x get "contactId"
};
private _contacts = (_support get "headquarters") get "contacts";
private _contactsByTime = [_contacts, [], {_x get "time"}, "DESCEND"] call BIS_fnc_sortBy;
private _openContacts = _contactsByTime select {
	!((_x get "id") in _takenContactIds)
};
_openContacts param [0, _contactsByTime # 0]
