Builds wr261204-a (`specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-a). Closes R-weekly-review-2026-12-04-F1.

## What changed
`grant_bait` (the dev-only reducer in `server-module/src/taming.rs`, compiled only with `dev_reducers`) used to turn any quantity into `qty.min(99)` and answer `Ok`. It now refuses, each with `Err` through `log_reject("grant_bait", …)` and no write:

- **A quantity outside 1 to 99** → `qty must be 1 to 99`. Before, 150 granted 99 and 0 granted nothing, both answered `Ok`.
- **A grant the caller's stack cannot hold whole** under `MAX_ITEM_STACK` (9999) → game-core's stack-cap refusal (`check_item_headroom`, the same call the shop's `buy` makes). Before, a grant onto a stack of 9901 or more was cut at the cap and answered `Ok`. This one is beyond the spec's line (see plan-delta).

An accepted call passes `qty` to `grant_item` unchanged. Refusal order: deletion gate → item not found → not a bait item → quantity → stack cap.

The bound itself is the pure helper `bait_qty_out_of_range` (`qty == 0 || qty > 99`), compiled under `cfg(any(test, feature = "dev_reducers"))` so it is tested in builds that compile `grant_bait` out.

No schema, binding, content, client or doc change. Two files: `taming.rs` (+29/−8) and `taming_tests.rs`.

**The spec's first check:** no e2e helper calls `grantBait` with 0 or more than 99, because nothing calls it at all. `git grep -n -i "grant_bait\|grantBait"` over the tracked tree finds no caller in `client/e2e`, `client/src`, `scripts`, the `justfile` or a workflow; the one client hit is a comment (`client/e2e/recruit.spec.ts:946`, "not yet exposed"), and the generated bindings carry no `grant_bait`.

## Acceptance
Acceptance: 3/3 met, 0 deferred, 0 unmet — wr261204-a seed:e3b0c44298fc1c14

The section seeded no criteria (its one SHALL was uncaptured), so the three gates are run-authored X gates.

- **X1** (the spec's EARS line) `cargo nextest run -p monster-realm-module --features dev_reducers --run-ignored all -E 'test(/_wr261204a_x1$/)'`: `7 tests run: 7 passed, 1647 skipped`.
- **X2** (the bound, in a build without `dev_reducers`) same command with `--features open_join` over `_wr261204a_x2`: `2 tests run: 2 passed, 1624 skipped`.
- **X3** (the stack cap) as X1 over `_wr261204a_x3`: `4 tests run: 4 passed, 1650 skipped`.

Evidence was taken at 624722c2. The head, 42094a16, is an empty commit on the same tree (`git diff 624722c2 42094a16` is empty).

**Red at the base.** With the tester's tests and the unchanged `taming.rs`, the test binary does not compile (`bait_qty_out_of_range` does not exist). With a stub of that predicate that refuses nothing and the base reducer, 5 of 13 fail on the defect, each `left: Ok(())` against the expected `Err`: zero quantity, a quantity above 99, a grant past the cap, the quantity reason ahead of the cap, and the predicate at 0. The other 8 are controls and order cases that pass on both sides.

**What each refusal test asserts:** the exact `Err`; a byte-for-byte snapshot of the whole test world unchanged; and the logged reject lines equal to the one expected record (target `monster_realm_module::guards`, reducer, the caller's identity, the same reason). **What each accepted-grant test asserts:** `Ok`, no reject line, exactly one stack of the granted item for the caller with the exact count, every other inventory row unchanged, and the other four tables unchanged.

**Replaced test.** `nh_grant_bait_is_self_scoped_and_capped` → its first assertion (`grant_bait(BAIT, 150) == Ok(())`, stack `2 + 99`) was the defect. What it proved and is still true survives in:
- self-scoping: `grant_bait_grants_exactly_1_onto_the_callers_stack_alone_wr261204a_x1`, `grant_bait_grants_exactly_99_onto_the_callers_stack_alone_wr261204a_x1`, `grant_bait_gives_a_caller_without_a_stack_one_stack_of_exactly_the_qty_wr261204a_x1`;
- a non-bait item refused with the world unchanged: `grant_bait_refuses_a_non_bait_item_and_writes_nothing_wr261204a_x1`.

The verifier re-created both scenarios (a grant redirected to another identity; a write before the non-bait refusal) and the survivors failed.

## Gate
`just ci` is green locally at 624722c2 (exit 0, about 5 minutes warm), run twice: once by the build and once by the verifier. Rust: 3935 (workspace, `open_join`), 1654 (module, `dev_reducers`), 3616 (`load_test_zones`) and 57 (`dev_issuers`) tests passed. 2916 account-service and 8010 client tests passed, 15 evals PASS, the module-definition and observability validators passed.

The pull request's `mutation-diff` job, run locally at 32467ef6 (`just mutate-diff origin/master monster-realm-module`; the commit after it changed tests only): `8 mutants tested in 84s: 8 caught`, nothing missed, unviable or timed out. The seven mutants of the helper are killed by the two X2 tests; the whole-body mutant `grant_bait -> Ok(())` by the deletion-gate census.

Remote-only jobs are gitleaks, cargo-audit and e2e.

## Lenses
- **Plan review (reviewer + red-team):** no blocker. Folded in before the tests were written: the reject line compared in full, two required order cases, the cap tests' caller (a second seeded stack for player A would have been shadowed by the fixture's own), and a ledger EXPECT that could never match nextest's singular `1 test run`.
- **reviewer (the diff):** no blocker, nothing that must be fixed. Nits taken: a grammar slip in one test's doc line, a sentence on why the sink needs nextest, and why the test world carries tables the reducer never writes.
- **red-team (wrote about 75 wrong implementations against the real tests):** bounds, helper bypass, a surviving clamp, write-before-refuse, every logging variant, reason text, order, headroom arithmetic, scope and the deletion gate were all killed. Three survived, all the same hole: an extra `grant_item` of a different item on the success path. A second tester round closed it; re-run in a scratch tree, the three now fail 5, 5 and 1 tests.
- **reducer-security-auditor:** PASS. Identity only from `ctx.sender()`, no refusal reachable after the write, and once the headroom check passes nothing inside `grant_item` can clamp. Nothing from the change is compiled into a release module.
- **desync-guard:** PASS. The stack cap is reused from game-core, not copied; the 1-to-99 bound is a dev tool's input limit with no second copy in game-core, the wasm crate or the client.
- **/simplify:** no change. The one candidate (a shared `reject` closure for the four refusals, as `dev_clock.rs` has) would rewrite the two untouched checks for a matter of taste.
- **verifier:** PASS. Re-ran `just ci`, reproduced the red run, ran ten wrong implementations of its own, and adjudicated the replaced test as legitimate. No other gating test weakened, skipped or deleted.

plan-delta:
- The spec sketched the `qty == 0 || qty > 99` test inline in the reducer. Built as the same expression in `bait_qty_out_of_range`, called from the reducer in the two-checks-above shape. Evidence: inline, its five operator mutants sit in a function no mutation run compiles (`cargo mutants --list --in-diff` at the base lists them `in grant_bait`), so they could only be excluded, never killed; in the helper all are killed by ordinary tests (8 of 8 above).
- The spec named the quantity clamp only. Built: the stack-cap refusal too (gate X3). Evidence: `grant_item` cuts a stack at `MAX_ITEM_STACK` (`inventory.rs:39-40`, `:49`), and `grant_bait` was its one caller with no headroom check ahead of it (`economy.rs:249`, `npc.rs:196`/`:322`, `onboarding.rs:53`, `trading_session.rs:1279`), so with the spec's change alone it would still answer `Ok` while dropping part of a grant, which "Reject, don't clamp" rules out. It is one call of the existing game-core rule, inside `touches:`. Whoever merges should rule on it.
- Tester findings answered:
  - Defect: the reducer's doc comment said "Capped at 99 per call"; rewritten with the implementation.
  - Question: the comment block about the deletion-gate test ("every write syscall ABORTS the process") describes that test's own fixture, which marks no table writable. This change did not make it false, so it is left alone.
  - Question: the host's insert of a new `inventory` row had no test before. It works: the no-stack test passes, and fails on a wrong implementation.
  - Question: no test gives the caller a stack of a second item. Not added: an extra write to another item shows up as a new row in the tests as they are.

touches-delta: none (the diff is the two declared files; `mr-touches` was not used).

boyscout-delta:
- `server-module/src/taming.rs:45-48` — the doc comment the spec asked to update also said "Superseded by the M9 shop" (history); dropped in the rewrite.
- `server-module/src/taming.rs:76` — `grant_item` takes `me`, the `ctx.sender()` already bound at the top, like every other line of the reducer.

comment-scan: CLEAN.

Notes filed for the supervisor (`mr-gates notes`, wr261204-a): n1, the spec's inline shape cannot pass `mutation-diff`; n2, the stack-cap refusal built beyond the EARS line and the e2e preflight result. Neither names a follow-up.

Seen and left alone (older than this slice, outside its criteria):
- `rb80_grant_bait_is_refused_only_while_the_caller_is_deletion_gated` asserts the deletion gate's `Err`, not its log line, so a wrong reducer name in that one log call would pass.
- `docs/debloat/ledger.ndjson:1116` names the replaced test as what kills the excluded `recruit_bonus ==` mutant. That file is the debloat program's audit record; no recipe or workflow reads it. The exclusion itself (`.cargo/mutants.toml:134`) still matches the unchanged line.
- About ten module test files each install their own process-wide log sink, so the module's tests are nextest-only; this file is now one more.

Items: none

Risks:
- **A dev or e2e call with 0 or more than 99 now fails** where it used to succeed. No caller exists in the repo; a hand-typed `spacetime call … grant_bait` with a larger number gets `qty must be 1 to 99`.
- **The cap refusal reads "receiver item stack for item N would exceed the maximum stack size"**, the trade rule's wording, on a self-grant. It is the shop's text too; one source for it is deliberate.
- **The extra refusal (X3) is beyond the spec's text.** It is dev-only and tightens only; if it is not wanted, removing the five-line headroom block and the four `_x3` tests restores the spec's exact scope.

not-verified:
- Remote-only gitleaks, cargo-audit and the e2e job were not run locally. No e2e calls `grant_bait`.
- `mutation-diff` was run locally at 32467ef6, not at the head; the commits after it change tests only (and one is empty).
- The reducer was not called over the wire on a published dev module. The evidence is the native-host tests, plus a wasm build with `dev_reducers` that compiles and a wasm build with `official` that contains neither `grant_bait`, the helper nor the new reason text (red-team).
- The nightly full mutation sweeps were not run.
- That a tester subagent wrote the tests is this run's statement; git shows only that tests and implementation are separate commits.

Scratch left on disk (recursive deletes are blocked): `/tmp/wr261204-a-probe.kNALIQ/` (gate log, mutation log and results), `/tmp/wr261204-a-rt.dCny01/`, `/tmp/wr261204-a-rt2.KjctLP/`, `/tmp/wr261204a-verif.7IlbRS/`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
