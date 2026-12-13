## What changed

The schema is consolidated in one declared break:

- **Dropped tables:** `battle_action`, `battle_wild`, `pvp_deadline_schedule`, with their lifecycle-manifest entries, the `battle_action` exporter and the cascade steps that swept them. `battle_wild_unit` stays.
- **Dropped reducer and helper:** the scheduled `pvp_deadline_reaper` and `disarm_pvp_deadlines`.
- **Dropped columns:** `player.last_input_seq` (`seed_intent` now reads `character.acked_seq` alone) and `world_access.password_salt` / `password_hash`.
- **game-core:** `PvpAction` and `pvp_deadline_forfeit_side` are gone. `PROTOCOL_VERSION` is 7 and `MIN_CLIENT_PROTOCOL` is 7, so every client built before the consolidation is told to update the game.
- **Bindings and wire contract:** regenerated; `wireContract.json` holds entry 7 alone (entries 4 to 6 sit below the floor).
- **The two append-only evals:** they skip the merge-base comparison only when the working baseline carries a `consolidation` marker that is in the eval's own declared list and that the merge-base copy lacks. An undeclared marker is a violation; a declared marker kept past the next schema change is a violation.
- **`account-e2e`:** no query on a dropped table, 62 manifest entries, and its three publishes use `--delete-data` (see decisions).
- **`client-surface-privacy`:** four `HIDDEN_TYPES` rows go with the types they named (next section).
- **Docs:** "Schema changes are additive" and "Battles run on one engine at a time…" rewritten; `ARCHITECTURE.md` and the playtest runbook updated, with the wipe step.

What the skipped comparison would have reported, computed against `fb5cea26`'s baselines, is exactly the declared removals: the three table drops, `player.last_input_seq`, `world_access.password_salt, password_hash`, and the type `PvpAction`.

## The privacy eval loses four roster rows (a check deletion, stated)

`evals/client-surface-privacy.eval.mjs` loses the `HIDDEN_TYPES` rows `BattleWild`, `BattleAction`, `PvpAction` and `PvpDeadlineSchedule`.

- **Reason:** lpw-32 retires the three tables and the enum, so the generated `client/src/module_bindings/types.ts` no longer declares those four types (each checked by name: declared on `master`, absent on this branch), and the eval's liveness rule fails any listed type the bindings do not declare. That was the one red check on this PR.
- **Surviving checks:** `battle-schema-snapshot` (72 tables match a baseline that holds none of the three), `spacetime-type-snapshot` (no `PvpAction`) and the lpw-32.1 gate, which reads the release wasm's own definition (`retired=0 reaper=0`). They prove the tables and the type are gone, so no private payload of theirs can reach a client.
- **Untouched:** the other 21 type rows, all 31 field rows, the surface rule, the reachability walk and the eval's 25 teeth. `individuality_seed` is still a hidden field; it lives on `battle_wild_unit` now.
- **Left as the resume brief ordered (only those four rows change):** that field row's `source` label still reads `battle_wild`. The label is printed only in failure messages. Four lenses flagged it; it is filed in spec note n4.

## Gate status

Remote CI at `eb583d8d` (run 46029658002): all 12 checks green — `rust`, `eval`, `client`, `account-service`, `observability`, `mutation-diff`, `e2e` and its five shards. `eval`, the one check that was red at `c5f59634`, passed at `f4bb40db` and again here. GitHub reports the PR mergeable and clean.

Local, at `eb583d8d`:

| Check | Result |
|---|---|
| `lint`, `typecheck`, `account-typecheck`, `test`, `module-definition`, `eval`, `security`, `wasm`, `client-typecheck`, `client-test`, `client-verify-build`, `observability-validate` | green in one call, exit 0. `eval`: 15 of 15. |
| `account-test` | **red on this machine**, 3 runs of 3 in this session, after 3 of 3 in the earlier one. One test of `deployment.test.ts` gets `ECONNREFUSED` from the Docker port forward while the stack is up; the third run failed a different test of the same file. That file alone passes 14 of 14, the same stack brought up by hand answers discovery with 200 at once, and the remote `account-service` job passes. The slice changes no file under `account-service/` or `ops/auth/`. So `just ci` has not passed end to end locally. |
| `just smoke-republish` (the nightly republish check) | PASS against a sandboxed in-memory 2.16.1 host: the starter monster survives the republish, and `module_info` returns to protocol 7, floor 7. |
| The four acceptance CHECKs | re-executed at `eb583d8d`, each output matches its EXPECT. |

Counts: 3740 workspace Rust tests (3746 on master), 1449 with `dev_reducers`, 3411 with `load_test_zones`, 22 enforcing; 7007 client unit tests (7008 before the one deletion below). `bindings-drift` passes. The live `account-e2e` passes on the consolidated module.

## Lens batch (on the built diff at `f4bb40db`)

No critical, high or security finding. Every finding is fixed in `eb583d8d` or answered here.

- **reviewer:** two medium, both comments left false by the removals: `movement_tick`'s notes on a character with no intent row (they described a session older than `move_intent`), and the export's "two unindexed own-row scans" (one remains). Low and nit: the `player.discriminator` doc, a missing hop in the call chain quoted in `evolution.rs`, paragraphs left ragged or over-long in `access.rs`, `guards.rs`, `battle.rs` and `pvp.rs`, and one sentence of `ARCHITECTURE.md`. All fixed; the Rust edits are comment-only. It checked the marker rule case by case against the Contract's sentence and found every branch correct and none redundant.
- **red-team:** could not pass a later slice's dropped column, table or variant through either append-only eval without a new id in the declared list (a modelled post-merge repo, eight marker variants per file, duplicate keys, a marker in one file only, `--write`). No private row type is reachable from any client accessor. No live path creates an `Ongoing` 1v1 battle, so nothing depended on the removed reaper. Four low: the `manual_migration` note exempts a table as it did before this slice; the lpw-32.1 tests match the names the criterion lists, so a re-added table under a new name is caught by the table-count and manifest tests and the snapshot baseline instead; the stale label above; and a census test that went with its tables.
- **reducer-security-auditor:** PASS on every rule. Identity from `ctx.sender()`; all 14 remaining scheduled functions keep their guard; no visibility changed; the 72 tables match the lifecycle manifest one to one; `is_admitted` never read the salt or hash; the move-seq seed equals the old one in every state (`player.last_input_seq` was only ever 0).
- **desync-guard:** PASS. game-core lost only dead items; a floor of 7 is the only value the wire-contract rules allow once `player` loses a column; the bindings diff is 39 deleted lines and nothing added; no predicted or reconciled value changed.
- **verifier (test adjudication, a role other than the tester):** PASS, next section.
- **Answered, not changed:** the type eval repeats the table eval's marker cases over its own `appendOnlyViolations` (about 180 lines; the reviewer would cut them to wiring cases). They are the tester's gating cases for lpw-32.3; note n4 hands the cut to lpw-33, which replaces the declared list. An `indexOf('deadline')` forensics filter in `account-e2e` still matches the `tactical_deadline_sched` queries.

## Test deletions, adjudicated

19 Rust tests removed by name and 13 added, net -6 (3746 to 3740); six of the removals are renames with the same assertions (five in `access_tests.rs`, one in `movement_tests.rs`, which asserts more than before).

