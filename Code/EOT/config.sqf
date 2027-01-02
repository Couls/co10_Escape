// Escape 2.0: every number that shapes its systems, in one place. Runs on every machine before anything else.

// Maps that Phase 1 supports. Everywhere else the mission plays as it did before
EOT_worlds = ["altis"];
// Logs whether an order came from the scroll wheel or a key. Anonymous, and off in public builds
EOT_traceInput = false;

// --- Clock ------------------------------------------------------------------------------
EOT_dayLength = 2700;                  // seconds from sunrise to sunset
EOT_nightLength = 900;

// --- Precision of what the enemy is told ------------------------------------------------
EOT_gridSize = 25;                     // metres
EOT_headingStep = 45;                  // degrees

// --- Orders to squads -------------------------------------------------------------------
EOT_searchOrders = 3;                  // squads Escape 2.0 may send out at once, next to those of the commander
EOT_searchOrderTime = 180;             // seconds until such a squad returns to its own orders

// --- Fighting ---------------------------------------------------------------------------
EOT_maxAssaults = [1, 3];              // squads that assault at once, for 2 and for 10 players
EOT_assaultStrength = 4;               // soldiers a squad needs for it
EOT_assaultTime = 75;                  // seconds until an assault is broken off
EOT_entryWait = 5;                     // seconds the first arrivals wait for stragglers at the door
EOT_houseRange = 150;                  // metres to a house that a squad clears...
EOT_houseChance = 0.7;                 // ...and the chance that it does, each time it decides
EOT_doorDistance = 4;                  // metres round a house that still count as inside
EOT_maxRooms = 12;
EOT_boundRange = [45, 220];            // metres to the enemy between which a squad pushes forward in turns
EOT_boundChance = 0.35;
EOT_boundLength = 28;                  // metres of one leg
EOT_boundLegs = 6;
EOT_searchChance = 0.6;                // chance that hunters search a house where they arrive
EOT_searchDistance = 35;               // metres
EOT_searchedTime = 600;                // seconds until the same house is searched again
EOT_coverDistance = 12;                // metres a soldier goes for cover when bullets come close
EOT_gunDistance = 60;                  // metres to an empty gun that somebody takes over

EOT_clickRange = [20, 7];              // metres at which the click of an empty gun is heard: in the open, and through a wall
EOT_rushTime = 7;                      // seconds that soldiers use to rush somebody whose gun is empty
EOT_clickCheckTime = 20;               // seconds that one of them goes to look where a click came from

// --- Memory -----------------------------------------------------------------------------
EOT_maxWitnesses = 256;
EOT_maxAlerts = 12;
EOT_maxVehicles = 64;
EOT_lookLifetime = [480, 720];         // seconds a wanted outfit is remembered
EOT_vehicleLifetime = [1200, 1800];    // seconds a wanted vehicle is remembered
EOT_runnerLifetime = 165;              // seconds of a runner alert
EOT_runnerRadius = [120, 1.75, 500];   // metres at first, metres more per second, metres at most
EOT_breakoutLifetime = 1200;           // seconds that a missing-prisoner check lasts
EOT_breakoutRadius = 1500;             // metres around the jailhouse in which guards check people
EOT_stampRange = 250;                  // metres from a player at which vehicles get the plate that the radio knows
EOT_plateTime = 10;                    // seconds that the card with a plate stays open
EOT_plateDistance = 18;                // metres at which a number plate can be read
// What a district learns from reports, each by itself. What they mean is in fn_memoryStore.sqf
EOT_adaptationCategories = ["loudCiv", "covertCiv", "covertMil", "loudMil", "fuel", "underworld", "jailhouse", "contactHeat"];
EOT_adaptationTime = 1200;             // seconds until a district calms down by one level
EOT_adaptationPause = 120;             // seconds within which reports of one category are about the same incident
// What it does with these lessons. See fn_opsDistrict.sqf
EOT_challengeDistances = [45, 60, 75]; // metres at which a guard stops somebody, by the level of loudCiv
EOT_standOffTime = 5;                  // seconds a careful guard waits before he comes closer
EOT_waryDistance = 60;                 // metres around a post, and later around every guard, in which everybody is checked
EOT_pumpGuardRange = 60;               // metres around the pumps that a guard of the station watches
EOT_shopGuards = 2;                    // soldiers in each squad at a shop or a station...
EOT_roadblockGuards = 3;               // ...and at a roadblock
EOT_roadblockSearch = 300;             // metres to look for a through road near each co10 candidate
EOT_roamingFps = 30;                   // below this server frame rate, refill the pools more slowly
EOT_roamingDelay = 15;                 // seconds between additions under load, after the first two groups
EOT_guardPadRadius = 2;                // metres of free ground that they stand on
EOT_unseenDistance = 100;              // metres to the closest player at which they may appear and disappear
EOT_lookoutPause = [150, 270];         // seconds between two calls about a stolen vehicle in such a district
EOT_stationCallPause = [150, 240];     // seconds between two calls about a station
// Which alerts are forgotten first when there are too many
EOT_alertPriority = createHashMapFromArray [["SIGHTING", 1], ["MISSED", 2], ["VEHICLE", 3], ["RUNNER", 4], ["BREAKOUT", 5]];

