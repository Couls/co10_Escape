/* Time to go: the trail is cold, the search time is up, or the vehicle is in no state to go on. */
params ["_support"];

private _vehicle = _support get "vehicle";
private _contacts = (_support get "headquarters") get "contacts";
_contacts isEqualTo []
|| {time > (_support get "searchUntil")}
|| {damage _vehicle > 0.5}
|| {fuel _vehicle < 0.1}
|| {!canMove _vehicle}
