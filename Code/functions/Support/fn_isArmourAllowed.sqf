/* Armour stays away until the players can answer it or have had time to prepare. */
private _isGracePeriod = time < (missionNamespace getVariable ["DUO_armorGrace", 0]);
private _playerWithLauncher = (call A3E_fnc_GetPlayers) findIf {
	secondaryWeapon _x != ""
};
!_isGracePeriod || {_playerWithLauncher >= 0}