// --- Eyes of the guards -----------------------------------------------------------------
EOT_guardSight = 120;                  // metres at which guards look at people who seem harmless
EOT_hostileTime = 60;                  // seconds without being seen before somebody passes as harmless again
EOT_vestArmour = 5;                    // points of protection in the config from which a vest is body armour...
EOT_helmetArmour = 3;                  // ...and something on the head a helmet. Caps and most chest rigs have none
EOT_unseenTime = 5;                    // seconds without an enemy's eyes on him for a change of clothes to go unnoticed
EOT_calmAlert = 30;                    // points that the alert of headquarters falls then
EOT_prisonRadius = 15;                 // metres around the cell of the start that are still inside
EOT_challengeDistance = 45;            // metres at which a guard recognises a face
EOT_suspicionLimit = 60;
EOT_suspicionDecay = 4;                // points per second
EOT_doubleTake = [1.5, 2.5];           // seconds a witness stares before he speaks
EOT_clearedTime = 600;                 // seconds that a clean ID check counts at the same post

// --- Challenge and custody --------------------------------------------------------------
EOT_warningTime = 3;                   // seconds until the last warning...
EOT_refusalTime = 5;                   // ...and from there until standing still counts as refusing
EOT_reachDistance = 2;                 // metres from the side of a vehicle at which a guard can open its door
EOT_exitGrace = 5;                     // seconds to step out before the guard pulls the occupant out
EOT_approachPatience = 15;             // seconds until he reaches over from where he is, if something is in his way
EOT_changingTime = 4;                  // seconds to change clothes
EOT_arrestDistance = 3.5;              // metres
EOT_boltDistance = 12;                 // metres away from the spot of the challenge
EOT_answerPatience = 20;               // seconds a guard waits for an answer
EOT_answerPause = 3;                   // seconds he thinks about it
EOT_footEscortDistance = 150;          // metres to a jailhouse that are walked
EOT_escortReminder = 12;               // seconds without getting closer until the guard says so
EOT_escortPatience = 45;               // the same until the rest of the walk is skipped
EOT_departureTime = 12;                // seconds of driving before the cut to the jailhouse, if nobody is near
EOT_interceptDistance = 1000;          // metres within which a free teammate rules out the cut
EOT_arrivalDistance = 60;              // metres to the jailhouse at which the prisoner gets out and walks
EOT_breakdownTime = 90;                // seconds without moving until the vehicle counts as stopped
EOT_transportSpacing = 22;             // metres between vehicles in an armed escort
EOT_transportWreck = 0.9;              // hull damage that stops a prisoner transfer
EOT_transportInjury = 0.25;            // minimum vanilla injury for a survivor of a wreck
EOT_captureChance = 0.6;               // that guards want a player alive, decided each time he goes down
EOT_captureDistance = 150;             // metres from which a guard goes to somebody who is down
EOT_captureCalm = 15;                  // seconds without seeing another player before he goes
EOT_captureTime = 90;                  // seconds he has to get there
EOT_captureHope = 30;                  // seconds the mission waits for a guard when everybody is down
EOT_teammateDistance = 150;            // metres within which a free teammate counts as being there for a rescue
EOT_cuffNotches = 24;                  // notches of the game's circle. Each takes a second of unwatched work
EOT_cuffSettleTime = 0.7;              // seconds standing still before settling into the cuff pose
EOT_rescueNotches = 5;                 // notches a second in the chaos of a rescue
EOT_untieTime = 2;                     // seconds a teammate needs to cut them off...
EOT_untieDistance = 3;                 // ...and how near he has to be, in metres
EOT_separationTime = 90;               // seconds without a guard before custody ends
EOT_wakeUnderGuardTime = 30;           // seconds until a prisoner who was knocked out wakes up
EOT_wakeGuardDistance = 40;            // metres
EOT_wakeSettleTime = 1.1;              // seconds of calm before the camera turns

