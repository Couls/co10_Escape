// Starts the escape and hides the player, so that only the test decides what happens.
waitUntil {!isNil "DUO_enabled" && {!isNull player}};
waitUntil {sleep 0.5; player getVariable ["A3E_PlayerInitializedServer", false]};
sleep 3;
A3E_EscapeHasStarted = true;
// The mission makes everybody visible half a second after the escape starts
sleep 2;
player allowDamage false;
player setCaptive true;
