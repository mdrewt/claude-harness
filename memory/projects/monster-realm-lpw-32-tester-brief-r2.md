# lpw-32 tester brief, round 2 — the tests that named what the consolidation removed

You are the tester. The implementation is in; 122 compile errors stand in 23 test files that
build rows of the dropped tables, name the removed columns, or test the removed functions. You
bring those files back to compiling, deciding test by test, and you add one missing eval case.
You do not edit non-test code. Worktree (edit files there only, never the main checkout):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-32`
You have no shell: the orchestrator compiles and runs, and will send you a second error list if
your edits uncover more (the compiler reports type errors only once names resolve). When you
finish, the LAST thing you do is create the empty file `/tmp/lpw-32-tester.done`.

## Read first

- Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`
  lines 1001-1017 (lpw-32).
- Rules for deleting and editing tests: `/home/mdrewt/.claude/harness/standards/testing-tdd.md`,
  sections "Test ownership" and "Deleting a check is legitimate".
- The error list, sorted by file and line (`path:line:col: error…`):
  `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/gates/lpw-32.digest-1.txt`

## What the code does now

- Tables `battle_action`, `battle_wild`, `pvp_deadline_schedule` do not exist: no
  `schema::BattleAction`, `schema::BattleWild`, `pvp::PvpDeadlineSchedule`, no accessors
  `battle_action()`, `battle_wild()`, `pvp_deadline_schedule()`, and no entries for them in
  `schema::DATA_LIFECYCLE_MANIFEST`. The manifest holds 72 entries (it held 75): one Erase and
  exportable entry fewer (`battle_action`), two `ViaJoin("battle")`, non-exportable entries fewer.
  `battle_wild_unit` is untouched.
- `pvp::pvp_deadline_reaper` and `pvp::disarm_pvp_deadlines` do not exist. The module has 14
  scheduled tables (it had 15).
- `pvp::settle_pvp_battle` sweeps no `battle_action` rows; `pvp::erase_pvp_rows` deletes the
  owner's challenges (and disarms their reaper rows) and nothing else;
  `battle::write_back_battle_results`, `battle::resolve_wild_battle_on_disconnect` and
  `battle::anonymize_battles` delete no `battle_wild` row and disarm no deadline. Everything
  else those functions do is unchanged.
- `schema::Player` is `{ identity, entity_id, name, online, discriminator, lead_level }`.
  `privacy::json_player` exports those six fields in that order. `schema::MoveIntent` still has
  `last_input_seq`.
- `movement::seed_intent(ch: &Character) -> MoveIntent`: one argument. The row holds
  `ch.entity_id`, a copy of `ch.move_queue`, and `last_input_seq == ch.acked_seq`.
- `schema::WorldAccess` is `{ id, rule }`. `access::set_world_access` writes exactly that.
- `privacy.rs` has no `json_battle_action`, `json_pvp_action_into`, `battle_action_is_own` or
  `rows_battle_action`, and `EXPORTERS` has no `battle_action` row. `request_data_export` writes
  one chunk per exportable manifest table, so none for `battle_action`.
- `game_core::PvpAction` (with `into_turn_choice`) and `game_core::pvp_deadline_forfeit_side` do
  not exist. `game_core::pvp_forfeit_outcome`, `is_challenge_stale` and `CHALLENGE_TTL_MS` do.
- `game_core::PROTOCOL_VERSION == 7`, `game_core::MIN_CLIENT_PROTOCOL == 7`.

## How to decide each failing test

Work through the error list file by file. For every test (or helper) an error sits in, take the
first rule that fits:

1. **Fixture only.** The test proves behaviour that still exists, and the removed name appears
   only in building its world: a `Player { last_input_seq: .. }` literal, a
   `WorldAccess { password_salt, password_hash, .. }` literal, a handle or `table_keyed`
   registration on a dropped table, a seeded row of one. Remove exactly that field, handle,
   registration or seeded row. Every assertion stays as it is.
2. **One assertion about a removed thing among others.** For example a check that
   `player.last_input_seq` is unchanged, an expected JSON field `last_input_seq`, a count that
   includes a dropped table's rows, a "no row was written to `battle_wild`" check. Remove that
   assertion or expected field and keep the rest. When a comparison lists tables (a footprint, a
   row-set map), drop the dropped tables' entries from both sides of it.
3. **A count or roster derived from the table set.** Re-derive it from the facts above and put
   the new literal: 75 tables become 72; a per-policy manifest count loses one Erase or two
   ViaJoin entries; an exportable count loses one; a scheduled-reducer or schedule roster loses
   `pvp_deadline_reaper` / `pvp_deadline_schedule`. Fix the message text beside the number when it
   spells the old sum. Never retarget a number you cannot derive: report it instead.
