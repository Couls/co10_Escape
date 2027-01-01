/* The players have broken out. Everything that waits for the escape starts now. */
if (isNil "A3E_EscapeHasStarted") then {
	A3E_EscapeHasStarted = true;
	publicVariable "A3E_EscapeHasStarted";
	diag_log "Server: Escape has started.";
};
