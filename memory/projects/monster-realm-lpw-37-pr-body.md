## What changed

- `server-module/Cargo.toml`: `default = []`. The build cargo makes when nobody names a feature is
  the `default` profile: it enforces ownership, trusts no login issuer and holds no attestation
  key, so `join_game` answers `ownership required` to every caller. No Rust source changes:
  `accounts::build_profile` already had that row.
- Every site that builds, tests or publishes for anonymous play names `open_join` (census below).
  A `--module-path` publish passes `--build-options="--features open_join"`, which reaches cargo
  (measured first, below); `spacetime build` takes `--features open_join`.
- `just gen`, the bindings-drift eval, `just module-definition` and `just typecheck` name no
  feature: the bindings and the definition are the same for every ownership feature set.
- `just mutate-diff` runs each crate as its own cargo-mutants run; `just mutate` runs its tests
  with nextest (both in the plan-delta).
- Docs to the built state: the DECISIONS.md entry "Ownership is enforced unless a dev feature
  switches it off", `docs/local-play.md` §3 fork (e), README, the playtest and upgrade runbooks,
  CONTRIBUTING.md.

## Measured first

On a scratch tree with `default = []`, CLI 2.16.1:

- `spacetime publish --module-path server-module --build-options="--features open_join"` builds the
  `test` profile and an anonymous `join_game` answers 200; the same publish with no build option
  builds the `default` profile and the join answers 530 `ownership required`. The option reaches
  cargo, so every `--module-path` site keeps `--module-path`; none builds the artefact itself.
- `spacetime build --module-path server-module --features open_join` (the flag is hidden from
  `--help`) builds the `test` profile.
- `spacetime generate` with no feature, `open_join`, `dev_issuers` and `official` writes bindings
  byte-identical to the committed ones (96 files); `dev_reducers` differs by its two reducers. So
  `just gen` and `bindings-drift` are unchanged in result.
- With no feature named, `cargo check --workspace --all-targets` passes, and 488 of the module's
  1589 tests fail (they join anonymously).
- `cargo nextest run -p game-core --features monster-realm-module/open_join` is refused by cargo,
  so no shared config can name the feature for every crate.
- `--build-options="--features open_join"` arrives as one argv element from a `just` recipe line,
  a bash recipe, `sh -c` and the `execSync` string of `client/e2e/global-setup.ts`.

## Site census

Every `spacetime build|publish|generate` and `cargo build|check|nextest|mutants` site. C = changed, N = needs no change.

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
| `justfile` `mutate` | `cargo mutants --workspace` | C: `--test-workspace=true --features monster-realm-module/open_join --test-tool nextest` (plan-delta) |
| `justfile` `mutate-core` | `cargo mutants -p game-core` | N |
| `justfile` `mutate-diff` | `cargo mutants -p game-core -p monster-realm-module --test-tool nextest --in-diff` | C: one `cargo mutants` run per crate over that crate's diff; the module's run (the CI form) names `--features open_join`, game-core's names none (plan-delta) |
| `justfile` `mutate-server` | `cargo mutants -p monster-realm-module --test-tool nextest` | C: `--features open_join` |
| `justfile` `load-host` | `cargo build … --features load_test_zones`; `spacetime publish --bin-path` | N in command; its comment's "no default or e2e wasm" reworded |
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
| `evals/account-e2e.eval.mjs` | `cargo build -p monster-realm-module --release --target wasm32-unknown-unknown` (the test build); the dev-enforcing build; `just release-module official`; the no-feature build; 4 × `publish --bin-path` | C: the test build names `open_join`; the no-feature build and its database are added (lpw-37.1) |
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
| `account-service/`, `ops/`, `.devcontainer/`, `sim-harness/` | (red-team's sweep) | N: none builds the module; `sim-harness` does not depend on it (its `mr_load_driver.rs:260` doc comment still says the nightly publishes "the default module build": out of the slice's files, note n4) |
| `docs/debloat/baseline/method-snapshot.sh:40` | `cargo nextest list` | N: a dated baseline script that lists tests and runs none; its roster now comes from the build that names no feature, which leaves out the test modules gated on `open_join` |
| `client/src/ui/evolutionModel.test.ts:972`, `client/src/net/rowConvert.test.ts:4082`, `server-module/src/schema.rs:1817`, `server-module/src/content_tests.rs:235`, `.claude/hooks/guard-tester-bash.mjs:329-429` (fixture strings), `.claude/skills/game-core-testing/SKILL.md:69` | comments about `spacetime generate`/`publish --delete-data`, hook fixtures, a game-core line | N: none builds the module for play |

