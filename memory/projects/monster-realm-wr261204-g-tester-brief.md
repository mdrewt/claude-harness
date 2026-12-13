# Tester brief — wr261204-g: the two encounter-path bugs

You write the gating tests (TDD red phase) and adapt the existing test call sites to a changed
return type. You do not implement. You have no shell: the orchestrator compiles, runs and proves
each test red, then reports back.

Worktree (write here, and only in these two files):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-g`
Files: `server-module/src/tactics_tests.rs`, `server-module/src/movement_tests.rs`.
Do not edit `tactics.rs`, `movement.rs` or any other file.

Read first (all in that worktree):
- `server-module/src/tactics.rs` lines 1757-2035 (the type `WildStartRefusal` and
  `start_wild_tactical`; the code there is a SKELETON, see Contracts).
- `server-module/src/movement.rs` lines 342-377, 474-496, 550-795 (`publish_intent`,
  `publish_standing`, `drop_queued_moves`, the limiters, `movement_tick`).
- `server-module/src/guards.rs` lines 325-379 (what "held by a trade" means).
- `server-module/src/tactics_tests.rs` lines 55-90, 171-215, 258-272, 389-430, 655-730, 2193-2320,
  2495-2503, 2540-2550, 2596-2645, 3255-3300 (the trade-session table registration to copy),
  8046-8465 (the queue section you edit).
- `server-module/src/movement_tests.rs` lines 378-410, 539-560, 1293-1345, 1701-2029, 2575-2732
  (the log sink and the limiter probe you reuse).
- `server-module/src/native_host_tests.rs`: the `Fixture` and `Handle` API (`fixture`, `run_as_at`,
  `table_keyed`, `table`, `writable`, `unique`, `seed`, `rows`, `remove`, `reset_writes`,
  `writes_to`).
- The verification standard `~/.claude/harness/standards/testing-tdd.md`.

## Criteria (EARS, from the spec)

- **g.1.** WHEN a player whose party holds a monster in an open trade offer or confirmed trade
  session steps onto grass and the encounter triggers, THE SYSTEM SHALL refuse the start without
  logging `wild_start_error` and without consuming `WILD_START_ERR_LIMITER`, as it does for a
  fainted party; a writer fault (e.g. a missing species) SHALL still log.
- **g.2.** WHEN a tick starts a wild battle for a player with steps queued, THE SYSTEM SHALL publish
  the empty `move_queue` on that player's `character` row in the same transaction, and the private
  queue SHALL stay empty after the tick.

The defects the tests must fail on (the behaviour of the code in the worktree right now):
- g.1: `start_wild_tactical` refuses a trade-held party monster with the text
  "monster is in an active trade" (`tactics.rs`, the `reject_if_monster_locked(ctx, player, mid)?`
  line). `movement_tick` treats that refusal as a fault: it asks `WILD_START_ERR_LIMITER` and logs
  `{"evt":"wild_start_error",…}`.
- g.2: `movement_tick` writes the `character` row (position, post-drain queue, seq) and the
  `move_intent` row, and only then runs the grass encounter. A battle that starts there empties the
  private queue (`drop_queued_moves`) but the public row keeps the post-drain queue until the NEXT
  tick. With `[Step onto grass, X]` queued the public row shows `[X]` for one tick.

## Contracts

```rust
// server-module/src/tactics.rs — present in the worktree now
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum WildStartRefusal {
    Routine(String),   // ordinary play; the caller starts nothing and logs nothing
    Fault(String),     // anything else; the caller logs it
}