- **Subject removed by the Contract (13):** seven game-core tests of `PvpAction` and `pvp_deadline_forfeit_side`; `nh_pvp_deadline_reaper_forfeits_only_the_current_non_submitter`; two `battle_action` exporter tests; `no_reducer_writes_a_retired_1v1_table_bt17_1` (its reducer-roster half is still held by `real_crate_matches_the_reducer_rosters_with_no_dev_tactical_start_bt16_1`); `a_salt_and_hash_on_an_open_or_allowlist_row_go_at_the_owners_next_call_lpw20_2`; and `every_player_reducer_refuses_an_unadmitted_caller_on_a_legacy_password_world_lpw20_2`, whose fixture differed from its two surviving siblings only by the salt and hash.
- **Access control is security.** The behaviour that an unadmitted caller is refused by every player reducer is still held by `every_player_reducer_refuses_an_unadmitted_caller_before_anything_else` and `every_player_reducer_refuses_a_never_admitted_caller_on_a_world_the_owner_set_lpw20_3`; a stored `Password` row admitting no stranger by `a_stored_password_row_admits_no_connected_stranger_lpw20_2`. The auditor and the verifier each named these independently.
- **Every changed count** (manifest 75 to 72, exportable 21 to 20, reducer floor 70 to 69, vacuity cap 8 to 5, and the rest) drops by exactly the three tables and the one reducer. No `#[ignore]`, `.skip`, `.only` or loosened comparison was added.
- **One client test deleted in the lens-fix commit (by the tester):** `BITES: registry does NOT contain PvpAction (write-direction, never read by rowConvert)` in `client/src/net/rowConvert.test.ts`. Its subject is removed by the Contract. Surviving check: `BITES: registry has EXACTLY 20 keys — no extra keys allowed (T4-6 exact-count pin)` fails on any extra registry key.

## Acceptance

