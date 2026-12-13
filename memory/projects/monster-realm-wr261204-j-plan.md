# wr261204-j — plan (the lock allowance)

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-j; design
`encounter-countdown-remote-timeline-design.md` §3, §2.11 (ruling R12). Base `fd57881e`.
Worktree `.claude/worktrees/wr261204-j`, branch `wr261204-j`.

## 1. What changes

Today a battle start empties each battler's private queue (`movement::drop_queued_moves`), the
intake refuses every mid-battle input, the tick skips a battler's drain, and a battler's warp is
skipped. An input on the network when a battle starts is refused and the walker's screen slides
back. One bounded rule replaces all four.

### Functional core (game-core, `world.rs`, exported from `lib.rs`)

- `pub fn lock_allowance(queued: usize) -> u8` — `MAX_INPUTS_IN_FLIGHT` less `queued`, saturating
  at 0 (a `queued` above `u8::MAX` is 0). The one place the formula lives.
- `pub fn warp_step(prev: TilePos, next: TilePos, map: &TileMap) -> Option<&WarpDef>` —
  `None` when `prev == next` (bump, turn in place, standstill), else `map.warp_at(next)`. Called by
  `taming::predicted_stop` (replacing its inline rule) and by `movement_tick` (fold-in of
  wr261204-i note n7 / residual R-wr261204-i-NOTE8CA3E1), as `encounter_step_kind` is shared.

### Shell (server-module)

- `schema.rs`: `MoveIntent` gains `#[default(0u8)] pub lock_allowance: u8` as its last column
  (private table; additive). Row comment says what it is.
- `movement.rs`
  - `join_with_kit`, `seed_intent`: `lock_allowance: 0`.
  - `grant_lock_allowance(ctx, player)` replaces `drop_queued_moves`: finds the player's intent
    row, sets `lock_allowance = game_core::lock_allowance(queue.len())`, keeps queue and seq and
    writes the row (always: one private row beside the battle's own inserts); no player row / no
    intent row writes nothing. Overwritten at every start, so a leftover is never used.
  - `enqueue_move` / `set_move`: the battle check stays ABOVE `authorize_move` (existing pinned
    order: a battler with nothing left gets the battle refusal for a stale seq too, before any
    write). In a battle with `lock_allowance == 0` (or no intent row): the unchanged refusal
    `cannot move during an ongoing battle`. With allowance left the call goes on through
    `authorize_move` and the queue-cap check, and the accepted write carries
    `lock_allowance - 1`. A refused call (stale seq, queue full) spends nothing.
  - `clear_queue`: unchanged behaviour (allowed, refunds nothing); comment corrected.
  - `movement_tick`: the drain-time battle lock goes (a battler's queue drains like anyone's).
    Warp: `if let Some(warp) = warp_step(prev, next.pos, map)` and the character is a player's
    (`is_player_character`; an NPC stays home) → the existing warp arm. The battle half of the old
    guard is gone. After a wild start made in the tick: `intent.lock_allowance =
    lock_allowance(intent.queue.len())` on the tick's own copy (post-drain queue), queue kept; the
    one `character` write publishes the kept queue; `move_intent` is written from the copy.
  - `encounter_step_starts_wild_battle`: its `is_in_ongoing_battle` guard is now the rule for
    j.4 (an allowance step draws nothing and starts nothing); comment says so.
- `tactics.rs`: `start_wild_tactical` and `start_pvp_tactical` call `grant_lock_allowance` where
  they called `drop_queued_moves`; doc comments follow. Practice (`challenger == opponent`) grants
  the same row twice with the same value.

### Data / wire

- `move_intent` is private with no view: no client reads it, `wireContract.json` has no entry for
  it, so no protocol bump; an older client decodes everything it subscribes to unchanged.
  Bindings regenerate (`types.ts` carries the row type) with `just gen`;
  `evals/baselines/table-schemas.json` re-recorded with the eval's own `--write` (layer 2
  append-only passes: one tail column with a default).
- A live old→new publish is the additive case (`#[default(0u8)]`, same as `player.lead_level`).

### Docs (close phase)

- DECISIONS "Battle lifecycle and PvP" (blocked twice / empties the queue → the allowance; Why;
  Rules out) and "Movement intent is private…" (the "battle start emptying the queue" clause).
- ARCHITECTURE "Movement" (the warp guard sentence; the battle-start sentences).
- Comment-only, outside touches: `sim-harness/src/world.rs` lines that say the model mirrors the
  server's drain lock.

## 2. Touches

Declared + launch-lock widened (game-core `world.rs`, `taming/rules.rs`, `lib.rs`). Widened by
measurement on 2026-12-05 (mr-touches, granted):
- `server-module/src/{account_checks,accounts,guards,lifecycle,load_dev}_tests.rs` — E0063, one
  field line per `MoveIntent` literal.