Checked twice: the plan's census, then at the close a grep over every tracked file outside `vendor/` for `spacetime (build|publish|generate)` and `cargo (build|check|nextest|mutants)` (48 files) plus the red-team's sweep (array-form argv in `.mjs`/`.ts`, every `package.json`, `.github/actions/**`, hooks, skills, docs). The close added the three rows above it; no site that joins anonymously through what it builds is left without `open_join`.

## Tests

- `evals/account-e2e.eval.mjs`: the first build of the patched copy names `open_join`. A new step
  builds the copy with no feature argument, requires the artefact's section to be `profile=default`,
  enforcing, no dev reducer, no login issuer, publishes it to its own database and requires 530
  `ownership required` for an anonymous `join_game` and for the stub-issuer token the dev-enforcing
  build admits, and 530 `this server takes no world binding` for `request_bind_nonce`. The pass
  detail gains `NO-FEATURE-BUILD-VERIFIED(…)`.
- `justfile.test.mjs`: the three `just publish` tests pin the argument list with
  `--build-options=--features open_join`.
- Red on the unchanged tree (`e01808d7`): `node --test justfile.test.mjs` 44 of 47 pass, the three
  publish tests fail on the argument list; the eval fails with `[acs6/profile] no-feature build:
  profile is "test" where "default" was built`.
- Green for the eval on a scratch tree whose only change is `default = []`.

## Runs

One line each in the run record beside the ledger (`memory/projects/gates/lpw-37.runs.md`).

| Changed site | Run | Result |
|---|---|---|
| `just test` line 1, the eval's builds, `just publish`'s test, `module-definition`, everything else in the gate | one full `just ci`, started directly, at `f6ea7627` (the slice merged with master `3236c7a9`); an earlier one at `87be7c98` | exit 0 in 229 s (and 240 s): cargo 3911/1620/3582/57 passed, client 7285 passed, account-e2e `NO-FEATURE-BUILD-VERIFIED(profile=default enforces_ownership=true dev_reducers=false login_issuers=0 anon=refused entitled=refused bind=refused)` |
| the e2e suite (`just e2e-shards`) | against a scratch in-memory host on 127.0.0.1:3237 | exit 0 in 292 s, 8 of 8 shards ok, 288 passed, 1 skipped, 0 failed, 0 flaky |
| `client/e2e/global-setup.ts` fallback | `MR_DEV_MODULE_WASM` unset, `remote-walk.spec.ts` + `movement-input.spec.ts` | 9 passed; the `--module-path` publish built `profile=test`, `dev_reducers=false` |
| `just build` | then `just module-profile` on its artefact | `profile=test`, `enforces_ownership=false`, the two dev issuers |
| `just ci-fast monster-realm-module` | | exit 0; `cargo nextest run -p monster-realm-module --features open_join`, 1602 passed |
| `just playtest-up` (README first run) | scratch host, `MR_PLAYTEST_DB=mr-lpw37-playtest`, scratch `TMPDIR` | exit 0, verify-release OK (67 reducers, no dev reducer), verify-build OK, preview 200; anonymous `join_game` 200 |
| `just playtest-wipe`, `just playtest-down` | same database | exit 0; `join_game` 200 again; the preview stops |
| README dev-loop publish | `spacetime publish -s <host> --module-path server-module --build-options="--features open_join" -y mr-lpw37-readme` | anonymous `join_game` 200 |
| control: the same publish naming no feature | `-y mr-lpw37-nofeature` | `join_game` 530 `ownership required`; artefact `profile=default enforces_ownership=true` |
| `scripts/smoke-republish.sh` | `just smoke-republish` against the scratch host | exit 0, `PASS: starter monster survived republish AND new content served (version 30) AND protocol numbers restored (9, 7)` |
| nightly `load-smoke`, `smoke-republish`, `e2e-serial`, `mutation`, `coverage`, `perf-budget` | workflow dispatch on the branch: run **46100514218** (`suite=nightly`, head `9843a17f`) | success, every job (`mutation-server` and its report are weekly-only, skipped) |
| `mutate-diff`, `mutate-server`, `mutate` | build phase, scratch tree with one changed line per crate | every form gave a verdict (2+2 caught; game-core-only diff 2 caught, module skipped; CI form 2 caught; an untested game-core function exits 1; `mutate-server`'s command 88 of 88 caught; `mutate`'s command narrowed to 3 mutants in 3 crates, 3 caught); no unviable mutant, no `does not contain this feature` |

`just build` then the publish share one cargo build: in `just playtest-up` the publish after `spacetime build --features open_join` finished in 0.04 s without recompiling.

## Acceptance ledger

Acceptance: 2/2 met, 0 deferred, 0 unmet — lpw-37 seed:5c652cc1cfc29701
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- CONTRIBUTING.md — census site: CONTRIBUTING.md:69 tells contributors to run 'cargo mutants -p <crate> -f <file> --iterate'; measured on a scratch tree with default=[] that 488 of 1589 monster-realm-module tests fail with no feature named, so for the server crate that command's baseline fails until it names --features open_join

