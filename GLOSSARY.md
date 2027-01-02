# Escape: Occupied Territory

Core player-facing concepts for Escape 2.0 on Arma 3 `co10_Escape`, governing disguise risk, enemy knowledge, custody, and planned escape operations.

## Language

### Escape Planning

**Opportunity**:
A concrete, challenging route off the island (such as a guarded airfield, maritime exit, or allied pickup) along with its location, obstacles, and schedule.
_Avoid_: Quest, mission branch, extraction marker

**Lead**:
An in-world fact from a briefing, map, timetable, witness, or intercepted radio call that reveals or updates an Opportunity without guaranteeing safe passage.
_Avoid_: Clue marker, objective arrow, ping

**Safe Corridor**:
An offshore air or sea exit sector past enemy coastal or radar reach—or an authored land strip beyond an **Overland Crossing**—where a viable craft or unrestrained survivor confirms escape; touching an arbitrary map edge counts for nothing.
_Avoid_: Map edge, exit trigger

**Overland Crossing**:
An authored continental or line-of-control exit route pairing **Border Checkpoints** and **Wild Crossings** with an outer **Safe Corridor** reachable on foot or by land vehicle.
_Avoid_: Map-edge exit, north border trigger

**Border Checkpoint**:
A staffed road or bridge crossing along an **Overland Crossing** featuring barriers, an **Inspection Queue**, a **Relief Duty** slot, and scheduled convoy clearance.
_Avoid_: Customs gate, exit barrier

**Wild Crossing**:
An unguarded or lightly patrolled rural strip (such as a forest track, ridge gap, or shallow river ford) between **Border Checkpoints** that trades checkpoint scrutiny for patrol, noise, and navigation risk.
_Avoid_: Unmarked border, free gap

**Border Lockdown**:
A bounded, decaying sector-wide alert triggered by a blown crossing (refused **Hot Vehicle**, failed **Serial Check**, rammed barrier, gunfire, or **Runner Alert**) that closes the affected checkpoint barrier, elevates nearby checkpoints to heightened scrutiny, and increases patrols near **Wild Crossings** without permanently sealing the border.
_Avoid_: Global alarm, permanent closure

**Departure Window**:
The real-time schedule during which a coastal vessel or allied pickup is available to board before leaving or rotating.
_Avoid_: Countdown timer, mission clock

### Disguise & Pressure

**Disguise**:
An appearance without body armour, a helmet, or a visible weapon that lowers a player's profile, whatever the uniform, without making them invisible to scrutiny, checks, or recognition. Changing it unseen makes pursuers lose the player, while headquarters keeps looking for the old outfit.
_Avoid_: Stealth cloak, safe outfit

**Missing-Prisoner Check**:
A bounded local alert after a breakout that gives guards inside a decaying radius and time window reason to challenge unfamiliar people.
_Avoid_: Global alarm, reveal broadcast

**Challenge**:
A face-to-face guard order demanding that a suspect stop, show ID, or raise their hands before escalation.
_Avoid_: Ambush, instant aggro

**Runner Alert**:
A localized report of a fleeing suspect's outfit, last-seen area, and heading issued after someone bolts from a challenge.
_Avoid_: Coordinate broadcast, tracking ping

**Known Witness**:
A specific guard or civilian—distinguishable by visual appearance, post, or voice—who personally remembers your face, an observed outfit change, or an offense; their private memory dies with them unless already reported.
_Avoid_: Omniscient guard, global spotter

**Hot Vehicle**:
A vehicle linked to a theft, breakout, or refused stop via observable details (class, color, damage, or close-range plate) and sought within a decaying window until ditched or cleared.
_Avoid_: Flagged netId, cursed car

### Custody & Recovery

**Jailhouse**:
A designated holding building (such as the prison or a sector police/garrison facility) where detained players are escorted and confiscated gear is stored in a locker.
_Avoid_: Nearest house, random holding spot

**Early Release**:
Dismissal of a detained player before Jailhouse arrival when an ID check comes back clean and no disqualifying evidence or witness links them to a crime.
_Avoid_: Free pass

**Solo Breakout**:
A playable escape from restraint available when no free, conscious teammate is within rescue range.
_Avoid_: Auto-release, unguarded timer

