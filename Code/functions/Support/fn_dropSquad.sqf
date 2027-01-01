/* Sends a squad out of an aircraft one by one, each on a parachute. */
params ["_aircraft", "_squad"];

{
	private _soldier = _x;
	if (alive _soldier && {objectParent _soldier == _aircraft}) then {
		unassignVehicle _soldier;
		moveOut _soldier;
		private _exitPosition = (getPosATL _aircraft) vectorAdd [0, 0, -10];
		private _parachute = createVehicle ["NonSteerable_Parachute_F", _exitPosition, [], 0, "FLY"];
		_parachute setPosATL _exitPosition;
		_soldier moveInDriver _parachute;
		sleep 0.5;
	};
} forEach units _squad;
(units _squad) allowGetIn false;