// --- Radio ------------------------------------------------------------------------------
EOT_transmitTime = 8;                  // seconds to finish a transmission
EOT_sightlineGrace = 3;                // seconds a reporter may lose sight of his target
EOT_maxTransmitting = 24;
EOT_maxWaiting = 24;
EOT_radioLogSize = 40;
EOT_localRange = 3500;                 // metres
EOT_uplinkRange = 12000;
EOT_blindRadius = 1500;                // metres around a destroyed mast without any uplink
EOT_shiftWarning = 20;                 // seconds between the warning and the new channel
EOT_shiftCooldown = 600;               // seconds between two changes of one net
EOT_checkInDelay = [90, 120];          // seconds until silence at a post is noticed
EOT_speakerGuardRange = 12;            // metres
EOT_speakerTeamRange = 10;
EOT_squelchVolume = 0.12;
EOT_radioCoverRange = 30;              // metres that somebody goes to speak out of sight
EOT_radioCoverTime = 12;               // seconds he has to get there
// Calls between the squads in a fight
EOT_callTime = 2;                      // seconds to shout one
EOT_callPause = 5;                     // seconds between two calls of one squad
EOT_callRepeatTime = 30;               // seconds until a squad repeats the same call
EOT_callRepeatTimeMany = 15;           // the same for what one of several enemies does
EOT_callSightAge = 3;                  // seconds a visual observation can describe a current action
EOT_callMemory = 30;                   // seconds during which a squad counts an enemy it has seen
EOT_callSightDistance = 200;           // metres at which a soldier in a fight makes out what is thrown
EOT_messageLifetime = 90;              // seconds until a report that waits behind others is left to the radio log
EOT_callLifetime = 8;                  // seconds until such a call is too old to be shown
EOT_callsBeforeReport = 2;             // calls shown one after the other until a report that waits has its turn
// What others make of them
EOT_callError = [25, 0.15, 120];       // metres by which the place may be wrong: at least, more per metre, at most
EOT_callHearPause = 15;                // seconds in which further calls about the same fight change nothing
EOT_callAlert = 35;                    // alert of headquarters after a call, if it was lower. Sends two squads
EOT_sameFight = 400;                   // metres around a place that belong to the same fight
EOT_fightTime = 90;                    // seconds after its last decision that a squad still counts as fighting
// The places whose silence is noticed
EOT_postNames = createHashMapFromArray [
	["COMCENTER", "communications centre"], ["AMMODEPOT", "depot"], ["MOTORPOOL", "motor pool"], ["MORTAR", "mortar site"],
	["ROADBLOCK", "roadblock"], ["GUARD", "guards at the shops"], ["AIRFIELD", "airfield"], ["AIRSTRIP", "airstrip"], ["HARBOUR", "harbour"], ["JAILHOUSE", "jailhouse"]
];

