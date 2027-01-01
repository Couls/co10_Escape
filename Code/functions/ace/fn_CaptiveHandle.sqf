params["_unit"];

while {_unit getVariable ["ACE_Revive_isUnconscious",false]} do {_unit setCaptive true; sleep 0.5;}; // Escape Duo: upstream looped without a pause and ate frame time
