/* Where the enemy thinks the players are now: [centre, radius].
   The guess drifts along their last known heading and grows as the report ages. */
params ["_contact"];

private _age = time - (_contact get "time");
private _velocity = _contact get "velocity";
private _centre = (_contact get "position") vectorAdd (_velocity vectorMultiply (_age min 90));
private _growthPerSecond = ((vectorMagnitude _velocity) * 0.5) max 1.2;
private _radius = ((_contact get "error") + _age * _growthPerSecond) min DUO_maxSearchRadius;

[[_centre # 0, _centre # 1, 0], _radius]