pub(crate) fn start_wild_tactical(
    ctx: &ReducerContext,
    player: Identity,
    encounter_seed: u64,
    battle_seed: u64,
    forced_pack: Option<u8>,
) -> Result<u64, WildStartRefusal>;
```

- No `Display`, no accessor, no `Clone`. Format a refusal with `{e:?}`; compare whole values
  (`assert_eq!(got, Err(WildStartRefusal::Routine("…".to_string())))`) or match on the variant.
- From `tactics_tests.rs` the type is `super::WildStartRefusal`; from `movement_tests.rs`'s `mod nh`
  it is `crate::tactics::WildStartRefusal`.
- Every reason TEXT is unchanged from before the type existed.

The class each refusal SHALL carry once the slice is implemented (write the tests to THIS table):

| refusal | text | class |
|---|---|---|
| the walker's account has a deletion requested | `crate::guards::REJECT_DELETION_GATED` | Routine |
| the walker is already in an ongoing battle | "already in an ongoing battle" | Routine |
| a party monster is held by a trade (an active offer in either role, or the walker's own CONFIRMED side of a trade session) | "monster is in an active trade" | Routine |
| no party monster is conscious | `crate::battle::NO_CONSCIOUS_MONSTER_REASON` | Routine |
| every other refusal (no party, bad pack, pack over the conscious party, no character, a party monster whose species the content lacks, a map or content error, …) | unchanged | Fault |
| the pack-1 deploy dry run refuses after the rows were inserted and undone (e.g. a zero-defense party monster: text contains "ZeroDefense") | unchanged | Fault |

The skeleton in the worktree classes ONLY the deletion gate and no-conscious-monster as Routine,
and the trade-held and in-a-battle refusals as Fault (it carries the pre-slice behaviour through
the new type). That is why your tests are red until the implementation lands. Do not write to the
skeleton's classes.

`movement_tick` once implemented (observable through rows, write counts, the log and the limiter):
- a `Routine` refusal: no `wild_start_error` line, `WILD_START_ERR_LIMITER` not asked;
- a `Fault` refusal: the limiter is asked, and when it emits, one line
  `{"evt":"wild_start_error","zone":<zone>,"reason":"<json-escaped text>","suppressed":<n>}` at error
  level, target `monster_realm_module::movement` (format unchanged);
- a tick that starts a wild battle for a walker writes that walker's `character` row ONCE, carrying
  the new position, `move_queue == []` and the unchanged `acked_seq`; the walker's `move_intent` row
  is `{ entity_id, queue: [], last_input_seq: unchanged }` after the tick;
- a tick whose start is refused (either class) publishes and keeps the post-drain queue, as today;
- a direct `start_wild_tactical` call still writes no `character` row and still empties the
  private queue (unchanged; `a_wild_battle_start_empties_the_players_queue…_np_d_1` stays as it is).

## Tests to write

A trailing tag marks a test the acceptance ledger selects by name
(`-E 'test(/_wr261204g_1$/)'`, `…_2$/`). Exactly the four tagged tests below carry a tag; write the
names as given.

### T1 — `tactics_tests.rs` (top level)
`a_wild_start_refused_for_a_trade_held_party_monster_is_routine_and_writes_nothing_wr261204g_1`

A direct `start_wild_tactical` (sender = `module()`, as `assert_start_refused` calls it). Arms, each
in its own fixture scope:
1. an active offer the walker initiated lists a party monster (`offer(1, a(), b(), vec![id])`);
2. another player's offer names the walker's monster on the counterparty side (the walker is the
   counterparty; see the last arm of `wild_start_refuses_an_escrowed_party_monster…_bt17_2`);
3. the walker is the OPENER of a trade session, `opener_confirmed: true`, `opener_offer` lists the
   monster;
4. the walker is the PARTNER of a trade session, `partner_confirmed: true`, `partner_offer` lists
   the monster.
Each arm: the result is EXACTLY `Err(WildStartRefusal::Routine("monster is in an active trade".to_string()))`,
the world snapshot is unchanged (`changed(&before, &w.snapshot()) == none()`), and for the session
arms the session rows are unchanged too (the snapshot does not include `trade_session`).
Use a forced pack of two with the trio for at least the offer arms (the existing bt17_2 doc explains
why: a pack of one would let the deploy's own trade guard mask the start's), and the natural pack
(`None`) on at least one arm.
Control (non-vacuity of the session arms), own scope: the same session with the walker's side NOT
confirmed starts the battle (`Ok(id)`, an Ongoing anchor for the walker).

### T2 — `movement_tests.rs`, `mod nh`
`nh_movement_tick_refuses_a_trade_held_partys_wild_start_without_a_log_line_or_a_limiter_charge_wr261204g_1`

Through `movement_tick`, built like
`nh_movement_tick_wild_start_failures_log_and_charge_the_limiter_by_reason_only_bt16_1` (install the
logger the same way; this test is its own process under nextest, so it installs it itself).
Arms IN THIS ORDER, each in its own fixture scope, each at its own base time at least 100 000 000 ms
after the one before:
0. UNPRIMED, and first in the test so the process limiter has never been asked: the walker's lead
   monster is in an active offer the walker initiated. One tick (the step onto always-firing grass).
   Assert: the step was applied; `bt16_counts(&w) == [0; 6]`; `mv_lines("wild_start_error")` is
   empty. (Here the log assertion bites: a refusal that asked the limiter for the first time would
   emit.) Do NOT ask the limiter in this arm before the tick.
1. PRIMED, the same offer shape: `limiter.check(t, window)` is `Some(_)`, tick at `t + 1`, then
   `limiter.check(t + 3_600_000, window) == Some(0)` (neither the window nor the suppressed counter
   was charged); no battle rows; no `wild_start_error` line.
2. PRIMED, the walker's confirmed session side holds the lead monster (register the trade-session
   table and its two indexes on top of `bt16_world`, see fixture facts): the same assertions.
Control inside EVERY arm, same fixture, after its assertions: remove the trade row
(`w.offers.remove(1)` / `sessions.remove(id)`), put the walker back on the start tile with the step
queued (remove and re-seed its `character` and `move_intent` rows, as the bt16 test does), tick
again at a later time: exactly one battle anchor now exists for the walker. This proves the trigger
fires in this fixture and the trade row was the only thing refusing.
Then the writer-fault arm, own fixture scope, a later base time, limiter NOT primed by you (the
arms before ended with an emitting check an hour past their base, so the window is long over):
a lead monster whose species the content lacks (fixture facts) steps onto the grass. Assert:
exactly one `wild_start_error` line; target `monster_realm_module::movement`; the line
`starts_with("{\"evt\":\"wild_start_error\",\"zone\":0,\"reason\":\"")` and
`ends_with("\",\"suppressed\":0}")` and contains `species 9999 not in content`; no battle rows.
Re-seed the walker and tick again at `t + 1`: still exactly one line, and
`limiter.check(t + 3_600_000, window) == Some(1)`.

### T3 — `movement_tests.rs`, `mod nh`
`nh_a_tick_that_starts_a_wild_battle_publishes_the_empty_queue_in_its_one_character_write_wr261204g_2`

Scope A (the walker alone in the zone): player A, entity 1, on the plain tile of
`bt16_approach(true)`, `character.move_queue` and `move_intent.queue` both
`[Step(dir), Step(dir)]`, `acked_seq` / `last_input_seq` 9; `bt16_always()`; `bt16_lead()`.
`fx.reset_writes()`, then ONE tick. Assert:
- exactly one battle anchor, the walker's, `BattleOutcome::Ongoing`;
- the `character` row: the grass tile, `move_queue == []`, `acked_seq == 9`;
- `fx.writes_to("character") == 1`;
- the whole `move_intent` row equals `intent(1, vec![], 9)` (compare BSATN bytes with `to_vec`, as
  the file's other whole-row checks do, or field by field).
Second tick (later time): tile, `move_queue == []` and `acked_seq == 9` unchanged; the private row
still `{[], 9}`. Do NOT assert the second tick writes nothing: it writes the row once more because
`action` goes from `Walking` to `Idle` (measured).
Third tick: `fx.reset_writes()` first, then `fx.writes_to("character") == 0`, queue and seq
unchanged.

Scope B (a bystander in the same tick), run for BOTH seeding orders (bystander seeded before the
walker, and after: the tick visits a zone's characters in insertion order, measured): player B,
another entity id, on the plain tile of `bt16_approach(false)` with
`[Step(that dir), Step(that dir)]` queued, seq 5, no party. After ONE tick: the walker as in
scope A (battle, grass tile, public and private queue empty, seq 9); the bystander moved one tile,
its public `(move_queue, acked_seq)` and its private row are both `([Step(that dir)], 5)`; exactly
one battle exists; `fx.writes_to("character") == 2` (the count is per table: one write per
character). This arm stops an implementation that empties a later character's queue because an
earlier one started a battle.

### T4 — `tactics_tests.rs`: REWRITE the existing test at line 8319
`a_battle_started_by_the_zone_tick_empties_the_walkers_queue_and_the_next_tick_publishes_it_np_d_1`
becomes
`a_battle_started_by_the_zone_tick_empties_the_walkers_queue_and_publishes_it_in_that_tick_wr261204g_2`

Its expectation `(after_first.move_queue, after_first.acked_seq) == ([Step(dir)], 9)` ("for one tick
the public row shows what the triggering tick published") IS the g.2 defect. From the spec: after
the first tick the public row is `([], 9)`, the private row `{[], 9}`, one Ongoing battle for the
walker, the grass tile. After the second tick: tile, public queue and seq unchanged. Rewrite the
doc comment and its `kills:` line to the behaviour the test now proves. Also rewrite the section
header above it (lines 8046-8057): its last paragraph says the next tick publishes the empty
queue; state what is true once this slice lands (a start made by the tick is published by that
tick's one `character` write; a start made by a reducer writes no `character` row, and the next tick
publishes).

### T5 — `movement_tests.rs`, `mod nh` (NO tag: a guard, green today)
`nh_a_tick_whose_wild_start_is_refused_publishes_and_keeps_the_post_drain_queue`

Walker as in T3 scope A (`[Step(dir), Step(dir)]`, seq 9), always-firing table, one tick with
`fx.reset_writes()` before it. Arms, each its own fixture scope:
- Routine: the lead monster in an active offer; the lead monster with `current_hp = 0`; the
  walker's account with a deletion requested (as the bt16 limiter test seeds it).
- Fault: the lead monster with `stat_defense = 0` (refused late, after rows were inserted and
  undone); a lead monster whose species the content lacks (refused early).
Each arm: the step was applied; `bt16_counts(&w) == [0; 6]`; the `character` row's
`(move_queue, acked_seq) == ([Step(dir)], 9)`; the whole `move_intent` row equals
`intent(1, vec![Step(dir)], 9)`; `fx.writes_to("character") == 1`.
(It stops an implementation that empties the tick's queue copy on every grass step, or on a refusal
of either class. The orchestrator proves its teeth against those wrong implementations.)

## Existing call sites to adapt (the return type changed; keep every assertion's meaning)

`tactics_tests.rs`:
- `start` (line 262) and `start_split` (line 2544): `{e}` → `{e:?}`.
- `assert_start_refused` (line 2194): take the whole expected refusal (`want: WildStartRefusal`) and
  compare `got == Err(want)`. Then every arm of
  `start_refuses_bad_packs_busy_or_unfit_parties_and_writes_nothing_bt8_2` (line 2217) and of
  `wild_start_refuses_an_escrowed_party_monster_for_a_deploying_pack_bt17_2` (line 2300) states its
  class per the table above: "already in a battle", "whole party fainted", "party monster in a
  trade" and "subject mid-grace" are `Routine`; "pack 4", "pack 0", "pack beyond the conscious
  party", "no party", "no character" are `Fault`. Add ONE arm to the bt8_2 test: a party monster
  whose species the content lacks → `Fault("species 9999 not in content")`.
- `wild_gate_call` (line 2497) shares the `Result<u64, String>` deletion-gate matrix with the PvP
  start: keep its signature and project the refusal to its text
  (`.map_err(|e| match e { WildStartRefusal::Routine(r) | WildStartRefusal::Fault(r) => r })`).
- `a_terminal_pvp_anchor_no_longer_blocks_a_wild_start_for_either_side_bt17_2` (line 2615): the
  precondition expects `Err(WildStartRefusal::Routine("already in an ongoing battle".to_string()))`;
  the `panic!` uses `{e:?}` already.
- `a_refused_wild_start_leaves_the_players_queue_and_the_world_as_they_were_np_d_1` (line 8383):
  the fainted arm is `Routine` with exactly `NO_CONSCIOUS_MONSTER_REASON`; the late arm is a `Fault`
  whose text contains "ZeroDefense".
`movement_tests.rs`:
- line 2014-2021 (the direct call in
  `nh_movement_tick_refused_wild_start_leaves_no_half_written_battle_bt16_1`): the refusal is a
  `Fault` whose text contains `deploy_error`.
- lines 2608-2622: the doc comment of the bt16 limiter test names the tick's string comparisons in
  its `kills:` line (`e == REJECT_DELETION_GATED`, `e != NO_CONSCIOUS_MONSTER_REASON`). The tick
  matches on the refusal's class now; reword the comment to that (comment-only; the test body stays).

Do not delete, skip, `#[ignore]` or weaken any existing assertion. If you believe an existing
assertion is wrong against the spec, leave it and report it.