4. **The test's subject is removed behaviour.** Its only point was the deadline reaper, the
   disarm helper, a `battle_action` sweep or exporter, a `battle_wild` delete, `PvpAction`,
   `pvp_deadline_forfeit_side`, the legacy salt and hash columns, or "the retired table is reached
   by exactly these reducers". Delete the test, with any helper, constant or fixture only it
   used. In your report give one line per deleted test: its name, the removed function or table
   it tested, and the surviving check. The survivors for "the item is gone" are the five
   `consolidated_schema::*_lpw32_1` tests in `privacy_enforcement_tests.rs` and the two
   `*_lpw32_2` tests at the end of `privacy_tests.rs`.
5. **A test whose expected value the spec changes.** `movement_tests.rs`'s
   `seed_intent_carries_the_published_queue_and_the_higher_seq`: rewrite it from the Contract
   ("`seed_intent` then reads `acked_seq` alone") against the one-argument signature: the row's
   entity id, its queue (a copy of the published one, a non-empty case included) and
   `last_input_seq == acked_seq` for several values, 0 and `u64::MAX` among them. Rename it to
   say what it now proves.

If a test fits none of these, or fixing it would mean changing what it asserts about behaviour
that still exists, leave it failing and report it under DEFECTS. Never `#[ignore]`, never
comment a test out, never loosen an assertion to make it pass.

## Things the error list does not show

- `server-module/src/native_host_tests.rs`: the test host links one describer per table. Remove
  the three `extern "C"` declarations with their `#[link_name]` lines
  (`register_table_pvp_deadline_schedule`, `register_table_battle_wild`,
  `register_table_battle_action`), their three rows in `TABLE_DESCRIBERS`, and change that
  array's length from 75 to 72. Left alone this is a link error after the compile errors go.
- `server-module/src/privacy_enforcement_tests.rs`:
  - the reducer census declares `declare_reducer!(d, SCHEDULED, crate::pvp::pvp_deadline_reaper);`
    (around line 3293): remove the line;
  - the block built on `RETIRED_1V1_TABLES`, `BT17_BATTLE_WILD_SWEEPERS` and
    `BT17_RETIRED_IDENTITY_ERASERS` (around lines 2050-2240) pins which reducers reach the three
    tables. The tables are gone, so rule 4 applies to that test and its constants. If part of that
    block also pins something about a table that remains, keep that part;
  - the `LEGACY_SALT` tests (around lines 2800-2900) seed a row holding a salt and hash an
    earlier module stored. Rule 4 applies to what they prove about the salt and hash; keep any
    part that proves something about the rule or the admission rows, with the fixture fixed.
- `game-core/src/combat/pvp.rs`: the tests live in the same file as the code, in
  `mod pvp_tests` at the bottom. Edit only inside that module: delete the `PvpAction` and
  `pvp_deadline_forfeit_side` tests, keep the `pvp_forfeit_outcome` and challenge-TTL tests, and
  fix the module's imports.
- Comments and doc comments above tests you keep: where one describes the removed item as still
  present ("the `battle_action` sweep runs last", "`battle_wild` is GC'd"), reword it to what the
  test proves now. Do not write history ("no longer", "used to", "was removed", "retired in
  place") and do not write a slice or criterion id in a comment: the repo's comment scan flags
  both on added lines.

## One eval case to add (found by running wrong implementations against your round-1 cases)

In `selfTeeth()` of BOTH `evals/battle-schema-snapshot.eval.mjs` and
`evals/spacetime-type-snapshot.eval.mjs`, add: an undeclared marker with NOTHING else changed is
still a violation. For each of your `UNDECLARED` markers, `merge(PREV, marked(PREV, marker))`
and `merge(marked(PREV), marked(PREV, marker))` each return exactly one violation, and for every
marker but the empty string it contains the marker. (An implementation that reported an
undeclared marker only when the entries also differed passed every round-1 case.) Add nothing
else to the evals and change no existing case.

## Doctrine

- Rust must pass `cargo clippy --workspace --all-targets --all-features -- -D warnings`: after a
  deletion, remove the imports, helpers, constants and `use` lines that nothing uses any more,
  and do not leave an unused variable behind a removed assertion (delete the binding too).
- Keep edits minimal and local. Do not reformat, rename or reorder what you do not have to.
- Do not touch `client/`, `evals/` (beyond the one case above), or any non-test Rust.

## Report (under 80 lines)

1. Per file: how many sites fixed under rules 1-3 (a count is enough) and anything notable.
2. DELETED: one line per deleted test: `file :: test name — removed subject — survivor`.
3. REWRITTEN: the `seed_intent` test, and any other test whose expected value changed, each
   with the spec sentence that sets the new value.
4. DEFECTS and QUESTIONS.
Say "not compiled, not run": you have no shell.
