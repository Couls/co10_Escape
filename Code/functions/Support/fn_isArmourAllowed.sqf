/* Armour stays away until the players can answer it or have had time to prepare. */
// Escape Duo: on Altis armoured traffic is present from the start, as in co10.
if (EOT_isActive) exitWith {
	true
};
private _isGracePeriod = time < (missionNamespace getVariable ["DUO_armorGrace", 0]);
private _playerWithLauncher = (call A3E_fnc_GetPlayers) findIf {
	secondaryWeapon _x != ""
};
!_isGracePeriod || {_playerWithLauncher >= 0}
