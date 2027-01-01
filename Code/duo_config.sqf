// Escape Duo: every number that shapes the enemy AI, in one place. Server only.

// --- Population, sized for two players ------------------------------------------------
A3E_MaxAmbientAIGroups = 6;            // upstream: 15
A3E_MaxMilitaryTrafficGroups = 2;      // upstream: 3
A3E_MinSpawnCircleDistance = 900;
A3E_MaxSpawnCircleDistance = 1500;
DUO_maxInfantry = 36;                  // no roaming group spawns above this many living enemies
DUO_quietAfterFight = 240;             // seconds without new roaming groups after a fight
DUO_armorGrace = 1200;                 // seconds before armour may roam if nobody carries a launcher

// --- Shared picture of the players ----------------------------------------------------
DUO_maxContacts = 3;
DUO_contactLifetime = 420;             // seconds until an old sighting is forgotten
DUO_maxSearchRadius = 450;             // metres
DUO_alertPerReport = createHashMapFromArray [["SIGHT", 35], ["SOUND", 14], ["BODY", 22]];
DUO_alertDecay = 0.15;                 // alert points lost per second...
DUO_alertHold = 75;                    // ...starting this long after the last report
DUO_alertSteps = [6, 35, 70];          // alert needed for one, two and three hunting groups

// --- Hunting --------------------------------------------------------------------------
DUO_recruitRange = 1300;               // roaming groups answer a call within this distance
DUO_zoneReach = 350;                   // garrison groups only leave their area by this much
DUO_reinforcementCooldown = 600;       // seconds between reinforcement groups
DUO_ambushTime = [70, 110, 160];       // how long a cut-off group lies in wait

// --- Hearing --------------------------------------------------------------------------
DUO_radioDelay = 12;                   // seconds to call something in; kill them first to stop it
DUO_hearingFactor = 18;                // metres per point of loudness: a 5.56 rifle carries about 650 m
DUO_loudnessPerHit = 4;                // minimum loudness per point of bullet damage, for mods with quiet settings
DUO_maxLoudnessFromPower = 50;         // stops shotguns and rockets from being heard across the map
DUO_suppressedLoudness = 0.1;          // share of the noise left with a suppressor: 5.56 about 65 m
DUO_minHearingRange = 40;
DUO_maxHearingRange = 1400;
DUO_explosionHearingRange = 900;
{
	publicVariable _x;
} forEach [
	"DUO_hearingFactor",
	"DUO_loudnessPerHit",
	"DUO_maxLoudnessFromPower",
	"DUO_suppressedLoudness",
	"DUO_explosionHearingRange",
	"DUO_minHearingRange",
	"DUO_maxHearingRange"
];
DUO_shoutRange = 300;                  // squads this close to a fight join it without needing the radio
DUO_hearingError = 0.22;               // metres of error per metre of distance to a shot

// --- Going down ------------------------------------------------------------------------
DUO_reviveTime = 6;                    // seconds to hold the action, the same as co10's own revive
publicVariable "DUO_reviveTime";

// --- Marksmanship and wits are set separately: clever, not aimbots ---------------------
// [aimingAccuracy, aimingShake, aimingSpeed, spotDistance, spotTime] per Enemy Skill setting
DUO_skillLevels = [
	[0.06, 0.10, 0.20, 0.30, 0.30],
	[0.10, 0.16, 0.30, 0.38, 0.40],
	[0.15, 0.22, 0.38, 0.45, 0.50],
	[0.21, 0.30, 0.48, 0.52, 0.60],
	[0.28, 0.40, 0.60, 0.60, 0.70]
];
