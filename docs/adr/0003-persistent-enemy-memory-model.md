---
status: accepted
---

# Three-Tier Persistent Enemy Memory With Named Eyewitness Continuity

Escape 2.0 replaces ad-hoc `_actor` recognition lists, the single `_run get "case"` slot, and unhooked/omniscient upstream enemy reporting with a single server-only `Memory` domain (`EOT_memory`) organized into **three ownership tiers**: **Eyewitness**, **Post / Group**, and **Sector Command**. Upstream `SearchLeader` retains tactical search movement only as a consumer of quantized alert records—never live player objects or coordinates—and `onEnemyDetected` / `PlayerDetection` yield to the `Memory` observer seam (`fn_visualDetails` → `fn_observe` → Radio transmit queue). Only guards who personally record a face-recognition event (or staff fixed key posts such as the Prison, Jailhouses, and checkpoints) receive a persistent visual and spoken identity signature so the player can recognize a **Known Witness** back before a fair double-take beat.

## Considered Options

- **Three-tier server memory + Named Witnesses + Hot Vehicle ledger (chosen):** Stops hive-mind coordinate leaks (killing/evading a witness before their ~8 s transmit completes cancels the report), survives guard shift handovers at posts, adds persistent vehicle/plate tracking, gives players fair visual/spoken continuity with guards who recognize them, and keeps all runtime state in one bounded server HashMap.
- **Global player-heat / omniscient alert table (rejected):** Violates Escape 2.0's core stealth promise and makes civilian disguises, ditching cars, and out-of-sight outfit changes meaningless.
- **Keep anonymous soldiers memorizing player faces (rejected):** Indistinguishable lookalike soldiers shouting *"I know your face!"* feels cheap and unreadable to the player.
- **Keep `fn_seenChange` recognition stored on `_actor` + single `_run get "case"` slot (rejected):** Breaks on concurrent co-op incidents, hardcodes `A3E_StartPos` instead of designated Jailhouses, drops memory when a single global case overwrites it, and provides zero vehicle memory.

## Architecture & Data Contract

### 1. Three Ownership Tiers (No Global Coordinate Broadcast)

1. **Eyewitness** (keyed by persistent `EOT_person` ID): remembers faces seen up close (custody, cell, failed ID check), witnessed outfit changes, and exact vehicles seen being entered/stolen. Dies permanently with that witness unless already reported.
2. **Post / Group** (checkpoint, Jailhouse, patrol group, town garrison): holds local sightings shared verbally at close range (≤25 m) plus active alerts received over radio, and records clean-ID clearances per post.
3. **Sector Command (HQ / Search)**: bounded regional alert board receiving only delayed, quantized radio reports (25 m grid, 45° heading bucket, observable description tuple, timestamp — never player UID, exact position, or hidden gear) and relaying them only to posts/patrols with a working uplink.

### 2. Upstream `SearchLeader` & `onEnemyDetected` Yield Rule (ADR-0001)

- Replace upstream `PlayerDetection`, `onEnemyDetected`, and `onCivilianGroupSpawn` coordinate-reporting triggers with the thin `Memory` observer seam (`fn_visualDetails` → `fn_observe` → Radio transmit queue).
- Keep `SearchLeader`'s tactical search movement active strictly as a consumer of quantized alert records (`grid`, `heading`, `radius`, `expiresAt`).
- `LAMBS_ESCAPE` receives only `[group, targetGrid, radius, revision]` via the single quantized AI adapter seam—never live player objects or memory tables.

### 3. Per-Person & Per-Vehicle Remembered Facts

- **Phase 2 sensing & pursuit extensions** *(from `escape-altis-duo` `6f8e5965`, routed strictly through this `EOT_memory` seam — zero parallel `DUO_headquarters` store)*:
  - *Weapon loudness & suppressors (`SOUND`):* mod-resilient bullet-`hit` power floor (`audibleFire max (hit * loudnessPerHit)` capped) with suppressor check (`audibleFire < 0.5` or `fireLightIntensity < 0.05` → `0.1×` loudness), producing error-scaled `SOUND` facts rather than exact positions.
  - *Dead-body discovery (`BODY`):* squads spotting a friendly corpse within `<45 m` (`checkVisibility > 0.25`) queue an interruptible `~8 s` `BODY` report through `Radio/fn_radioQueue.sqf`.
  - *Aircrew spotting:* custom `checkVisibility` check accounting for stance (`PRONE` `0.25×`, `CROUCH` `0.6×`), stillness (`0.5×`), and darkness (`0.3×` unless UAV sensor), compensating for vanilla aircrew blindness without granting omniscient coords.
  - *Velocity-drift search cone:* search estimates drift along the last reported heading bucket/velocity (`age min 90`) and widen over time to a capped radius, feeding `TRACK`, `CUTOFF`, and `SWEEP` hunter roles through `Core/fn_aiAdapter.sqf`.
  - *Downed players (capture active):* unconscious players are **not** finished off with lethal fire, **but remain discoverable for capture & imprisonment** — any off-site report still travels through the `~8 s` interruptible `Radio` queue.

- **Person:**
  - *Face / Custody familiarity* (eyewitness tier only, never broadcast over radio; clear LOS + daylight/light).
  - *Observable outfit* (`worn clothes`, `work overalls`, `<color> polo shirt`, `combat uniform`, `ghillie suit`, etc.; ignore ambiguous color-loss transitions; link old + new looks if changed in view).
  - *Visible tells / gear* (exposed weapon in hand, slung long gun, visible vest, launcher/backpack — never concealed pistols or pockets).
  - *Last witnessed action / offense* (`breakout`, `changed clothes`, `refusing to stop`, `running from a guard`, `assault`, `stealing vehicle`, `unlawful entry`, `missed check-in`).
