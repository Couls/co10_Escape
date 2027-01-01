---
status: accepted
---

# Replace the SQF-VM Test Tower With a Three-Tier Verification Ladder

Escape 2.0 replaces the legacy 46-suite / 226-file SQF-VM harness with a lean three-tier verification ladder under `tools/verify/` (target **≤15 files**), governed by a **four-rung evidence ceiling** (`OFFLINE` → `ENGINE-HEADLESS` → `HOSTED-HUMAN` → `MP-SIGN-OFF`). SQF-VM is restricted exclusively to fast, side-effect-free pure rules; mocked Arma world, AI, terrain, road-graph, and git-blob-pinning harnesses are banned. Real-engine proof shifts to an upgraded, early-exit Altis Dedicated Server harness (`Standalone` + `LAMBS_ESCAPE`) plus a local Headless Client on MP/ownership slices and a focused 5–15 minute human checklist for UI, scroll-wheel, audio, camera, and animation behavior.

## Considered Options

- **Three-tier ladder + four-rung evidence ceiling (chosen):** Keeps pure math/state feedback under 10 s, moves real AI/terrain/EH/network checks onto `arma3server_x64.exe` (~25 s cold / ~5–10 s warm via probe-only `-filePatching` + `allowFunctionsRecompile` + `#restart`), and puts visual/input/audio/feel truth strictly on human hosted/dedicated play. Prevents both slow feedback loops and false-green offline mirages.
- **Keep broad SQF-VM regression suites alongside engine tests (rejected):** The 226-file / 1.5 MB test tower grew to 2.25× production `Code/EOT/*.sqf` while letting 41 real hosted defects (incl. 23 `EntityDeleted` pairs, missing wheel actions, silent checkpoints, and risk-free civilian clothes) slip through.
- **Drop SQF-VM completely (rejected):** Pure deterministic functions (radio signal math, hearing table, clothing/visual descriptions, Runner Alert decay, attack-token cooldowns, report fact-tuples) still benefit from sub-10 s offline tests.
- **Automate local GUI client launches (`M0-client`) or install Intercept/Pythia/ArmaDebugEngine (rejected):** `M0-client` stalled before `CfgMovesMaleSdr` load, and native C++/Python engine extensions add brittle non-shipping overhead. `arma3diag_x64.exe` disables multiplayer by design.

## Tier Structure

1. **Tier 0 — Offline (`<10 s`, safe under no-launch hold):**
   - `hemtt check` (once installed during implementation setup, with minimal wrapper config verified for the mission layout) for real SQF/config/macro/unknown-EH lints.
   - One small Python repo-invariant script enforcing `EntityDeleted` `_this` safety (`Object` vs `Array`), banned global coordinate broadcasts, Phase 1 50-file ceiling, and strict ordered assertion manifests.
   - Tiny pure-function SQF-VM unit tests strictly for side-effect-free math/state tables (zero mocked `createUnit`, `checkVisibility`, `getRoadInfo`, or git-blob pinning).
