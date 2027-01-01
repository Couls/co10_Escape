/* Builds the communication centres, far from each other and from the prison. */
if (!isServer) exitWith {};

if (isNil "A3E_MinComCenterDistance") then {
	A3E_MinComCenterDistance = 2000;
};
private _centreCount = missionNamespace getVariable ["A3E_ComCenterCount", 4];
private _templates = missionNamespace getVariable ["A3E_ComCenterTemplates", ["a3e_fnc_BuildComCenter", "a3e_fnc_BuildComCenter2", "a3e_fnc_BuildComCenter3", "a3e_fnc_BuildComCenter4", "a3e_fnc_BuildComCenter5"]];

private _positions = [];
{
	_x params ["_position", "_direction"];
	private _isFarFromOthers = ((_positions + [A3E_StartPos]) findIf {(_position distance _x) < A3E_MinComCenterDistance}) < 0;
	if (count _positions < _centreCount && _isFarFromOthers) then {
		[[_position, _direction, a3e_arr_ComCenStaticWeapons, a3e_arr_ComCenParkedVehicles], _templates] call A3E_fnc_callRandomFunction;
		[format ["drn_CommunicationCenterMapMarker%1", count _positions], _position, "o_hq"] call A3E_fnc_createLocationMarker;
		[_position, 80, A3E_VAR_Side_Opfor, "COMCENTER"] call A3E_fnc_initLocationZone;
		A3E_Var_ClearedPositions pushBack _position;
		_positions pushBack _position;
	};
} forEach (a3e_communicationCenterMarkers call BIS_fnc_arrayShuffle);

missionNamespace setVariable ["a3e_var_Escape_communicationCenterPositions", _positions, true];
