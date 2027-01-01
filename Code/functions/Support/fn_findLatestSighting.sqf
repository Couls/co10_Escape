/* The contact where somebody saw the players most recently, or an empty hash map if that is too long ago. */
params ["_headquarters"];

private _latestSighting = createHashMap;
private _latestTime = time - DUO_sightingLifetime;
{
	private _sightedAt = _x get "sightedAt";
	if (_sightedAt > _latestTime) then {
		_latestTime = _sightedAt;
		_latestSighting = _x;
	};
} forEach (_headquarters get "contacts");
_latestSighting
