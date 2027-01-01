/* A soldier has died. The body can give the players away. In the war-torn mode nobody wonders about a
   dead soldier, unless the players killed him outside a battle. */
params ["_victim", "_killer", "_instigator"];

private _side = side group _victim;
if (!(_victim isKindOf "CAManBase") || {!(_side in DUO_enemySides)}) exitWith {};

// With ACE a wound often kills later, and then only ACE still knows who caused it
private _culprit = _instigator;
if (isNull _culprit) then {
	_culprit = _victim getVariable ["ace_medical_lastDamageSource", _killer];
};
private _culpritSide = side group _culprit;
if (DUO_isWarTorn && {_culpritSide in DUO_enemySides - [_side]}) then {
	[getPosATL _victim] call DUO_fnc_noteBattle;
};
private _isWarCasualty = DUO_isWarTorn && {_culpritSide != A3E_VAR_Side_Blufor || {[_victim] call DUO_fnc_isBattleNearby}};
if (_isWarCasualty) exitWith {};

DUO_bodies pushBack [_victim, time, _side];
if (count DUO_bodies > 25) then {
	DUO_bodies deleteAt 0;
};