// --- Operations -------------------------------------------------------------------------
EOT_aircraftTypes = ["C_Heli_Light_01_civil_F", "I_Heli_light_03_unarmed_F", "I_Heli_Transport_02_F", "O_Heli_Light_02_unarmed_F"];
EOT_boatTypes = ["C_Boat_Civil_01_F", "C_Rubberboat"];
EOT_vesselTypes = ["C_Boat_Transport_02_F", "C_Boat_Civil_01_F"];
EOT_fuelShare = [0.25, 0.45];
EOT_airfieldSpacing = 3000;            // metres between the two airfields, and to the prison
EOT_harbourSpacing = 4000;
EOT_harbourDepth = -2.1;               // metres
EOT_seaLaneLength = 1500;
EOT_airCorridor = [40, 2500];          // metres above ground, metres beyond the coast
EOT_seaCorridor = 1500;                // metres beyond the coast
EOT_corridorHalfWidth = 60;            // degrees
EOT_sailingWindow = [2700, 3600];      // seconds until a sailing
EOT_pickupHold = 25;                   // seconds at the console or radio
EOT_pickupDelay = [180, 360];
EOT_pickupCooldown = [180, 300];
EOT_relayRange = 6000;                 // metres to a working mast for calling from a vehicle or backpack radio
EOT_postSight = 300;                   // metres from which a post is recognised and put on the map
EOT_noteChances = [0.12, 0.5];         // share of soldiers, and of officers, with a note about a place
EOT_markTypes = createHashMapFromArray [["AIR", "c_air"], ["SEA", "c_ship"], ["FERRY", "c_ship"], ["CONTACT", "mil_dot"], ["TOWN", "mil_objective"]];
EOT_postMarkers = createHashMapFromArray [
	["o_hq", "communications centre"], ["o_service", "motor pool"], ["o_installation", "depot"], ["o_mortar", "mortar site"], ["hd_warning", "roadblock"]
];
EOT_boardingTime = 60;                 // seconds the pickup waits for others close by
EOT_laundryCount = 24;
EOT_civilianUniforms = [
	"U_C_Poloshirt_blue", "U_C_Poloshirt_burgundy", "U_C_Poloshirt_stripped", "U_C_Poloshirt_tricolour",
	"U_C_Poloshirt_salmon", "U_C_Poloshirt_redwhite", "U_C_Poor_1", "U_C_WorkerCoveralls", "U_C_HunterBody_grn"
];

// --- Dealing with people and things -------------------------------------------------------
EOT_serviceReach = 4.5;                // metres
EOT_taskOfferTime = 30;                // seconds that a hold action is offered
EOT_taskLeash = 2.5;                   // metres somebody may move while he is busy

// --- Places that wake when somebody is near ------------------------------------------------
EOT_districtSize = 3000;               // metres
EOT_propRange = [350, 500];            // metres at which things appear, and disappear again
EOT_peopleRange = [600, 850];          // the same for people
EOT_activeHubs = [8, 10];              // places awake at once: no new ones beyond the first number, never more than the second
EOT_largeHubArea = 20000;              // square metres of a village marker from which on a town counts as large
EOT_closedTime = [900, 1800];          // seconds that a shop stays shut after a robbery
EOT_restockTime = 1200;                // seconds without players until a place has filled up again

// --- Stopping cars -------------------------------------------------------------------------
EOT_stopDistance = 30;                 // metres at which a driver reacts to somebody who stands in the road
EOT_holdupDistance = 45;               // the same for a gun that points at him
EOT_driverPatience = 20;               // seconds he waits at the roadside
EOT_stopPause = 90;                    // seconds until the same car can be stopped again
EOT_driverCallDelay = [20, 50];        // seconds until he gets to a phone

// --- Rides -----------------------------------------------------------------------------------
EOT_taxiTypes = ["C_Hatchback_01_F"];
EOT_taxiColour = "#(rgb,8,8,3)color(0.85,0.62,0.03,1)";
EOT_busTypes = ["C_Van_01_transport_F"];
EOT_busTypesLaws = ["C_Van_02_transport_F"];
EOT_busStopTypes = ["Land_BusStop_02_shelter_F"];
EOT_ridePrices = createHashMapFromArray [["HITCH", [3, 3]], ["TAXI", [10, 8]], ["BUS", [4, 1]]]; // euros, and euros a kilometre
EOT_destinationCounts = createHashMapFromArray [["HITCH", 4], ["TAXI", 12]];
EOT_busStops = 6;                      // towns ahead that the bus goes to
EOT_busInterval = 420;                 // seconds between two buses at a stop
EOT_taxiPause = 240;                   // seconds until the same payphone gets another taxi
EOT_rideShortest = 700;                // metres to the closest destination on offer
EOT_rideWait = 60;                     // seconds a taxi or a bus waits
EOT_companionWait = 20;                // seconds for friends to get in, after somebody has paid
EOT_rideUnloadTime = 25;               // seconds to get out
EOT_rideStopRange = 30;                // metres from the goal
EOT_rideStuckTime = 20;                // seconds without getting any further
EOT_rideGiveUpTime = 300;              // seconds until a taxi or a bus that does not find its way goes home
EOT_driverTellsShare = 0.5;            // share of the drivers who report somebody the army looks for

