// Only used when CBA is loaded. Names checked against ACE 3.21.4.
// Players go down and wait for a teammate, as in co10: they never die from wounds,
// do not run out of time and do not wake up by themselves. See functions/Down.
force force ace_medical_statemachine_fatalInjuriesPlayer = 2;       // never
force force ace_medical_statemachine_cardiacArrestTime = 3600;
force force ace_medical_statemachine_cardiacArrestBleedoutEnabled = false;
force force ace_medical_spontaneousWakeUpChance = 0;
// A small team has no spare medic, so nobody is locked out of treatment
force force ace_medical_treatment_medicEpinephrine = 0;
force force ace_medical_treatment_medicMorphine = 0;
force force ace_medical_treatment_medicIV = 0;
force force ace_medical_treatment_allowSelfIV = 1;
force force ace_medical_treatment_medicPAK = 0;
force force ace_medical_treatment_locationPAK = 0;
force force ace_medical_treatment_allowSelfPAK = 1;
force force ace_medical_treatment_medicSurgicalKit = 0;
force force ace_medical_treatment_locationSurgicalKit = 0;
force force ace_medical_treatment_allowSelfStitch = 1;
// Enemies drop dead or fight on: unconscious AI would linger and eat the unit budget
force force ace_medical_statemachine_AIUnconsciousness = false;
// Nobody runs out of breath, as without ACE
force force ace_advanced_fatigue_enabled = false;
// LAMBS, if loaded: sightings travel over the radio nets of Escape 2.0 and nowhere else
force force lambs_main_radioDisabled = true;
