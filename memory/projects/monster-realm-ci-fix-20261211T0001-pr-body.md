`master` 77c00ad5 (PR #966) is red on run 48668750273 for two unrelated reasons. This PR fixes both: a lockfile bump, and a test-only change to one e2e fixture. No product code changes.

## What changed

**1. `cargo audit` (rust job).** `serde_json` 1.0.154 → 1.0.157 in `Cargo.lock` (`cargo update -p serde_json --precise 1.0.157`), which clears RUSTSEC-2026-0649, -0650 and -0659. Lockfile only: the workspace asks for `"1"` and the vendored spacetimedb for `"1.0.128"`, and `evals/determinism-teeth/Cargo.lock` has no `serde_json`. No audit ignore. The chrono/humantime/anyhow warnings are as on `master`.

**2. `remote-walk.spec.ts`, the held walk [np-a.9] (e2e-shard 2).** Not a wr261204-w defect, so nothing is reverted. The cause is the test's fixture, and it dates from wr261204-d (#939):

- The fixture held the walker's sends and flushed **all** of them on the walker's Idle row. Since #939 the client sends one step behind an unanswered one once its link measures slow, so two steps went out together and the watcher got two position changes on consecutive ticks (tiles 4 and 5).
- After such a pair the watcher reads a one-step cadence, covers its half-tile continuation in half a step, and stands still **117 to 133 ms** in the two-step gap that follows. This happens on every run.
- The test measures up to the key release. On an idle machine the release comes 20–40 ms after tile 6 and cuts the stall to 33–50 ms; on the CI runners it came 90–154 ms after, and the 100 ms bound failed.
- The same failure is on three trees before #966 (runs 47493497922, 47503231987, 47664050437). Replaying the CI arrival stream through the real store and resolver reproduces the CI frames to the millisecond.

The fix makes the fixture deliver the stream the bound is stated for (wr261204-w.7: a step every other tick with an Idle row between steps):

- The WebSocket route holds each `enqueue_move` call, and each of the walker's own Idle rows releases exactly one. Every step now misses exactly one tick, including the one sent behind an unanswered step. A message that is not a step (the `release_move` call) goes with the step it was sent behind.
- Tester-authored preconditions: the run is INCONCLUSIVE if the key was released before the third position change, and fails as a PRECONDITION if two changes ending by the release are under 1.5 steps apart. A FIXTURE check fails the run if the route did not recognise every step the walker sent.
- **The 100 ms assertion (`toBeLessThan(stepMs / 2)`), its span and its message are unchanged.** The checked span now holds two whole two-step gaps (before: one, then the pair).

## Acceptance

Acceptance: 9/9 met, 0 deferred, 0 unmet — ci-fix-20261211T0001 seed:e3b0c44298fc1c14

| Gate | What | Evidence |
|---|---|---|
| X1 | lockfile resolves `serde_json` ≥ 1.0.157 (`cargo tree --locked`) | `serde_json v1.0.157` |
| X2 | cargo-audit 0.22.2: base exit 1 (3 vulnerabilities), head exit 0 | `gates/ci-fix-20261211T0001.cargo-audit.log:82` |
| X3 | diagnosis with evidence | `gates/ci-fix-20261211T0001.proofs.md:29` |
| X4 | the new precondition is red 10 of 10 on the unfixed fixture | `gates/ci-fix-20261211T0001.red-proof.log:325` |
| X5 | `remote-walk.spec.ts --repeat-each=10` at head: 20 passed | `gates/ci-fix-20261211T0001.e2e-remote-walk-repeat10.log:54` |
| X6 | the same with the Playwright tree pinned to two CPUs: 20 passed | `gates/ci-fix-20261211T0001.e2e-remote-walk-repeat10-2cpu.log:54` |
| X7 | the 100 ms bound still bites: four client mutants red on every run | `gates/ci-fix-20261211T0001.bite-proof.log:69` |
| X8 | no assertion, matcher, bound or wait deleted; the bound is in the file once | `X8:NO-ORACLE-DELETED bound=1` |
| X9 | `just ci` | `validate.mjs: 9 check(s), 0 failed, 0 skipped` |

(Paths are under the harness `memory/projects/`.)

Measured stand-stills on the held walk:

| Tree | Idle machine | Two CPUs |
|---|---|---|
| unfixed fixture, up to the release (what the test reads) | 33–50 ms | 34–100 ms |
| unfixed fixture, whole walk | 117–133 ms | 34–133 ms |
| this PR, whole walk | 33 ms | 17–50 ms |
| this PR + renderer that never continues a walk | 117–133 ms (red) | 117–133 ms (red) |
| this PR + snapshot per same-tile row / `held` false on Idle rows / window 1.5 steps | 183–200 / 117 / 167–200 ms (red) | not run |

## Gate

- `just ci` at 62e0e309: exit 0 (`gates/ci-fix-20261211T0001.just-ci.log`), run a second time by `mr-gates check`.
- `just e2e-shards` (whole suite, 8 shards) at 62e0e309: 300 passed, 1 skipped, exit 0 (`gates/ci-fix-20261211T0001.e2e-shards.log`).
- Remote CI run 48689387371 at 62e0e309: success. All 12 checks pass, including `rust` (step `SCA (cargo audit)`: success) and `e2e-shard (1)` to `(5)` (the held walk is in shard 2). The merge is the supervisor's.

## Lenses

- Plan: reviewer (sound with changes) and red-team (holds with changes). Adopted: fixture state reset at the start of the held walk and a release ignored once the hold ends; a floor on the checked span; a check that the route recognised every step; the mutants re-run on the fixed stream as a gate.
- Artifact: reviewer (approve with changes), red-team (holds with changes), verifier (PASS, with its own 20 of 20 re-run). Fixed: the observer's row key now carries the acked sequence, so a turn in place that changes neither tile, facing nor action cannot leave a step held; the `finally` order is as on `master`; four comments restated.
- Not applied, with the reason:
  - *Measure the consecutive-tick precondition on the route's forward times, not the watcher's frames.* Kept on the watcher's frames: that is the clock the remote's cadence is read on. The margin to healthy gaps is about 65 ms (366–434 ms measured against 300 ms), so a watcher stall longer than that at one arrival fails the run as a PRECONDITION.
  - *Count held and immediately-forwarded steps separately.* The stream preconditions already fail a stream that was not held.
- reducer-security-auditor, desync-guard, /simplify: not run. The diff is one lockfile entry and one Playwright spec.

Tester findings: (1) defect in the brief, the first-to-second change gap was excluded by the criterion text — corrected, the check covers it; (2) question, the precondition depends on tile 5 arriving before the release — confirmed on all 10 red runs; (3) question, release exactly at the third change passes — accepted.

plan-delta:
- The "Idle row between EVERY pair of changes" precondition was dropped in plan review: the 1.5-step floor already implies an empty-queue tick, and a per-gap Idle sighting on the watcher adds a way to fail on a loaded runner. The existing "most" check is unchanged.
- The span floor is the third position change (one whole gap), not the fourth: the fourth sits 20–100 ms before the release.

touches-delta: none (`mr-touches scope`: IN-SCOPE; the diff is `Cargo.lock` and `client/e2e/remote-walk.spec.ts`; `Cargo.toml`, `evals/determinism-teeth/Cargo.lock` and `client/src/net/` are declared and unchanged).

boyscout-delta: none.

comment-scan: CLEAN.

Follow-ups (spec notes, `mr-gates notes list --slice ci-fix-20261211T0001`):
- n1 → `R-ci-fix-20261211T0001-NOTE86B2B4` (netcode-determinism/LOW, my rating): the 117–133 ms stand-still after two changes on consecutive ticks and then a two-step gap is real product behaviour. It is under np-a.9's STEP_MS bound, and a real link whose round trip sits near the slow-link threshold can produce the shape. No test pins it now; `client/src/render/` is outside this slice.
- n2: `docs/e2e-flakes.md` entry 4 is out of date (outside this slice's files).
- n3 → `R-wr261204-j-NPA9FLAKE`: fixed by this PR.

Decisions:
- wr261204-w.7's 100 ms bound is read as stated: for a step every other tick with an Idle row between steps. The fixture now delivers that stream for the whole walk. This is a default the operator may overrule.

Risks:
- The fixture recognises a step by the reducer name `enqueue_move` in the frame. If the SDK stops sending names as text, the FIXTURE check fails and names the cause.
- With two steps in flight the key release is read about 20–100 ms after tile 5, one tile earlier than before relative to the arrivals.

Items: none

not-verified:
- The held walk passed once on a CI runner (run 48689387371). Its pass rate there over many runs is not measured; the local evidence is 20 of 20 under a two-CPU pin.
- The three secondary mutants under the two-CPU pin, and all four on a CI runner.
- The red proof ran on the tester's uncommitted edit over 3b3eb686, committed unchanged as 8bdb5e7d right after.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