- `evals/baselines/table-schemas.json` — battle-schema-snapshot drift on the new column.

## 3. Tests (tester writes; orchestrator proves red on the skeleton)

Skeleton (committed before the tester runs): the column, `lock_allowance: 0` in every literal,
game-core `warp_step` returning `None` and `lock_allowance` returning 0, server behaviour as at
base. Every new test is red on it for the real reason.

| Gate | Where | What |
|---|---|---|
| j.1 | `tactics_tests.rs` | wild / PvP / practice start: queue and seq kept, allowance = M − len for len 0, 1, 2; no `character` write; a refused start changes nothing (allowance included). The tick-made wild start: one `character` write publishing the kept queue, `move_intent` = post-drain queue + allowance for it (rewrite of both `_wr261204g_2` tests). |
| j.1 | `movement_tests.rs` | a battler's queue drains tick by tick to the aimed tile; in-network inputs up to the allowance are admitted then drained; through a warp (zone, tile, Idle, queue cleared, destination armed); every later input refused until the battle is decided, then admitted. |
| j.3 | `movement_tests.rs` | for start queue length 0, 1, 2 and both reducers: a flood admits exactly the allowance, refuses the rest with the unchanged text before any write, and the character moves at most M tiles in all; `clear_queue` allowed and refunds nothing; a refused call (stale seq, queue full) spends nothing; a leftover from an earlier battle is overwritten by the next start; `seed_intent` gives a new row none. |
| j.4 | `movement_tests.rs` | a battler's allowance step onto an always-triggering encounter tile starts no second battle and draws nothing from `ctx.random()` (control: the same step with the battle decided starts one). |
| j.2 | `client/e2e/pvp-accept-mid-walk.spec.ts` | two contexts; the challenged player holds a walk, its own page accepts through `__mrPvp.acceptChallenge`; three tests at 0 / 100 / 150 ms each way on the walker's link; per-frame recorders on both pages. |
| n7 | `game-core/src/world.rs` tests | `warp_step`: moved onto a warp → that warp; bump while standing on a warp tile → none; moved onto a plain tile → none. `lock_allowance`: 0→2, 1→1, 2→0, 3→0, `usize::MAX`→0, pinned as literals. |

Superseded tests the tester rewrites or retires (named intentional change, each listed in the PR):
`nh_movement_tick_freezes_an_in_battle_character_with_its_queue_intact`,
`nh_a_battle_locked_character_is_published_once_then_silent`,
`nh_movement_tick_does_not_turn_an_in_battle_character_np_c1_5`,
`nh_a_tick_that_starts_a_wild_battle_publishes_the_empty_queue_…_wr261204g_2`,
`a_wild_battle_start_empties_the_players_queue_…_np_d_1`,
`a_battle_started_by_the_zone_tick_empties_…_wr261204g_2`,
`a_pvp_battle_start_empties_both_battlers_queues_…_np_d_3`,
`a_practice_battle_start_empties_the_players_queue_…_np_d_3`,
`after_a_pvp_battle_ends_…_np_d_4`, `after_a_wild_battle_ends_by_flee_…_np_d_4`, and any other
the red run shows. Tests that must stay green untouched: the intake refusal tests at allowance 0
(`nh_intake_refuses_movement_during_an_ongoing_battle_in_either_role`, `…_np_c1_5`, bt8_4), the
refused-start tests, `nh_movement_tick_warps_a_player_but_never_an_npc`, game-core's i.4 property.

## 4. Ledger

- j.1 / j.3 / j.4: `cargo nextest run -p monster-realm-module --features open_join --run-ignored
  all -E 'test(/_wr261204j_N$/)'`, EXPECT the Summary line with the exact count once the tests
  exist (all run = all passed).
- j.2: 30 two-browser runs do not fit a 120 s CHECK: MANUAL, EVIDENCE citing the deciding line of
  the saved `--repeat-each=10` log at the final HEAD (`gates/wr261204-j.e2e-repeat10.log`).

## 5. What this plan might not meet, and what it leaves

1. **j.2 on the challenger's screen.** The remote renderer draws a straight walk up to half a tile
   past its newest tile and slides back when the stop row arrives (`continueWalk`,
   `CONTINUE_MAX_TILES`; `docs/remote-timeline.md`: 84 of 84 walks ending on open ground, every
   link). That is independent of the battle lock and belongs to the remote timeline
   (wr261204-q.2 asks for "no backward move" on the remote). Measure it in this scenario first. If
   it shows: the e2e asserts the own screen strictly (no backward drawn movement), the same final
   tile on both screens, no backward movement before the furthest point on the challenger's
   screen and a settle-back of at most `CONTINUE_MAX_TILES`; and j.2 is DEFERred to wr261204-q
   with that gap named (not marked met). If it does not show: strict on both screens, MANUAL-met.
