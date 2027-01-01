---
status: accepted
---

# Start Escape 2.0 on a clean additive branch off `f006a4ce`

Escape 2.0 will start on a new additive branch (`escape-2.0`) created from pinned upstream `CaptainPStar/co10_Escape` commit `f006a4ce` in a separate `git worktree`, leaving `source/` (`occupied-territory` at `5b34cdb` plus its dirty working tree) untouched as a read-only salvage reference. Instead of unwinding 78 modified upstream files, 351 fragmented `Code/EOT/*.sqf` files (61.8% ≤30 lines), and a monolithic `fn_request`/`fn_act`/`fn_dispatch` scheduler, Escape 2.0 keeps upstream's working core intact and selectively ports audited modules behind narrow hooks, targeting ~20–40 cohesive Phase 1 files (50-file review ceiling) across coarse `CfgFunctions` domain subclasses (`Radio`, `Memory`, `Custody`, `Operations`, `UI`, `Core`) with a single optional `LAMBS_ESCAPE` AI adapter seam.

## Considered Options

- **Clean additive branch off `f006a4ce` (chosen):** Keeps `AmbientPatrols`, `MilitaryTraffic`, `RoadBlocks`, prison breakout/alarm watchdogs, `fn_missionFlow.sqf` endings, and base extraction flows intact while eliminating the god-dispatcher, 1-stall economy, 49-file save/validation tower, and SQF-VM mock gravity.
- **Surgical rollback inside `occupied-territory` (rejected):** Too risky and costly to unwind 78 patched upstream files (`+1679/-1551`) and re-entangle 351 micro-files tied to the central dispatcher and schema-validation tower.
- **Heavier hybrid (rejected):** Blurrier ownership boundary makes it easy to re-introduce silent shadowing of upstream loops and drift back into micro-file sprawl.

## Consequences

- `source/` (`occupied-territory` + dirty tree) remains intact and unmodified as a salvage archive; new work happens in a separate `git worktree`.
- Edits to upstream `Code/functions/` stay strictly limited to verified bugs/null guards, `EOT_` namespace/CBA isolation, and thin single-line hooks with server sender validation.
- No monolithic action dispatcher, shared 2 ms scheduler, or bespoke Phase 1 save/validation tower may be recreated; each domain owns its RPCs and bounded loop.
- `LAMBS_ESCAPE` stays a separate optional addon PBO behind one adapter seam passing only quantized coordinates/heading and a revision token (never live player objects), preserving identical standalone fallback behavior.
- Any `EntityDeleted` mission event handler added on `escape-2.0` must handle both `Object` and `Array` `_this` payloads to prevent the 23 RPT error pairs seen in `b579e424`.
- Follow-up design tickets for radio/comms interception and persistent enemy memory must specify how upstream `SearchLeader` / `onEnemyDetected` integrates with or yields to the new `Radio` and `Memory` hooks.
