# wr261204-j — tester brief (the lock allowance)

You write FAILING tests (TDD red phase) for slice `wr261204-j`. You do not implement the feature
and you do not edit non-test code. You have no shell: you cannot compile or run. Mirror the
idioms of the tests already in each file exactly (helper names, fixture construction, assertion
style), and read enough of a file to be sure a helper exists before you call it.

Worktree (write ONLY here): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-j/`
Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` lines 342-378.
Design: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/encounter-countdown-remote-timeline-design.md` §3 (216-252), §2.11 (206-214).
Plan (context, incl. the plan-review outcome in §7): `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-wr261204-j-plan.md`.

## The behaviour being built

Before: a battle start empties each battler's private move queue; `enqueue_move`/`set_move` refuse
every input during a battle; the zone tick skips a battler's drain (queue intact, no move); a
battler's step onto a warp tile does not warp.

After (the contract your tests pin):

1. **Start.** Every battle start — wild (`tactics::start_wild_tactical`), PvP and practice
   (`tactics::start_pvp_tactical`, reached from `pvp::accept_challenge`) — KEEPS each battler's
   queue and its `last_input_seq`, and sets that battler's
   `move_intent.lock_allowance = MAX_INPUTS_IN_FLIGHT − queue length`, saturating at 0.
   `MAX_INPUTS_IN_FLIGHT` is 2, so: queue length 0 → 2, 1 → 1, 2 → 0. The value is overwritten at
   every start (a leftover from an earlier battle is never used). A refused start changes nothing
   on the row (queue, seq and allowance as they were). A start writes no `character` row. A
   battler with no `player` row or no `move_intent` row gets no row inserted.
2. **A start made inside the tick** (a wild battle from a step onto an encounter tile): the tick's
   ONE `character` write for that step carries the new position, the queue that remains AFTER the
   drained step, and the accepted seq; after the tick the stored `move_intent` row holds that same
   remaining queue, the same seq, and `lock_allowance = 2 − remaining length`. (The drained step
   itself is not counted.) A refused start in the tick leaves the post-drain queue and the
   allowance the row had.
3. **Intake during a battle** (either battle role): `enqueue_move` and `set_move` admit an input
   only while the caller's `lock_allowance > 0`. An admitted call writes ONE `move_intent` row:
   the queue change, `last_input_seq = seq`, and `lock_allowance` one lower — and nothing else
   anywhere (in particular `enqueue_move` credits no Quality Time and runs no evolution check for
   an input admitted during a battle: no `monster`, `monster_pub` or `pending_evolution_notice`
   write). With no allowance left (or no intent row) the refusal is unchanged:
   `Err("cannot move during an ongoing battle")`, decided BEFORE the seq guard (a stale seq still
   gets the battle text) and before any write. With allowance left, the other refusals answer as
   outside a battle (`"stale seq"`, `"queue full"`) and spend nothing. `clear_queue` stays allowed
   in a battle, empties the queue, and neither spends nor refunds allowance. Once the battle is
   decided (outcome not `Ongoing`) intake is free again and `lock_allowance` is neither read nor
   changed.
4. **The tick drains a battler like anyone else**: one queued input per tick, position, facing and
   action from `game_core::apply_move`, the remaining queue and seq published in that write; an
   empty queue publishes standing/Idle (write on change only). A battler's step onto a warp tile
   WARPS (destination zone and tile, `Idle`, private and published queue cleared, destination
   zone's tick armed); the warp leaves `lock_allowance` as it was. A character with no `player`
   row (an NPC) still never warps.
5. **No wild battle on an allowance step**: a battler's drained step onto an encounter tile starts
   no battle and draws nothing from `ctx.random()`.
6. **Bound**: after a start a battler moves at most 2 tiles in all (queue kept at the start plus
   inputs admitted under the allowance), whatever the client sends.

## Contracts (names, signatures, shapes)

- `crate::schema::MoveIntent { entity_id: u64, queue: Vec<MoveInput>, last_input_seq: u64, lock_allowance: u8 }`
  (the field exists in the worktree; every existing literal already carries `lock_allowance: 0`).
- `game_core::lock_allowance(queued: usize) -> u8` and
  `game_core::warp_step(prev: TilePos, next: TilePos, map: &TileMap) -> Option<&WarpDef>` exist in
  the worktree as placeholders (`0` / `None`); also at `crate::world::{lock_allowance, warp_step}`
  inside game-core. `game_core::MAX_INPUTS_IN_FLIGHT: u8` (2), `game_core::MOVE_QUEUE_CAP: usize` (2).
- Unchanged signatures: `movement::{enqueue_move(ctx, input: MoveInput, seq: u64), set_move(ctx, input, seq), clear_queue(ctx, seq), movement_tick(ctx, sched: MovementTickSchedule), seed_intent(&Character) -> MoveIntent, publish_intent}`;
  `tactics::start_wild_tactical(ctx, player, encounter_seed, battle_seed, forced_pack) -> Result<u64, WildStartRefusal>`;
  `tactics::start_pvp_tactical(ctx, challenger, challenger_party, opponent, opponent_party, format, seed) -> Result<u64, String>`.
- `movement::drop_queued_moves` will be DELETED by the implementation: no test may call it. Its
  replacement is internal; reach the behaviour only through the starts and the tick.
- Refusal text, exact: `cannot move during an ongoing battle`.

## Doctrine (binding)

- Behaviour tests through the shipped reducers/functions on the native host (`fixture()`,
  `run_as_at`). Never read a source file, a doc or a config as text; never test a helper of the
  test file itself.
- **Pin spec'd numbers as literals**: allowance values `2`, `1`, `0`; tiles moved `<= 2`. Do not
  compute an expected value by calling `game_core::lock_allowance` or from the constant in the
  server tests (one test may additionally assert the constant relation).
- **Accepted path needs a world diff**: for every accepted write, snapshot the world before, then
  assert (a) the intended row holds the exact new value, (b) every other row of that table is
  unchanged, (c) every other table the fixture holds is byte-for-byte unchanged. Refusals: the
  whole world unchanged (the native host has no rollback, so a refusal must precede every write).
- **One `Fixture` alive at a time**: `fixture()` holds a process-wide lock until the value drops,
  and shadowing `let fx` does not drop it. Give each arm its own loop iteration or block scope.
- Each test proves red for the RIGHT reason on the placeholder build (server behaviour as before:
  queue emptied at a start, intake refused, drain skipped, battler never warped, allowance always
  0). Give each rule a positive control where a vacuous pass is possible.
- Name each new or rewritten test with the criterion tag as the LAST token of the fn name:
  `_wr261204j_1`, `_wr261204j_3` or `_wr261204j_4` (which one is given per item below). Untagged
  supporting tests are fine where stated.
- Comments state current behaviour only. Not allowed in comments: criterion ids (`wr261204-j.1`,
  `j.1` …; ids live only in test names), `ADR-NNNN`, and history words ("no longer", "the old",
  "used to", "previously", "was", "now"). A `kills:` line listing the wrong implementations a test
  catches is the house style and welcome.
- clippy runs with `--all-targets --all-features -D warnings`: no `assert!` on a bare const
  (bind through `std::hint::black_box`), no unused imports/variables, no needless clones flagged
  by the file's existing style. rustfmt will be run for you.
- A test that exists and contradicts the contract above is SUPERSEDED: rewrite it to the new
  behaviour (preferred, keeping its fixture and its kill list where they still apply) or delete it
  when a new test covers everything true it said. Do not weaken or delete any test that still
  states true behaviour. List every rewritten/deleted test in your report with one line of why.
- Report, apart from the tests: **defects** you found in the contract or the code, and
  **questions**. Also list every helper you added and every existing helper whose signature you
  changed.

---

## T1 — `server-module/src/tactics_tests.rs` and `game-core/src/world.rs` tests

### T1.a start sites (tactics_tests.rs; the `npd_*` helpers near lines 8249-8430 and the tests after them)

Read lines ~8240-9004 first (helpers `npd_intent`, `npd_join_queued`, `npd_intent_of`,
`npd_plain_walks`, and the six `_np_d_*` / `_wr261204g_2` tests), then write:

- wild start, direct call (`start_wild_tactical`): for queue lengths 0, 1 and 2 (with a non-zero
  seq), the row after an `Ok` start holds the same queue, the same seq and allowance 2 / 1 / 0;
  no `character` write (the file's existing write-count idiom); a leftover allowance is
  overwritten in both directions (seed leftover 2 with a 2-long queue → 0; leftover 0 with an
  empty queue → 2). Tag `_wr261204j_1`.
- PvP start: both battlers, different queue lengths each (e.g. challenger 1 → 1, opponent 2 → 0),
  both seqs kept, a bystander's row untouched. Practice start (`challenger == opponent`): the one
  row, e.g. queue length 1 → allowance 1 (kills a double grant that subtracts twice or a second
  grant from a changed value). Tag `_wr261204j_1`.
- refused starts (wild and PvP): queue, seq AND a seeded non-zero leftover allowance unchanged, the
  rest of the world unchanged (extend the two existing refused-start tests; they stay true).
- the tick-made wild start (rewrite of
  `a_battle_started_by_the_zone_tick_empties_the_walkers_queue_and_publishes_it_in_that_tick_wr261204g_2`):
  per contract item 2, for a walker with one more input queued behind the grass step (remaining
  length 1 → allowance 1) and with none (remaining 0 → allowance 2); exactly one `character`
  write for the walker; published queue == stored queue == the remaining inputs; rename with the
  tag `_wr261204j_1`.
- `a_zone_tick_whose_wild_start_is_refused_keeps_the_post_drain_queue_np_d_1`: stays true; add the
  allowance-unchanged assertion (seed a leftover).
- the two `_np_d_4` tests ("after a … battle ends the zone tick publishes empty queues and moves
  neither battler"): rewrite to the contract — the kept queue drains while the battle is on (and
  after it), the battlers end on the tiles their kept inputs aim at, and the published pair
  follows the private one. Tag `_wr261204j_1`.
- Also check the file's `enqueue_move_refuses_while_a_deploying_tactical_battle_holds_the_player_bt8_4`
  and `set_move_refuses_…_bt8_4` (~3544-3590): they must stay true when the battler's row has
  allowance 0; if their fixture now gives a non-zero allowance through a real start, set the
  scenario so the allowance is spent (or 0) rather than weakening the assertion.

### T1.b game-core (`game-core/src/world.rs`, the in-file `mod tests` starting ~line 660)

- `warp_step`: a move onto a warp tile returns that warp (compare `to_zone` and `to_tile`); a
  bump or turn while standing ON a warp tile (`prev == next == warp.from`) returns `None`; a move
  onto a plain tile returns `None`; a map with no warps returns `None` for a move. Build the map
  with `TileMap::from_rows` and set its public `warps` field, or use `map_for` over a small
  `ZoneMapDef` as nearby tests do (`crate::content::WarpDef { from, to_zone, to_tile }` — read
  the struct for its exact fields).
- `lock_allowance`: literals `0 → 2`, `1 → 1`, `2 → 0`, `3 → 0`, `256 → 0`, `usize::MAX → 0`.
- These are untagged (suffix `_wr261204j` is fine).

---

## T2 — `server-module/src/movement_tests.rs` (mod `nh`)

Read the `nh` fixture (lines ~378-715: `world`, `World::join`, `set_intent`, `intent`,
`published`, `snapshot`, `battle(...)`, `monster(...)`), the tests at ~717-1160, ~1300-1560,
~2340-2600, and the tactical-world helpers and tests at ~1700-3260 (`bt16_world`, `bt16_always`,
`bt16_walker`, `bt16_tick`, `walker_queued`, `intent_row`, `char_row`, the `_wr261204g_*` tests
and the three untagged guards after them, including the one that proves a guarded character draws
nothing from the random stream). `World::intent` returns `(queue, seq)`; add a sibling reader for
the allowance (or the whole row) rather than changing its shape.

Write (tags in brackets):

- **[j_1] a battler's kept queue drains to the tile it aims at**, both roles (side A vs wild,
  side A vs player, side B): Ongoing battle, queue `[Step(East), Step(East)]`, allowance 0 →
  tick, tick, tick: one tile per tick for two ticks, each drain's ONE `character` write carrying
  position + remaining queue + seq, the third tick settling to Idle with nothing left; final tile
  exactly two east of the start. Use a start tile with two walkable tiles east of it in zone 0
  that are not encounter tiles and not warps (assert that precondition from the shipped map).
  This replaces `nh_movement_tick_freezes_an_in_battle_character_with_its_queue_intact`.
- **[j_1] inputs on the network at the start are admitted, then drained**: battler with queue
  `[Step(East)]` and allowance 1 (as a start with one queued input leaves it): `enqueue_move`
  (fresh seq) is `Ok`, the row is queue `[E, E]`, that seq, allowance 0 (world diff: nothing else
  changes, see contract item 3); two ticks later the character is two tiles east; every later
  `enqueue_move` and `set_move` is refused with the battle text and writes nothing; when the
  battle is decided the next input is admitted (control).
- **[j_1] through a warp**: a battler whose queued step lands on a shipped warp tile (reuse the
  warp-finding idiom of `nh_movement_tick_warps_a_player_but_never_an_npc`) arrives on the
  destination zone and tile, `Idle`, both queues empty, the destination zone armed, its allowance
  unchanged by the warp (seed 1; still 1). Keep the NPC half of the existing warp test green and
  untouched.
- **[j_1] a `Face` drains for a battler too** (rewrite of
  `nh_movement_tick_does_not_turn_an_in_battle_character_np_c1_5`): a queued `Face(dir)` turns the
  battler in place on the tick.
- **a standing battler is published once, then silent** (rewrite of
  `nh_a_battle_locked_character_is_published_once_then_silent`, untagged or j_1): with an empty
  queue and an unpublished seq the tick writes the character row once and not again.
- **[j_3] the flood**: for each start state (queue length 0 / allowance 2, 1 / 1, 2 / 0) and for
  `enqueue_move` only, `set_move` only, and the two alternating: at least 5 rounds of "one call
  with a fresh seq, then one tick" (so the queue has room again each round). Assert after EVERY
  call the stored `lock_allowance` (literal expected sequence), whether the call was `Ok` or the
  battle refusal, and at the end: admitted calls == the starting allowance exactly, total tiles
  moved from the start tile <= 2 (and == what the admitted + kept inputs aim at, on open ground).
  kills: an allowance recomputed from the live queue length; an allowance re-granted by the tick;
  a decrement that is skipped, doubled or an increment; `set_move` not spending.
- **[j_3] admitted writes exactly one row**: `enqueue_move` admitted under the allowance, with a
  party whose monster would mint a Quality-Time tick on this very call out of battle (see
  `nh_enqueue_move_growth_tail_skips_trade_escrowed_party_monsters` for the `QT_TICK_MS` timing
  and `monster(...)` fixture): `monster`, `monster_pub` rows byte-identical after the call
  (`quality_time_ticks_total` unchanged), and — control in the same test — the same call with the
  battle decided mints the tick.
- **[j_3] refusals that spend nothing**: with allowance 1 — a stale seq answers `"stale seq"`, a
  full queue (seed the row directly: two queued, allowance 1) answers `"queue full"`; the row is
  unchanged in both and the next valid call is still admitted. With allowance 0 — the battle text
  for a fresh seq AND for a stale seq (the existing
  `nh_intake_refuses_movement_during_an_ongoing_battle_in_either_role` pins this at allowance 0
  and must stay green as written, apart from compiling).
- **[j_3] `clear_queue` in a battle** neither spends nor refunds: allowance 1 before and after,
  queue emptied, seq advanced; a later input is still admitted exactly once.
- **[j_3] no allowance without a row / fresh rows have none**: extend
  `seed_intent_reads_the_entity_the_published_queue_and_the_acked_seq` with `lock_allowance == 0`
  (untagged); a battler whose `move_intent` row is missing is refused with the battle text and no
  row is seeded (world unchanged).
- **[j_3] decided battle**: with allowance 0 and the battle decided, intake admits and the stored
  allowance stays 0 (not decremented below, not touched); with a leftover 2 and no battle at all,
  three accepted calls in a row leave it 2.
- **[j_4] no wild battle on an allowance step**: in the tactical world with an always-triggering
  table (`bt16_always()`), a walker already in an Ongoing battle (seed the anchor, or start one
  for real) steps onto the encounter tile: the step is applied, no second battle row of any kind
  is written (`bt16_counts` unchanged), and nothing is drawn from the random stream (use the same
  proof the existing untagged guard uses: characters after it in the tick get the rolls they get
  when the battler is absent, or the file's direct draw probe). Control: the same step with the
  battle decided starts one battle.
- Rewrite `nh_a_tick_that_starts_a_wild_battle_publishes_the_empty_queue_in_its_one_character_write_wr261204g_2`
  to contract item 2 (remaining queue kept and published in the one write; stored allowance 1
  with one input left, 2 with none); rename with tag `_wr261204j_1`.
  `nh_a_tick_whose_wild_start_is_refused_publishes_and_keeps_the_post_drain_queue` stays true: add
  the allowance-unchanged assertion.

Where the existing suite already pins something listed here, extend it instead of duplicating.

---

## T3 — `client/e2e/pvp-accept-mid-walk.spec.ts` (NEW file; Playwright)

Read first, in the worktree's `client/e2e/`: `slow-link-walk.spec.ts` (the WebSocket delay route,
the per-frame recorder, `ready`, `atRest`, the setup walk to the grass-free corridor on row
y = 10, the world-fact preconditions), `pvp-full.spec.ts` (two `chromium.launch()` browsers = two
identities; challenge and accept through the `__mrPvp` hook: `challengePvp(targetHex, partyIds)`,
`allChallenges()`, `acceptChallenge(challengeId, partyIds)`; how it reads identities, party ids and
waits for the battle on both pages; anything it needs for both players to be allowed to battle),
`remote-walk.spec.ts` (how one page reads ANOTHER player's character row and its DRAWN position),
`controls.ts` (`walkPath`, `closeAll`), and `client/src/shell/devHooks.ts` (`snapshot()`: the
`window.__game()` fields — `identity`, `ownEntityId`, `ownAuthTile`, `ownPredictedTile`,
`ownSync`, `moveRejectCount`, `characters[]` with `tileX/tileY/action/zoneId`, `rendered[]` with
the drawn `{entityId, x, y}` in fractional tiles, `ongoingBattle`, `stack`, `step(dir)`; and
`mrPvpHook`). `playwright.config.ts` runs one worker, files serial.

Criterion (the three link tests): WHEN a challenged player is holding a walk at 0, 100 and 150 ms
each way and the challenge is accepted, THE SYSTEM SHALL show that player's avatar, on its own
screen and on the challenger's, reaching the same final tile with no backward move.

Write `test.describe.configure({ mode: 'serial' })` and FOUR tests. Titles end with the tag in
square brackets, as `slow-link-walk.spec.ts` does: three `[wr261204-j.2]`, one `[wr261204-j.1]`.

**Tests 1-3, parameterised over `LINK_DELAY_MS` of 0, 100, 150** (one test each, title naming the
delay). Per test: two fresh browsers. A = the challenger, on a plain link. B = the challenged
walker; B's page gets the `routeWebSocket` delay route BEFORE `goto` when the delay is > 0 (same
code as the slow-link spec, each `setTimeout` line carrying
`// e2e-lint-ok: the link delay is the behaviour under test`; for 0 ms install no route).
1. Both pages `ready`. World preconditions asserted loudly from the map B holds (zone 0, spawn
   (1,1), the setup tiles and corridor row y = 10 for x = 3..17 walkable and grass-free), as the
   slow-link spec does.
