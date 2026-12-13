NEXT-PHASE: finish

# lpw-43 handoff — build phase done, finish phase next

## State

- Worktree `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-43`, branch `slice/lpw-43` (pushed), HEAD `6f4a9415` (`wip(lpw-43): build phase done`). No PR is open. The tree is clean.
- Installed in the worktree: `cd client && npm ci` done; `just wasm` done (`client-wasm/pkg` holds protocol 9); the release wasm and the test builds (default, `dev_reducers`, `load_test_zones`, `dev_issuers`) are warm in the worktree's own `target/`.
- Toolchain on PATH as launched: node v24.22.3, just 1.58.0, cargo 1.99.0, spacetime 2.16.1 (`~/.local/bin/spacetime` is at the pin; no shim was needed for `spacetime generate`).
- The slice's tests:
  - `cargo nextest run --locked -p monster-realm-module --no-fail-fast` (1567 pass, 2 s warm); one criterion: `-E 'test(/_lpw43_2$/)'`.
  - `node --test scripts/verify-release-reducers.test.mjs` (22 pass).
  - `cd client && npx vitest run src/net/wireContract.test.ts` (99 pass).
  - ledger: `cd <worktree> && $MEM/mr-gates check --slice lpw-43` → `6/6 met` at this head.

## What ran green at this head (each run separately; the full `just ci` was NOT run in one piece)

- `cargo nextest run --locked --workspace`: 3876 passed. `dev_reducers` 1585, `load_test_zones` 3547, `dev_issuers` `acs6_enforcing` 23.
- `cargo fmt --all --check`; `cargo clippy --workspace --all-targets --all-features -- -D warnings`; `biome check .` (exit 0).
- `node evals/run.mjs`: 15 PASS, exit 0 (log `/tmp/lpw-43-eval.log`). `just module-definition`: pass. Client `npm run typecheck` clean, `npm test` 7007 passed. `node scripts/check-secrets.mjs .`: clean. `mr-comment-scan`: CLEAN.
- Not run: `cargo test --doc --workspace`, the node:test doors of `just test`, `account-typecheck`, `account-test`, `client-verify-build`, `observability-validate`.

## Plan

- Plan: `$MEM/monster-realm-lpw-43-plan.md`; `## 2. Contracts` (lines 48-217) is what the tests call. Section 1: why the schedule row is replaced, never updated. Section 4: what the slice does not do. Section 7: the closed plan review.
- Tester brief: `$MEM/monster-realm-lpw-43-tester-brief.md`. PR body draft: `$MEM/monster-realm-lpw-43-pr-body.md` (summary, tests so far, plan-delta, touches-delta, follow-ups, not-verified are current).
- Red run per test (plan phase): `$MEM/monster-realm-lpw-43-red-run.txt`. Host source for section 1: `/tmp/lpw-43-host.hNMYR7/` (scratch, left in place).

## Tester findings of the build phase, verbatim, with dispositions

One tester run (opus, agent `a7bcc3c9d2a95662d`), for a fixture defect the build proved:

- Proof: `set_world_names` → `account_checks::names_changed` → `host_check_schedule().iter()` aborted (`native_host_tests: datastore_table_scan_bsatn is not modelled`) in `bind_accepts::the_owner_replaces_the_world_names_and_any_one_of_them_binds_lpw15_1` and `bind_refuses::set_world_names_refuses_a_bad_list_and_keeps_the_stored_set_lpw15_2`. The plan-phase T3b assumption ("a scan of an unregistered table returns nothing") is false on this host.
- Tester edit (commit `4e9f7290`, `world_binding_tests.rs` only): the shared `world()` fixture registers `host_check_schedule` keyed by `scheduled_id`, `.unique().scannable()`, not writable; the inner module's duplicate import removed; the fixture's doc comment extended. No assertion changed. Fixed in the slice.
- "(a) Registering the table twice is safe, with one detail you didn't describe ... re-registering does reset uniqueness. `register_columns` (line 985) re-inserts the `IndexModel` with `unique: false` ... `schedule_table` registers after `world()` and calls `.unique()` again." Ignored: the lpw-43 tests re-register with `.unique()`; nothing to change.
- "(b) No other fixture needed the table." Confirmed by the green run.
- "One question about `world_binding.rs::set_world_names`: when the call stores the same set (`changed == false`), it still deletes and re-inserts every `world_name` row ... If contract 2.7 or the lpw-15 criteria mean 'no change writes nothing', it would be a defect." Answered in the plan-delta: that rewrite is the behaviour from before this slice and no criterion asks otherwise; only the reset of the host's check is conditional.
- "No defects."