// --- Cars on the road a player is on. Also used on maps without Escape 2.0 ---------------------
EOT_passShare = 0.34;                  // share of the civilian cars that is kept for it
EOT_passInterval = [100, 160];         // seconds between two cars for a player and whoever is with him
EOT_passGroup = 300;                   // metres within which players share their cars
EOT_passRoadReach = 200;               // metres to the road. Further off, no car is sent
EOT_passOnRoad = 50;                   // beyond this the cars come less often
EOT_passWild = 1500;                   // metres to the closest village. Beyond this they come half as often
EOT_passRetry = 20;                    // seconds until the next try when no car could be sent
EOT_passSpacing = 250;                 // metres around a player in which one such car is enough
EOT_passQuiet = 45;                    // seconds after a fight close by without new cars
EOT_passStart = [450, 1200];           // metres along the road where a car may appear out of sight
EOT_passOpen = 900;                    // metres from every player at which it may also appear in plain sight
EOT_passBeyond = 900;                  // metres along the road that it goes on past the player
EOT_passLeg = 120;                     // metres between two points that the driver has to pass
EOT_passSpeeds = [70, 45, 30, 10];     // km/h on a road, on a track, near people, and behind somebody in the way
EOT_passGiveUp = 60;                   // seconds without getting any further
EOT_passVanish = [500, 1200];          // metres at which a car that has passed is removed: unseen, and in any case
EOT_wayTooFar = 1000;                  // metres between the players and the way of another car that is of no use
EOT_truckRoadWidth = 6;                // metres of road that trucks and vans need

// --- Brawls ------------------------------------------------------------------------------------
EOT_punchMissShare = 0.3;              // with bare hands and seen coming
EOT_civilianSleep = [120, 200];        // seconds

// --- Placing things ------------------------------------------------------------------------
EOT_padSlope = [0.982, 0.966];         // cosine of the steepest ground: 10.9 degrees, and 15 on the second try
EOT_padHeight = [0.25, 0.45];          // metres of difference in height under it
EOT_padShoulder = 1;                   // metres to keep free beside a road
EOT_padStand = 0.7;                    // metres of free ground around somebody who uses it

// --- Power and fuel ------------------------------------------------------------------------
EOT_batteryTime = 180;                 // seconds that phones and terminals go on without the generator
EOT_batteryCharge = 0.2;               // share of a second charged for each second with power
EOT_generatorFuel = [1800, 2700];      // seconds that a full generator runs
EOT_generatorLitres = 20;              // litres that fill it
EOT_stationReach = 250;                // metres within which a fuel station belongs to a town
EOT_stationTank = [600, 1500];         // litres
EOT_fuelPrice = 2;                     // euros a litre
EOT_pumpTime = 0.3;                    // seconds a litre
EOT_handPumpFactor = 3;                // times as long without power, and for siphoning
EOT_pumpVehicleReach = 9;              // metres from the player to the vehicle
EOT_canLitres = 20;
EOT_canItem = "ButaneCanister";        // magazine that is a fuel can in the inventory. Its rounds are the fuel
EOT_canObject = "Land_CanisterFuel_F"; // and what stands on the ground
EOT_canReach = 6;                      // metres from the player to a can on the ground
EOT_lockNoise = 80;                    // metres at which soldiers hear a pump being forced
EOT_pumpTypes = ["Land_fs_feed_F", "Land_FuelStation_Feed_F", "Land_FuelStation_01_pump_F", "Land_FuelStation_02_pump_F", "Land_FuelStation_03_pump_F"];
EOT_generatorTypes = ["Land_PowerGenerator_F", "Land_Portable_generator_F"];

// --- Shops, money and work -----------------------------------------------------------------
/* [name, label, price in euros, classes of which the first that exists is sold, how many at least and at most].
   What does not exist in the loaded mods is not on the shelf. Items of ACE only show up with ACE */