2. **Tier 1 — Fast Real-Engine Smoke Harness (`tools/verify/smoke.ps1`, 90 s cold / 30 s warm hard caps):**
   - Altis Dedicated Server (`-autoInit`, `persistent = 1`, `loopback = 1`) in **both** `Standalone` and `LAMBS_ESCAPE`, with early-exit RPT sentinel polling (`EOT_PROBE|*|complete` / `EOT_PROBE|FAIL`), `ScriptError` mission EH + `diag_stacktrace`, probe-only `-filePatching` + `allowFunctionsRecompile = 1` + `#restart`, and a **mandatory packed-PBO pass** before any milestone handoff.
   - **Phase 1 probe manifest (6 + 1):** `core_boot` (no 10-polo start box, restored `AmbientPatrols`/`MilitaryTraffic`/`RoadBlocks`, `EntityDeleted` `Object`+`Array` check), `escape_ops` (3 operations terrain/defender/Lead validity), `clothing_swap` (real WEST container/uniform swap), `disguise_challenge_runner` (comply + bolt/warning shot/Runner Alert, no coord leak, no magic freeze), `custody_jailhouse` (designated building, locker, fast-cut escort, Solo vs Rescue-Triggered Breakout), `save_return_sanity` (minimal round-trip unlock check once save hook exists), and `mp_hc_locality` (local Headless Client `remoteExec`, unauthorized-sender rejection, `publicVariable` leak check on RPC/ownership changes and phase gates).
   - **Performance guardrail (`Q209` #1):** log settled `diag_fps` / `diag_fpsMin` over a 10 s window (`<30` warn, `<20` fail after warm-up). Reserve `arma3serverprofiling_x64.exe` + `diag_captureFrameToFile` strictly for investigating real regressions.
   - **RPT error policy:** zero tolerance on `ScriptError` EH events, `Error in expression`, `Generic error in expression`, `EntityDeleted`, and any mission/`EOT_`/`A3E_`/`LESC_` error line. Tiny version-pinned allowlist **only** for known benign vanilla/CBA/LAMBS startup warnings (always printed with counts in `report.json`).
   - **Bundle:** each run emits one timestamped `evidence/<run-id>/report.json` capturing commit, dirty flag, PBO hash, mode, highest proven rung, RPT path, and ordered assertion diff.
   - **Deferred / skipped:** SteamCMD App `233780` optional after hold lifts; Intercept, Pythia, ArmaDebugEngine, `arma3diag_x64.exe` (MP), and automated GUI `M0-client` skipped.
3. **Tier 2 — Focused Human Client Checklist (5–15 min):**
   - Covers *only* what servers and HC cannot observe: scroll-wheel & `Ctrl+scroll` visibility (surrender, interrogation replies, radio controls, clothes swap), world-acquired clothing visual/pocket behavior, radio live transcript/5-bar icon/quiet squelch/justified freq changes/bottom guard captions, checkpoint stopping cues & bolt-vs-comply feel, dismount/prone/camera/turning recovery after wake or save/return, and a **single-mission-load RPT capture** (no concatenated restarts).
   - Salvage a slimmed `EOT/acceptance/field/` RPT correlator plus flag-gated anonymous `wheel`-vs-`key` input tracing (removing the old `EOT_Altis_Playtest`-only hardcode, toggleable off for final public PBOs).
   - Targeted Tier 2 checks run on intermediate player-facing milestones; full dual-mode (`Standalone` + `LAMBS_ESCAPE`) continuous runs gate Phase 1 exit.

## Consequences

- **Four-rung hard ceiling:** Every defect/check carries exactly one highest proven rung (`OFFLINE` → `ENGINE-HEADLESS` → `HOSTED-HUMAN` → `MP-SIGN-OFF`). `OFFLINE` may never be reported as "working", "verified", "fixed", or "playable" — only `unverified in-engine`.
- **Wheel vs key separation:** Keyboard shortcut receipts never count as wheel-action receipts; UI/audio/camera/animation/AI-feel items stay open until `HOSTED-HUMAN` passes.
- **Exact assertion inventory:** Every Tier 0 and Tier 1 probe declares an ordered manifest of expected assertions; any dropped or skipped assertion fails the run (closing the silent-omission defect from `b579e424`).
- **Immediate demotion:** Any new real-engine `ScriptError`, `EntityDeleted`, or player-reported blocker immediately demotes the build and invalidates the prior green claim until reproduced and fixed.
- **Two-stage no-launch hold lift:** Stage 1 (headless-only local `arma3server_x64.exe` ± HC with `-noSound -noSplash -world=empty -loopback=1` in isolated `test-profiles/`) requires explicit owner authorization separately from Stage 2 (any GUI client launch or hosted session). Agents never hijack desktop/clipboard or touch installed missions, Steam saves, or staged builds.
- **Legacy assets:** Leave `source/EOT/tests/` (226 files) archived untouched. Historical `SMOKE-TESTS.md` and `GAMEPLAY-ACCEPTANCE.md` are archived in `docs/archive/`.
