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

### rb-167 — the held-walk watcher test sets up its stream reliably under load (from wr261204-z1c NOTEDE0BBB)
`touches: client/e2e/remote-walk.spec.ts, scripts/e2e-shard-union.mjs, scripts/e2e-shard-union.test.mjs, docs/DECISIONS.md`
`after:` — · source: wr261204-z1c · residual: R-wr261204-z1c-NOTEDE0BBB
`category: loop-ops · severity: MED`

type: feature · tier: hard · size: M
closes: R-wr261204-z1c-NOTEDE0BBB

Measured at `f197387a`:

- The test "with a step every other tick and an Idle row between steps …" (np-a.9,
  `client/e2e/remote-walk.spec.ts:535`, in a `describe.serial` block at `:252`) holds the walker's
  `enqueue_move` frames in a `routeWebSocket` (`:272-288`). An observer on the walker page
  (`:588-611`) releases one held step `RELEASE_DELAY_MS` = 100 ms (`:123`) after each new Idle row of
  the walker, and the release crosses page → Playwright process → route → server (`:604-606`). No
  client or server code is part of the delay; `holdWalkerSends` and `RELEASE_DELAY_MS` have no other
  user in `client/e2e`.
- The server tick is 200 ms (`STEP_MS`, `game-core/src/world.rs:14`). A held step arriving `L` ms after
  the previous slot's end is dated `min(L, ALLOW_MS = 50)` ms before its arrival for L ≤ 200 (`:265`,
  `next_held_slot` `:496-510`; past `LATE_STEP_SPAN_MS` the back-dating tapers to 0 at 250 ms;
  wr261204-y6.1). A step must reach the server more than 50 ms and less than 200 ms after the tick that
  wrote the Idle row to miss exactly one tick (`remote-walk.spec.ts:115-122`, `:539-545`); past 200 ms
  it misses two.
- Estimated, not measured: a release arrives about 110-135 ms after its tick. Every delay that load
  adds is positive (the row seen late, the timer late, the release trip late), so load pushes
  arrivals only toward the 200 ms edge.
- The failing master run (7a4abc15, 2026-12-18) crossed that edge: arrivals
  `1@2624 2@3074 3@3457 4@4090 5@4474 6@4890 7@5457`; the 3→5 span is 1017 ms where two two-step
  gaps are 800 ms, a whole extra tick, so a step really missed two ticks (a watcher frame stall would
  lengthen one gap and shorten the next). The check that threw is `gap >= 2.5 * stepMs` (`:672-684`);
  the PR-run message "about two steps apart, not three" is the same event seen through the median
  (`:660-669`). Root cause, unmeasured: on a loaded runner one release in a six-step walk is held up
  65 ms or more.
- The PRECONDITION block (`:634-707`, its `PRECONDITION:` and `INCONCLUSIVE:` checks) checks the
  stream after the walk; the drawing is asserted after it by `checkWalk` (`:469-533`) and
  `expectFourDeepRing` (`:712`). No drawing check is the one that fails. Playwright retries nothing
  (`client/playwright.config.ts`, no `retries`; `timeout: 45_000` at `:23`). The next test (`:715`)
  starts from the walker's end tile, (7,1). `walk()` refuses a target of x = 1
  (`target > CORRIDOR_MIN_X`, `:370`, `CORRIDOR_MIN_X = 1` at `:95`).
- CI's listing of tests that passed only on a rerun is `scripts/e2e-shard-union.mjs` (a step-summary
  table and one `::warning` annotation per test, from attempt statuses, not annotations);
  `docs/DECISIONS.md:2691` ("The e2e job lists the tests that passed only on a rerun …") says a rerun
  of failed jobs is the only second attempt.
- The harness rule: flaky tests are quarantined loudly, not silently retried
  (`standards/testing-tdd.md`). A repeated setup is allowed here only because the assertions under
  test are never repeated and every repeat is listed where a rerun-passed test is.

Criteria:

- **rb-167.1:** WHEN the held walk is set up, THE SYSTEM SHALL release each held step `RELEASE_DELAY_MS`
  after the walker's Idle row, with `RELEASE_DELAY_MS` set from at least 20 idle runs of a recorded
  measurement of each step's arrival after its tick (the instrument and its clock named in the
  `RELEASE_DELAY_MS` doc comment with the figures), so that the median measured arrival is under
  125 ms after its tick and every measured arrival is over 50 ms after it.
- **rb-167.2:** WHEN a held walk's stream fails a check of the PRECONDITION block (its `PRECONDITION:` and
  `INCONCLUSIVE:` checks), THE SYSTEM SHALL record the attempt with the failed check and its arrival
  log, walk the walker back unheld to the start tile, and run the held walk again, up to 3 attempts
  in all, running the drawing assertions (`checkWalk`, `expectFourDeepRing`) on the first attempt
  whose stream meets every check; and SHALL list each repeated setup in the CI `e2e` job's step
  summary and as a `::warning` annotation, as a rerun-passed test is listed.
- **rb-167.3:** WHEN all 3 attempts fail a check, THE SYSTEM SHALL fail the test with a message that
  begins `SETUP:` and lists each attempt's failed check and arrival log.
- **rb-167.4:** WHEN a drawing assertion or the FIXTURE check fails on any attempt, THE SYSTEM SHALL fail
  the test at once with that assertion's own message and no further attempt, with every threshold and
  assertion of np-a.9 as at `f197387a` (`1.5 * stepMs`, `2.5 * stepMs`, `ON_TILE_EPS`, ring depth 4);
  and SHALL leave the walker's sends unheld when the test ends, passed or failed, and the walker on
  (7,1) when it passes.
- **rb-167.5:** THE SYSTEM SHALL state in `docs/DECISIONS.md`'s entry "The e2e job lists the tests that
  passed only on a rerun …", rewritten in place, that np-a.9 repeats its setup at most three times,
  never its assertions, and that each repeat is listed with the rerun-passed tests.

Tests:

- `just e2e e2e/remote-walk.spec.ts -g 'step every other tick' --repeat-each=20` (`-g 'np-a.9'`
  also matches `:715`), idle and then with every CPU busy (`nproc` copies of `node -e "for(;;){}"`,
  stopped by PID). Red before the fix: at least one `PRECONDITION:` failure in the loaded run (raise
  the load until it shows, and record it). Green: 20 of 20 under load, the repeated setups counted;
  idle, no repeat.
- rb-167.3: a deliberate fault (`RELEASE_DELAY_MS` set to 300, so every step misses two ticks) fails
  with a message beginning `SETUP:` naming 3 attempts and their arrival logs, and no drawing message.
- rb-167.4: a deliberate fault (the `ahead` bound in `checkWalk` set to 0) fails on attempt 1 with the
  assertion's own message and no `SETUP:` line.
- rb-167.2's listing: `scripts/e2e-shard-union.test.mjs` over a report whose passing np-a.9 result
  carries repeated setups: a step-summary row and a `::warning` line each; a report with none lists
  nothing.