- **Vehicle (**Hot Vehicle** ledger):**
  - *Visual identity:* coarse class (`covered truck`, `truck`, `offroad pickup`, `van`, `SUV`, `boat`, `car`), color/texture family (derived from `getObjectTextures` / livery in daylight detail range), and a **synthetic plate/ID tag** generated once per vehicle (readable up close, ≤18 m daylight/headlights).
  - *Damage / tell:* coarse visible state (`smoking`/`disabled`, `missing wheel`, `bullet damage`) when clearly damaged.
  - *Hot status & link:* `stolen`, `fled checkpoint`, `seen near breakout`, or `linked to suspect look` + timestamp, confidence, last quantized grid, and heading.
  - *Occupancy:* last seen occupant count + visible driver/passenger look (never assumed invariant after out-of-sight swaps).
  - *Player readability:* walking up to / inspecting or entering a vehicle exposes its plain-English class, color, and plate via a lightweight wheel/action hint (never a `"HOT!"` badge); players deduce heat from witnessed events and overheard radio intercepts.

### 4. Known Witness Identity, Double-Take Beat & Despawn Continuity

- **Promotion to Known Witness:** Only guards who record a personal face-recognition/outfit-change witness event or staff key fixed posts (Prison, Jailhouses, checkpoints) receive a persistent vanilla appearance + caption signature (`setFace`, `addHeadgear`, `addGoggles`, `setUnitInsignia`, plus a unique surname + post tag used in bottom captions / paperwork—never floating 3D nametags). Normal patrols remain visually varied anonymous soldiers relying on descriptions/alerts.
- **Double-take fairness beat:** When a Known Witness spots a recognized player in civilian clothes (unarmed, not fleeing, not violent), they pause/lower movement and run a ~1.5–2.5 s clear-LOS recognition ramp with a spoken bottom-strip tell (e.g., `CPL. DIMITRIS: "Hey—hold on. I know you..."`) before issuing a Challenge. Armed/fleeing/violent players escalate immediately.
- **Player-side recall:** Encounters with a Known Witness add a plain-English entry to the player's diary/map **Contacts / Seen By** note (name/appearance/what they saw/where) with no live map pin or outline.
- **Zone despawn vs. death:** Clean zone deactivation preserves the witness's memory and exact appearance signature in `EOT_memory.witnesses` keyed by `lastPost`, re-applying that exact identity only if that same officer respawns at their assigned post (never transferred to a random unit). Witness death permanently deletes their personal memory.

### 5. Decay, Conflict Resolution & Clearing Heat

- **Face recognition (eyewitness):** persists for that witness's life/mission duration (local only).
- **Active Runner Alert / pursuit cone:** `150–180 s` intense window, expanding `120 + 1.75 * age` m (capped ~400–600 m) before cooling to patrol caution.
- **Hot outfit description (post / sector):** ~8–12 min with no new sighting.
- **Hot vehicle / stolen plate (BOLO):** ~20–30 min (or until destroyed/replaced), cooling from active chase to checkpoint plate-check vigilance.
- **Conflicts & false positives:** Newer clear sightings supersede older headings and may emit a `"correction"` report (e.g., outfit change). A clean ID check lowers suspicion for that specific person at that post without wiping unrelated active sightings (later witness contradictions still expose the player).
- **Shaking heat:** Break LOS before the ~8 s transmit completes (no report exists), or exit the expanding search cone, ditch the Hot Vehicle out of sight, and change outfit out of sight.

### 6. Minimum Server-Only SQF Data Model (`EOT_memory`)

Single server-only HashMap (no `publicVariable`, plain serializable values only for future Phase 3 save/restore):

1. `witnesses` (cap 256): `EOT_personId → {appearance, caption, lastPost, role, knownActors, localEvents, alive}`.
2. `posts` (per post/garrison): `postId → {alertIds, clearedIds, lastCheckIn, sitePos}`.
3. `alerts` (cap 12, oldest/lowest-priority evicted): `[alertId, kind, sitePosGrid, headingBucket, radius, createdAt, expiresAt, lookTuple, vehicleRef, certainty, originWitness]`.
4. `vehicles` (cap 64): `vehicleKey → {plate, classLabel, colorFamily, damageState, statusFlags, lastLookTuple, lastGrid, lastHeading, seenAt, expiresAt}`.

- **Multi-case `fn_roleRisk`:** Any designated Jailhouse (starting prison + sector holding buildings) anchors its own **Missing-Prisoner Check** at its own coordinates (fixing the hardcoded `A3E_StartPos` and unset `"prisonRoll"` bug). `fn_roleRisk` evaluates *all* alerts a given post/guard actually received.

## Consequences

- Closes the ADR-0001 follow-up requirement for persistent enemy memory and fixes Ticket #2's dead `"prisonRoll"` / single-case slot bug.
- Establishes the exact fact-tuple seam Ticket #10 (**Radio and comms interception**) consumes and produces, without duplicating radio physics/UI/transcript design.
- Keeps Phase 1 free of a bespoke save/validation schema tower while staying trivially serializable for Phase 3.
- Increases visual/caption polish demand slightly for Known Witnesses (vanilla `setFace`/`addHeadgear`/`addGoggles`/`setUnitInsignia` + diary **Contacts / Seen By** note), which must be verified at `HOSTED-HUMAN` under ADR-0002's Tier 2 checklist.
