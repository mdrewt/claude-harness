# lpw-32 tester brief, round 3 — one count floor and two comments

You are the tester for Monster Realm slice `lpw-32` (a schema consolidation). The implementation
removed the scheduled reducer `pvp::pvp_deadline_reaper` (with its schedule table) along with two
other tables. After the previous tester round the whole workspace compiles and 3739 of 3740 tests
pass. Three small test-file edits remain. Edit only in the worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-32`
and only the two files named below. You have no shell. Rules for test edits:
`/home/mdrewt/.claude/harness/standards/testing-tdd.md` ("Test ownership").

## 1. The failing test

`server-module/src/privacy_enforcement_tests.rs`,
`real_crate_matches_the_reducer_rosters_with_no_dev_tactical_start_bt16_1`, fails at line 1811:
"the corpus carries 69 reducer attributes, below the rb-45 floor". `REDUCER_FLOOR` (line 1493) is
70. It counts the `#[spacetimedb::reducer]` attributes in the crate's source; the count was 70
with `pvp_deadline_reaper` and is 69 without it. Read the constant's doc comment and the test:
if the floor is, as it looks, the count of reducers the crate declares, set it to 69 and fix any
prose beside it that spells the old number or its sum. If the comment shows the floor means
something the removal does not change, do not edit it and say so in your report.

## 2. Two comments that name the removed reducer as a live call site

`server-module/src/evolution_tests.rs`, around line 1596 and around line 2097: both say the
auto-evolution path is reachable from `pvp_deadline_reaper`, whose sender is the scheduler. That
reducer does not exist. The scheduled reducer that still reaches the path is
`accounts::account_deletion_reaper`: its cascade calls `pvp::forfeit_on_disconnect`, which
settles a 1v1 anchor through `pvp::apply_pvp_forfeit` -> `pvp::settle_pvp_battle` ->
`battle::write_back_battle_results` -> `evolution::check_and_evolve`. Reword both comments to
name `account_deletion_reaper` instead; change nothing else in them and no code.

## Doctrine

Comments state what is true now: no history words ("no longer", "used to", "was", "removed"),
no slice or criterion ids. Change no assertion. Do not touch any other file.

## Report

Three lines: what you changed at each site (or why you left it). Say "not compiled, not run".
The LAST thing you do is create the empty file `/tmp/lpw-32-tester.done`.
