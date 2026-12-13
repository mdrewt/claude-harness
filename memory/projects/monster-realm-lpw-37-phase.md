NEXT-PHASE: finish

# lpw-37 handoff — build phase done, finish phase next

## State

- Worktree `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-37`, branch `slice/lpw-37` (pushed), HEAD `4eed4c00` (`wip(lpw-37): build phase done`). Base `origin/master` `814b8ada`. Commits: `e01808d7` tests, `f181f2eb` wiring and documents, `9843a17f` mutation recipes, `4eed4c00` one CONTRIBUTING.md sentence.
- Installed: `cd client && npm ci` done. `just wasm` NOT run. The worktree's `target/` is warm for the native test builds of all four `just test` lines and for the eval's wasm builds.
- Toolchain as launched: node v24.22.3, just 1.58.0, cargo 1.99.0, `spacetime` on PATH is 2.16.1 (the pin). No shim needed.
- The slice's tests, from the worktree:
  - `node --test justfile.test.mjs`: 47 of 47 pass.
  - The eval alone (the ledger CHECK for lpw-37.1, about 80 s warm):
    `node --input-type=module -e "const m=await import('./evals/account-e2e.eval.mjs');const r=await m.default();const d=String(r.detail);const i=d.indexOf('NO-FEATURE-BUILD-');console.log('lpw37-g1:'+(r.pass?'GREEN':'RED')+' '+(i<0?'no-proof-token':d.slice(i,i+200)));console.log(d.slice(0,700))"` prints `lpw37-g1:GREEN NO-FEATURE-BUILD-VERIFIED(profile=default enforces_ownership=true dev_reducers=false login_issuers=0 anon=refused entitled=refused bind=refused)`.
  - `just test`: exit 0 at `9843a17f` (cargo lines 3911, 1620, 3582 and 57 tests; doors 141, 100, 47; guards 54, 23).
  - Before EVERY eval or `just ci` start: `pgrep -x just` must print nothing and `/tmp/mr-acct-e2e.pid` must not exist; remove `~/.local/share/spacetime/data/spacetime.pid` when the pid in it is dead (each eval run leaves one). Sibling slices ran `just ci` back to back during this phase; the free window came after about 40 minutes. Cargo lines run directly (not through `just`) do not need the window.
- Ledger `$MEM/gates/lpw-37.gates.md`: `mr-gates check --slice lpw-37 --timeout 900` says lpw-37.1 PASS, `1/2 met, 0 deferred, 1 unmet`. lpw-37.2 is MANUAL: cite the deciding line of `$MEM/gates/lpw-37.runs.md` (absolute path, one line) as EVIDENCE and tick it once the runs below are in.
- At `4eed4c00`: `mr-touches scope` IN-SCOPE (15 files), `check-secrets` clean, biome reports no error, `mr-comment-scan` FLAGGED 10 (two table rows of `docs/local-play.md`; answered in the PR body draft under `comment-scan:`).
- NOT run: `just ci`, `just lint`, any local e2e, `just build`, `just ci-fast`, the playtest recipes, a local `just smoke-republish`.
- Nightly dispatched on the branch: run **46100514218** (`suite=nightly`, head `9843a17f`; `4eed4c00` differs from it by one sentence of CONTRIBUTING.md). When this phase ended: `load-smoke` success, `smoke-republish` success, `coverage` success, `perf-budget` success; `e2e-serial` and the six `mutation (k/6)` game-core shards in progress. Read it with `gh run view 46100514218 -R mdrewt/monster-realm --json jobs -q '.jobs[]|"\(.name) \(.status) \(.conclusion)"'`. Always pass `-R mdrewt/monster-realm`.
- Scratch left behind (recursive deletes are blocked; leave it, name it in the report): `/tmp/lpw37-probe.sthL9v/`. Its `wt` is a detached git worktree at the slice's `f181f2eb` plus three scratch commits never pushed (one changed line in `server-module/src/world_binding.rs`, one in `game-core/src/types.rs`, an untested function in `game-core/src/types.rs`) and an uncommitted copy of the final `justfile`. The logs are `mutdiff-*.log`, `mut-server.log`, `mut-all.log` (the `cargo test` baseline failure) and `mut-all2.log`. No scratch host is running.

## Plan

- `$MEM/monster-realm-lpw-37-plan.md` (300 lines): "Decisions", "Site census", "Verification by run", "Answered here". `## Contracts` (C1, C2) is what the committed tests call.
- PR body draft `$MEM/monster-realm-lpw-37-pr-body.md` is current: what changed, measured-first, the census table at its built state, tests, runs so far, plan-delta, touches-delta, boyscout-delta, decisions, notes, comment-scan answer, not-verified. The finish phase fills the runs, the ledger render, the lens results and the second census grep.
- Run record `$MEM/gates/lpw-37.runs.md`: four lines so far (`just test`, the eval and ledger check, the mutation recipes, the nightly dispatch).
- The slice changes NO Rust source.

## What the build phase did