EOT_goods = [
	["WATER", "Bottle of water", 2, ["ACE_WaterBottle"], [4, 10]],
	["FOOD", "Canned food", 3, ["ACE_MRE_BeefStew", "ACE_MRE_MeatballsPasta"], [3, 8]],
	["BANDAGE", "Bandage", 5, ["ACE_fieldDressing"], [6, 14]],
	["TOURNIQUET", "Tourniquet", 10, ["ACE_tourniquet"], [1, 4]],
	["FIRSTAID", "First aid kit", 20, ["FirstAidKit"], [2, 5]],
	["MAP", "Map of Altis", 10, ["ItemMap"], [1, 2]],
	["COMPASS", "Compass", 10, ["ItemCompass"], [1, 2]],
	["BINOCULAR", "Binoculars", 40, ["Binocular"], [0, 1]],
	["BAG", "Shoulder bag", 30, ["B_Messenger_Gray_F", "B_Messenger_Coyote_F", "B_AssaultPack_khk"], [0, 2]],
	["TOOLKIT", "Toolkit", 50, ["ToolKit"], [1, 2]]
];
EOT_clothesPrice = 25;
EOT_mealPrice = 15;
EOT_canPrice = 15;                     // euros for an empty can
EOT_sparePrice = 45;
EOT_soldierCash = [10, 40];            // euros on a dead soldier...
EOT_officerCash = [40, 100];           // ...and on an officer
EOT_officerShare = 0.2;                // share of the squads that an officer leads
EOT_holdupTime = 3;                    // seconds
EOT_jobPay = createHashMapFromArray [["DELIVERY", [40, 90]], ["SUPPLY", [80, 150]], ["REPAIR", [60, 150]], ["DRIVE", [50, 110]]];
EOT_jobRewards = ["CASH", 0.5, "GOODS", 0.15, "CLOTHES", 0.1, "PAPER", 0.1, "LEAD", 0.15]; // what work pays with, and how often
EOT_jobTime = [1800, 2700];            // seconds
EOT_jobDistance = [1200, 7000];        // metres between the two places

// --- Papers and ferries --------------------------------------------------------------------
EOT_patDownTime = 5;                   // seconds
EOT_patDownPoses = ["AmovPercMstpSlowWrflDnon_gear", "AmovPknlMstpSlowWrflDnon_gear"];
EOT_unarmedPatDownPoses = ["AmovPercMstpSnonWnonDnon_gear", "AmovPknlMstpSnonWnonDnon_gear"];
EOT_patDownReach = 2;                  // metres within which a guard can search somebody
// How Arma simulates what goes off. The same in every mod, other than the names of the things themselves
EOT_explosiveKinds = ["shotgrenade", "shotmine", "shotdirectionalbomb", "shottimebomb", "shotboundingmine", "shotrocket", "shotmissile"];
EOT_portCount = 4;
EOT_hopWindow = [900, 1500];           // seconds until a boat along the coast. Off the island: EOT_sailingWindow
EOT_boardingGrace = 20;                // seconds the boat waits for somebody who was let through
EOT_lineTime = [6, 12];                // seconds the inspector needs for each traveller
EOT_farePrices = createHashMapFromArray [["EXIT", 120], ["HOP", 30]];
EOT_registryPrices = createHashMapFromArray [["ID", 220], ["PASS", 80]];
EOT_passLifetime = 5400;               // seconds

// --- Contacts and pursuit ------------------------------------------------------------------
EOT_contactCounts = [4, 3, 5];         // smugglers, cells of the resistance, fences
EOT_successorTime = 900;               // seconds until somebody takes over from a lost contact
EOT_passageWait = [600, 1200];         // seconds until an arranged boat sails
EOT_fenceRestockTime = 2400;
EOT_backRoomShare = 0.2;               // share of the shops with a back room
EOT_corruptShare = 0.2;                // share of the guards who take money
EOT_stingRisk = [0, 0.4, 0.85];        // chance of a trap at a compromised meet by underworld level
EOT_overhearDistance = 12;             // metres at which another guard hears about it
EOT_bribePrices = createHashMapFromArray [["MINOR", 70], ["MAJOR", 170], ["HEAVY", 300]];

