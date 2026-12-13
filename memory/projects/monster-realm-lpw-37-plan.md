# lpw-37 plan — a build that names no feature enforces ownership

Spec: `specs/monster-realm-v2/M-local-play.spec.md` §lpw-37 (lpw-37.1, lpw-37.2, DoD). Residual
R-acs-6-DEFAULTOPEN. Worktree `projects/monster-realm/.claude/worktrees/lpw-37`, branch
`slice/lpw-37`, base `origin/master` 814b8ada.

## What is true today

`server-module/Cargo.toml` has `default = ["open_join"]`. `accounts::build_profile` already has the
row for a build with no feature: profile `default`, enforces, no login issuer, no attestation key,
no account service (`server-module/src/accounts.rs:181`), and the module's tests already hold that
row at function level (`accounts_tests.rs` `acs6_profile_the_design_table_rows`,
`acs6_section_default_and_conflict`; `access_tests.rs` `mod ownership_gate` over
`enforcing_profiles()`; `world_binding_tests.rs` `mod binding_build`). So the slice changes no Rust
source. What is missing is one fact: the artefact cargo builds when nobody names a feature *is*
that row. One manifest line makes it so; everything else is naming `open_join` at the sites that
got it from the default.

## Measured first (scratch tree `/tmp/lpw37-probe.sthL9v/wt`, manifest flipped, CLI 2.16.1)

| # | Measurement | Result |
|---|---|---|
| M1 | `spacetime build --module-path server-module`, no feature | artefact section `profile=default`, `enforces_ownership=true`, no `login_issuer` |
| M2 | `spacetime build --module-path server-module --features open_join` (flag hidden from `--help`) | `profile=test`, `enforces_ownership=false`, two dev issuers. `--features dev_reducers` gives `dev_reducers=true` |
| M3 | `spacetime publish --module-path server-module -y db`, no build option, then an anonymous `join_game` over HTTP | 530, body `ownership required` |
| M4 | `spacetime publish --module-path server-module --build-options="--features open_join" -y db`, same call | the publish's own build wrote `profile=test`; the join answers 200 |
| M5 | `spacetime generate --lang typescript --module-path server-module` with no feature, and with `--build-options` naming `open_join`, `dev_issuers`, `official` | all four byte-identical to the committed `client/src/module_bindings` (96 files). `dev_reducers` differs (two reducers), which shows the option reaches cargo on `generate` too |
| M6 | `cargo check --workspace --all-targets`, no feature | passes |
| M7 | `cargo nextest run --workspace -E 'package(monster-realm-module)'`, no feature | 1589 run, 1101 pass, 488 fail (they join anonymously) |
| M8 | `cargo nextest run -p game-core --features monster-realm-module/open_join` | cargo refuses: `the package 'game-core' does not contain this feature` |
| M9 | workspace default features (`cargo metadata`) | only `monster-realm-module` has a non-empty `default`; after the flip `--no-default-features` changes nothing anywhere |
| M10 | `cargo mutants -p monster-realm-module --features open_join --test-tool nextest` (red-team, 27.1.0) | works; it issues `--package=monster-realm-module@0.1.0 --features=monster-realm-module/open_join` |
| M11 | `cargo mutants -p game-core -p monster-realm-module --features monster-realm-module/open_join` | fails loudly at the baseline: `cargo build failed in an unmutated tree`, `the package 'game-core' does not contain this feature`. Only with `--baseline skip`, which no recipe passes, does it turn quiet (every game-core mutant unviable) |
| M12 | the same with `--test-workspace=true` | works: `cargo nextest run --cargo-profile=mutants --workspace --features=monster-realm-module/open_join`, a game-core mutant gets a caught or missed verdict (33 s for one) |
| M13 | no-feature build published to the scratch host (red-team) | `join_game` 530 `ownership required`; `request_bind_nonce` 530 `this server takes no world binding`; `sync_content` as the owner exits 0 |
| M14 | `--build-options="--features open_join"` through a `just` recipe line, a bash recipe, `sh -c` (a workflow `run:` line) and the `execSync` template string of `global-setup.ts` | one argv element, `--build-options=--features open_join`, in all four |

