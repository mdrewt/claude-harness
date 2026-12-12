# Residuals — open follow-ups only

Open residuals only — a closed item's section is deleted; git history is the record;
categories/severity per standards/testing-tdd.md protected categories. When this file and the
append-only registry (mr-residuals.jsonl) disagree on category/severity, THIS file is the triage
record and wins.

New sections are written by `mr-gates residuals promote` from a DEFER that carried a
`[category/SEVERITY]` tag, and removed by `mr-gates residuals close` (or `residuals sweep
--apply`). Sections whose status says "carried by triage" descend from rb-* slices, so `promote`
refuses them by design (no follow-up chains): schedule them by HAND — fold into a milestone spec
or add a roadmap slice — and delete the section in that same doc-only PR. Every section carries
`EARS:` and `touches:` lines so a scheduled slice seeds a real acceptance ledger. Findings about
the checking apparatus are never tracked here.

<!-- PROMOTED SECTIONS APPEND BELOW THIS LINE -->

### rb-152 — account-e2e orphan sweep kills sibling slices' eval runs (from ts-6b-8 NOTEB33FB3, deferred 2026-11-13)
`touches: evals/account-e2e.eval.mjs, scripts/account-e2e-marker.test.mjs, justfile`
`after:` — · source: ts-6b-8 · residual: R-ts-6b-8-NOTEB33FB3
`category: loop-ops · severity: MED`

type: fix · tier: routine
closes: R-ts-6b-8-NOTEB33FB3

Operator priority (2026-12-11): queued at the head; launch it before other residual work. While it is
open, every pair of slices whose local gates overlap pays for it: concurrent builds kill each
other's eval runs, then wait on the shared SpacetimeDB lock.

Measured at `7d5007ba`:

- Seen on four slices so far. ts-6b-8 (2026-11-13, beside ts-6b-2 and ts-6b-4), rb-148 and rb-150
  (2026-12-12, beside each other and rb-151): each had its local `just ci` die three times at the
  eval step with exit 137. rb-151 lost a full `just ci` to the data-dir lock and waited out two
  9-minute polls for its siblings. Each build spent 29–39 of its ~43 wall-clock minutes waiting on
  or retrying the gate; the model worked about 14.
- **Cause A: the sweep kills a live sibling run.** `MARKER_FILE` (`evals/account-e2e.eval.mjs:100`)
  is `os.tmpdir()/mr-acct-e2e.pid`, one path for the whole machine. `runLivePhase` writes
  `process.pid` into it (`formatMarker`, about line 2784). That pid is the `node evals/run.mjs` runner,
  because `run.mjs` imports each eval in-process. At startup, `killOrphan()` (line 2448) SIGKILLs the
  recorded pid whenever it is alive. A second checkout's run therefore kills the first checkout's
  live runner.
- **The sweep also misses its own target.** A crashed run leaves the `spacetime start` child it
  spawned (line 2862) still running. `killOrphan` kills the recorded *runner* pid, never the child,
  so the orphan it exists to reap survives.
- **Cause B: the host shares the default data directory.** The eval spawns
  `spacetime start --in-memory --listen-addr 127.0.0.1:<port>` without `--data-dir`. Probed on
  2026-12-11: `--in-memory` still creates and locks `spacetime.pid` in its data directory, and
  `--data-dir D` moves that lock (and `config.toml`, `control-db`, `logs`) into `D`. So every run, and
  any orphan, takes `~/.local/share/spacetime/data/spacetime.pid`. A sibling's orphan, or an
  operator's playtest `spacetime start`, makes the next run fail with "spacetime did not become
  ready".
- Scope check: `git grep` finds no other eval, e2e spec or script that spawns `spacetime start` or
  writes a fixed pid marker. `parseMarker`/`formatMarker` (lines 1848-1860) are imported nowhere
  else.
- Tests for exported pure helpers of an eval live in `scripts/*.test.mjs`. They import from
  `../evals/…` the way `client/src/ui/privacyBanner.test.ts` does. They run through `just test`'s
  `door "scripts node suites" 9 189`, which checks the file count and a floor of passing tests, so a
  new file means updating both numbers.

Criteria:

- **C1.1:** WHEN two checkouts run the account-e2e eval at the same time, THE SYSTEM SHALL use a
  separate marker file for each checkout, derived from the realpath of its repo root, so that
  neither run reads or deletes the other's marker.
- **C1.2:** WHEN the account-e2e eval starts its SpacetimeDB host, THE SYSTEM SHALL pass `--data-dir`
  pointing at a directory inside that run's own temp directory, and SHALL NOT read or lock the
  default data directory.
- **C1.3:** WHEN the orphan sweep finds a marker, THE SYSTEM SHALL kill only the recorded host pid,
  and only when both hold: the recorded runner is not a live account-e2e runner (a live pid whose
  command line names `evals/run.mjs` or `account-e2e.eval.mjs`), and the host pid's command line
  names the recorded data directory. WHEN the recorded runner is live, THE SYSTEM SHALL NOT kill any
  process and SHALL fail with an error naming that pid. WHEN a process's details cannot be read, THE
  SYSTEM SHALL NOT kill it.
- **C1.4:** THE SYSTEM SHALL decide what the sweep does in one exported pure function that takes the
  parsed marker and the process probes as injected inputs (alive, command line). The marker path
  SHALL come from an exported pure function of the repo root. `scripts/account-e2e-marker.test.mjs`
  SHALL cover: no marker; a live runner (refuse); a dead runner with a matching host (kill the host);
  a dead runner whose host pid was recycled (no kill); a probe that cannot be read (no kill); and
  distinct marker paths for two repo roots. `just test`'s scripts door SHALL count the new file and
  re-derive its floor.
- **C1.5:** WHEN the full local gate runs (`just ci`, including all 15 evals), THE SYSTEM SHALL pass,
  and the account-e2e live phase SHALL pass on a machine where another SpacetimeDB process already
  holds the default data directory's lock.

Tests:

- C1.1–C1.4: the new `scripts/account-e2e-marker.test.mjs` tests the pure functions. It must fail
  before the fix: the functions do not exist yet, and today's behaviour is to kill a live runner.
- C1.2: the same test file pins the spawn arguments, through an exported pure builder of the
  `spacetime start` argv that the live phase uses.
- C1.5: `just ci` passes. Record one run as evidence in the PR: start a plain
  `spacetime start --listen-addr 127.0.0.1:<free port>` on the default data dir, then run
  `node evals/run.mjs` and show account-e2e passing. Optional, if the gate budget allows: two
  concurrent `node evals/run.mjs` runs from two worktrees, both passing.
- Out of scope: other evals and the Playwright e2e specs (none of them spawns a host). CI changes
  (CI runs one gate per job, so this race does not occur there).

### rb-149 — Stale docs, comments and the unused argon2 dependency left by lpw-20 outside its touches (from lpw-20 NOTE017FFE, deferred 2026-11-22)
`touches: server-module/Cargo.toml, Cargo.lock`
`after:` — · source: lpw-20 · residual: R-lpw-20-NOTE017FFE
`category: security-privacy · severity: LOW`

type: chore · tier: routine
closes: R-lpw-20-NOTE017FFE

Measured at `86008b55`:

- `server-module/Cargo.toml` declares `argon2 = { version = "0.5", default-features = false,
  features = ["alloc"] }`, and no `.rs` file in the workspace uses it: lpw-20 moved password
  hashing to `account-service`, which uses Node's built-in `crypto.argon2` (out of scope; it stays).
- The stale docs and comments the residual also named are gone at this base: the only remaining
  prose mention (`docs/account-service.md`) describes `account-service`, and is correct.

Criteria:

- **C1.1:** WHEN `server-module` is built, THE SYSTEM SHALL NOT depend on `argon2`, and `Cargo.lock`
  SHALL no longer list `argon2` or any crate that only `argon2` pulled in.
- **C1.2:** WHEN the server-module test suite and the module's wasm build run, THE SYSTEM SHALL pass
  them.

Tests:

- C1.1 is proven by the build: nothing names the crate (the PR shows the empty search), and the
  lockfile diff shows what left with it.
- C1.2: `cargo test -p server-module` and the project's wasm build gate pass.