**Rescue-Triggered Breakout**:
An unlocked opportunity for a captive to slip restraints in the chaos once friends or allies attack or engage their captors.
_Avoid_: Magic unlock

**Holding Yard**:
A bounded **Jailhouse** courtyard where detained captives spend daylight routine windows uncuffed, able to interact with other prisoners, spot shift gaps, or prepare an escape.
_Avoid_: Waiting room, spawn box

**Shift Handover**:
A scheduled, safety-gated rotation between a **Jailhouse's** outgoing and incoming guards during which written post records transfer while personal face memory stays with the individual guard.
_Avoid_: Guard respawn, instant swap

**Post Log**:
The written **Jailhouse** record passed at **Shift Handover** covering booked captives, locker inventories, flagged paper serials, and open alerts — never unrecorded faces or private impressions.
_Avoid_: Shared mind, global log

**Prisoner Transport**:
An escorted vehicle transfer carrying a captive and seized manifest between an arrest site and a designated **Jailhouse**; if intercepted or wrecked, surviving captives and trunk cargo remain physically in the world.
_Avoid_: Teleport transfer, auto-booking

### Radio & Comms

**Radio Net**:
How a call of the faction travels: from man to man over a short range, or through the relay masts. All of them share one channel, so a listener who has it hears every net.
_Avoid_: Global chat, freq spam

**Intercept**:
A factual faction radio call actually received by a player's radio, possibly degraded by distance or terrain and never replayed on late join.
_Avoid_: Telemetry feed, alert log

**Missed Check-in**:
An overdue silence from a post or patrol after player interference, combat, or an unanswered call, which can prompt local investigation or a net shift.
_Avoid_: Routine check-in, timer ping

**Net Shift**:
An earned, warned change of a Radio Net's active frequency triggered by a real compromise (such as a confiscated radio), lost relay mast, breakout, or missed check-in. Older radios stay on the dead channel.
_Avoid_: Clock rotation, random jump

**Radio Spoof**:
A deceptive over-the-air transmission using a discovered callsign, net frequency, or codebook to delay a check-in, misdirect patrols, bait an ambush, or answer a live callback while risking local voice exposure, verification challenges, or trace.
_Avoid_: Fake ping, free jammer

**Fresh Radio**:
A radio, on a body, in a pile or in an army vehicle, that is set to the channel in use now while the player does not have that channel. After a **Net Shift** it is the way back onto the net.
_Avoid_: Scan, frequency sweep

**District Adaptation**:
What the army has learned from completed reports in one district, kept apart in eight categories (`loudCiv`, `covertCiv`, `covertMil`, `loudMil`, `fuel`, `underworld`, `jailhouse`, `contactHeat`), each with a level from 0 to 2 that fades by itself.
_Avoid_: Heat, wanted level

**Codebook**:
A physical faction challenge-word sheet carried from officers, relay terminals, or couriers that authenticates radio callbacks on a sector's nets until confiscated or invalidated by a **Net Shift**.
_Avoid_: Unlock key, permanent pass

**DF Bearing**:
A coarse direction-finding cone derived by live enemy relay masts after a blown or repeated transmission, pointing patrols toward a general heading without revealing exact player coordinates.
_Avoid_: Player ping, GPS trace

### Towns & Local Standing

**Local Reputation**:
A district's shared word-of-mouth impression of a suspect or crew based on reported crimes and favours, kept distinct from an individual's personal trust and never updated instantaneously island-wide.
_Avoid_: Global karma, faction score

**Holdup**:
Coercing a shopkeeper or station attendant at gunpoint for finite stock, till cash, or unlocked fuel while risking a witness or delayed phone report if they break sightline.
_Avoid_: Loot drop, instant robbery

**Local Power**:
A hub's independent generator supply where lights and fuel pumps drop immediately on outage while fixed payphones and comms terminals linger briefly on a backup battery; handheld cellphones remain independent.
_Avoid_: Island power grid, magic blackout

### Papers & Inspections

**Identity Papers**:
Documents carried in the world (Identity Card, Travel Pass, Ferry Ticket, or military Unit ID / Leave Pass) that are genuine, borrowed, or forged, each carrying inspectable mismatch risks.
_Avoid_: Pass flag, stealth ticket