- `server-module/Cargo.toml`: `default = []`; the `[features]` comments say the built state.
- `justfile`: `test` line 1 names `--features monster-realm-module/open_join`; `build` names `--features open_join`; `publish`, `playtest-up` (build and publish) and `playtest-wipe` pass `--build-options="--features open_join"`; `ci-fast` names the feature when the crate is `monster-realm-module` (a just conditional); `mutate-server` names it; `mutate` and `mutate-diff` as under "Plan-delta"; the comments of `test`, `module-definition`, `load-smoke`, `load-host`, `playtest-up`, `playtest-wipe`.
- `scripts/smoke-republish.sh` (2 builds, 3 publishes), `.github/workflows/nightly.yml` (`load-smoke` publish, step name, job comment), `.github/workflows/ci.yml` (one comment), `client/e2e/global-setup.ts` (the fallback and its comment), `.cargo/mutants.toml` (entry 8's wording), `CONTRIBUTING.md` (the mutation hint).
- Documents: `docs/DECISIONS.md` (only the entry "Ownership is enforced unless a dev feature switches it off": paragraph 2, the eval sentence of the proof paragraph, **Why**, the accepted cost in **Rules out**); `docs/local-play.md` (the §3 summary, fork (e)'s table row, the definition-check bullet, "The recipe that produces a shipped module cannot omit it", the paragraph after it, the reopen sentence, the Proved-by row, "The order of calls" and the paragraph after the list, and the admission bullet under fork (a)); `README.md` (first run, the two-setups table, the dev-loop publish and a paragraph under it, "Running the e2e suite locally"); `docs/runbooks/playtest-ops.md` (intro, steps 2 and 3, the consolidation publish); `docs/runbooks/spacetimedb-upgrade.md` (both rehearsal publishes, the smoke-republish paragraph of step 6, re-vendor step 5's nextest line, the CLI-feature bullet). `docs/PLAYTEST.md` and `evals/bindings-drift.eval.mjs` need no change.

## Tester findings, verbatim, with dispositions

1. "DEFECT (the change's reach, not in my files): after the change, a local `just e2e` without the dev-wasm variable builds a module that enforces ownership, and the e2e suite's anonymous joins would fail. `client/e2e/global-setup.ts:39` falls back to `--module-path ../server-module` with no build options." — fixed in the slice: the fallback passes `--build-options="--features open_join"`.
2. "DEFECT (likely, not in my files): `justfile` line 33 runs `cargo nextest run --workspace` with no feature. After the change, the module's native tests compile against the `default` profile, so any test that joins anonymously without its own feature gate would fail. The comment at lines 41-43 (\"the default included\") also stops being true." — fixed in the slice: line 1 names the feature and the comment is rewritten.
3. "QUESTION: in the real `world_binding.rs`, the bind refusal string is `REJECT_BUILD_BINDS_NOTHING`. As you asked, the eval types it as a literal instead, because the eval can't import Rust." — answered in the plan-delta: accepted.
4. "QUESTION: the official artefact also holds no attestation key. So `bind=refused` alone doesn't tell the `default` build from `official`; the profile check (`login_issuers=[]`, profile `default`) does that." — answered in the plan-delta.
5. "QUESTION: the entitled-token refusal assumes a build that trusts no issuer still accepts the connection and refuses only at `join_game`." — answered in the plan-delta: measured, 530 `ownership required`.
- Cheapest wrong implementation (tester): none on the artefact side; lpw-37.2's wiring is verified by run, and the run matrix gives every changed site its own run.
- Red runs on `e01808d7`: `justfile.test.mjs` 44 of 47 (the three `assertPublishOf` tests); the eval `lpw37-g1:RED no-proof-token` at `[acs6/profile] no-feature build: profile is "test" where "default" was built`. Green now: 47 of 47, and the eval GREEN with the token.
- One nit for the tester, if another tester round happens (the implementer never edits the eval): the eval comment "all three artefacts carried their own profile" above the `return` of `runOwnershipPhase` now covers four.

## Decisions and plan-delta

- The plan's eight decisions stand, except the mutation flag sets:
  - **`mutate-diff` runs each crate as its own cargo-mutants run** over its own diff; the module's run names `--features open_join`, game-core's names none. Measured: cargo-mutants 27.1.0 builds the baseline for the packages that have selected mutants only, also under `--test-workspace=true`, so the plan's one-run form failed at the baseline (exit 4, `the package 'game-core' does not contain this feature`) on a diff that touches game-core alone (`mutdiff-coreonly.log`). The plan's M12 had the baseline skipped. A mutant is tested by its own crate's tests, as before the slice; the CI form's command line is the one the plan gave. A crate whose diff is empty is skipped with a message; a survivor in game-core stops the recipe before the module's run.
  - **`mutate` gains `--test-tool nextest`.** Under `cargo test` the unmutated baseline fails 23 module tests (shared-process state), on master too, since the default there is the same feature set. Without it the line the slice edits gives no verdict.
- `docs/local-play.md`: the lines lpw-36's note n4 lists in this file are corrected, as the plan says. The Proved-by rows name `lpw-37.1`, by the document's own convention, which is why the comment scan flags them.
- `docs/runbooks/spacetimedb-upgrade.md`: both rehearsal publishes name `open_join` although the rehearsal only calls `sync_content`. They publish the build the dev loop runs, and the second one exercises `--build-options` on the new CLI. The census marks the row C.
- `CONTRIBUTING.md`'s hint names `--features open_join --test-tool nextest` for the server crate.
- `mr-touches widen` grants: `CONTRIBUTING.md` (plan phase). None in this phase.
- Notes filed in the plan phase: n1 (R-lpw-37-NOTEA129E8), n2, n3 (R-lpw-37-NOTE8C29D9). None filed in this phase. Worth a note in the finish phase: `mutate-diff` reads `mutants.out/missed.txt` after a run that selected no mutant, so a stale file from an earlier run can fail it; the recipe did the same before the slice.
- Memory updated: `cargo-mutants-config-and-in-diff-semantics` (the baseline covers only packages with mutants; a comment-only line selects nothing under `--in-diff`; `-F` does not filter StructField mutants; module runs need nextest).

## Open items for the finish phase, in order

1. Read `git diff origin/master...HEAD`, the plan, this file's "Decisions and plan-delta" and the PR body draft.
2. The lens batch on the diff at `4eed4c00` (hard tier; lenses for distinct defect classes: correctness of the recipes and scripts, security of the default-open to default-closed change, doc truth against the code, red-team of the census for a missed site). The census is checked a second time by grep at the close (`spacetime (build|publish|generate)`, `cargo (build|check|nextest|mutants)` over recipes, scripts, workflows, e2e set-up, evals and docs).
3. One full `just ci`, started directly in the foreground (warm about 3.5 minutes), with the preconditions above. Record the result.
4. The run matrix (plan, "Verification by run"), one line each in `$MEM/gates/lpw-37.runs.md`: `just build` then `just module-profile target/wasm32-unknown-unknown/release/monster_realm_module.wasm` prints `profile=test`; `just ci-fast monster-realm-module`; one e2e run (`just e2e-shards` against a scratch host: `spacetime start --data-dir <scratch>/data --in-memory --listen-addr 127.0.0.1:<port>` as a background task, `STDB_SERVER=http://127.0.0.1:<port> VITE_STDB_URI=ws://127.0.0.1:<port>`, `just wasm` first); one Playwright file with `MR_DEV_MODULE_WASM` unset (the fallback); `just playtest-up`, an anonymous `join_game` answering 200, `just playtest-wipe`, the join again, `just playtest-down`, with an isolated `MR_PLAYTEST_DB`; a local `just smoke-republish` is optional, since the nightly's `smoke-republish` job passed on the branch (its EXIT trap runs `git checkout -- server-module/src/lib.rs`, which the slice does not change).
5. The nightly run 46100514218: record `e2e-serial` and the mutation shards (the shards may still be running at the PR; say so under `not-verified:`).
6. lpw-37.2: write the EVIDENCE line, tick the box, `mr-gates check`, `mr-gates render --slice lpw-37 --format pr` into the PR body.
7. `mr-comment-scan` at the final head; keep the `comment-scan:` answer current.
8. At the merge-ready point save a memory: the module's tests need `--features open_join` (or `just ci-fast monster-realm-module`) once this merges.
9. Open the PR on `mdrewt/monster-realm`: title `feat(server-module): lpw-37 — a build that names no feature enforces ownership`; body from the draft; `Items: none`. Never merge.

## Reasons a reviewer may ask for

- No Rust test for lpw-37.1: the rule is held per profile at function level already (`accounts_tests.rs`, `access_tests.rs`, `world_binding_tests.rs`); the missing fact was that the artefact cargo builds with no feature is that profile, which only a build with no feature can show, and the eval is the runner inside `touches:` that builds one.
- `just module-definition` names no feature: the only non-test uses of the ownership features are the four `cfg!` values at `server-module/src/accounts.rs:196-199`, so the definition is the same, and CI's eval job keeps one shared build with `bindings-drift`.
- `--no-default-features` stays on the dev-enforcing test line and in `release-module`: it changes nothing today and keeps both lines independent of the manifest's default.
- No recording-stub tests for the playtest recipes, the script or the workflow: the spec verifies the wiring by run; the one test change exists because the flip broke an existing pin.
- The playtest recipes publish an open build to any `STDB_SERVER`, as before the slice (note n3).

## Files to read first

- `$MEM/monster-realm-lpw-37-pr-body.md`: whole. `$MEM/monster-realm-lpw-37-plan.md`: 44-70, 210-230, 270-300.
- `justfile`: 30-47 (`test`), 148-152 (`build`), 266-276 (`module-definition` comment), 314-324 (`publish`), 382-388 (`ci-fast`), 412-419 (`mutate`), 458-503 (`mutate-diff`), 505-543 (`mutate-server`), 546-555 (`load-smoke` comment), 603-680 (the playtest recipes).
- `server-module/Cargo.toml` 59-86. `scripts/smoke-republish.sh` 28-37, 78-84, 174-178. `.github/workflows/nightly.yml` 275-306. `client/e2e/global-setup.ts` 20-46.
- `docs/DECISIONS.md`: the entry (from line 3122). `docs/local-play.md` 486-506, 552-580, 856-982.
