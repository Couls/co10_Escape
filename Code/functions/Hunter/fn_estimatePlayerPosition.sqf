/* Where the enemy thinks the players are now: [centre, radius].
   The guess drifts along their last known heading and grows as the report ages. */
params ["_contact"];
private _age = time - (_contact get "time");
private _vel = _contact get "vel";
private _centre = (_contact get "pos") vectorAdd (_vel vectorMultiply (_age min 90));
private _growth = ((vectorMagnitude _vel) * 0.5) max 1.2;
private _radius = ((_contact get "err") + _age * _growth) min DUO_maxSearchRadius;
[[_centre # 0, _centre # 1, 0], _radius]
