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

### rb-163 — a character owner's unlink deletes its ladder entry too; the rejoin starts from a blank slate (operator ruling monster-realm#997; from wr261211-d NOTE004FF5)
`touches: server-module/src/accounts.rs, server-module/src/ranking.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/ranking_tests.rs, game-core/content/starter_kit.ron, docs/DECISIONS.md, ARCHITECTURE.md`
`after:` — · source: wr261211-d · residual: R-wr261211-d-NOTE004FF5
`category: data-integrity · severity: MED`

type: feature · tier: hard
closes: R-wr261211-d-NOTE004FF5, R-wr261211-d-NOTEE6D4D6

Operator ruling (monster-realm#997, 2026-12-12T14:25:40Z) on the defaults `wr261211-d` took:
item 1 is overruled. The character is deleted, so its rating and every other character fact are
deleted with it: the unlink deletes the ladder row; opponents keep their results; the leaderboard
loses the entry; a later join under the same identity does NOT inherit the old rating, wins or
losses. Items 2, 3 and 4 stand as built (a rejoin is a blank slate: a new starter and kit, quests
and their rewards earned again exactly as a new player; an owner linked only by the attestation
binding is erased too). Items 5 and 6 ("use your best judgement"): the defaults stand (the
battle-or-trade refusal stays; development builds link for free), and R-wr261211-d-NOTEDB30DB
stays open for the residual review.

Operator clarification (monster-realm#997, 2026-12-12T16:02:41Z): "rejoin" here means only an
identity's first join of a world after its unlink deleted its character. Logging back on after
logging off, or joining from another computer, is not a rejoin: the character, its ladder
standing and its quest history are untouched, and nothing in this slice runs.

Measured at `1b36b586`:

- `unbind_world_account` (`server-module/src/world_binding.rs:667`) runs the deletion cascade's
  erase sweep `accounts::erase_all` for a character owner, then deletes its `player` row.
- `erase_all` (`server-module/src/accounts.rs:1026`) is shared with the account-deletion cascade
  (`accounts.rs:1647`); its `ranking::anonymize_display_names` step (`ranking.rs:328`) keeps the
  `profile` row under the deleted-player name and refreshes `leaderboard_top`.
- `owns_character` (`accounts.rs:932`) counts a `profile` row through `account_has_game_data`
  (`ranking::profile_exists`), so an unbound identity's anonymized profile still reads as a
  character (R-wr261211-d-NOTE004FF5).
- `game-core/content/starter_kit.ron:1-2` says the kit is granted "once per identity, never
  again"; after an unlink the next join grants it again (R-wr261211-d-NOTEE6D4D6).

Criteria:

- **C1:** WHEN a character owner's `unbind_world_account` succeeds, THE SYSTEM SHALL delete its
  `profile` row in the same transaction and refresh `leaderboard_top` so the entry is gone.
- **C2:** WHEN a character owner's unbind deletes its ladder entry, THE SYSTEM SHALL keep every
  finished battle the identity fought, its side replaced by the tombstone identity as today, so
  each opponent's record and rating are unchanged.
- **C3:** WHEN an identity whose unbind deleted its character joins again, THE SYSTEM SHALL give
  it a fresh ladder standing (the default rating, zero wins, zero losses), not the erased one.
- **C4:** WHEN an account is deleted through the account-deletion cascade, THE SYSTEM SHALL keep
  today's behaviour (the `profile` row stays under the deleted-player name): only the unlink
  changes.
- **C5:** WHEN an identity's unbind has run, THE SYSTEM SHALL not count it as owning a character
  (`owns_character` false), so another identity's check for the same account moves no character.
- **C6:** WHEN `starter_kit.ron`, `docs/DECISIONS.md` ("One character per account in a world",
  supersede in place) and `ARCHITECTURE.md` are read, THE SYSTEM SHALL say the kit is granted at
  an identity's first join and again after its unlink erased its character, and that the unlink
  deletes the ladder entry.

Tests:

- `server-module/src/world_binding_tests.rs`: unbind of a ranked character owner leaves no
  `profile` row and no `leaderboard_top` entry for it (C1); the opponent's battles and rating are
  unchanged and its battles name the tombstone (C2); unbind, join again — the new profile has the
  default rating and zero wins/losses (C3); after the unbind, `owns_character` is false and a
  check under the same handle from another identity creates a character rather than moving one (C5).
- `server-module/src/ranking_tests.rs` (or the accounts cascade tests): the deletion cascade still
  keeps the anonymized `profile` row (C4).
- C6 adds no test: the review reads the docs diff (`standards/testing-tdd.md`).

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