2. For a delay > 0, prove the link is slow as that spec does (one timed step takes >= 2 × delay).
3. B walks the setup path to (3,10) and is at rest. A stays where it spawned (same zone, so A
   holds B's row and draws it): assert A's `characters` holds B's entity before going on.
4. A challenges B through `__mrPvp.challengePvp` (B's identity, A's party ids). Wait until B's
   page lists the pending challenge (`allChallenges()`); keep its id.
5. Start per-frame recorders (requestAnimationFrame loops, stored on `window`, as the slow-link
   recorder): on B — time, own drawn x/y (its own entity in `rendered`), `ownPredictedTile`,
   `ownAuthTile`, `moveRejectCount`, whether `ongoingBattle` is set; on A — time, B's drawn x/y
   (B's entity in A's `rendered`), B's row tile (in A's `characters`), whether A's
   `ongoingBattle` is set.
6. `pageB.bringToFront()`, `keyboard.down('ArrowRight')`; wait until B's predicted x has advanced
   at least 3 tiles from the walk start (the walk is in steady state).
7. With the key still down, B's page accepts: `page.evaluate` calling
   `__mrPvp.acceptChallenge(challengeId, B's party ids)` and awaiting its promise.
8. Wait until BOTH pages report `ongoingBattle !== null`; then until B is at rest on B's page
   (auth tile == predicted tile, own row `Idle`) and A's row for B equals that tile and A's drawn
   position for B has settled on it (within 0.01 tile) for several consecutive frames. Then
   `keyboard.up`. Stop the recorders and pull the frames.