Acceptance: 4/4 met, 0 deferred, 0 unmet — lpw-32 seed:bca4e083cf9a8a0a
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- client/src/net/protocolCheck.test.ts — named pin: lpw-32.4 is 'shown by lpw-4.1's test under the raised MIN_CLIENT_PROTOCOL'; lpw-4.1's test of the verdict is client/src/net/protocolCheck.test.ts, and the red test of the raised floor sits beside min_client_protocol_never_exceeds_protocol_version in game-core/src/protocol_tests.rs (both test files; the tester writes the lpw-32.4 tests there)
- game-core/src/protocol_tests.rs — named pin: lpw-32.4 is 'shown by lpw-4.1's test under the raised MIN_CLIENT_PROTOCOL'; lpw-4.1's test of the verdict is client/src/net/protocolCheck.test.ts, and the red test of the raised floor sits beside min_client_protocol_never_exceeds_protocol_version in game-core/src/protocol_tests.rs (both test files; the tester writes the lpw-32.4 tests there)
- server-module/src/guards.rs — compile error E0061 at server-module/src/guards.rs:240: authorize_move calls movement::seed_intent(&ch, Some(&player)), and the Contract has seed_intent read acked_seq alone, so the player argument goes (one call site, one line)
- server-module/src/ranking_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/monster_mgmt_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/npc_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/tactics_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/world_binding_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/trading_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/raising_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/economy_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/account_checks_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/trading_session_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/taming_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/load_dev_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/lifecycle_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester
- server-module/src/content_tests.rs — compile errors (cargo clippy --workspace --all-targets --all-features, 122 in 23 files after the Contract's removals): each of these test files builds a Player with last_input_seq, a WorldAccess with password_salt and password_hash, or a handle or row of battle_action, battle_wild or pvp_deadline_schedule (E0560, E0425, E0432); test files only, fixed by the tester

`game-core/src/protocol_tests.rs` was granted and is unchanged: the plan review judged a second pin of the floor redundant with the client test that reads the real wasm numbers.

touches-delta: the 17 widened files above (16 changed). `evals/client-surface-privacy.eval.mjs` was added to the slice's set by the resume brief. `server-module/src/evolution_tests.rs` and `server-module/src/guards_tests.rs` changed as sibling tests of `evolution.rs` and the widened `guards.rs`; `ARCHITECTURE.md` is in the doc set. `mr-touches scope` reads IN-SCOPE, 50 files changed, none outside.

boyscout-delta:
- `server-module/src/schema.rs` (the `WorldAdmissionAttempt` doc comment and its manifest basis) — both described a door and a constant that have not existed since lpw-20.
- `ARCHITECTURE.md` (the `access` row) — it named an `admit` reducer the module does not have.
- `server-module/src/battle.rs`, `pvp.rs`, `access.rs`, `guards.rs` (doc paragraphs) — re-wrapped where a removed clause left a short or over-long line; no wording change beyond the removals.

plan-delta:
- The marker names its slice through a declared list in the table eval, not by comparing strings alone: both plan lenses showed any slice could otherwise skip the layer with one line of JSON.
- The marker is added by hand after `--write`; no `--consolidation` flag (a code path in a gate file used twice ever).
- No `game-core` test of the floor; the client test covers it with the real numbers.
- The lpw-32.1 CHECK also reads the release wasm's own definition (`extract-schema`), because the native test host's definition comes from a hand-kept describer list and holds no reducers.

decisions:
- **The two snapshot evals are patched in place and tested by their own `selfTeeth()`.** `testing-tdd.md` says these source-parsing evals are replaced with generated-artifact equivalents when next touched, and bans a check whose subject is a check. The spec orders the in-place change ("The two append-only evals skip their merge-base comparison only when…") and makes the gate's behaviour a criterion (lpw-32.3), so both tensions are taken knowingly. The teeth killed 17 of 19 hand-written wrong implementations; one survivor was a real gap (an undeclared marker with nothing else changed) and the tester added its case; the other is equivalent.
- **`account-e2e` publishes with `--delete-data`.** Its `--in-memory` host keeps each database's definition between runs. Without the flag, every machine that ran the eval before this change fails it with "publishing would require manual migration".
- **Only what the Contract lists is removed.** The 1v1 disconnect forfeit (`forfeit_on_disconnect`, `apply_pvp_forfeit`, `SideAWriteBack::Legacy1v1`) keeps its callers and stays.
- **lpw-32.2 holds with one stated exception:** the exported `player` row has six fields; `last_input_seq` went with its column.
- **A later slice can still write this slice's id back** into a baseline whose marker was removed and skip the layer again, until lpw-33 replaces the list. The per-table `manual_migration` note is an older hatch of the same strength.
- **The lens batch ran in the resume session, after the PR was open.** The earlier session parked before it, and the launcher starts no further phase while a PR is open.

comment-scan: 1 finding. `server-module/src/accounts_tests.rs:5417` `[id] bt-7:` — the id was already in that comment; the line is flagged because the tester cut the dropped tables out of its tail.

Playtest database wipe: **not run.** No SpacetimeDB host is listening on this machine (`127.0.0.1:3000` refuses), and `just playtest-wipe` publishes from the current tree, which must be the merged commit. The step is owed at merge and is written in `docs/runbooks/playtest-ops.md`, "A schema consolidation": `just playtest-wipe` for the playtest database, and `spacetime publish --delete-data -y` then `sync_content` for a local development database.

Items: none

not-verified:
- `just ci` has not passed end to end on this machine: `account-test` is red here for the Docker reason in the gate table. Every other recipe is green, and the remote `account-service` job is green.
- The Playwright e2e suite was not run locally; the remote `e2e` job (five shards) ran it.
- The playtest database wipe is not run: it is owed at merge, from the merged commit.
- The lens-fix commit `eb583d8d` (comment-only Rust edits, one `ARCHITECTURE.md` sentence, one deleted client test) was not re-read by a lens; it is under the bar of 100 non-test code lines.
- The red-team and the auditor read the server paths; neither built or ran Rust. The verifier ran 26 targeted tests; the full suites ran in the gate.
- `master` gained two commits since the base (`docs/DECISIONS.md` and an agent file); the branch was not rebased. GitHub reports it mergeable and the remote checks run on the merge result.

Scratch left in place: `/tmp/lpw-32-probe.PwMFSS`, `/tmp/lpw-32-mut.tNXYAT`, `/tmp/tmp.7vrETTf042`, `/tmp/lpw-32-finish.eh0CGR`, `/tmp/lpw-32-rt.eKeqZ8` (a detached worktree and the red-team's probes), `/tmp/lpw-32-smoke.pyPTOd`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