## Review lenses

Plan review (reviewer, red-team, simplify): no blocker. Taken: the new step's position pinned after
the official calls; no exported checker and no row counts; the control call dropped; the token
named by behaviour; `--no-default-features` kept on the dev-enforcing test line; the mutation flag
sets decided from the red-team's measurements; a run per changed site.

Finish batch on the diff at `b7d01d85`: reviewer (correctness), reducer-security-auditor, red-team
(census, recipes, the proof), a doc-truth lens, `/simplify`, then the verifier. `desync-guard` was not run: the slice
changes no game-core, wasm or reducer source. Verdicts: reviewer no blocker or major; security
PASS on all six questions; red-team 0 critical, 0 high, 1 medium, 5 low; doc lens 1 stale line,
no wrong fact. `/simplify`: nothing to collapse; no new dependency or pattern. It considered
dropping `--no-default-features` from the dev-enforcing `just test` line and did not, because it
is one flag and keeps the line the build its comment names (if `open_join` came back into
`default`, the line would select no test and nextest exits 4, measured). Verifier, at `3e3ef168`:
APPROVE. No gating test is weakened, skipped or deleted, the acs-6 tokens render byte-for-byte,
`justfile.test.mjs` passes 47 of 47, and the ledger stands at 2/2.

Fixed in the slice (commits `87be7c98`, `3e3ef168`):
- `docs/local-play.md:994`: the acs-6 row of "What this changes in the slices" said DECISIONS.md
  has the playtest recipes publish the default build; it says what the recipes publish.
- `justfile` `mutate-diff` header: it named exit codes 2 and 3 as the recipe's own; it says how the
  recipe reads cargo-mutants' codes and what it exits with.
- `.github/workflows/ci.yml:78`: "the default build's definition" says "the build that names no feature".
- For the tester, who made the edits: the `runOwnershipPhase` comment block moved above its own
  function; the verdict comment counts four artefacts and names its tokens without a slice id;
  `justfile.test.mjs`'s `module-definition` fixture is the `profile=default` artefact that build
  makes, and the comment over `defaultBuildArgs` no longer says `spacetime build` builds it
  (no assertion read the old bytes; 47 of 47 pass).

Not taken, with reasons:
- Red-team MEDIUM, the proof builds the no-feature artefact from the eval's copy of the tree, which
  holds no `.cargo/`; a committed config whose rustflags pass `--cfg feature="open_join"` would open
  every in-repo no-feature build and leave the eval green. That is naming a feature, not leaving it
  out, and no module to ship is reachable that way: `just release-module` empties every rustflags
  source (`justfile:200-204`) and checks its artefact's profile. Filed as the LOW follow-up
  R-lpw-37-NOTE06009C (note n5): `just module-definition` reads its artefact's profile.
- Security nit, the live step does not prove `world_check_url` is unset: the unit fixtures list
  `default` among the profiles with no URL (`account_checks_tests.rs:155`,
  `account_checks_host_tests.rs:154`).
- Red-team LOW, the publish tests pin argv and not the build (a recipe that exports `RUSTFLAGS`
  passes them): the spec verifies the wiring by run, and the runs above build and join.
- Red-team LOW, the upgrade runbook's old-commit publish names `open_join`, which a commit before
  the feature existed lacks: cargo refuses an unknown feature loudly, and every commit since acs-6
  has it.
- Red-team LOW, no gate but this slice's ledger matches the eval's new token: true of every eval
  token; removing the step is a gating-test deletion, which needs the verifier.
- Reviewer NIT, `just mutate --test-workspace=true` lets module tests kill game-core mutants, so its
  game-core survivor list can be shorter than `mutate-core`'s: the recipe is a local report that no
  workflow runs; the zero-tolerance gates (`mutate-core`, `mutate-diff`) run each crate alone.
- Doc lens UNVERIFIED items: `--build-options` on `spacetime generate` reaching cargo is measured
  (M5: `dev_reducers` changes the generated bindings); "share one cargo build" is measured above;
  the byte-identical bindings across four feature sets is M5.

## plan-delta:

- Finish phase: the slice merged origin/master twice (st-18, st-19: doc-only); the slice's DECISIONS.md
  edits stay inside its one entry.

- Tester QUESTION, the bind refusal text is typed as a literal in the eval: accepted. The eval
  cannot import the Rust constant, and the literal is the contract with `world_binding.rs`.
- Tester QUESTION, `bind=refused` alone does not tell the `default` build from `official`: the
  profile check before it does, as the plan says.
- Tester QUESTION, the entitled-token refusal assumes the host accepts the connection and the
  reducer refuses: measured on the scratch tree, 530 `ownership required`.
