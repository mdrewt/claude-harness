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

### rb-162 — the account service's build context leaves out its local data, and .gitignore names only what exists (rv-20261212t0901z cluster 2; from acs-4 NOTEEB0ABC)
`touches: account-service/.dockerignore, .gitignore, account-service/src/buildContext.test.ts`
`after:` — · source: acs-4 · residual: R-acs-4-NOTEEB0ABC
`category: security-privacy · severity: LOW`

type: feature · tier: routine
closes: R-acs-4-NOTEEB0ABC, R-acs-4-NOTE72930F

Measured at `e9abee24`:

- The tree has no `.dockerignore` anywhere. Compose builds the service with `build: ../../account-service`
  as its context (`ops/auth/docker-compose.yml:28`), so `account-service/.data/`, which holds the
  local-dev database and private signing keys (`.gitignore` line 91), is sent to the Docker daemon.
  The Dockerfile copies only the package files and `src`, so today the keys do not reach the image. A
  `COPY . .` or the legacy builder would put them there.
- `.gitignore` lines 80-86 are still headed "Better Auth deployment (ops/auth)" and ignore
  `ops/auth/app/`, `ops/auth/data/` and `ops/auth/secrets/`. `ops/auth/` now holds only the account
  service's compose recipe, Caddyfile, README and `.env.example`, and that recipe keeps its data in
  named volumes (`ops/auth/docker-compose.yml:9-11`).
- The account service's vitest suite already holds file-level tests beside the code
  (`account-service/src/deployment.test.ts`, for example).

Criteria:

- **C2.1:** WHEN the account service's image is built from `account-service/`, THE SYSTEM SHALL
  leave `.data/`, `node_modules/` and every SQLite file out of the build context.
- **C2.2:** WHEN `.gitignore` is read, THE SYSTEM SHALL name no Better Auth deployment and ignore no
  `ops/auth/` path that no recipe or runbook creates.

Tests:

- `account-service/src/buildContext.test.ts`: `account-service/.dockerignore` excludes `.data`,
  `node_modules` and `*.sqlite`, and every `account-service/` path that `.gitignore` ignores is also
  excluded from the context.
- C2.2 adds no test: a check over `.gitignore`'s own text protects no category
  (`standards/testing-tdd.md`); the review reads the diff against it.

### rb-161 — a module build that imports the immediate-schedule host call is refused (rv-20261212t0901z cluster 1; from lpw-34 NOTE1436BF)
`touches: scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, justfile, justfile.test.mjs, docs/DECISIONS.md, docs/spacetimedb-2.16.md, docs/local-play.md, ARCHITECTURE.md`
`after:` — · source: lpw-34 · residual: R-lpw-34-NOTE1436BF
`category: security-privacy · severity: MED`

type: feature · tier: routine
closes: R-lpw-34-NOTE1436BF

Measured at `e9abee24`:

- With the crate's `unstable` feature on, `volatile_nonatomic_schedule_immediate!` can be called
  (`vendor/spacetimedb/src/lib.rs:2584`). It reaches the host through the
  `volatile_nonatomic_schedule_immediate` import (`vendor/spacetimedb-bindings-sys/src/lib.rs:430`).
  The host runs the target as the database identity, so the target passes every scheduler-only guard
  (`docs/spacetimedb-2.16.md:38`).
- The module never calls it. The definition check (`findDefinitionViolations`,
  `scripts/verify-release-reducers.mjs:241`) reads only what `extract-schema` prints, so it cannot
  see a host call. The decision record and the 2.16 notes name review as the only guard
  (`docs/DECISIONS.md:1550-1551`, under the entry headed at `docs/DECISIONS.md:1541`;
  `docs/spacetimedb-2.16.md:38`).
- Both recipes that check the definition import from `scripts/verify-release-reducers.mjs`
  (`release-module` at justfile line 216, `module-definition` at justfile line 289). `release-module`
  already builds a `WebAssembly.Module` from the artefact's bytes (justfile line 222), so
  `WebAssembly.Module.imports` needs no new tool.
- `scripts/verify-release-reducers.test.mjs` is the sibling test of the check. `justfile.test.mjs`
  already runs both recipes end to end on hand-assembled wasm and checks the artefact
  (`justfile.test.mjs:278-301`, `justfile.test.mjs:461`), so "writes no artefact" is pinned there.
  `ARCHITECTURE.md:2449-2454` and `docs/local-play.md:587-593` describe what the check refuses.