9. Oracles:
   - PRECONDITION (the test is not vacuous): B's authoritative x after the battle became visible
     on B's page is at least 3 tiles east of the walk start (it was walking), and B's corridor
     walk stayed inside x <= 17 (grass-free; no wild battle interfered — also assert the battle B
     is in is the PvP one: A reports an ongoing battle too).
   - B's own screen: its drawn x never decreases from one recorded frame to the next (tolerance
     1e-6) from the recorder's start to rest, and its drawn y stays on the corridor row.
   - B ends on the tile its inputs aimed at: final `ownAuthTile.x` equals the LARGEST
     `ownPredictedTile.x` recorded, and `ownPredictedTile` never decreases between frames.
   - no input of the walk is refused: `moveRejectCount` is unchanged from before the key went
     down to rest.
   - Same final tile on both screens: the tile A's row holds for B at the end equals B's own
     final tile, and A's final drawn position for B is that tile.
   - A's screen, B's drawn x: (i) it never moves backward BEFORE its furthest point (for every
     frame up to the frame of the maximum drawn x, x is non-decreasing, tolerance 1e-6); (ii) any
     backward movement after the furthest point totals at most `CONTINUE_MAX_TILES` (import it
     from `../src/render/config`; it is the remote renderer's bounded continued-walk draw past the
     newest tile) plus 1e-6, and never goes behind the final tile. Record in a `test.info()`
     annotation (or `console.log`) the measured furthest overshoot and settle-back for each run,
     so the log shows the numbers.
   Put each oracle's reason in its `expect` message.

