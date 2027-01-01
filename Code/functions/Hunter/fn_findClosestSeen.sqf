/* The closest of several targets that the observers have seen or come under fire from just now, and
   where: [target, position]. Returns [objNull, []] if there is none. targetKnowledge keeps this honest. */
params ["_targets", "_leader", "_observers"];

private _closestTarget = objNull;
private _closestPosition = [];
private _closestDistance = 700;
{
	private _target = _x;
	// The best-informed soldier speaks for the group
	private _latestKnowledge = [];
	private _latestKnowledgeTime = -1e9;
	{
		private _knowledge = _x targetKnowledge _target;
		private _knowledgeTime = (_knowledge # 2) max (_knowledge # 3);
		if (_latestKnowledge isEqualTo [] || {_knowledgeTime > _latestKnowledgeTime}) then {
			_latestKnowledge = _knowledge;
			_latestKnowledgeTime = _knowledgeTime;
		};
	} forEach _observers;

	_latestKnowledge params ["", "", "_lastSeen", "_lastThreatened", "", "", "_knownPosition"];
	private _wasJustSeen = _lastSeen > 0 && {(time - _lastSeen) < 10};
	private _hasJustFired = _lastThreatened > 0 && {(time - _lastThreatened) < 15};
	if (_wasJustSeen || {_hasJustFired}) then {
		private _distance = _leader distance2D _knownPosition;
		if (_distance < _closestDistance) then {
			_closestDistance = _distance;
			_closestTarget = _target;
			_closestPosition = ASLToAGL _knownPosition;
		};
	};
} forEach _targets;

[_closestTarget, _closestPosition]