Criteria:

- **C1.1:** WHEN `just module-definition` or `just release-module` checks a built module whose
  WebAssembly imports include `volatile_nonatomic_schedule_immediate`, THE SYSTEM SHALL refuse it,
  naming the import, and SHALL write no artefact. A module that does not import it SHALL pass as it
  does today.

Tests:

- `scripts/verify-release-reducers.test.mjs`: a new exported check over a module's import list
  refuses an import list that holds `volatile_nonatomic_schedule_immediate` and passes the import
  list of the shipped module. A minimal hand-assembled wasm that imports it is refused end to
  end, through the same function the two recipes call.
- `justfile.test.mjs`: `release-module` and `module-definition` over a hand-assembled wasm that
  imports it exit non-zero, name the import and leave no artefact. `just module-definition` stays
  green on master's build.

### rb-160 — the tap-to-turn bound waits on the frames it judges (rv-20261127t1627z cluster 1; from np-c2 tap-turn-flake)
`touches: client/e2e/tap-to-turn.spec.ts`
`after:` — · source: np-c2 · residual: R-np-c2-tap-turn-flake
`category: netcode-determinism · severity: MED`

type: feature · tier: routine
closes: R-np-c2-tap-turn-flake

The np-c2.6 case starts a frame recorder on window B and then waits for A's tile to change with a
separate `b.waitForFunction`. It stops the recorder as soon as that wait returns, and only then looks
for the first recorded off-tile frame. The error at `client/e2e/tap-to-turn.spec.ts:535` is the case
where the wait saw the change but the recorder holds no sample for it. That happened on CI e2e
shard 3 (master e66239ca, run 43717305033) and was green on rerun.

- **C1.1:** WHEN A's second East tap moves A off its tile, THE SYSTEM SHALL stop B's frame recorder
  only after the recorder itself holds a sample taken at or after the second tap with A off its origin
  tile. The wait polls the recorder's buffer, not a separate read of the game state, so the bound
  judges a frame the recorder actually captured.

Tests: the np-c2.6 case in `client/e2e/tap-to-turn.spec.ts`, with its existing assertions unchanged.
Two pieces of evidence: green under `npx playwright test tap-to-turn --repeat-each 20` on a host
running a CPU load, and the new wait still green while B's recorder is throttled. B is the background
page (A is brought to the front), so if B's `requestAnimationFrame` is throttled, a buffer wait alone
just turns the throw into a timeout. The slice records which cause it measured, and if it was the
throttle it keeps B's recorder running (for example by sampling on a timer).

### rb-159 — CI audits the vendored SpacetimeDB crates by name and version (rv-20261211t1148z cluster 2; from lpw-38 NOTEF3FF74)
`touches: scripts/audit-vendored.mjs, scripts/audit-vendored.test.mjs, .github/workflows/ci.yml, vendor/README.md, docs/runbooks/spacetimedb-upgrade.md, docs/DECISIONS.md`
`after:` — · source: lpw-38 · residual: R-lpw-38-NOTEF3FF74
`category: security-privacy · severity: MED`

type: feature · tier: routine
closes: R-lpw-38-NOTEF3FF74

Measured at `89886b9e`:

- CI's only Rust SCA step is `cargo audit --file Cargo.lock` (`.github/workflows/ci.yml:53-56`).
- `spacetimedb` and `spacetimedb-bindings-sys` 2.16.1 are path packages in `Cargo.lock`, with no
  `source` line (`Cargo.lock:1263-1264`, `Cargo.lock:1295-1296`), so cargo audit skips both.
- `vendor/README.md:70-71` says CI's audit does not cover the two crates, and the decision record
  says they are checked by hand at each hop "until CI audits them by name and version"
  (`docs/DECISIONS.md:1521-1522`). The upgrade runbook's step 6
  does that check by hand against OSV (`docs/runbooks/spacetimedb-upgrade.md:180-184`).
- `cargo audit` matches a lockfile's registry packages by name and version against the RustSec
  advisory database it already fetches in that step. A generated lockfile that lists the two crates
  at their locked versions with the crates.io source would let the same tool audit them, with no new
  network dependency.
- `scripts/` already holds node CI helpers, each with a sibling `*.test.mjs` (for example
  `scripts/verify-release-reducers.mjs`).

Criteria:

- **C2.1:** WHEN CI runs its dependency audit, THE SYSTEM SHALL also audit every vendored crate under
  `vendor/` by its crates.io name and the version `Cargo.lock` records for it, against the same RustSec
  advisory database the existing step reads, and SHALL fail the job
  when an advisory affects that version or when a vendored crate is missing from the audit input.

Tests:

- `scripts/audit-vendored.test.mjs`: the audit input built from a fixture lockfile names both
  vendored crates at their locked versions with the crates.io source. A vendored crate that the input
  leaves out fails. An advisory fixture that matches a vendored version fails the check, and one for
  another version passes.

### rb-158 — the world-access mutants on master are killed by tests the default build runs (rv-20261211t1148z cluster 1; from lpw-30 NOTED2717F)
`touches: server-module/src/access_tests.rs, server-module/src/world_binding_tests.rs`
`after:` — · source: lpw-30 · residual: R-lpw-30-NOTED2717F
`category: security-privacy · severity: MED`

type: feature · tier: routine
closes: R-lpw-30-NOTED2717F

Measured at `89886b9e`:

- `set_world_access` carries live sessions over only when `rule != Open && rule != was`
  (`server-module/src/access.rs:264`). The test of setting `Allowlist` again and then `Open`
  (`server-module/src/access_tests.rs:1449-1472`) seeds a live session that the list refuses, so an
  `||` in place of the `&&` still writes nothing there and the mutant survives. A live session that
  the list admits (bound to a listed account, with no admission row) would get an admission row from
  the mutant.
- `require_binding_build` (`server-module/src/world_binding.rs:417-426`) is the first statement of
  the four bind reducers (`server-module/src/world_binding.rs:573`, `server-module/src/world_binding.rs:585`,
  `server-module/src/world_binding.rs:595`, `server-module/src/world_binding.rs:615`). Its only tests
  sit in the `official`-feature module (`server-module/src/world_binding_tests.rs:2758-2759`), which
  neither `just test` nor the mutation sweep builds.
- The test fixtures already build a profile per build kind (`server-module/src/access_tests.rs:3044-3060`).

Criteria:

- **C1.1:** WHEN the owner sets the rule already in force, or sets `Open`, while a live session that
  the rule in force admits through the list (bound to a listed account, holding no admission row) is
  connected, THE SYSTEM SHALL write no admission row. AND WHEN a bind reducer is called on a build
  whose profile binds nothing, THE SYSTEM SHALL refuse it with `REJECT_BUILD_BINDS_NOTHING` and write
  no row. Both SHALL be pinned by tests that run in the default-feature build.

Tests:

- `server-module/src/access_tests.rs`: `Allowlist` set again, and `Allowlist` to `Open`, with a live
  session of a listed account: `writes_to("world_admission")` is 0 after each call.
- `server-module/src/world_binding_tests.rs`, outside `mod official_build`: `require_binding_build`
  with a profile that binds nothing refuses with `REJECT_BUILD_BINDS_NOTHING`, and with a binding
  profile returns `Ok`. A scoped mutation run on `access.rs` and `world_binding.rs` lists neither
  survivor.

### rb-157 — two admin commands on one account cannot overwrite each other (rv-20261205t1206z cluster 2; from acs-2 ADMIN-WRITE-RACE)
`touches: account-service/src/store/sqliteAdapter.ts, account-service/src/store/sqliteAdapter.test.ts, account-service/src/interactions/devPassword.ts, account-service/src/interactions/devPassword.test.ts`
`after:` — · source: acs-2 · residual: R-acs-2-ADMIN-WRITE-RACE
`category: data-integrity · severity: LOW`

type: feature · tier: routine
closes: R-acs-2-ADMIN-WRITE-RACE

Measured at `06d04e52`:

- `resetPassword` and `setEntitled` read the whole dev account record and write the whole merged
  record back (`account-service/src/interactions/devPassword.ts:151-164`). `create` checks
  `records.find` and then writes (`account-service/src/interactions/devPassword.ts:133-149`).
- The store's `upsert` is an unconditional `ON CONFLICT DO UPDATE` with no version column
  (`account-service/src/store/sqliteAdapter.ts:72-80`).
- So `set-entitlement` run beside `reset-password` on one account, in two admin processes on one
  file, can write back the old hash and the old `passwordChangedAt`. The reset's new password then
  fails, and the refresh chains the reset ended are accepted again.
- The Steam account flag (`account-service/src/denyList.ts:44-45`) is a blind write of its only
  field, with no read first, so it is not affected.

