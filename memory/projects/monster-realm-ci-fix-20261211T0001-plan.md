# ci-fix-20261211T0001 — plan (master 77c00ad5 red on run 48668750273: cargo audit + remote-walk np-a.9)

Diagnosis and measurements: `gates/ci-fix-20261211T0001.proofs.md` (read it first).

## Part 1 — SCA (done, commit 3b3eb686)
`cargo update -p serde_json --precise 1.0.157`, lockfile only (workspace asks "1", vendored spacetimedb "1.0.128";
`evals/determinism-teeth/Cargo.lock` has no serde_json). cargo-audit 0.22.2: base exit 1 (3 vulnerabilities), head exit 0
(`gates/ci-fix-20261211T0001.cargo-audit.log`). No audit ignore. `Cargo.toml` untouched.

## Part 2 — remote-walk held walk (touches: client/e2e/remote-walk.spec.ts ONLY; no product code)
Not a wr261204-w defect, so no revert: three of the four red runs are on trees before #966, and the stall replays from
the arrival stream alone. The cause is the fixture: since wr261204-d the walker sends one step behind an unanswered one,
the fixture's flush-all release sends both at once, the watcher gets two changes on consecutive ticks, and the gap after
that pair stands still 117 to 133 ms on every run (a half-tile continuation at a one-step cadence). The test passes only
when the key release cuts the measured span short of 100 ms.

Fix the stream, keep the assertion:
1. FIXTURE (implementer). Held sends become `{ step, send }` entries. A message is a step when its frame carries the
   reducer name `enqueue_move` (the SDK's CallReducer has the name as a string; measured: 36-byte frames, the
   `release_move` call is 26). `releaseOneWalkerStep()` forwards the oldest held step plus every other message queued
   up to the next step; a message that is not a step is held only behind a held step (order kept). A release that
   finds no held step is owed to the next step (the page's call and the routed frame are two channels). The page
   observer releases one step per FRESH Idle own row (row key tile+facing+action differs from the row the last release
   used) while it has sent more steps than it released; the standing start and the step after the turn still go at once
   (their Idle rows are fresh). The `finally` flush-all stays.
   Result (measured, 10/10 idle and 10/10 on two CPUs): changes two steps apart for the whole walk, an Idle row between
   every pair, longest stand-still over the whole walk 17 to 50 ms; release now falls about 20 to 100 ms after tile 5,
   so the checked span is two whole two-step gaps (was one, then the pair).
2. GATING PRECONDITIONS (tester, red first on the unfixed fixture — deterministic, the pair is there on every run):
   - an Idle row on the same tile between EVERY two consecutive position changes from the second change on
     (was: most);
   - no two position changes less than 1.5 steps apart from the second change on (new).
   Existing preconditions (median in [1.5, 2.5) steps, no gap of 2.5 steps in the span) stay.
3. UNCHANGED: the 100 ms assertion (`toBeLessThan(stepMs / 2)`), its message, its span, checkWalk, the unheld test.
4. Comments (header and test body) restated to the current behaviour.

## Not done / expected limits
- The renderer's 117 to 133 ms stand-still after a consecutive-tick pair followed by a two-step gap is product
  behaviour under np-a.9's STEP_MS bound; render/ is outside touches. Filed as a spec note + follow-up
  (netcode-determinism/LOW): cadence is read from the last two changes only.
- R-np-c2-npa9-continuation-tooth-margin (100 ms vs 133 ms for a never-continuing renderer) is untouched; the first
  checked gap is the same stream as before. Bite-proof re-run in the lens phase.

## Gates
X1 CHECK cargo tree: serde_json >= 1.0.157 · X2 MANUAL cargo-audit base 1 / head 0 · X3 MANUAL diagnosis proofs ·
X4 MANUAL red-proof (new preconditions red on the unfixed fixture) · X5 MANUAL remote-walk.spec.ts --repeat-each=10
green at head (and on two CPUs) · X6 MANUAL bound unrelaxed (spec line) · X7 CHECK just ci.

## Lenses
Plan: reviewer + red-team. Artifact: reviewer, red-team, verifier. reducer-security-auditor / desync-guard / simplify:
N/A (diff = one lockfile entry + one Playwright spec; no reducer, table, game-core, wasm or client runtime code).
