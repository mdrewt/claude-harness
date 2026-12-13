NEXT-PHASE: finish

# lpw-36 handoff — build phase done, finish phase next

## State

- Worktree `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-36`, branch `slice/lpw-36` (pushed), HEAD `279bfaad` (`wip(lpw-36): build phase done`, empty), base `7dc55f56`. Tree clean. No PR is open.
- Commits: `ac4d493f` skeleton, `1dd087af` the red tests, `9560d5e8` plan checkpoint, `cbb19d22` the implementation, `991926d7` a comment trim in `access.rs`, `279bfaad` checkpoint.
- `origin/master` is `b1fde336` (lpw-24, client-only, #907), one commit past the base. NOT merged into the branch.
- Installed: `cd client && npm ci` done. `just wasm` NOT run (the full gate builds it). Warm in the worktree's own `target/`: the test build, `dev_issuers`, `dev_reducers`, `load_test_zones`, `official`, and the `--all-features` clippy.
- Toolchain as launched: cargo 1.99.0, just 1.58.0, node v24.22.3; `cargo` at `~/.cargo/bin`.
- The slice's tests (run from the worktree), all green at `991926d7` (no file changed since):
  - dev-enforcing build: `cargo nextest run --workspace --no-fail-fast --no-default-features --features monster-realm-module/dev_issuers -E 'package(monster-realm-module) & (test(/acs6_enforcing/) | test(/_lpw36_/))'` — 68 of 68.
  - test build: `cargo nextest run --workspace --no-fail-fast -E 'package(monster-realm-module)'` — 1601 of 1601.
  - Never run the WHOLE module suite on the dev-enforcing build expecting green: tests with no `cfg` call gated reducers with no token. `just test` filters that build to `acs6_enforcing`.
- Also green in the build phase: `cargo nextest run --workspace` (3910), the `dev_reducers` line (1619), the `load_test_zones` line (3581), `cargo test --doc --workspace`, `cargo fmt --all --check`, `cargo clippy --workspace --all-targets --all-features -- -D warnings`, the `official_build` pins on `--features monster-realm-module/official` (9 of 9, unchanged).
- Ledger: `$MEM/mr-gates check --slice lpw-36` at `991926d7`: `lpw-36: 5/5 met, 0 deferred, 0 unmet` (lpw-36.1, .2, .3, X1, X2). `check` skips a met gate; the supervisor re-executes every CHECK.
- `$MEM/mr-comment-scan --repo <worktree>`: CLEAN at `991926d7`. `$MEM/mr-touches scope --slice lpw-36 --repo <worktree> --base origin/master --head HEAD`: IN-SCOPE, 13 files, none outside.
- NOT run: `just ci`, `just eval`, `just lint` as a recipe, the e2e job.

## Plan

- `$MEM/monster-realm-lpw-36-plan.md`. `## 2. Contracts` is what the tests call; section 3 the plan-delta; section 4 what the slice does not do; section 6 the docs the change makes false, with line numbers (they are the base's and still hold); section 8 the closed plan review; section 9 the red run.
- Tester brief: `$MEM/monster-realm-lpw-36-tester-brief.md`. PR body draft: `$MEM/monster-realm-lpw-36-pr-body.md` (what changed, plan-delta, touches-delta, boyscout-delta, decisions, follow-ups, not-verified are current). Red run per test: `$MEM/monster-realm-lpw-36-red-run.txt`.

## What the build phase wrote (`git diff 9560d5e8..HEAD`: 6 files, +59 −34, no test file)

1. `server-module/src/access.rs`: `require_admitted_under` reads `profile`: `require_rule_admits(ctx, reducer)?; crate::accounts::require_entitled(ctx, profile, reducer)`. Module comment: a new paragraph (lines 27-38) on which reducers open with which function; the WRITE-ISOLATION paragraph names the read through `crate::accounts`; the three functions' doc comments.
2. `server-module/src/movement.rs`: `join_game`'s own `require_entitled` line and its two comment lines are gone.
3. `server-module/src/accounts.rs` (`start_guest_claim`, `complete_guest_claim`, `delete_account`, `cancel_account_deletion`) and `server-module/src/privacy.rs` (`request_data_export`): first statement is `crate::access::require_rule_admits`.
4. Comments: `accounts.rs:120-121` (`enforces_ownership`), `require_entitled`'s doc, `world_binding.rs:23-25` and `:600-604` (the unbind makes no ownership check either), `lib.rs:4` (four procedures; Boy Scout).

It is the implementation probe P0 proved in the plan phase, with nothing added. No fix cycle was needed: both builds were green on the first run.

## Tester findings, verbatim, with dispositions

Three runs (opus), agents `a6fbb8c96cd2c2533` (A), `ab71bb18f3e65df84` (B), `adc6a73bfd8e4e8fd` (C). No test file was edited in the build phase and no tester was resumed.

Run A (`privacy_enforcement_tests.rs`, `access_tests.rs`; 23 tests):
- DEFECT "`touches:` misses a file Run C writes ... `server-module/src/content_tests.rs`." Answered: granted by `mr-touches widen`; in the PR body's touches-delta.
- "The monster in caller (b). Plan §5 Run A gives caller (b) 'a monster'; the brief lists only a `player` row, a `world_account` row and a token. I followed the brief." Answered in the plan (section 5 names no monster).
- "The database identity. I added it as a refused caller on an `Open` world in the owner test, citing plan §2.1." Accepted.
- "The cross-issuer leg. In the token test I added a token that names the claim but comes from an issuer the profile does not list; it is refused." Accepted.
- "The index-request log in plain `cargo test`. The host remembers an index name once per process. So the 'asked for no other index' checks ... only see the first request in each process. Under nextest, one process per test, they hold." Accepted: the gate runs nextest.
- "W1a needs the dev-enforcing build." Done there.
- "Four GREEN tests carry `_lpw36_1`. The roster test, the admission-first sweep on the dev build, and `an_unadmitted_caller_gets_the_admission_refusal_with_no_ownership_read…` guard the order and the roster." Proven: W5 turns the two order tests red; a scratch binding file turns the roster test red.
- Existing lines changed: the comment block above `mod admission_roster` only.

Run B (`world_binding_tests.rs`, `movement_tests.rs`; 18 tests):
- DEFECT "on `official`, `world`, `conflict` and the no-feature `default` profiles, `request_bind_nonce` and `bind_world_account` answer `REJECT_BUILD_BINDS_NOTHING` before the gate ... lpw-36.1 asks for the ownership error there, and lpw-15.3 asks for the build refusal first, so both cannot hold." Answered in the plan-delta (third line) and filed as spec note n2 for whoever merges.
- "Several existing tests have no `cfg` and call gated reducers with no token and no row ... Once the gate is built they will fail on any dev-enforcing run that does not filter on `acs6_enforcing`. `just test` does filter, so CI stays green." Accepted; see State.
- "`passes` is used by more than the 5 `acs6_enforcing_bound` tests ... Re-pointing it changes no assertion, and on the test build the answer is the same." Accepted.
- "The plan's W-probes do not cover the six lpw-36.1 controls ... try an enforcing `require_admitted_under` that always returns `Err(ERR_OWNERSHIP_REQUIRED)`." Done as W-C: all six red.
- "I could not confirm that `rustfmt` and clippy accept the new code." Both clean.
- Existing lines changed: the body of `world_binding_tests::passes` (`require_admitted` to `require_rule_admits`).

Run C (`accounts_tests.rs`, `privacy_tests.rs`, `content_tests.rs`; 6 tests):
- "`delete_claim` ... always runs `guest_claim().guest_identity().delete(guest)`. The test host counts that index delete as a write even when no row matches ... I left out a write count for `guest_claim` and rely on the exact rows instead." Accepted.
- "I seed the guest's claim row and its reaper directly instead of calling `start_guest_claim`. Under W1a that setup call would itself be refused." Accepted.
- "`request_data_export` and `sync_content` run over `fx.run_as_at` / `fx.run_as` ... 'no token' here is 'no connection'." Accepted: each test first asserts the caller is not entitled, and W1a and W1d turn them red.
- "the skeleton's five account reducers call `crate::access::require_admitted`, not `require_rule_admits` ... Once the real gate lands, the four account tests and the export test go red unless those calls are switched." Fixed in the slice (item 3 above); all five tests green.
- "the brief puts the `content_tests.rs` fixture module at line 1872. `mod nh_sync` actually starts at 1847." Noted.
- No defect. No existing line changed.

Red run (plan phase): 47 tests; on the skeleton 18 failed on the dev-enforcing build and 6 on the test build, all lpw-36.1 tests, each on the behaviour. The 23 green on the skeleton were each watched red under a wrong implementation (W1a-d, W2, W3, W-A, W-B, W-C, W4, W5, a scratch binding file). Now: all 47 green on both builds. The probes are in `/tmp/lpw-36-probe/probes.py` (scratch; it runs `git checkout --` on seven non-test files, so only on a clean tree).

## Decisions, plan-delta, grants

- plan-delta: six lines in the PR body draft. Nothing was added in the build phase.
- Decisions: the name `require_admitted` stays; the exits are gated like everything else (operator's call, note n3); the gate reads stored state and adds no re-check.
- `mr-touches widen` grant: `server-module/src/content_tests.rs` (test file). No grant in the build phase.
- boyscout-delta: `server-module/src/lib.rs:4`, one word (three to four procedures).
- Filed in the plan phase: follow-up `R-lpw-36-NOTE8B3F8A` [ux-a11y/LOW] (note n1), notes n2, n3, n4. None filed in the build phase.
- `/simplify` on the build diff: `require_admitted_under` and `accounts::require_entitled` kept (the tests' seam; the refusal's constant and logger live in `accounts.rs`); one finding applied in `991926d7` (the five exempt reducers were listed twice in `access.rs`).

## Open items for the finish phase, in order

1. Merge `origin/master` into the branch before the gate (lpw-24 is client-only, so no conflict is expected), then re-run the two commands under State.
2. `docs/DECISIONS.md` through `doc-keeper`, then fact-check its draft against the diff: plan section 6, last bullet. "Ownership is enforced unless a dev feature switches it off" (header at line 3081; rewrite 3112-3127: the gate, the roster of 37 / 5 / 8 / 1, the limits of plan 4.4 to 4.7; 3115 "or hold a binding as below"; 3152-3157 "refused by `join_game`"); "Every player must own the game on Steam, for now" (3055, 3065-3066, 3078-3079); "A world that is not open refuses an unadmitted identity at connect and in every reducer" (2909-2912: which reducers open with which function, and the owner-only list lacks `set_host_identity`; 2959: four procedures). `doc-keeper` may write the main checkout: brief it with the worktree path and check `git status` in both.
3. The lens batch (hard tier): `reducer-security-auditor`, `red-team` on the artifact, `reviewer` (give it a diff file), `verifier`. `desync-guard` has no subject (no `game-core` or client change).
4. `just ci` in the foreground (about 3.5 minutes warm). `account deployment.test` flakes on Docker port-forwarding: re-run before reading it as red.
5. `mr-gates check`, `mr-comment-scan` on the final head, `mr-gates render --slice lpw-36 --format pr` into the PR body, open the PR on `mdrewt/monster-realm` (`gh ... -R mdrewt/monster-realm`), stop. Never merge.

## For the finish phase (reasons a reviewer will ask for)

- Why two functions and no name list, why the private `_under` seam, why the name stays: plan sections 3 and 4.1.
- Why the exits are gated and nothing ends a session's leftovers: plan 4.4; note n3.
- Why `movement.rs:371`, `:426` and `:446` still say "Deletion gate: straight after the admission check": the same sentence stands in five files outside `touches:` (`evolution.rs`, `monster_mgmt.rs`, `npc.rs`, `raising.rs`, `trading.rs`), and the deletion gate does still come straight after `require_admitted`. Left alone so the wording stays one across the module.
- Why `access.rs`'s first module paragraph no longer links `require_admitted` after "makes the same check": two functions make that check now; the paragraph after it says which reducer opens with which.
- The e2e job, read and not run: `client/e2e/signin-gate.spec.ts:616-680` publishes a dev-enforcing build. The client's first reducer call is `join_game` (`client/src/net/connection.ts:842`), so the stranger's `ownership required` comes from the same call as before. `evals/account-e2e.eval.mjs` proves its enforcing side over `join_game` calls alone. No eval or script names `require_admitted`, `require_entitled` or `require_rule_admits`.
- `R-acs-6-NOPLAYERROWREDUCERS` closes at merge (the supervisor's `residuals close`).

## Files to read first

- `git diff 9560d5e8..HEAD` (the whole build diff, 6 files) and `git diff origin/master...HEAD --stat`.
- `server-module/src/access.rs` lines 15-55 (module comment) and 128-165 (the three functions).
- `server-module/src/accounts.rs` lines 117-123 and 1076-1104; the four reducer heads at 1176, 1214, 1411, 1447. `server-module/src/privacy.rs` line 1806. `server-module/src/movement.rs` lines 222-230.
- `docs/DECISIONS.md` lines 2905-2960 and 3051-3160 (the three entries to rewrite).
- Test modules, only when a lens asks: `access_tests.rs` 2996-3720; `privacy_enforcement_tests.rs` 3190-3730; `world_binding_tests.rs` 3459-3900; `movement_tests.rs` 4997-5215; `accounts_tests.rs` 14410-14615; `privacy_tests.rs` 8707-8775; `content_tests.rs` 2480-2535.