Criteria:

- **C2.1:** WHEN two admin commands (`create`, `reset-password`, `set-entitlement`) change one dev
  account at the same time, THE SYSTEM SHALL either apply both changes or refuse the later one with
  an error that names the account. It SHALL NOT write back a record that was read before the other
  command's write. A refused command changes nothing.

Tests:

- `account-service/src/interactions/devPassword.test.ts`: two `devAccounts` over two adapters on one
  database file, with the `find`-to-`upsert` window forced to interleave. After `resetPassword` and
  `setEntitled` both finish, the record holds the reset's hash and `passwordChangedAt` and the new
  entitlement, or the later call was refused and the record holds the earlier one's change exactly.
  The same holds for two `create` calls on one email: one account, and one `exists` refusal.
- `account-service/src/store/sqliteAdapter.test.ts`: the conditional write refuses a record whose
  stored version changed since it was read.

### rb-156 — the leaderboard has one ladder rule, and a settle rescans only when membership can change (rv-20261205t1206z cluster 1; from sr-4b NOTE385E92)
`touches: game-core/src/ranking.rs, game-core/src/lib.rs, client-wasm/src/lib.rs, server-module/src/ranking.rs, server-module/src/ranking_tests.rs, client/src/ui/leaderboardModel.ts, client/src/ui/leaderboardModel.test.ts`
`after:` — · source: sr-4b · residual: R-sr-4b-NOTE385E92
`category: security-privacy · severity: MED`

type: feature · tier: hard
closes: R-sr-4b-NOTE385E92, R-sr-4b-NOTEADAF16

Measured at `06d04e52`:

- `apply_pvp_rating` writes both profiles, then calls `refresh_leaderboard_top`
  (`server-module/src/ranking.rs:130`). That function collects every `profile` row and selects the
  top `LEADERBOARD_TOP_K` (`server-module/src/ranking.rs:377-381`), with no check of whether either
  written row is or could become a member. Its doc calls the O(profiles) cost by design, "at human
  rates"; a colluding pair can settle without a cooldown.
- The ladder order (rating descending, then name by UTF-16 code units, then identity) and K = 100 are
  written twice: `top_identities` and `LEADERBOARD_TOP_K` in `server-module/src/ranking.rs:341-367`,
  and `compareProfiles` and `LEADERBOARD_TOP_K` in `client/src/ui/leaderboardModel.ts:23` and
  `client/src/ui/leaderboardModel.ts:46-52`. The server's doc comment says the two must agree.
- game-core already has a `ranking` module (`game-core/src/ranking.rs`, the Elo update, re-exported at
  `game-core/src/lib.rs:89`). It is the natural home for the order and K.
- The other `refresh_leaderboard_top` callers (claim, move, deletion, `init`, `sync_content`) are rare
  and may keep the full rescan.

Criteria:

- **C1.1:** WHEN a rated settle has written both profiles, and neither profile was a member of
  `leaderboard_top` before the write, and neither ranks above the current last member under the ladder
  order after it, and the table already holds `LEADERBOARD_TOP_K` rows, THE SYSTEM SHALL leave
  `leaderboard_top` as it is without a scan of `profile`. In every other case the membership after the
  commit SHALL equal the top `LEADERBOARD_TOP_K` of all profiles. The decision is a pure function of
  the two rows before and after, whether each was a member, the current last member and the
  table's size.
- **C1.2:** WHEN the server computes the `leaderboard_top` membership or the client ranks the board,
  THE SYSTEM SHALL use one ladder order and one K, both defined in game-core. The client SHALL rank
  through a client-wasm export of that rule. `client/src/ui/leaderboardModel.ts` SHALL hold no
  comparator or K of its own.

Tests:

- `server-module/src/ranking_tests.rs`: the skip decision for each case (both outside, one entering,
  one member falling, a short table), plus a property test: over random settle sequences, the
  membership after each one equals the top K of all profiles.
- `game-core/src/ranking.rs` tests: the order is rating descending, then UTF-16 name, then identity
  (the three `top_identities` cases move here).
- `client/src/ui/leaderboardModel.test.ts`: a supplementary-plane name against a U+E000..U+FFFF name
  ranks the same as game-core's order, and the board lists at most game-core's K rows.