So `--build-options` does reach cargo on a `--module-path` publish (M4): every `--module-path`
site keeps `--module-path` and gains `--build-options="--features open_join"`. No site has to build
the artefact itself. A CLI that dropped the hidden flag would fail the publish on argument parsing,
and one that ignored it would publish the enforcing build, which every anonymous join refuses: both
are loud.

## Decisions

1. `default = []`. The feature comments in the manifest are rewritten to the built state.
2. A site names `open_join` only when something joins anonymously through what it builds. A site
   that only reads the module definition or the bindings keeps naming no feature: `just gen`,
   `bindings-drift`, `just module-definition`, `just typecheck`. They build the same thing, so CI's
   eval job still builds once.
3. `just build` names `open_join`: it is the dev loop's build and `just publish` follows it, so
   both share one cargo fingerprint.
4. The playtest recipes publish an `open_join` build with no dev reducer. A playtester has no
   account, and the build that names no feature admits nobody.
5. The local e2e fallback (`client/e2e/global-setup.ts`, no `MR_DEV_MODULE_WASM`) names
   `open_join`, not `dev_reducers`: the fallback's reducer set stays what it is.
6. `--no-default-features` stays where it is: on the `just test` line for the dev-enforcing build
   and in `just release-module`. It changes nothing today (M9); it keeps both lines independent of
   the manifest's default. Only the test line's comment is rewritten.
7. No `features` key in `.cargo/mutants.toml`: it would reach `just mutate-core` (`-p game-core`),
   which cargo refuses (M8). Each mutation recipe that tests the module names the feature on its
   own command line (flag sets under "Mutation recipes", measured in M10 to M12).
8. lpw-37.1 is proved on the artefact, in `evals/account-e2e.eval.mjs` (declared in `touches:`):
   the eval already builds each profile from the patched copy, reads the artefact's section and
   calls `join_game` on a live host. No new Rust test and no new `just test` line: the rule is
   already held per profile at function level, and a Rust test that exists only in a no-feature
   build would need a file outside `touches:`. `testing-tdd.md` keeps the `evals/` set closed and
   maintained in place, never a precedent: this is maintenance in place, ordered by the spec's
   `touches:`, of the eval that already holds the same check for the dev-enforcing and official
   artefacts. It goes under the PR's `decisions:`.

## Site census (every `spacetime build|publish|generate`, `cargo build|check|nextest|mutants`)

Changed (C) or needs no change (N).