- `node scripts/e2e-lint.mjs` (no new fixed wait: the walk back is its own key hold waiting on the
  walker's tile, since `walk` refuses (1,1)) and `just ci`. A `test.setTimeout` covers three attempts.

### rb-166 — local runs publish with an identity the local host issued, not the operator's cloud login (from wr261204-z1c NOTE45FCD4)
`touches: scripts/local-host-login.mjs, scripts/local-host-login.d.mts, scripts/local-host-login.test.mjs, scripts/net-experiment/run.mjs, docs/net-experiment.md, justfile, justfile.test.mjs, client/e2e/global-setup.ts, client/src/e2eGlobalSetup.test.ts, evals/account-e2e.eval.mjs, scripts/account-e2e-marker.test.mjs, README.md, docs/runbooks/playtest-ops.md, docs/local-play-transport-security.md, docs/DECISIONS.md`
`after:` — · source: wr261204-z1c · residual: R-wr261204-z1c-NOTE45FCD4
`category: loop-ops · severity: HIGH`

type: feature · tier: hard · size: M
closes: R-wr261204-z1c-NOTE45FCD4

Operator ruling 2026-12-18: local runs must not depend on SpacetimeDB's cloud services. That day a
fresh local host (`spacetimedb-standalone` 2.16.1) refused the token the `spacetime` CLI saved at
`spacetime login` ("Invalid token: InvalidSignature", HTTP 401): the cloud's signing keys rotated.

Measured at `f197387a`:

- The overnight runner already avoids the saved login. `Night.login()`
  (`scripts/net-experiment/run.mjs:385-408`) POSTs `<host>/v1/identity`, then runs
  `spacetime --config-path <run-dir>/cli.toml login --token <token>` into a `.part` file and renames
  it into place; `cell.mjs:320-325` runs every later call with `--config-path`. It is a method of the
  runner's class, so no other script can call it, and it keeps an existing config without asking
  whether the host still accepts it (`:386`).
- The CLI 2.16.1 keeps its config under `$XDG_CONFIG_HOME/spacetime/cli.toml` when that variable is
  set (checked 2026-12-18: `XDG_CONFIG_HOME=<dir> spacetime server list` wrote
  `<dir>/spacetime/cli.toml`). `XDG_DATA_HOME` must stay as it is: the `spacetime` wrapper finds its
  installed versions there. `--config-path` has no environment variable. Unverified: the default
  server of a fresh config (`local` or `maincloud`), so every call names its server.
- An exported `XDG_CONFIG_HOME` reaches every child process (Chromium, git, vite); a config directory
  holding only `spacetime/` keeps that effect small, which is accepted. Playwright (`@playwright/test`
  1.65.1, `client/package-lock.json:838`) runs `globalSetup` in the runner process and forks the
  workers afterwards with `{...process.env}` (`node_modules/playwright/lib/runner/index.js:1998-2006,
  :5735, :6603-6609`), so a variable set in `globalSetup` reaches every spec; no spec passes an
  environment without `process.env` (`signin-gate.spec.ts:193`, `:706`).
- CI has no operator login: `ci.yml:201` and `nightly.yml:217,256,293` start
  `spacetime start --in-memory` and publish with a bare `spacetime publish`, and the CLI, finding no
  saved token, logs in to the local server itself (upstream `get_login_token_or_log_in`, read at
  v2.1.0, not at 2.16.1). So the failure is only a machine whose default config holds the cloud
  token.
- Callers that use the CLI's default config today:
  - `justfile:374-375` (`publish`, which names no `-s`; `README.md:111-115`), `:638` (`load-host`),
    `:672-673` (`playtest-up`), `:722-723` (`playtest-wipe`): `spacetime publish` and `spacetime call`.
  - `scripts/playtest-report.mjs:344` (recipe `playtest-report`, `justfile:740`) and
    `scripts/verify-release-reducers.mjs:309` (recipe `playtest-verify-release`, also run inside
    `playtest-up`/`playtest-wipe`) read the playtest host as its owner; `scripts/smoke-republish.sh`
    (nightly, `justfile:596`) publishes.
  - `client/e2e/global-setup.ts:75` publishes; the specs then run owner-only `spacetime sql`/`call`
    as that identity with no config flag (`client/e2e/stdb.ts:40,63`, thirteen other specs and
    `signin-gate.spec.ts`, which publishes again at `:670-675` and runs `sql`/`logs` at `:412-425`).
  - `evals/account-e2e.eval.mjs`: publishes at `:2842,2912,2948,3140`, `sql` at
    `:2734,2744,3209,3247`, an owner `call … join_game` at `:3556`, its host started at `:3125`; its
    `run`/`runAsync` helpers (`:2115,2134`) inherit `process.env`. `just ci` runs it (`justfile:93`).
- A host-issued identity owns each database it publishes, and another identity's
  `publish --delete-data` is refused. Worktrees run against one shared host on :3000, `just
  e2e-shards` (`justfile:391`) runs 8 `globalSetup`s against one host at once, and a host restarted
  on new keys refuses an old token (`docs/local-play.md:214-216`). There is no ignored state
  directory in the repo today.
- Already host-issued, out of scope: `evals/account-e2e.eval.mjs:2769` (`hostMintedToken`),
  `sim-harness/src/bin/mr_load_driver.rs:2848`. Nothing local publishes to maincloud.
- Lines that become false: `README.md:111-122`, `docs/runbooks/playtest-ops.md:41-42,110-111,124-125`
  ("run it as the identity that should own the database"), `docs/local-play-transport-security.md:78`
  (the playtest owner's login is `~/.config/spacetime/cli.toml`, a threat-model asset line).

Criteria:

- **rb-166.1:** WHEN the shared login helper is given a loopback host's URL and a config path, THE SYSTEM
  SHALL keep an existing config whose token that host accepts, and otherwise POST `/v1/identity` to
  that host, store the token it returns with `spacetime --config-path <path> login --token`, and write
  the config whole (mode 0600) or not at all; it SHALL leave the CLI's default config untouched,
  refuse with the host's status or "no token" when the host does not answer with one, and give
  concurrent callers for one path one identity; and the overnight runner SHALL log in through that
  same helper.
- **rb-166.2:** WHEN `just publish` (which SHALL publish and call with `-s "${STDB_SERVER:-local}"`),
  `load-host`, `playtest-up`, `playtest-wipe`, `playtest-verify-release`, `playtest-report` or
  `smoke-republish` runs against a loopback server (`local`, or an http(s) URL on 127.0.0.1,
  localhost or [::1]; any other nickname is not loopback), THE SYSTEM SHALL log in to that host and run
  every `spacetime` call of the recipe against one CLI config per host (keyed by host and port) under
  `${XDG_STATE_HOME:-$HOME/.local/state}/monster-realm/`, shared by every worktree, and SHALL leave a
  non-loopback server on the operator's login.
- **rb-166.3:** WHEN the e2e `globalSetup` publishes to a loopback `STDB_SERVER`, THE SYSTEM SHALL log
  in to it first through that per-host config and SHALL make the publish and every later owner
  `spacetime sql`/`call`/`logs` of the specs run against it, with no spec naming a config; and
  `just e2e-shards` SHALL log in once before it starts the shards.
- **rb-166.4:** WHEN the account-e2e eval starts its host, THE SYSTEM SHALL log in to it and run every
  `spacetime` invocation except `start` (publishes, `sql` and `call`) against a CLI config inside its
  run directory.
- **rb-166.5:** WHEN a recipe or the e2e `globalSetup` publishes to a loopback database another identity
  owns, THE SYSTEM SHALL fail naming the database and that it has another owner, and SHALL NOT retry
  with a new identity or delete data.
- **rb-166.6:** WHEN the CLI's default config holds a token the local host refuses, THE SYSTEM SHALL
  pass the account-e2e eval and the `just e2e-shards` suite, and SHALL leave that default config
  unchanged.
- **rb-166.7:** THE SYSTEM SHALL record in `docs/DECISIONS.md` that local runs own loopback databases
  with a host-issued identity per host and never the operator's cloud login, and that the token on
  `login --token`'s argv while the CLI runs is accepted.

Tests:

- rb-166.1: `scripts/local-host-login.test.mjs`: an in-process HTTP server answering
  `POST /v1/identity` (and the check the helper uses to ask whether a token is accepted) and a
  recording `spacetime` stand-in first on `PATH`; the argv (`--config-path <part> login --token <t>`),
  the rename into place, mode 0600, no write under a scratch `XDG_CONFIG_HOME`, the refusals for a 500
  and for a body with no token, a token the stub refuses re-minted, an accepted one kept, two
  concurrent calls leaving one token; the runner's login goes through the helper.
- rb-166.2 and rb-166.5: `justfile.test.mjs`'s recording `spacetime` stand-in (`:32-45`) with a stub
  identity host: each recipe's recorded calls name the server and carry the per-host config,
  `login --token` ran first, a non-loopback server records no `login`, and a stand-in answering the
  publish with the CLI's not-owner refusal makes the recipe fail naming the database, with no second
  login or delete.
- rb-166.3: `client/src/e2eGlobalSetup.test.ts` (vitest) with an injected exec: `globalSetup` logs in
  before it publishes, the publish uses the per-host config, and the environment the specs inherit
  names it (`process.env` restored in `afterEach`).
- rb-166.4: `scripts/account-e2e-marker.test.mjs` over the eval's exported argv/env builder: every
  `spacetime` invocation but `start` carries the run directory's config.
- rb-166.6: a recorded run, the slice's CHECK: `XDG_CONFIG_HOME` set to a scratch directory whose
  `spacetime/cli.toml` holds a token no local host issued, then the account-e2e eval and the full
  `just e2e-shards` (it builds the `dev_reducers` module; `mr-gates check --timeout 2700`), then that
  `cli.toml` compared byte for byte.

### rb-165 — the release and CI checks look at what they claim to (rv-20261213t1116z cluster 2; from lpw-37 NOTE06009C)
`touches: justfile, justfile.test.mjs, evals/client-surface-privacy.eval.mjs, ARCHITECTURE.md, docs/local-play.md`
`after:` — · source: lpw-37 · residual: R-lpw-37-NOTE06009C
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-37-NOTE06009C, R-wr261127-a-NOTE5623D1, R-lpw-43-NOTE4D9A1A

Measured at `38920c20`:

- `module-definition` (`justfile:293`, in `just ci` at `justfile:14`, and run by CI at
  `.github/workflows/ci.yml:80`) builds the no-feature module and reads only its definition.
  `module-profile` (`justfile:162`) already prints an artefact's `profile=` and
  `enforces_ownership=` lines from its `mr_build_profile` section. `release-module` already checks
  its artefact's profile, but nothing checks the profile of the no-feature build in the real tree.
  `justfile.test.mjs` runs `module-definition` end to end over hand-made artefacts
  (`justfile.test.mjs:1043`).
- The `official_build` tests compile only under `official` without `world`
  (`server-module/src/world_binding_tests.rs:2758`). `test` (`justfile:32-48`), which CI runs as
  `just test` (`.github/workflows/ci.yml:51`), runs the `open_join`, `dev_reducers`,
  `load_test_zones` and `dev_issuers` sets only. `ARCHITECTURE.md:968-971` gives the command that
  runs them and says that no run of `just ci` includes it.
- `HIDDEN_TYPES` (`evals/client-surface-privacy.eval.mjs:81`) lists neither `WorldEgress` nor
  `HostCheckSchedule`, the two private row types lpw-43 added. The module's own tests already prove
  both tables private.
- `docs/local-play.md:592` describes what `just ci` checks of the no-feature build.

Criteria:

- **C2.1:** WHEN `just module-definition` builds the no-feature module, THE SYSTEM SHALL refuse an
  artefact whose build profile is not `profile=default` with `enforces_ownership=true`, naming the
  profile it found, and SHALL pass master's build as it does today.
- **C2.2:** WHEN `just test` runs, THE SYSTEM SHALL also run the `official_build` tests of
  `server-module/src/world_binding_tests.rs` on a build with only the `official` feature.
- **C2.3:** WHEN the client-surface privacy eval runs, THE SYSTEM SHALL treat `WorldEgress` and
  `HostCheckSchedule` as hidden types, so that a binding exposing either fails the eval.

Tests:

- `justfile.test.mjs`: `module-definition` over an artefact whose `mr_build_profile` says
  `profile=open_join` or `enforces_ownership=false` exits non-zero and names the profile. Over a
  default-profile artefact it passes.
- C2.2 adds no test over the recipe's text (a source-text scan protects no category,
  `standards/testing-tdd.md`): `just test`'s own output names the `official_build` tests it ran, and
  the review reads the recipe diff.
- `evals/client-surface-privacy.eval.mjs`: `just eval` stays green with both names in
  `HIDDEN_TYPES`, and a fixture binding that names `WorldEgress` from a public surface makes the
  eval fail.
