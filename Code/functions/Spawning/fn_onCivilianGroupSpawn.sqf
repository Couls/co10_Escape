params ["_group"];

[_group] call A3E_fnc_TrackGroup_Add;
_group addEventHandler ["KnowsAboutChanged", {
	params ["_group", "_target", "_knowledge"];
	private _player = effectiveCommander _target;
	if (_knowledge >= 2.5 && {isPlayer _player}) then {
		[_group, _player] spawn A3E_fnc_reportWarCriminal;
	};
}];
