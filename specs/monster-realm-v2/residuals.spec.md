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
