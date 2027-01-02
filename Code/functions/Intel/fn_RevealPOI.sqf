/* Turns collected intel into places on the map. Each piece of intel reveals a different place. */
params ["_intelCount"];

if (EOT_isActive && {_intelCount > 0}) then {
	["Captured papers"] call EOT_fnc_revealWay;
};

private _unknownPlaces = (missionNamespace getVariable ["A3E_POIs", []]) select {
	_x params ["_marker", "_type", "_color", "_position", "_isHidden", "_isUnknown", "_accuracy", "_isInIntel"];
	_isInIntel && {_isHidden || _isUnknown}
};
_unknownPlaces = (_unknownPlaces call BIS_fnc_arrayShuffle) select [0, _intelCount];
if (_unknownPlaces isEqualTo []) exitWith {};

private _revealedTypes = _unknownPlaces apply {
	[_x # 0] call A3E_fnc_UpdateLocationMarker
};
private _message = format ["Intel about %1 locations has been added to the map.", count _revealedTypes];
if (count _revealedTypes == 1) then {
	private _descriptions = createHashMapFromArray [
		["o_hq", "the location of a communication center"],
		["o_service", "the location of a vehicle depot"],
		["hd_warning", "the location of wreckage of an allied vehicle"],
		["o_installation", "the location of an ammo depot"],
		["o_mortar", "the location of a mortar site"]
	];
	private _description = _descriptions getOrDefault [_revealedTypes # 0, "one point of interest on the map"];
	_message = format ["Intel revealed %1.", _description];
};
_message remoteExec ["systemChat", 0];
