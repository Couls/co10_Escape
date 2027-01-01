/* Gives the player a "Revive" action that appears next to a teammate who is down. */
private _canRevive = "!(player getVariable ['AT_Revive_isUnconscious', false]) && {!isNull (call DUO_fnc_findDownedTeammate)}";
private _icon = "\a3\ui_f\data\IGUI\Cfg\holdactions\holdAction_revive_ca.paa";

[
	player,
	"Revive",
	_icon,
	_icon,
	_canRevive,
	_canRevive,
	{
		player playActionNow "MedicOther";
	},
	{},
	{
		call DUO_fnc_reviveTeammate;
	},
	{
		player playActionNow "MedicStop";
	},
	[],
	DUO_reviveTime,
	1000,
	false,
	false
] call BIS_fnc_holdActionAdd;
