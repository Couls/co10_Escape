// Only used when CBA is loaded. Names checked against ACE 3.21.4.
// With two players there is no spare medic, so nobody is locked out of treatment
// and a downed player has a real chance to be saved or to wake up.
force force ace_medical_statemachine_fatalInjuriesPlayer = 1;       // only in cardiac arrest
force force ace_medical_statemachine_cardiacArrestTime = 480;
force force ace_medical_spontaneousWakeUpChance = 0.25;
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