### rb-155 — one spend rule for held-minus-locked, and a reducer-level test of heal_party's currency cost (rv-20261128t1052z cluster 2; from ts-6b-3 NOTE40EA4E)
`touches: game-core/src/trading/session.rs, game-core/src/trading/session_tests.rs, server-module/src/economy.rs, server-module/src/economy_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/raising.rs, server-module/src/raising_tests.rs, server-module/src/trading_session_tests.rs`
`after:` — · source: ts-6b-3 · residual: R-ts-6b-3-NOTE40EA4E
`category: data-integrity · severity: LOW`

type: feature · tier: hard
closes: R-ts-6b-3-NOTE40EA4E, R-ts-6b-3-NOTEF70629

Measured at `af826856`:

- `check_spend` is private to server-module (`server-module/src/economy.rs:98`).
- Three other places net the locks themselves:
  - the tactical item hook's available count, which folds the inventory rows and subtracts the escrow
    (`server-module/src/tactics.rs:1205-1215`);
  - game-core's `check_offered_item` (`game-core/src/trading/session.rs:356-360`);
  - the session's currency offer check beside it (`game-core/src/trading/session.rs:323`).
- `heal_party` reads the currency price from the process-wide heal-location cache
  (`server-module/src/raising.rs:338-343`), so only the `evaluate_heal_currency` seam is tested. The
  test file itself names the reducer-level branch as untested (`server-module/src/raising_tests.rs:2178-2179`).

Criteria:

- **C2.1:** WHEN buy, sell, heal, train, essence consumption or a trade session's item or currency
  offer judges whether an amount can be spent or offered, THE SYSTEM SHALL decide it with one game-core
  rule. WHEN the tactical item hook reports how many of an item a unit may use, it SHALL report that
  same rule's free amount (held minus locked). Neither `tactics.rs` nor `session.rs` SHALL subtract
  locks from a holding itself, and every caller SHALL return the same result it returns today for the
  same holding and locks.
- **C2.2:** WHEN `heal_party` runs at a heal location that charges currency, with or without an item
  cost, THE SYSTEM SHALL be reachable from a reducer-level test that injects the resolved heal-location
  definition. The reducer keeps its guards and hands the definition to a helper, as `npc.rs` does. The
  tests SHALL fail if:
  - the currency-lock read is dropped;
  - the item debit is skipped when a currency cost exists;
  - the currency is spent before the item is debited.

Tests:

- `game-core/src/trading/session_tests.rs`: the shared function at the want = free, free < want ≤ held,
  and want > held boundaries.
- `server-module/src/economy_tests.rs`, `server-module/src/tactics_tests.rs` and
  `server-module/src/trading_session_tests.rs`: existing callers give unchanged results, and the
  tactical item count nets the locks through the shared rule.
- `server-module/src/raising_tests.rs`: the three wrong implementations named in C2.2, each killed by
  a priced-location case through the new seam.

### rb-154 — a reconnect attempt always ends, and the subscription owner sees every subscribe call (rv-20261128t1052z cluster 1; from np-d ATTEMPT-WATCHDOG)
`touches: client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/net/connection.runtime.test.ts, client/src/net/connection.conversationCoalesce.test.ts, client/src/prediction/reconnectPolicy.ts, client/src/prediction/reconnectPolicy.test.ts, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` — · source: np-d · residual: R-np-d-ATTEMPT-WATCHDOG
`category: netcode-determinism · severity: MED`

type: feature · tier: hard
closes: R-np-d-ATTEMPT-WATCHDOG, R-np-d-STALE-TIMER-OVER-LIVE-LINK, R-st-3-SUB-SECOND-CALL

Measured at `af826856`:

- `attemptBuild` (`client/src/net/connection.ts:1469-1478`) moves the policy with
  `onReconnectAttempt`, which returns a connected link unchanged
  (`client/src/prediction/reconnectPolicy.ts:72-75`). Its failure then goes through `onAttemptFailed`,
  which also does nothing unless the link is reconnecting (`client/src/prediction/reconnectPolicy.ts:108-111`).
- The only timer in the module is the rebuild timer (`client/src/net/connection.ts:360-366`), and the
  base subscription's `onError` only reports (`client/src/net/connection.ts:1245`).
- The test mock records the queries of the first subscribe call only
  (`client/src/net/connection.test.ts:270-281`).
- np-d's two wiring tests for `reconnectNow` and `continueAnonymously` (`connection.runtime.test.ts`)
  assume a pending rebuild timer survives the call. A fix that cancels the timer re-points those two
  tests, and the slice records that as its own change.

Criteria:

- **C1.1:** WHEN a reconnect attempt starts, THE SYSTEM SHALL arm a watchdog for that attempt. IF the
  attempt has neither applied its subscription nor reported a connect error or a disconnect when the
  watchdog fires (its socket opened and stalled, its base subscription errored, or its credential
  never resolved), THEN THE SYSTEM SHALL supersede the build, close its socket and count the attempt as
  failed, so the ladder climbs one rung and a rebuild is scheduled.
- **C1.2:** WHEN an attempt starts or applies while a rebuild timer is pending, or starts over a
  connected link, THE SYSTEM SHALL leave no superseded build with an open socket. A connect-error
  failure of that attempt SHALL climb one rung and freeze input, exactly as an attempt started on a
  link that is not connected does. Concretely, the client SHALL NOT retry every 1000 ms with
  `linkFrozen` false and no applied connection.
- **C1.3:** WHEN a mocked build makes a subscribe call that is neither the module_info gate, nor the
  one base batch (the array subscribed at `client/src/net/connection.ts:1246`), nor a single-query set
  of the world scope (`client/src/net/connection.ts:1096`) whose query the scope's plan names, THE
  SYSTEM's subscription owner test SHALL fail and name that call. The comment that says the length pin
  catches a second subscription call SHALL be true of the test as written.

Two more files are measured into `touches:`:

- `client/src/net/connection.conversationCoalesce.test.ts` runs the real `connect` under fake
  `setTimeout` (`:130`), so a new attempt timer can shift its timing.
- `ARCHITECTURE.md:1312-1318` and the decision "Reconnect backoff climbs one rung per failed attempt"
  (`docs/DECISIONS.md:600`) describe how attempts start and fail. A watchdog is a new failure source,
  so both say something the slice makes false.

Tests:

- `client/src/net/connection.runtime.test.ts`:
  - a stalled-open build, a base subscription `onError` with no apply, and a never-settling credential
    each fail once on the watchdog's expiry (fake timers), climbing one rung;
  - a second attempt while a rebuild timer is pending, and `reconnectNow` over a connected link, each
    close the superseded socket, and their connect error climbs one rung with input frozen.
- `client/src/prediction/reconnectPolicy.test.ts`: the transition for a superseding attempt, if the
  fix moves it into the policy.
- `client/src/net/connection.test.ts`: the owner test goes red on a scratch second
  `subscribe(['SELECT * FROM monster_pub'])`.

### rb-153 — a tactical board's map fields and a wild's spawn tile have one home in game-core (rv-20261127t1627z cluster 2; from bt-11 SHAREDJOIN)
`touches: game-core/src/tactics/map.rs, game-core/src/tactics/map_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, client-wasm/src/lib.rs, client-wasm/src/tactics_tests.rs`
`after:` — · source: bt-11 · residual: R-bt-11-SHAREDJOIN
`category: netcode-determinism · severity: LOW`

type: feature · tier: hard
closes: R-bt-11-SHAREDJOIN

The client copies of the join are `client-wasm/src/lib.rs:972-985` (`state_of`) and
`client-wasm/src/lib.rs:1139-1153` (`wild_inputs`). The server's are
`server-module/src/tactics.rs:535-551` (`load`) and `server-module/src/tactics.rs:1113` (`shell_hooks`).
`shell_hooks` runs in `materialize`, in `submit_queue` and in both scheduled reducers. If it refused an
off-map `wild_index`, every turn of that battle would be refused, so the slice keeps each shell's
handling of a missing tile and only moves the lookup.

- **C2.1:** WHEN either shell joins battle rows into a `TacticalState` or looks up a wild unit's spawn
  tile, THE SYSTEM SHALL return what game-core's functions return for the same map and rows. Those
  functions build the map-derived fields (width, height, terrain, line-of-sight blockers) and the spawn
  tile, which is `None` for a `wild_index` off `spawn_b`. Neither shell rebuilds those fields or that
  lookup inline. A `None` keeps today's handling in each shell: client-wasm returns its error and the
  server skips the wild.

Tests:

- `game-core/src/tactics/map_tests.rs`: the two functions over an in-range and an off-range
  `wild_index`.
- `client-wasm/src/tactics_tests.rs`: `state_of`'s map fields equal the game-core function's for a
  content map, and `wild_inputs` errors on an off-range index.
- `server-module/src/tactics_tests.rs`: a loaded board's map fields equal the game-core function's,
  and an off-range wild is skipped, not refused.