- `just mutate-diff`, both-crates form: the plan had one run with `--test-workspace=true
  --features monster-realm-module/open_join`. Measured in the build phase: cargo-mutants builds its
  baseline for the packages that have mutants, so a diff that touches game-core alone runs the
  baseline as `--package=game-core --features=monster-realm-module/open_join`, which cargo refuses
  (exit 4, no verdict). The plan's measurement of that flag set had the baseline skipped. Built
  instead: one run per crate over that crate's diff, the module's naming `--features open_join` and
  game-core's naming none. A mutant is tested by its own crate's tests, as before the slice. The CI
  form's command line is the one the plan gave.
- `just mutate` gains `--test-tool nextest`: with `cargo test` the unmutated baseline fails 23 of
  the module's tests (they need a process each), with or without this slice, so the recipe could
  give no verdict and the feature flag could not be verified by run.
- `docs/local-play.md`: the lines lpw-36's note n4 lists in this file (the admission bullet, the
  Proved-by row, "The order of calls" and the paragraph after it) are corrected with fork (e), as
  the plan says.

## touches-delta:

- `CONTRIBUTING.md` (widened): its `cargo mutants -p <crate> -f <file> --iterate` hint needs
  `--features open_join --test-tool nextest` for the server crate (the feature for this slice;
  nextest because the unmutated baseline fails 23 module tests under `cargo test`, measured).

## boyscout-delta:

- `justfile` `mutate` — `--test-tool nextest` and its comment (see the plan-delta): the line the
  slice edits could not run to a verdict without it.
- `justfile` `load-host` comment, one line — "no default or e2e wasm" named a build that no longer
  has that name.
- `docs/local-play.md` admission bullet under fork (a), one hunk — names both gates
  (`require_admitted`, `require_rule_admits`); from lpw-36's note n4.

## decisions

- lpw-37.1 is proved in `evals/account-e2e.eval.mjs`, a grandfathered eval that `testing-tdd.md`
  says is maintained in place and is no precedent. The spec declares the file; it already holds the
  same check for the dev-enforcing and official artefacts; no runner inside `touches:` can build
  with no feature. No Rust test is added: the rule is held per profile at function level already.
- A site names `open_join` only when something joins anonymously through what it builds.
  `just gen`, `bindings-drift`, `just module-definition` and `just typecheck` name no feature.
- `just build` and the playtest recipes name `open_join`.
- No `features` key in `.cargo/mutants.toml`; the module's mutation recipes name the feature.
- Review findings not taken, with reasons: the plan's "Answered here".

## Follow-ups and notes filed

- n1 (R-lpw-37-NOTEA129E8): sentences outside this slice's DECISIONS.md entry, and
  `docs/spacetimedb-2.16.md:48`, that still call the default build the test build.
- n2: ledger CHECKs and tester briefs that run the module's tests must name the feature after the
  merge.
- n3 (R-lpw-37-NOTE8C29D9): the playtest recipes publish an open build to any `STDB_SERVER`.
- n4: more out-of-set lines the flip makes false: `ARCHITECTURE.md:491` and `:495`,
  `sim-harness/src/bin/mr_load_driver.rs:260`.
- n5 (R-lpw-37-NOTE06009C, security-privacy/LOW): nothing reads the profile of the no-feature
  artefact built in the real tree; `just module-definition` could.

## comment-scan:

At `3e3ef168` the scan flags 11 hits on three table rows of `docs/local-play.md`, each a row the
slice edits: the fork (e) row of the §3 table (line 504), the "Enforcing" row of fork (e)'s
Proved-by table (line 951) and the acs-6 row of "What this changes in the slices" (line 994). The
document names a test by the criterion it proves and keys that last table by slice (its §3
introduction says so); the `lpw-15` and `acs-6` ids predate the slice, and `lpw-37.1` is added by
the same convention. Nothing else is flagged.

## not-verified:

- The weekly server mutation sweep (`mutation-server`) is not part of a `suite=nightly` dispatch;
  its recipe ran once locally, narrowed to 88 mutants. `just mutate` ran narrowed to 3 mutants, not
  whole.
- The nightly ran at `9843a17f`. The commits after it change one CONTRIBUTING.md sentence,
  comments, two doc lines and a test fixture string, and merge master's doc-only commits: no
  command line any nightly job runs.
- The final head `3e3ef168` differs from the head the last `just ci` ran on (`f6ea7627`) by one
  three-line comment in `evals/account-e2e.eval.mjs` (`node --check` and biome clean).
- A serial `just e2e` without `MR_DEV_MODULE_WASM` ran two spec files (9 tests), not the whole suite.
- `--build-options="--features open_join"` through a Windows shell (cmd.exe) was not run.

Items: none

🤖 Generated with [Claude Code](https://claude.com/claude-code)