2. **The client may need a change** (outside touches) if its own screen still moves backward with
   the server fixed (e.g. a predictor reset at battle start). Probe with the e2e right after the
   server is green; a needed client file is a `mr-touches widen` with the failing run as proof.
3. **Models of the retired drain lock** stay as they are and are filed as notes/follow-ups:
   `sim-harness` (`battle_locked` drain skip; `netcode-convergence` eval's battle-lock check),
   the TS server model in `client/src/shell/movement.slowLink.test.ts` (wr261204-m's file), and
   the unbuilt design record `docs/refactors/idle-tick.md` (its drain-lock row and "every battle
   insert is followed by drop_queued_moves" premise).
4. **Bound.** A hostile client moves at most M tiles after a start, a door included; nothing a
   running battle reads depends on position (wild start reads the zone once; accept reads
   neither). The security lens re-checks position-reading reducers reachable mid-battle.

## 6. Order

skeleton (done) → plan review (reviewer + red-team) → tester ×3 briefs (server native-host;
game-core; e2e) → red proof → implement (game-core, then server) → targeted loop → bindings +
baseline → e2e probe/iterate → lenses → `just ci` → `mr-gates check` → docs → PR.

## 7. Plan review outcome (reviewer + red-team + /simplify, 2026-12-05) — folded in

- **Growth tail (both lenses, MAJOR).** `enqueue_move`'s Quality-Time accrual and
  `check_and_evolve` (guard-free by design) were unreachable in a battle; an allowance-admitted
  call would reach them and could evolve a fielded monster under an Ongoing battle. Change: an
  input admitted under the allowance writes the intent row and nothing else (the whole
  `lead_party_ids` block is skipped in a battle). Test (j.3): an admitted allowance
  `enqueue_move` leaves `monster`, `monster_pub` and `pending_evolution_notice` as they were;
  control: the same call with the battle decided mints the tick.
- **j.3 test shape (reviewer, MAJOR).** A flood sent before any tick passes an implementation
  that computes the allowance live as `M − queue.len()` or re-grants in the tick. The flood test
  interleaves call, tick, call, tick for at least 2M rounds, per reducer and mixed, and asserts
  the stored `lock_allowance` after every call, the admitted count and total tiles ≤ M.
- **Bound depends on `MOVE_QUEUE_CAP == MAX_INPUTS_IN_FLIGHT` (reviewer, MINOR).** A start keeps
  the whole queue, so a cap above M would let a pre-filled queue run more than M steps. Change: a
  compile-time `assert!(MOVE_QUEUE_CAP == MAX_INPUTS_IN_FLIGHT as usize)` beside the grant in
  `movement.rs`, with the reason. No truncation (dead code today).
- **A door step mid-battle on the client (reviewer, MAJOR as a risk).** `switchZone` →
  `resetPredictionState` → `resetBattleFrame()` hides and forgets the battle views, as a reconnect
  does. Read: `onOwnWarp` runs before the warped row is ingested and `refreshBattle` runs on every
  applied batch, so the frame should be rebuilt in the same batch. Not trusted unread: the e2e
  file gets a fourth test (a door step queued when the challenge is accepted: the walker ends in
  the next zone and its battle frame shows). If it fails, the client file is a measured widen.
- **Tests to rewrite, not retire (reviewer, MINOR):**
  `nh_a_battle_locked_character_is_published_once_then_silent` (a standing battler is still
  published once) and `nh_movement_tick_does_not_turn_an_in_battle_character_np_c1_5` (a `Face`
  now drains for a battler and spends allowance).
- **Docs also made false (reviewer, MINOR):** `ARCHITECTURE.md` "A player in a battle is still in
  their zone" (~342) and the auto-flee saved-position sentence (~379-381); module and function doc
  lines naming `drop_queued_moves`.
- **Kept:** `game_core::lock_allowance` (two call sites, one formula); the intake check above
  `authorize_move`; `warp_step` as the residual's fold-in. `lock_allowance` uses
  `u8::try_from`, never `as u8`.
- **j.2 (reviewer NOTE).** If the challenger-screen settle-back is measured and j.2 is DEFERred to
  wr261204-q, the limit is also put to the operator through `mr-ask-drew` (non-blocking): it is a
  default the operator may overrule.
- Red-team goals 1-5 and 7: not reachable as planned (queue cap bounds the total; disconnect
  resolves the battle; rejoin and `seed_intent` give 0; the trigger's battle guard precedes every
  draw; the tick's copy is the last writer). Goal 6: only the growth tail above.
  `open_trade_session` has no battle guard today (unchanged by this slice): noted, not changed.
