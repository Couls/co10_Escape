/* The closest player this group has just seen, and where: [player or vehicle, position].
   Returns [objNull, []] if it has not. targetKnowledge keeps this honest. */
params ["_group", "_leader", "_ableSoldiers"];

private _closestTarget = objNull;
private _closestPosition = [];
private _closestDistance = 700;

private _freePlayers = (call A3E_fnc_GetPlayers) select {
	!captive _x
};
{
	private _target = vehicle _x;
	if ((_group knowsAbout _target) > 1.5) then {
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
		} forEach _ableSoldiers;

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
	};
} forEach _freePlayers;

[_closestTarget, _closestPosition]