**Military Cover**:
Impersonating occupying-force personnel using matching faction uniform, kit, and credentials to pass checkpoints, enter restricted bases, or board military transports without creating immunity from scrutiny, witness recognition, or callbacks.
_Avoid_: God-mode disguise, faction flip, free pass

**Movement Orders**:
A physical, time-bounded authorization specifying an allowed route, sector, or transport assignment for military travel, vulnerable to mismatch, expiry, revocation, or radio verification.
_Avoid_: Permanent clearance, base key

**Vehicle Clearance**:
A vehicle-bound authorization sheet and manifest matching a specific craft's observable details, cargo, and headcount so crew can drive or ride it past routine stops while it remains valid.
_Avoid_: Safe car flag, unflagged vehicle

**Military Transport**:
A scheduled, occupying-force air, sea, or overland convoy departure that players can board as covered passengers or clear through a Safe Corridor while satisfying inspection and manifest checks.
_Avoid_: Free extraction, scripted ride

**Relief Duty**:
Stepping into a checkpoint, gatehouse, or Jailhouse shift slot under Military Cover and valid Movement Orders during a Shift Handover to wave through allies or contacts, sign out captives into a Prisoner Transport, or alter a Post Log entry while risking witness recognition, un-bribed co-guards, and Missed Check-in callbacks.
_Avoid_: Guard simulator, free unlock

**Document Pouch**:
A person's physical packet holding carried Identity Papers, written Introductions, and Codebooks; it transfers on loot or enters a Jailhouse evidence locker on booking rather than teleporting on respawn.
_Avoid_: Virtual wallet, key ring

**Inspection Queue**:
A small line of ambient civilians waiting at an active ferry gangway or staffed checkpoint desk, letting newcomers watch wave-throughs, turn-aways, or pat-downs before stepping up.
_Avoid_: Spawned crowd, cutscene line

**Serial Check**:
A delayed radio callback against faction records triggered by heightened alertness or a suspicious document to verify whether an ID is forged, revoked, or flagged.
_Avoid_: Instant ban, RNG roll

**Pat-down**:
A close-range physical search during heightened district alert that uncovers concealed weapons, contraband, military radios, or conflicting Identity Papers on a person's body while missing stashed gear.
_Avoid_: Proximity scan, psychic search

### Contacts & Underground Networks

**Introduction**:
A spoken or written referral from a trusted contact that opens a meeting with a linked smuggler or resistance member and grants a modest starting trust advantage without guaranteeing passage.
_Avoid_: Unlock key, auto-ally

**Compromised Contact**:
A smuggler or resistance member exposed by observed surveillance, an arrested courier, or nearby violence, shifting them toward warning cues, double-cross, relocation, or arrest.
_Avoid_: Flagged NPC, dead questgiver

**Successor**:
A fellow cell member or backup operator who inherits a lost contact's physical records (leads, drops, debts, and schedules) without inheriting private face memory or unrecorded trust.
_Avoid_: Respawned contact, shared hive-mind

**Fence**:
An underground dealer who trades grey-market arms, ammo, and contraband from finite stock and buys stolen or traceable military gear at a markdown, refusing or discounting items that are too hot to move.
_Avoid_: Pawn shop, infinite vendor

**Back-room Trader**:
A town shopkeeper or depot attendant who runs a hidden side trade—back-door supplies, contraband stashing, paper hooks, or referrals—behind an ordinary public storefront sharing the same stock and till.
_Avoid_: Secret shop, second ledger

**Bribe**:
A private, off-the-books payment or favour offered to a corruptible official for a bounded lapse (such as a skipped search, wave-through, intel, or lifted locker item) without guaranteeing immunity or a free exit.
_Avoid_: Skip button, immunity pass

**Sting**:
A trap or ambush set up by authorities using a compromised contact, cornered official, or heightened local alert, foreshadowed by observable warning cues before the trap springs.
_Avoid_: Unfair ambush, scripted wipe

### Continuity & Recovery

**Campaign Snapshot**:
A validated, rotating record of an active run's world commitments, player identities, physical records, and remaining timers captured so play can resume cleanly after a pause or restart.
_Avoid_: Save file dump, state blob

**Load Reconciliation**:
The restart check that re-attaches dormant witness memories, safe vehicle seats, and physical documents to live entities while clearing interrupted mid-action states without granting free heals, releases, or teleports.
_Avoid_: Teleport fix, state wipe