// --- Life in a jailhouse -------------------------------------------------------------------
EOT_bookingTime = 12;                  // seconds under the eyes of a guard
EOT_yardEarlyClose = 1;               // hours before sunset after a local jailhouse report
EOT_questionTime = 15;                 // seconds to answer each of the three questions
EOT_yardHalf = 7.75;                   // metres from the middle of the yard to its fence, which is one piece of wire
EOT_yardSlope = [1, 2];                // metres of difference in height across it, and on the second try
EOT_fenceTypes = createHashMapFromArray [["WIRE", ["Land_Mil_WiredFence_F"]], ["SHORT", ["Land_New_WiredFence_5m_F"]], ["GATE", ["Land_Mil_WiredFence_Gate_F"]]];
EOT_wireTimes = [30, 10];              // seconds for a hole: with bare hands, and with a tool
EOT_distractionTime = 15;              // seconds that guards look at somebody who makes noise
EOT_knockoutTimes = [[35, 50], [60, 90]]; // seconds: with bare hands, and with a tool
EOT_jailReserve = 3;                   // guards who can still take over a shift
EOT_handoverTime = 12;                 // seconds
EOT_overdueTime = [150, 240];          // seconds until a lost transport is missed
// Reasons for an arrest that somebody has seen with his own eyes
EOT_provenReasons = ["was recognised", "fits a description", "drives a wanted vehicle", "carries a weapon", "offered a bribe", "carries forged papers", "is still alive"];

// --- False radio calls ---------------------------------------------------------------------
EOT_spoofCooldown = [35, 15];          // seconds until the next one, and after one that was broken off
EOT_spoofsPerName = 2;                 // completed calls per callsign before the channel changes
EOT_spoofEvidenceTime = 20;            // seconds a fresh eyewitness report contradicts a false call
EOT_callbackTime = 20;                 // seconds to answer
EOT_replyTime = 3;                     // seconds until the others have answered
EOT_bearingMemory = 300;               // seconds within which a second call gives a bearing
EOT_checkInGain = 270;                 // seconds that a silent post gains
EOT_holdOffTime = 150;                 // seconds that a search for prisoners pauses
EOT_decoyTime = 240;                   // seconds that a false report is followed

EOT_patrolSize = 2;                    // soldiers in a patrol car besides its crew
EOT_trafficReach = 3500;               // metres from the report to a road crew that can answer it
EOT_airDuty = [300, 900];              // seconds on station or refuelling, as in co10
EOT_patrolChanceTime = 35;             // seconds before a new sighting can prove a road patrol fell behind
EOT_patrolGap = 700;                   // metres from the patrol to the new reported grid
EOT_vehicleReportPause = 25;           // seconds between reports of one vehicle to the same headquarters
EOT_airTrailTime = 90;                 // seconds a reported flight can guide an incoming aircraft
EOT_airLead = 2200;                    // metres ahead of a reported flying aircraft
EOT_patrolCallTime = [50, 80];         // seconds between two calls from headquarters to a patrol
EOT_patrolFreshTime = 120;             // seconds that news of the enemy counts as fresh for a patrol
EOT_patrolStop = [150, 350];           // metres short of the enemy where it stops
EOT_patrolReturn = 1500;               // metres from the car. Who is further away counts as lost
EOT_patrolLookTime = 240;              // seconds that it looks around where the trail is cold, besides the walk there
EOT_patrolLookRange = 80;              // metres around the place in which it does
EOT_patrolHouses = 2;                  // houses that it checks there
EOT_patrolPushPause = 45;              // seconds until it is sent towards the enemy again
EOT_patrolCalmTime = 60;               // seconds without a fight or fresh news until it goes back to its car
EOT_patrolRetryTime = 20;              // seconds until it calls again when nobody answers
EOT_patrolMissedCalls = 2;             // calls without an answer until it sends the heavy support
EOT_escalationTime = 900;              // seconds that heavy support may come after that
// Kind of pursuit: [how many at once in a quarter of the map, seconds until the next one]
EOT_pursuitLimits = createHashMapFromArray [["SPIKES", [2, 600]], ["RAMMER", [2, 420]], ["LAUNCHERS", [1, 540]], ["BOAT", [2, 480]], ["AIRCRAFT", [1, 600]], ["INTERCEPT", [1, 600]]];
EOT_interceptHeight = 350;             // metres above terrain
EOT_interceptLead = 3000;              // metres along the last reported heading
EOT_coastSweepRadius = 90;             // metres around the harbour
