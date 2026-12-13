Closes **M-weekly-review-2026-12-11** (harness, doc-only, routine). All four slices are built: `wr261211-a` (claude-harness #353), `wr261211-c` (monster-realm #978), `wr261211-b` (#982), `wr261211-d` (#1002).

## What changed
- **Notes folded** into the spec, one commit per slice: b 2, c 10, d 5 (a had none). Done through `cmd_notes(..., _specs=<worktree>)` because the CLI's fold only writes to the main checkout's spec. `mr-gates notes harvest --spec-file M-weekly-review-2026-12-11.spec.md` then exited **rc 0**: `NOTES-HARVESTED (17 note(s), 12 follow-up row(s))`, at a2066ab7.
- **Spec deleted** (`specs/monster-realm-v2/M-weekly-review-2026-12-11.spec.md`). PLAN §9 names no unbuilt scope in it, so the whole file goes.
- **PLAN**: removed the milestone from §9 and renumbered it 1..13; added a §Built line under "Follow-up rounds".
- **structure.spec.md: no change.** The milestone's prune-close record (`mr-prune close`) has `section none`: its 3 rows are all `report` (orphan-protected `MoveApplyPin` / `move_apply_pin` / `pin_move_apply` in `server-module/src/movement.rs`). The stored record was stale, taken at a1123e0d, before wr261211-d. `mr-prune close` runs only once per label, so I regenerated it into a `mktemp -d` sandbox (`/tmp/tmp.TeEg4YQunw`, left in place) against game origin/master e9abee24, then copied it over `$MEM/prune/close/M-weekly-review-2026-12-11.json`. The stale copy is kept at `/tmp/tmp.TeEg4YQunw/stale-record.json`.
- **Deleted 7 uncited untracked `$MEM` records**: `monster-realm-wr261211-{b,c}-*` (plan, pr-body, tester-brief, plus c-progress). There were no `-a` or `-d` records in `$MEM`.

## decisions
None missing. The milestone's lasting decisions are already on game origin/master `docs/DECISIONS.md`:
- The tactical-privacy entry ("Deploy is reveal-by-copy …"): the other side's team **and monster-id list** stay empty until the reveal, including after a battle finishes without leaving Deploying (`rounds` = 0). This is wr261211-b.
- "One character per account in a world: a check under a handle another identity holds moves the character", amended for the unlink erase. Here wr261211-c's refusal is superseded by wr261211-d, #976 is settled, and the sweep defaults are listed as open on **monster-realm#997**.

wr261211-a's lasting rule is the harness `standards/testing-tdd.md` Determinism line itself (#353).

**monster-realm#997 stays OPEN and unresolved.** Its follow-up rows stay open in the registry: R-wr261211-d-NOTE004FF5, -NOTE48ABDA, -NOTEDB30DB, -NOTEE6D4D6, along with the other 8 R-wr261211-{b,c}-* rows (X5 checks all 12 are open). The notes stay in `$MEM/gates/*.notes.jsonl`.

## Acceptance
Acceptance: 6/6 met, 0 deferred, 0 unmet — close-M-weekly-review-2026-12-11 seed:e3b0c44298fc1c14

Gate: `memory/projects/mr-selfcheck` → **SELFCHECK-OK**; no mr-* tool touched or added. Harness `just ci` rc 0, but it is not the gate. Per-gate probe: `$MEM/gates/close-M-weekly-review-2026-12-11.probe.mjs` (x2..x6).
Note for the supervisor's re-run: mr-selfcheck took ~177 s here, over `check_timeout_s` 120. X1 passed with `mr-gates check --timeout 400`.

Items: none
touches-delta: none (the diff is the spec deletion and PLAN.md)
boyscout-delta: none
comment-scan: CLEAN
not-verified: none
risks: Existing stale `PLAN §9 item N` references in M-local-play.spec.md:67 and M-postgate-client-coverage.spec.md:4 were already wrong before this PR and are outside touches. The renumber happens to make game-design.md:334 ("item 9" = Closed beta) true again. SELFCHECK-NOTE residual-dead-target R-wr261204-j-wr261204-j.2 is pre-existing and not this milestone's. R-weekly-review-2026-12-11-F1 is left undispositioned on purpose: its game half is absorbed by the live `wr261204-y2` section.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