**Test 4 — a door step queued when the challenge is accepted `[wr261204-j.1]`** (plain links on
both pages). World fact to assert from the map B holds: zone 0 has a warp from (1,5) (the
slow-link spec's header names it; read `map.warps`, each `{ from: {x,y}, to_zone, to_tile }`, and
find one whose approach tile B can stand on — derive it from the map rather than hard-coding
beyond the assertion). A challenges B as above. B walks to the tile before the warp tile and is
at rest. Then in ONE `page.evaluate` on B: call `__game().step(<direction onto the warp tile>)`
and immediately `__mrPvp.acceptChallenge(...)` (two reducer calls in order on one connection: the
step is queued when the battle starts), awaiting the accept promise. Oracles: both pages reach
`ongoingBattle !== null`; B's own row ends in the warp's `to_zone` on its `to_tile`
(`ownSync.zoneId`, `ownAuthTile`), at rest, with `moveRejectCount` unchanged; and B's screen shows
its battle: the context stack's base is the battle (read how `pvp-full.spec.ts` /
`tactics-pvp.spec.ts` assert that a PvP battle in Deploying is on screen for the accepter — the
deploy panel visible — and use the same locator), and it is still visible after B's zone changed
(poll until the zone is the destination, then assert the panel is visible and stays so on a
second read a few frames later, by polling a frame counter rather than a fixed wait).

E2E rules: no `waitForTimeout`, `sleep(` or un-annotated `setTimeout(`; no hard-coded
`host:port` literal (use the config's baseURL via `page.goto('/')`). Wait on conditions
(`waitForFunction`, `expect.poll`). Close both browsers in `finally`/`afterEach` so a failed run
does not leak into the next (`--repeat-each=10` reruns each test ten times in one process; every
run joins as two NEW identities, so do not assume a clean world: other idle characters from
earlier runs are gone only if their browsers were closed). `test.setTimeout(180_000)` per test.
TypeScript strict: no `any`; type the `window` hooks with local interfaces as the sibling specs do.