The fourth control of the plan phase is now proven: with `names_changed` mutated to reset a lone unstamped row (`[_row] => false`), `a_change_over_one_unstamped_row_keeps_it_lpw43_2` and `names::a_names_change_keeps_a_lone_unstamped_row_lpw43_2` fail; the mutant was reverted (tree clean).

Plan-phase tester findings, verbatim, dispositions unchanged:

- T2 defect: "The spec and the plan disagree on a world that names `ip:` names of both families. Spec lpw-43.5 presents an `ip:` name 'while no address of its family is stored', so with no IPv6 row stored the IPv6 name would be presented. Plan 2.3 only presents a name of 'the family the world asks over', so that IPv6 name is never presented." Answered in the plan-delta: "only while" is a necessary condition, and one request reports one family. Goes in the as-built spec note.
- T2 question: "Plan 2.2 doesn't say whether a redeem opens its own address transaction when the answer has no `address`." Answered in the plan-delta: none is opened; built so.
- T2 questions: a 1025-byte handle is "not the answer's shape"; `[2606:…]`, `fe80::1%1`, `203.0.113.9:3000`, `""` are no address (std's `IpAddr` parser); `ip:[2606:4700:4700::1111]` with no port carries its address. All correct; built so.
- T1 question: "A row whose mark was taken away is none of those [gone, re-pointed, checked again], so the two mark-during-the-wait tests expect alice's status to still be stored." Correct; built so (`store_status` runs, nothing stamps).
- T1 question: "'its last_success_ms' could mean the stored row or the `row` argument." The stored row, re-read by `row.scheduled_id`; built so.
- T1 questions: the owner's follow-up call branches on `BUILD_PROFILE.world_check_url`; seeded schedule rows use ids 100 and 101; changes during the wait go through `fx.ctx_at(...)`. Accepted.
- T3a question: "`world_egress` holds the world's own public IP address. On a world hosted from a home connection, that address points at a person, the host ... whether the host's own address counts as their personal data is a question for the spec." Answered in the plan-delta (`NotOwned`); goes in the as-built spec note.
- T3a note: "The implementer may need to edit [the census engine] half if the engine cannot see `set_host_identity`'s gate through `mark_host`; the rosters above must not be retargeted to fit it." Not needed: both gates are in the reducer body and the census passes with no engine edit.
- T3b question: "I assumed that `names_changed` reading an unregistered table, by scan or `count()`, returns nothing and doesn't abort." False on this host; fixed by the build-phase tester run above.
- T3b question: "I assumed the owner check and the list validation both run before the set comparison and `names_changed`." Correct; built so.
- T1, T3a, T3b: no defect found.

## Decisions, plan-delta, grants

- Plan-delta lines: all in the PR body draft, the build phase's five marked "Build phase:".
- `mr-touches widen` grants (plan phase): `server-module/src/accounts_tests.rs`, `evals/baselines/client-callable-reducers.json`. None in the build phase.
- New sibling test file: `server-module/src/account_checks_host_tests.rs`.
- Follow-ups filed (plan phase): R-lpw-43-NOTEED17D6, R-lpw-43-NOTE4D9A1A. `client-surface-privacy` passes without the two types in its hidden-type roster, as that note says.
- boyscout-delta: none.

## Reasons for choices a reviewer is likely to question

- **The schedule row is deleted and inserted, never updated** (`replace_host_schedule`, line 852): plan section 1; read from the host source at tag v2.16.1, not measured on a running host (not-verified).
- **A redeem stores the address in its own transaction before `store_redeem`** (`redeem`, line 1047): a refusal aborts the storing transaction and lpw-43.5 stores the address of every answer; `store_redeem` then judges the answered name against the row that answer wrote. No transaction is opened for an answer with no usable address (commit counts 3 and 2 are pinned by tests).
- **The answered name is checked by `NameStanding::presents`, not `is_world_name`** (`store_redeem`, line 709): contract 2.3's last paragraph. `is_world_name` had no other caller and is removed.
- **The family rule** (`asked_family`, line 340; `check_url`, line 354): one request reports one family, so a world of both families asks over IPv4 and never presents its IPv6 `ip:` name. `NameStanding` reads only the asked family's row; `confirms` is called only for a name `presents` accepted, which is of that family.
- **The stamp is judged before the writes** (`store_host_check`, line 976): `row_asked_about` and the fired row are read first, then the address, the status and the stamp are written. `store_recheck` was split into `row_asked_about` + `store_status` for this; the re-check's behaviour and read count are as before.
- **`due_host_check` asks about the first marked row of a scan** (line 951): `mark_host` leaves one marked row at most.
- **`mark_host` logs its two refusals as `set_host_identity`** through `refuse` (its parameter is named `callee` since a reducer path calls it). The owner check and `require_subject_not_deleting` sit in the reducer body so the census sees the gate at depth 0.
- **Census shapes**: an `impl` fn taking a reducer context and a function passed by name to an iterator adapter are `UnsupportedShape`, so `name_standing` is a free fn and `asked_family` is a loop.
- **`set_world_names`** compares the stored and the new names as `BTreeSet`s before any write and calls `names_changed` after the store.

## Open items for `finish`, in order

1. Read `git diff origin/master...HEAD` (19 files), the plan and the PR body draft.
2. The lens batch (hard tier): reducer-security-auditor on `account_checks.rs` and `world_binding.rs`; red-team on the artifact (the egress store, the presentation rule, the stamp races, `set_host_identity`); reviewer; verifier. Plan section 7 lists what the plan-stage red-team already held; section 4 lists accepted limits (an answer with no address can carry a move on a row confirmed in the last 25 h; no unmark call).
3. Docs: `docs/DECISIONS.md` "A private world checks an account itself" (line 2399; the "Not built" sentence near 2474 and the changed-address part; the schedule-row rule belongs here) and "One character per account" (2521; its text says no `ip:` name is confirmed). `docs/local-play.md`: no line names `set_host_identity`, `host_account_check` or `world_egress` yet (the plan phase pointed at rows near 1116-1132). No slice id or ADR number in doc text.
4. Notes through `$MEM/mr-gates notes add`: the as-built spec note (T2 family rule, T3a `NotOwned`, the build's refusals in `set_host_identity`, the separate address transaction against design §5.1) and the stale-text note (`ARCHITECTURE.md` module table; `docs/refactors/account-checks.md` §5.1's one transaction).
5. `just ci` in the foreground (memory: run direct, not detached; `account deployment.test` Docker port-forward flake reproduces on master; `pgrep -x just` before any e2e).
6. `mr-comment-scan` after the doc edits; `mr-gates check`; `mr-gates render --slice lpw-43 --format pr` into the PR body; PR title `feat(server-module): lpw-43 — …`; open the PR on `mdrewt/monster-realm` (`gh -R mdrewt/monster-realm`), never merge.

## Files to read first

- `$MEM/monster-realm-lpw-43-plan.md` lines 35-217 and 248-298.
- `server-module/src/account_checks.rs`: 1-66 (module comment), 290-400 (pure rules), 470-521 (`NameStanding`), 636-676 (`prepare_redeem`, `store_egress`), 693-790 (`store_redeem`), 786-995 (`row_asked_about` to `store_host_check`), 1020-1090 (`ask_about`, `redeem`), 1123-1186 (the two scheduled procedures, `set_host_identity`).
- `server-module/src/world_binding.rs` 5-9, 652-676.
- `scripts/verify-release-reducers.mjs` 121-147.
- `$MEM/monster-realm-lpw-43-pr-body.md`.
