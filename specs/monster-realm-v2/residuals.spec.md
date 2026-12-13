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

### rb-164 — the world's owner can put out an identity that holds only an admission row (rv-20261213t1116z cluster 1; from lpw-23 NOTE103079)
`touches: server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/access.rs, server-module/src/access_tests.rs, ARCHITECTURE.md, docs/local-play.md, docs/DECISIONS.md`
`after:` — · source: lpw-23 · residual: R-lpw-23-NOTE103079
`category: security-privacy · severity: MED`

type: feature · tier: routine · size: S
closes: R-lpw-23-NOTE103079

Measured at `38920c20`:

- When the rule leaves `Open`, `set_world_access` gives every live connection that the old rule
  admitted an admission row (`server-module/src/access.rs:255`). `access.rs` has no owner reducer
  that removes one.
- `drop_world_binding` (`server-module/src/world_binding.rs:716`) refuses an identity that holds
  neither a `world_account` row nor a binding with `REJECT_NO_BINDING` before it touches anything
  (`server-module/src/world_binding.rs:726-728`). So a host that closes an Open world cannot put out
  identities that only connected.
- The refusal is pinned by `the_owner_naming_an_identity_with_no_binding_is_refused_wr261127a_6`
  (`server-module/src/world_binding_tests.rs:6276`). It also pins that alice, who holds a nonce and
  an admission row, keeps both. C1.1 replaces that clause, so the slice rewrites that one test case
  to the new criterion and keeps the refusal for an identity that holds nothing.
- `withdraw_admission` (`server-module/src/access.rs:221`) deletes an admission row and returns
  nothing. Whether an identity holds one is answered only by the private `holds_admission`
  (`server-module/src/access.rs:106`). So the drop's new branch needs one of the two exposed to
  `world_binding.rs`, which puts `access.rs` in the file set. The drop already withdraws the
  admission of an identity that holds an account (`server-module/src/world_binding.rs:730`) and
  never delists the owner (`server-module/src/world_binding.rs:733`).
- `ARCHITECTURE.md:837` states the drop's refusal, `docs/local-play.md:571` lists the drop among the
  owner's reducers, and `docs/DECISIONS.md:3377` tells a host that closes an Open world to drop rows
  with it. No reducer signature changes, so the bindings and `client/src/net/wireContract.json` do
  not change.

Criteria:

- **C1.1:** WHEN the world's owner calls `drop_world_binding` for an identity other than the owner's
  own that holds an admission row but neither a `world_account` row nor a binding, THE SYSTEM SHALL
  delete that admission row and its bind nonce and answer `Ok`. An identity that holds none of the
  three, and the owner's own identity, SHALL still be refused with `REJECT_NO_BINDING` and no write.

Tests:

- `server-module/src/world_binding_tests.rs`: under `Password`, an identity that connected while the
  world was `Open` holds an admission row. The owner's drop deletes the row and the identity's nonce,
  and the identity's next join is refused. A drop of an identity that holds nothing, and of the
  owner's own identity, is still refused with no write. The wr261127a_6 case is reworded to match.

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
