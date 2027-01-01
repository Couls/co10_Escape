/* Destroyed, or flying without a living pilot. */
params ["_aircraft"];
!alive _aircraft || {!unitIsUAV _aircraft && {!alive driver _aircraft}}