| Site | What it runs | |
|---|---|---|
| `server-module/Cargo.toml` `[features]` | `default` | C: `[]` |
| `justfile` `lint` | `cargo clippy --workspace --all-targets --all-features` | N: names every feature |
| `justfile` `typecheck` | `cargo check --workspace --all-targets` | N: M6 |
| `justfile` `test` line 1 | `cargo nextest run --workspace` | C: `--features monster-realm-module/open_join` (M7) |
| `justfile` `test` line 2 | `… --features monster-realm-module/dev_reducers …` | N: implies `open_join` |
| `justfile` `test` line 3 | `… --features monster-realm-module/load_test_zones …` | N: implies `open_join` |
| `justfile` `test` line 4 | `… --no-default-features --features monster-realm-module/dev_issuers … test(/acs6_enforcing/)` | N in command; comment rewritten ("the default included") |
| `justfile` `test` | `cargo test --doc --workspace` | N: no doc test joins |
| `justfile` `wasm` | `wasm-pack build client-wasm` | N: not the module |
| `justfile` `gen` | `spacetime generate … --module-path server-module` | N: M5 |
| `justfile` `build` | `spacetime build --module-path server-module` | C: `--features open_join` |
| `justfile` `release-module` | `cargo build --locked … --no-default-features --features "$profile"` | N |
| `justfile` `module-definition` | `cargo build --locked -p monster-realm-module --release --target wasm32-unknown-unknown` | N in command; comment rewritten (it no longer builds what `just build` and `just playtest-up` build) |
| `justfile` `publish` | `spacetime publish --module-path server-module {{db}}` | C: `--build-options="--features open_join"` |
| `justfile` `e2e-shards` | `cargo build … --features dev_reducers` | N |
| `justfile` `ci-fast` | `cargo clippy -p … --all-features`; `cargo nextest run -p {{crate}}`; `cargo test --doc -p {{crate}}` | C: nextest names `--features open_join` when the crate is `monster-realm-module` (M8 rules out naming it for every crate) |
| `justfile` `perf-budget`, `coverage`, `load-smoke` | `cargo bench -p game-core`; vitest; `cargo run -p sim-harness` | N in command; `load-smoke`'s comment ("a published default module build") rewritten |
| `justfile` `mutate` | `cargo mutants --workspace` | C: `--test-workspace=true --features monster-realm-module/open_join` |
| `justfile` `mutate-core` | `cargo mutants -p game-core` | N |
| `justfile` `mutate-diff` | `cargo mutants -p game-core -p monster-realm-module --test-tool nextest --in-diff` | C: the CI form (`monster-realm-module`) gains `--features open_join`; the both-crates form gains `--test-workspace=true --features monster-realm-module/open_join` |
| `justfile` `mutate-server` | `cargo mutants -p monster-realm-module --test-tool nextest` | C: `--features open_join` |
| `justfile` `load-host` | `cargo build … --features load_test_zones`; `spacetime publish --bin-path` | N |
| `justfile` `playtest-up` | `spacetime build --module-path server-module`; `spacetime publish -s … --module-path server-module -y …` | C: both name `open_join`; comment rewritten |
| `justfile` `playtest-wipe` | `spacetime publish -s … --module-path server-module --delete-data -y …` | C |
| `scripts/smoke-republish.sh` | 2 × `spacetime build --module-path`, 3 × `spacetime publish … --module-path` | C: all five (it joins as the CLI's identity) |
| `.github/workflows/nightly.yml` `load-smoke` | `spacetime publish -s … --module-path server-module -y "$MR_LOAD_DB"` | C: `--build-options`; step name and job comment rewritten |
| `.github/workflows/nightly.yml` `e2e-serial` | `cargo build … --features dev_reducers` | N |
| `.github/workflows/nightly.yml` `mutation`, `mutation-server`, `smoke-republish`, `coverage`, `perf-budget` | recipes | N in the workflow (the recipes change) |
| `.github/workflows/ci.yml` `e2e-shard` | `cargo build … --features dev_reducers` | N in command; the comment above it ("`publish` has no feature passthrough") is rewritten: M4 |
| `.github/workflows/ci.yml` `rust`, `eval`, `mutation-diff` | `just lint|typecheck|test|module-definition|eval|mutate-diff`, `cargo audit` | N in the workflow |
| `.cargo/mutants.toml` | config (no cargo line) | C: entry 8's "the default-feature build" wording |
| `client/e2e/global-setup.ts` | `spacetime publish -s … --module-path ../server-module --delete-data -y …` (fallback) or `--bin-path` | C: the fallback gains `--build-options` |
| `client/e2e/signin-gate.spec.ts` | `cargo build … --no-default-features --features dev_issuers`; `publish --bin-path` | N: names its features |
| `client/package.json` `gen` | `spacetime generate … --module-path ../server-module` | N: M5 |
| `evals/bindings-drift.eval.mjs` | `spacetime generate … --module-path server-module` | N: M5 |
| `evals/account-e2e.eval.mjs` | `cargo build -p monster-realm-module --release --target wasm32-unknown-unknown` (the test build); the dev-enforcing build; `just release-module official`; 3 × `publish --bin-path` | C: the test build names `open_join`; a no-feature build and its database are added (lpw-37.1) |
| `evals/netcode-*.eval.mjs`, `movement-parity`, `prediction-parity`, `determinism-fail-loud` | `wasm-pack`/`cargo` on `client-wasm`, `game-core`, the teeth crates | N: not the module |
| `README.md` dev loop | `spacetime publish -s local --module-path server-module -y monster-realm` | C; the playtest wording ("the release module", "default release build") too |
| `docs/PLAYTEST.md` | `just playtest-up` only | N: it names the recipe and never the build's features |
| `docs/runbooks/playtest-ops.md` | steps 2 and 3 of `playtest-up`; the consolidation publish | C |
| `docs/runbooks/spacetimedb-upgrade.md` | two rehearsal publishes; `cargo nextest run -p monster-realm-module`; "no visible feature flag" | C; one line added: re-measure M4 at each CLI hop |
| `docs/local-play.md` | prose | C: §3 fork (e) to the built state, and the lines that say the default holds `open_join` |
| `docs/DECISIONS.md` | prose | C: the one entry |
| `CONTRIBUTING.md:69` (widened) | `cargo mutants -p <crate> -f <file> --iterate` | C: the server crate needs `--features open_join` |
| `CONTRIBUTING.md:30`, `ARCHITECTURE.md:175` | `MR_BLESS_DIALOGUE_TREES=1 cargo nextest run -p monster-realm-module dialogue_trees_contract` | N: both tests pass with no feature (M7 log) |
| `docs/spacetimedb-2.16.md:48` | `cargo build --release … -p monster-realm-module` ("Default build") | N: a dated size table for the crate's `unstable` feature, which the ownership features do not touch; noted for the supervisor |
| `docs/refactors/idle-tick.md:108`, `docs/economy-tuning.md:147`, `.claude/skills/*`, test-file doc comments | name their own feature or another crate | N |
| `server-module/src/lib.rs:198,203` | an error message naming `spacetime publish --delete-data` | N: it names the flag, not a build |
| `client/vite.config.ts:148`, `scripts/ci-tools.test.mjs:3`, `.gitignore:18`, `game-core/Cargo.toml:42`, `game-core/benches/budget_check_tests.rs:10`, `docs/refactors/combat-carried-rules.md:318,335`, `docs/debloat/**`, `.claude/hooks/**` (fixture strings), `vendor/**` | mentions in comments, fixtures and vendored sources | N: none builds the module for play |
| `account-service/`, `ops/`, `.devcontainer/`, `sim-harness/` | (red-team's sweep) | N: none builds the module; `sim-harness` does not depend on it |

## Contracts (what the tester's tests call)

### C1. `justfile.test.mjs`: `just publish` hands the build `open_join`

The suite already runs the real recipe against a recording `spacetime` stand-in and pins the whole
argument list in `assertPublishOf`. After the change the recipe's first invocation is exactly

```
['publish', '--module-path', 'server-module', '--build-options=--features open_join', DB]
```

(one argv element `--build-options=--features open_join`: the form measured in M4). The second
invocation stays `['call', DB, 'sync_content']`. The three publish tests keep their other
assertions. Test count stays 47 (the `just test` door's floor).

### C2. `evals/account-e2e.eval.mjs`: the build that names no feature (lpw-37.1)

- The first build of the patched copy names the feature: cargo arguments
  `['build', '-p', 'monster-realm-module', '--release', '--target', 'wasm32-unknown-unknown', '--features', 'open_join']`.
  Its profile check stays `profile: 'test'`.
- A new step in `runOwnershipPhase`, **after step f (the official database's calls and counts) and
  before step g (the verdict)**. Every build of the copy writes the same `wasm` path, so the step
  must not sit between another build and its publish. It reuses step b's `anon` and `entitled`
  tokens.
  1. Build the patched copy with **no feature argument at all**: exactly
     `['build', '-p', 'monster-realm-module', '--release', '--target', 'wasm32-unknown-unknown']`
     (no `--features`, no `--no-default-features`, no `--all-features`), same `cwd` (`tmp`),
     `CARGO_TARGET_DIR` and timeout as the dev-enforcing build.
  2. The artefact's section, read as the other builds' are (`just module-profile`), must be exactly
     `profile` `default`, `enforcesOwnership` `true`, `devReducers` `false`, `loginIssuers` `[]`,
     under the label `no-feature build`.
  3. Publish it with `--bin-path <wasm> --delete-data -y` to a database of its own, the constant
     `NO_FEATURE_DB_NAME = 'mr-acct-e2e-no-feature'`.
  4. Three calls on that database over `POST /v1/database/<db>/call/<reducer>`. A helper beside
     `callJoinGame`, `callReducer(dbUrl, db, reducer, bearer, args)`, sends `JSON.stringify(args)`
     and returns `{ status, body }`:
     - `join_game` with `anon`: status 530, body exactly `ownership required`
       (`ERR_OWNERSHIP_REQUIRED_E2E`).
     - `join_game` with `entitled` (the stub-issuer token with `mr_ent: ['base-game']`, which the
       dev-enforcing database admits): status 530, body exactly `ownership required`. This is
       "trusts no login issuer" on the artefact.
     - `request_bind_nonce` with `anon` and `args` `[]`: status 530, body exactly the literal
       `this server takes no world binding`. A build answers that exactly when it holds no
       attestation key (`world_binding::binds_nothing`, held by
       `a_build_binds_nothing_exactly_when_it_holds_no_attestation_key_lpw15_3`).
  5. Any mismatch throws an `Error` whose message starts `[no-feature/refusals] ` and names the
     call, what was expected and what came back. The checks are inline, like
     `requireArtefactProfile`'s: no new exported checker, and no test of one. No row count is read:
     a reducer that answers `Err` writes nothing, and the criterion asks for the refusal.
- The value `runOwnershipPhase` returns gains one token after the acs-6 tokens, which stay
  byte-for-byte:
  `NO-FEATURE-BUILD-VERIFIED(profile=default enforces_ownership=true dev_reducers=false login_issuers=0 anon=refused entitled=refused bind=refused)`.
  Every field is rendered from the value that was checked (the parsed section and the three
  answers), none typed as a literal.
- Comments in the file that call the first build "the default-feature wasm" are rewritten.

Expected red on the unflipped manifest: the eval fails at the new profile check
(`[acs6/profile] no-feature build: profile is "test" where "default" was built`); the three
`just publish` tests fail on the argument list.

## Build steps (build phase)

1. `server-module/Cargo.toml`: `default = []`, comments.
2. `justfile` (recipes and comments per the census), `scripts/smoke-republish.sh`,
   `.github/workflows/nightly.yml`, `client/e2e/global-setup.ts`, `.cargo/mutants.toml`.
3. Tester's tests green: `node --test justfile.test.mjs`; the eval alone.
4. Mutation recipes (flag sets from M10 to M12):
   - `mutate-server`: `cargo mutants -p monster-realm-module --features open_join --test-tool nextest …`.
   - `mutate-diff`: the `case` that sets `packages` also sets the feature arguments. CI form
     (`monster-realm-module`): `--features open_join`. Both-crates form:
     `--test-workspace=true --features monster-realm-module/open_join` (each mutant then runs the
     whole workspace's tests; this form is the local pre-push check on a small diff). One
     invocation and one `mutants.out`, as today.
   - `mutate`: `cargo mutants --workspace --test-workspace=true --features monster-realm-module/open_join`.
   - Proof by run, since this pull request's own `mutation-diff` job selects no mutant (its only
     `server-module/` hunk is the manifest): on a scratch tree, a diff that touches one function in
     each crate, run through both forms of `just mutate-diff`; every mutant ends caught or missed,
     and no outcome log holds `does not contain this feature`. `mutate-server` and `mutate` each run
     once narrowed with `-F` to one mutant.
5. `just test`, then the e2e fallback by run (below).

## Verification by run (finish phase; ids go in the PR)

The spec has the wiring verified by run, not tested. Every changed site gets a run that would fail
if that site alone were left unchanged, so "change `just publish` and nothing else" cannot pass:

| Changed site | The run that exercises it |
|---|---|
| `just test` line 1, the eval's test build, `just publish` (its test) | one full `just ci`, started directly |
| `just build` | `just build`, then `just module-profile` on the artefact prints `profile=test` |
| `just ci-fast` | `just ci-fast monster-realm-module` |
| `just e2e-shards`, the e2e suite | `just e2e-shards` against a scratch host |
| `client/e2e/global-setup.ts` fallback | one Playwright file with `MR_DEV_MODULE_WASM` unset: its joins pass |
| `just playtest-up` (the README's first-run steps) | against the scratch host with an isolated `MR_PLAYTEST_DB`; an anonymous `join_game` answers 200; `just playtest-down` |
| `just playtest-wipe` | the same database; the join answers 200 again |
| `scripts/smoke-republish.sh` | `just smoke-republish` against the scratch host |
| nightly `load-smoke` publish, `e2e-serial`, `smoke-republish` | `gh workflow run nightly.yml --ref slice/lpw-37 -f suite=nightly -R mdrewt/monster-realm` |
| `mutate-server`, `mutate-diff`, `mutate` | build step 4's narrowed runs |

Dispatch the nightly as soon as the wiring is pushed: the game-core mutation shards run for hours
and do not build the module. A run record beside the ledger, `$MEM/gates/lpw-37.runs.md`, holds one
line per run; lpw-37.2 cites its deciding line.

## Acceptance ledger

- lpw-37.1: the eval run directly, as acs-6.5 was; EXPECT matches the new token only when the eval
  passed. `mr-gates check --slice lpw-37 --timeout 900` (the eval runs four builds and a live
  host).
- lpw-37.2: MANUAL. The spec says the wiring is verified by run and is not tested; the evidence is
  the run record's deciding line.

## Documents (close)

`docs/DECISIONS.md`, the one entry and no other: paragraph 2 (the default), the proof paragraph
(the no-feature artefact in the eval), **Why**, and the accepted cost in **Rules out**.
`docs/local-play.md`: the §3 summary lines 490-492, fork (e)'s table row (Proved by gains lpw-37.1),
"The recipe that produces a shipped module cannot omit it" and "What changes when…" rewritten as
what is built, the Proved-by table's enforcing row, and line 573-575's "the default build". The
stale lines lpw-36's note n4 lists in this file (555, 945, 953-954, 971-973) sit in the same
section and are corrected with it. README, the two runbooks, CONTRIBUTING.md per the census.

## Expected not met, or left for later

- The nightly's game-core mutation shards may still be running when the PR opens; the run id is
  recorded and the three module jobs are what the slice needs.
- The weekly server sweep (`mutation-server`) is not part of a `suite=nightly` dispatch. Its recipe
  is exercised by the narrowed local `just mutate-server` run; a full sweep is hours of runner time
  and is left to its schedule. Listed under `not-verified:`.
- `docs/DECISIONS.md` sentences outside this slice's entry that the flip makes false ("Dev-only
  reducers never ship": "`default` holds `open_join`", "the playtest recipes publish the default
  build"; the load entry: "publishes the default module build"). The first sits in the range st-18
  is reshaping and the brief limits this slice to its own entry: filed as a note with a follow-up.
- `docs/spacetimedb-2.16.md:48` keeps its dated "Default build" label: filed in the same note.
- `ARCHITECTURE.md` lines about the gate are already filed by lpw-36 (its note n4).
- Ledger CHECKs and tester briefs written before this slice run
  `cargo nextest … monster-realm-module` with no feature; after the merge such a line needs
  `--features open_join`. Filed as a note for the supervisor.
- The playtest recipes publish an open build to whatever `STDB_SERVER` names, as they did before
  the flip (`load-host` refuses a non-loopback host; they do not). Not this slice's to change:
  filed as a note with a follow-up.

## Answered here (review findings not taken)

- "A site that publishes and never joins (`just publish`, `playtest-up`, `playtest-wipe`) stays
  green if a later CLI silently ignored `--build-options`." The spec's rule is that a site builds
  the artefact itself only where the option does not reach cargo, and it does (M4). A CLI that
  dropped the flag fails on argument parsing. One that ignored it is caught at the hop that brings
  it: the upgrade runbook's step 6 runs `just smoke-republish`, which publishes through the same
  option and joins. The runbook gains a line that says so.
- "Add recording-stub tests for `playtest-up` and `playtest-wipe`." The spec verifies the wiring by
  run; C1 exists only because the change breaks an existing pin. The run matrix above gives each
  site its own run.
- "Fail a mutation recipe when `unviable.txt` names a mutant." The quiet case needs
  `--baseline skip`, which no recipe passes (M11); with the baseline on, a wrong feature flag fails
  the run.
- "`module-definition` checks the no-feature build while the playtest ships the `open_join`
  build." The ownership features gate no table, reducer, view, handler or filter (M5; the only
  `cfg(feature = "open_join")` under `server-module/src` is in tests), and `just release-module`
  checks each artefact it makes. Keeping the no-feature build keeps CI's one shared build with
  `bindings-drift`.

## Risks

- A site missed by the census publishes the enforcing build: every anonymous join then fails with
  `ownership required`, so a miss is a red run, not a silent pass. The census is checked a second
  time by grep at the close.
- cargo-mutants feature plumbing (step 4) is the one place a wrong flag could be quiet (a mutant
  reported unviable is not a survivor). Hence the scratch-diff proof.
- The eval grows by one module build (about 20 s warm) and one database.
- `.github/workflows/ci.yml` changes in a comment only, so the pull request's own CI exercises the
  recipes, not a workflow edit.