## Fixture facts (measured by the orchestrator; rely on them)

- `tt::party_monster(owner, (id, species_id, slot, speed))` PANICS on a species the content lacks
  (it loads the species). For a missing species build a valid monster, then set
  `m.species_id = 9_999` before seeding. `seed_monster` accepts it. A direct start then returns
  `Err(Fault("species 9999 not in content"))`; through the tick: no battle, the queue kept, one
  `character` write.
- A confirmed session side, registered on top of the tactical world exactly as
  `set_trade_offer_refuses_a_party_monster_of_a_deploying_tactical_battle_bt8_4` does
  (`fx.table_keyed::<TradeSession, u64>("trade_session", "session_id", |r| r.session_id).writable().unique()`
  plus `fx.table::<TradeSession>("trade_session", "opener", |r| r.opener)` and the `"partner"`
  index; the snapshot table is not needed): a direct start returns
  `Err(Routine("monster is in an active trade"))`; through the tick: no battle, queue kept.
  `sessions.remove(700)` returns 1. Build the offer with struct-update syntax
  (`TradeSessionOffer { monster_ids: vec![11], ..Default::default() }`): clippy's
  `field_reassign_with_default` is an error here.
- `ctx.db.character().zone_id().filter(zone)` (the tick's scan) returns rows in the order they were
  seeded: seeded entity 2 then entity 1 → visited `[2, 1]`.
- After a tick that drains a step, the row's `action` is `Walking`; the next tick with an empty
  queue normalises it to `Idle` and writes the row once; the tick after that writes nothing.
- `fx.writes_to("character")` counts write CALLS to the table since `fx.reset_writes()`, whichever
  row they hit, and counts a byte-identical update.
- Do not pin a `move_intent` write count: it is 2 for a start with one input queued and 3 when the
  tick seeded the intent row itself.
- The limiter and its window are `crate::movement::WILD_START_ERR_LIMITER` and
  `crate::movement::ENCOUNTER_ERR_WINDOW_MS` (5000). It is ONE process-wide static: under nextest a
  test is its own process, but the arms of one test share it. `check(now, window)` returns
  `Some(suppressed_since_last_emit)` when it emits (first ever call; `now - last >= window`; or the
  clock went backwards) and `None` (counting one) otherwise.
- In a primed arm (limiter asked at `t`, tick at `t + 1`) a charged refusal logs NOTHING either (it
  is suppressed inside the window): there only the `Some(0)` an hour later tells charged from not.
- The logger: `log::set_logger(&MV_LOGS)` once per process, `log::set_max_level(Info)`;
  `mv_lines(evt)` reads it. Never hold the sink's mutex guard across a reducer call.
- In `movement_tests.rs` the tactical world's handles are `w.offers`, `w.accounts`, `w.characters`,
  `w.intents`, `w.battles`, … (`tt::World`); `tt::offer(trade_id, initiator, counterparty,
  monster_ids)` builds a Pending offer; `bt16_walker` seeds ONE queued step with seq 0 (seed the
  rows yourself where you need two inputs and seq 9); `bt16_lead()` is monster 11, species 1,
  level 5.
- The zone-0 always-firing table plus a level-5 lead fires on every grass step (the existing bt16
  tests rely on it).

## Doctrine

- ONE `Fixture` alive at a time: `fixture()` takes a process-wide, non-re-entrant lock held until
  the value drops. Give each arm its own block scope or loop iteration. Shadowing `let fx` does
  not drop the earlier one and deadlocks the test.
- These tests run under nextest only (one logger per process), with `--features open_join`.
- `just lint` runs clippy with `--all-targets --all-features -D warnings`: no `assert!` on a bare
  constant, no unused imports or variables, no needless borrows or clones; everything must compile
  with every feature on. `cargo fmt` will reformat your code; that is fine.
- Forbidden test shapes (testing-tdd.md): no reading of any source file's text, no pinning of
  comment or doc wording, no test whose subject is another test or a gate. Drive the shipped entry
  points (`movement_tick`, `start_wild_tactical`) against real rows.
- Comments you ADD state what the test proves now, in the present tense. A scanner reads added
  comment lines: no slice, milestone or decision ids in comments (`wr261204-g`, `bt-16`, `BT16.1`,
  `np-d`, `ADR-…`; an id may appear only as the trailing token of a test NAME), and no wording
  about earlier behaviour (`no longer`, `used to`, `the old`, `before this`, `previously`).
- Test names lead with the behaviour; only the four tagged tests carry a tag.
- No `password` / `secret` / `api_key` identifiers assigned string literals of 8+ characters.
- Assert domain values as literals (the seq 9, the texts), not through a helper that would move
  with the code.

## Report back

1. The tests written or rewritten, by name and file.
2. Each existing call site adapted, by line, with what changed.
3. Findings, apart from the tests: a **defect** (the spec or the code looks wrong: say where and
   why) or a **question** (something the brief leaves open and the choice you made).
Do not claim the tests compile or pass: you cannot run them.
