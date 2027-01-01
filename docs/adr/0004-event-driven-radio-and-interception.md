---
status: accepted, amended 2027-01-01
---

# Event-Driven Radio & Comms Interception (`Radio` Domain)

> **Amended 2027-01-01.** The three nets with channels of their own, `Scan` and rediscovery by scanning are superseded. See [the amendment](#amendment-2027-01-01-one-channel-no-scan-recovery-by-a-stolen-radio) at the end. It wins wherever the text below says otherwise.

Escape 2.0 consolidates the salvaged `Code/EOT` radio core (formerly 23 micro-files coupled to `fn_act.sqf`/`fn_dispatch.sqf` and an unbounded event log) into **5 cohesive server/client files** under the `Radio` `CfgFunctions` subclass (`Code/EOT/Radio/`). All enemy radio traffic is **event-driven and fact-based**, flowing through the `EOT_memory` seam (ADR-0003) with `lambs_main_radioDisabled = true` so `LAMBS_ESCAPE` cannot bypass transmission delays, uplink checks, or player interception. Scanning never auto-retunes the player's receiver, and frequency changes happen only through warned, earned **Net Shifts**—including when a player's radio is confiscated in custody.

## Considered Options

- **Event-driven 5-file `Radio` domain + earned Net Shifts (chosen):** Preserves Escape 2.0's core interception fantasy (tracking patrols, exploiting blind spots, silencing transmitters within `~8 s`, hearing **Leads**), eliminates routine grid spam and arbitrary clock rotations, fixes hosted `b579e424`/`da8d1a99` defects (`UI-03`, `UI-05`–`UI-10`), and stays cleanly under ADR-0001's 20–40 file / ≤50-file review ceiling.
- **Keep 23 micro-files behind `fn_act.sqf`/`fn_dispatch.sqf` (rejected):** Recreates the god-dispatcher bottleneck (≥0.9 s queueing latency under load), unbounded `EOT_fnc_record` growth, single-slot `_run get "case"` overwrite bugs, and clock-driven `fn_rotate.sqf` jumps.
- **Leave `LAMBS_ESCAPE` / upstream `SearchLeader` radio enabled (rejected):** Breaks fair enemy knowledge (`Q209`), bypasses the `~8 s` interruptible transmit window, and leaks omniscient coordinates.
- **Ship over-the-air radio spoofing/deception in Phase 1 (rejected):** Too much bluff-state surface area before core reception, interruption, and face-to-face checkpoint compliance are proven live. Deferred to Phase 2.

## Architecture & Protocol Contract

### 1. Event-Driven Traffic Model (No Routine Filler)

- **Separate private vs. heard traffic:** Unheard/local-only observations stay on the witness until the `~8 s` interruptible transmit window completes with valid uplink (`EOT_fnc_uplink`). Killing, knocking out, suppressing, or breaking LOS/uplink cancels the transmission so it never reaches Command or `EOT_memory.alerts`.
- **Non-radio local shouting (hearing-gated, no flat 300 m silent-sighting alert):** Unlike `escape-altis-duo`'s unconditional `300 m` shout-for-help, Escape 2.0 gates non-radio local alerting strictly on real sound/weapon loudness or an explicit alive, unsuppressed `"Runner!"` / `"Alert!"` shout event using a hearing-based radius. Silent kills and pre-TX witness takedowns stay cleanly containable.
- **Phase 1 message families:**
  - *Sightings & alerts:* `Missing-Prisoner Check`, `Runner Alert`, `Hot Vehicle` BOLO, armed/assault sighting, noise investigation.
  - *Post / patrol coordination:* HQ dispatch order, patrol ack / denial (*"negative, no visual"*, *"unable, engaged"*), `correction` (e.g., outfit change or empty search area), and overdue **Missed Check-in** (only after real player interference, combat, or an unanswered HQ call—never periodic `"Road watch reporting in."` filler).
  - *Opportunity chatter:* sparse faction traffic referencing real Altis landmarks/airfields/harbours that serves as a diegetic **Lead** for Phase 1's 3 planned operations.
- **Text style:** Plain-English callsigns, nearest named place/landmark, and coarse heading (e.g., *"Near Kavala docks, heading north"*). Grid coordinates are used only as a fallback far from named landmarks.

### 2. Three Functional Radio Nets, Manual-Lock Scan & Earned Net Shifts

- **Three named Radio Nets:**
  1. **Local Watch** — roadblocks, Jailhouses, town garrisons, missed check-ins (short range).
  2. **Sector Command** — HQ orders, `Runner Alert`s, `Hot Vehicle` BOLOs, `SearchLeader`/patrol acks & denials (medium/long range via relay masts).
  3. **Ops / Transit** — airfield, harbour, chopper/extraction disruption, and sparse **Lead** chatter.
- **Manual-lock scanning:** `Scan` sweeps and previews active carrier(s) with signal bars on other nets **without silently overwriting** the player's currently tuned net (`fn_radio.sqf:24` auto-jump removed).
- **No arbitrary clock rotations:** Deletes `(floor (hour / 8)) mod 3` rotation from `fn_rotate.sqf`. A **Net Shift** triggers **only** for an earned in-world reason:
  - **Radio confiscation in custody/frisk:** When a player's `ItemRadio` is confiscated, the captor recognizes the faction-tuned net is compromised and queues a `compromised_radio` report against the player's last tuned/monitored active net (defaulting to Local Watch if unset). Because it uses the same `~8 s` transmit queue, rescuing the captive or dropping the captor before transmission cancels the shift.
  - **Destroyed relay mast:** Destroying a `ComCenter` tower degrades `Sector Command` / `Ops / Transit` uplink strength inside that sector (creating weak/broken calls and local blind spots without wiping the whole island or silencing short-range **Local Watch** handsets) and can trigger a sector Net Shift.
  - **Major breakout or overdue Missed Check-in:** e.g., `~90–120 s` unanswered explicit HQ call, or `~4–6 min` after a post's radio/mast is knocked out.
- **Warned transition & discoverability:** Every Net Shift is preceded by a `~20 s` in-band warning on the old channel (repeated once, e.g., *"Captured radio compromised — switching to alternate net"* / *"Lost relay at [place] — moving to alternate net"*) so un-captured teammates and attentive listeners can follow it. Shifted nets remain discoverable via **Scan** or looted officer radios/notes. Enforces a `~10 min` anti-spam cooldown per net (except when a *new* net itself is subsequently compromised by confiscation).

### 3. Signal Readability, Audio Mix & Receiver UI (`UI-05`–`UI-08`)

- **Three readability tiers (5 graphic bars, `EOT\signs\reception_0..5.jpg`, never `%1/5` fractions):**
  - **0 bars (`< 0.18`):** suppressed; no transcript spam (at most a rare soft static tick while actively scanning at the fringe).
  - **1–2 bars (`0.18–0.49`):** partial/garbled (`[...]` gaps); bearing `"Unknown"`.
  - **3–5 bars (`≥ 0.50`):** clear factual transcript; coarse 8-point bearing to the *transmitter* only with `ItemGPS` or a `vehicleSet` radio—**never** live map pins or target coordinates.
- **Separated call numbering:** Compact `CH# · ##` call index clearly visually distinct from the 5 graphic signal bars so missed/interrupted calls stay legible.
- **Live transcript & null-display fallback:** Non-blocking live strip with word-wrap pagination; **no JIP replay** of old history; rolling personal **Radio Log** tab inside the standard Arma Map → Diary (storing only messages this player actually received). If `cutRsc` display fails to instantiate, falls back to compact `titleText`/`systemChat` for **all** live traffic (fixing `fn_transcript.sqf:55`, which only fell back when `_bars < 0`).
- **Audio & squelch:** Quiet, rate-limited `EOT_receiverClick` (~0.18 s, conservative default gain ~0.12–0.18, clearly below footsteps/speech). No multi-second `RadioAmbient2` loops.
- **Bottom guard captions:** Face-to-face **Challenges** render on a bottom-center amber caption strip with signal bars hidden, bypassing radio tuning/gear, paired with a brief throttled local attention/shout audio cue.

### 4. Modes, Speaker Risk, Controls & Phase Boundary

- **Modes:** `Earpiece` (default when holding `ItemRadio`, silent to guards and other players), `Speaker` (`~12 m` audible radius to guards via `fn_hearing` with the anti-echo feedback guard from `fn_radio.sqf:40–44`, and overheard by nearby radioles teammates within `~10 m`), and `Off`. Confiscation into a Jailhouse locker disables handheld reception until recovered/looted (vehicle-mounted `vehicleSet` radios still work with crew seat + fuel).
- **Controls (`UI-03` recovery):** 4 verbs (`Tune / Cycle Channel`, `Scan`, `Mode`, and standard Map → Diary `Radio Log`) bound to **both** reliable shortcuts (`Ctrl+Shift+T`, `Ctrl+Shift+R`, `Ctrl+Shift+M`) and the wheel menu (reusing `fn_menuLoop`'s null-object fix). `Ctrl+scroll` remains optional until proven live at Tier 2.
- **Phase 1 vs. Phase 2:** Phase 1 ships passive intel, `~8 s` report interruption, physical mast/radio sabotage, missed check-ins, and confiscation-triggered Net Shifts. Active over-the-air radio spoofing/impersonation is deferred to Phase 2.

### 5. Cohesive 5-File `Radio` Subclass (`Code/EOT/Radio/`)

All five files own their bounded loop and RPCs outside `fn_act.sqf`/`fn_dispatch.sqf`:

1. `fn_radioMath.sqf` — pure carrier attenuation, terrain/LOS uplink, hearing table, `vehicleSet` check, and `[label, line, bars]` intercept projection.
2. `fn_radioQueue.sqf` — server-only bounded transmit queue (cap 24 pending / 24 waiting, `~8 s` interruptible window), ring-buffer event history (replaces unbounded `fn_record`), missed-check-in tracker, and `EOT_memory` handoff.
3. `fn_radioNet.sqf` — server-only 3-net routing, earned/confiscation **Net Shift** state machine, separate raw transmission vs. per-listener reception, speaker-mode audible echo + anti-feedback guard, and landmark-first report formatting.
4. `fn_radioClient.sqf` — client receiver UI (`EOT_TranscriptTitle`, `reception_0..5.jpg`, null-display fallback, Map → Diary Radio Log, quiet `EOT_receiverClick`, bottom amber guard captions).
5. `fn_radioActions.sqf` — independent RPCs for `tune`, `scan`, and `mode` (with server sender validation), dual-bound to shortcuts and wheel actions.

## Consequences

- Closes the remaining ADR-0001 follow-up seam between `Radio`, `EOT_memory` (ADR-0003), `SearchLeader`, and `LAMBS_ESCAPE`.
- Makes custody capture materially dangerous to a whole squad (confiscated radio triggers a warned **Net Shift** unless the captor is interrupted within `~8 s`), directly linking Custody, Radio, and Rescue-Triggered Breakout.
- Preserves the exact verification gates in ADR-0002: `EOT_receiverClick` volume, `reception_0..5.jpg` readability, live transcript display lifetime, bottom guard captions + shout cue, and `Ctrl+scroll` / shortcut responsiveness must all pass Tier 2 (`HOSTED-HUMAN`) before being claimed verified.

## Amendment 2027-01-01: One Channel, No Scan, Recovery by a Stolen Radio

Ruling of the owner after playtests, specified in issue #65. Three channels hid most of the traffic from the players, and `Scan` made a **Net Shift** nearly free.

### What replaces section 2

- **One channel for the whole army.** Units, posts, patrols, headquarters and support share it, and a **Net Shift** moves all of them together. `LOCAL`, `SECTOR` and `OPS` remain in the code only as names for how a call travels: from man to man for 3.5 km without a mast, or through the relay masts. Blind spots, weak signals near a lost mast and the **DF Bearing** still depend on the masts.
- **No `Scan`.** The action, its key (`Ctrl+Shift+R`), its button and its request are gone. Nothing tells a player the number of a channel that he does not have, or that there is one.
- **A radio remembers.** A soldier's handset keeps the channel that was in use when he died. The set of an army vehicle keeps the one from the moment it was first taken. A handset that a player puts down, or that is taken from him at an arrest, keeps the one he had it on. Somebody who is only knocked out still has the channel of today.
- **After a Net Shift** an old radio hears nothing. The way back is a **Fresh Radio** from a body, a stolen army vehicle or a dealer. The warning on the old channel stays, and whoever hears it clearly still learns the new one: that is earned by listening.
- **`[NEW CHANNEL]`.** When a player opens the inventory of a body, a pile or a box, the server answers whether the radio in it has the channel in use that he lacks. Then the row is tinted and labelled. A radio from before the last change is not marked, even if the player never had its channel, because it is as dead as his own.

### What the players' machines may know

The channel of a body stays on the server until somebody has the radio in his hand. The answer to an opened inventory is a yes or a no, for a place within 6 m. For a soldier who is on his feet the server answers nothing. Nothing is broadcast.

### Consequences

- Arma's inventory belongs to the engine, which refills its lists. The label is therefore set again on every mouse event of that window, by class name (`lbData`), as CBA does for renamed items. Two radios in one pile share a row, so the mark means that at least one of them is fresh.
- Sections 1, 3 and 4 stay valid, except for scanning in the list of controls: what is left is tuning, the mode and the log.
- Clock rotation, warnings, the cooldown and `lambs_main_radioDisabled` are unchanged, and nothing is replayed to somebody who joins late.
