# Tester brief — wr261204-x (the server applies a step when it accepts it)

You write FAILING tests (TDD red phase) from the EARS criteria. You do not implement. You have no shell:
you cannot compile, so follow the existing tests' idioms in each file exactly (imports, fixture helpers,
`fx.run_as_at`, table handles) and re-read what you wrote for type errors.

Worktree (write only here): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-x`
Spec (read lines 1133-1261): `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md`
Design rules (read lines 198-316): `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/movement-design.md`
Plan with the full contract and the review resolutions (read all, the "Plan review … resolutions" section overrides
the text above it): `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-wr261204-x-plan.md`

The worktree already holds CONTRACT STUBS (commit 5b8d0398): every name below exists and compiles; the game-core
rules answer placeholders and the server behaves as before (tick drain). Your tests must compile against these
names and fail on behaviour.

## Contracts

### game-core (`game_core::…`, defined in `game-core/src/world.rs`)

```rust
pub const TURN_MS: i64 = 150;  pub const ALLOW_MS: i64 = 50;
pub const TOO_EARLY_MS: i64 = 2 * STEP_MS + TURN_MS;   // 550
pub const EFFECT_LEAD_MS: i64 = 150;
pub const MAX_SLOT_LEAD_MS: i64 = TOO_EARLY_MS + STEP_MS;   // 750
pub enum MoveApply { Tick, Accept }            // Debug, Clone, Copy, PartialEq, Eq
pub const MOVE_APPLY: MoveApply;               // ships as Accept
pub enum MoveKind { Step(Direction), Turn(Direction), Bump(Direction), Jump }   // Debug, Clone, Copy, PartialEq, Eq
impl MoveKind { pub const fn dur_ms(self) -> i64 }       // Turn => TURN_MS; Step, Bump, Jump => STEP_MS
pub struct Slot { pub start_ms: i64, pub dur_ms: i64, pub kind: MoveKind }     // Debug, Clone, Copy, PartialEq, Eq
impl Slot { pub const fn end_ms(&self) -> i64 }          // start_ms + dur_ms, saturating
pub struct TooEarly;                                     // Debug, PartialEq; Display prints "too early"
pub fn next_slot(prev: Option<Slot>, this: MoveKind, now_ms: i64) -> Result<i64, TooEarly>;
pub fn move_kind(before: &CharacterState, input: MoveInput, after: &CharacterState) -> MoveKind;
pub fn future_slots(slot_start_ms: i64, prev_slot_start_ms: i64, now_ms: i64) -> usize;
```

`next_slot`:
- `prev = None` -> `Ok(now_ms)`.
- `prev_end = prev.end_ms()`. A `prev` with `prev_end > now_ms + MAX_SLOT_LEAD_MS` is ignored (dated `now_ms`): no
  legal chain ends later, so the clock stepped back. (`prev_end == now_ms + MAX_SLOT_LEAD_MS` is NOT ignored.)
- continuation = `this` is `Step(d)` and `prev.kind` is `Step(d)`, same `d`: `now_ms <= prev_end + ALLOW_MS` -> `Ok(prev_end)`
  (it may lie up to `ALLOW_MS` before `now_ms`); `now_ms > prev_end + ALLOW_MS` -> `Ok(now_ms)`.
- any other pair (a different direction, a Turn, Bump or Jump on either side) -> `Ok(max(prev_end, now_ms))`.
- a start `> now_ms + TOO_EARLY_MS` -> `Err(TooEarly)`; a start `== now_ms + TOO_EARLY_MS` is accepted.
- saturating arithmetic: no panic for any i64 inputs.

`move_kind(before, input, after)` where `after = apply_move(before, input, map, _)`: `Jump` -> `Jump`;
`Face(d)` with `d != before.facing` -> `Turn(d)`; `Step(d)` or `Face(d)` with `d == before.facing`:
`after.pos != before.pos` -> `Step(d)`, else `Bump(d)`.

`future_slots(slot_start_ms, prev_slot_start_ms, now_ms)`: how many of the two starts are strictly after `now_ms`
(0, 1 or 2). `lock_allowance(future_slots(..))` is the battle lock allowance (2, 1, 0).

### client-wasm (`client-wasm/src/lib.rs`)

`pub fn turn_ms() -> u32`, `pub fn allow_ms() -> u32`, `pub fn too_early_ms() -> u32` (as `step_ms`). `next_slot`'s
export takes `JsValue`s and cannot run natively: no test for it.

### server schema (`crate::schema`)

`MoveIntent` has these fields after `held_until_ms`, in this order:
`pos: Option<TilePos>`, `zone_id: u32`, `facing: Direction`, `action: ActionState`, `slot_start_ms: i64`,
`slot_dur_ms: i64`, `prev_kind: Option<MoveKind>`, `stepped_since_press: bool`,
`pending_effect: Option<PendingEffect>`, `prev_slot_start_ms: i64`.
`PendingEffect { kind: EffectKind, due_ms: i64, slot_ms: i64 }`, `EffectKind { Warp }` (both Clone, Copy, Debug, PartialEq, Eq).
`LastPosition` has `ready_at_ms: i64` after `facing`.
An intent row written by a tick-mode path or never seeded has `pos: None` (the walk state is then the `character` row's).
A literal for "no private walk state" is: `pos: None, zone_id: 0, facing: Direction::South, action: ActionState::Idle,
slot_start_ms: 0, slot_dur_ms: 0, prev_kind: None, stepped_since_press: false, pending_effect: None, prev_slot_start_ms: 0`.

### server behaviour (`crate::movement`, `crate::guards`, the range callers)

Mode pin (tests only): `let _mode = crate::movement::pin_move_apply(game_core::MoveApply::Accept);` — an RAII guard,
keep it alive for the whole test (bind it to a named `_mode`, never `_`). `crate::movement::move_apply()` answers the
pinned mode, or `game_core::MOVE_APPLY` when nothing is pinned. EVERY new server test pins its mode explicitly.

Accept mode — the full behaviour is the plan's "server" section plus resolutions 3-11. The points tests pin:
- Refusal strings (each an `Err(String)` with exactly this text, nothing written by the call, the seq not consumed):
  `"relocating"`, `"effect pending"`, `"too early"`; range callers: `"moving"`.
- An accepted `enqueue_move(input, seq)` outside a battle writes the `move_intent` row once and no `character` row
  (except a warp step): `pos = Some(tile)`, `zone_id`, `facing`, `action` (Walking for a step, Idle for a turn or a
  bump, Jumping for a jump), `prev_slot_start_ms` = the slot start it held before, `slot_start_ms = next_slot(..)`,
  `slot_dur_ms = kind.dur_ms()`, `prev_kind = Some(kind)`, `last_input_seq = seq`, `queue` empty,
  `held`/`held_until_ms` as wr261204-w (`Some(dir)`, accept time + `HELD_TTL_MS`).
- `join_game` seeds the private walk state: `pos = Some(start tile)`, `zone_id`, `facing`, `action = Idle`,
  `slot_start_ms` = the join time (or the saved `last_position.ready_at_ms` when that is later), `slot_dur_ms = 0`,
  `prev_kind = None`, `prev_slot_start_ms = slot_start_ms`. So the first move after a join is dated at its accept time.
- The next `movement_tick` of the zone publishes the private state on the `character` row: tile, `facing`,
  `action` = the private action while `tick time < slot_start_ms + slot_dur_ms`, `Idle` from the slot's end on,
  `move_started_at_ms = slot_start_ms`, `acked_seq = last_input_seq`, `move_queue` empty, `held`, `written_at_ms` = tick time.
  A tick with nothing changed writes no `character` row.
- Tick order per character: pending relocation first (arrive; `lock_allowance = 0`, `pending_effect = None`, `held = None`,
  private `pos`/`zone_id` = the relocation's, private `action = Idle`; a slot that starts after the tick time is pulled back
  to start at the tick time with its end kept), then a due pending effect, then the publish.
- Warp step (any accepted input that moves onto a warp tile), slot start `<= now + EFFECT_LEAD_MS`: `arrive` in the
  reducer call: the `character` row is written with the destination zone and tile, `Idle`, `held = false`,
  `acked_seq = seq`, `facing` = the step's, `move_started_at_ms` = the slot start; the private row has `pos`/`zone_id` =
  the destination, `action = Idle`, `held = None`, `pending_effect = None`, slot columns kept; the destination zone's
  tick is armed. No encounter is rolled.
- Warp step with slot start `> now + EFFECT_LEAD_MS`: no `character` write; private `pos` = the warp tile, `zone_id` =
  the source zone, `pending_effect = Some(PendingEffect { kind: Warp, due_ms: slot start - EFFECT_LEAD_MS, slot_ms: slot start })`.
  Until `due_ms`: `enqueue_move`/`set_move` -> `Err("effect pending")`; `release_move` -> `Ok` (clears `held`, keeps the
  effect); a tick publishes the step (the warp tile, source zone) and does not arrive. At the first tick with
  `time >= due_ms`: arrive as above. At an `enqueue_move` with `time >= due_ms` before any such tick: the warp is
  executed and that input is consumed — `Ok`, `acked_seq = its seq` on the written `character` row, nothing applied on
  the destination (private `pos` = the warp's arrival tile). A relocation's tick clears the effect and the character
  never arrives at the warp's destination. The last-out disconnect deletes the rows and saves the step's tile (the
  warp tile, source zone), not the destination.
  (To build a lead over 150 ms: accept two or three steps in the same millisecond; the second is dated 200 ms ahead.)
- Any other accepted step rolls the encounter in the reducer call (use the existing tests' way of forcing a wild
  battle on a grass step; today they force it at the tick). A battle the roll starts clears `held` on the stored row
  and sets `lock_allowance = 2 - (future slots, strictly after now, the starting step's own slot counted), floored at 0`.
  Quality Time accrual and auto-evolution run before the roll.
- x.7 for a battle started from outside the walk (a PvP start through the existing helpers) with 0, 1, 2, 3 future
  slots -> allowance 2, 1, 0, 0. Three future slots: one step, then turns (150 ms each) — e.g. at one instant `t`:
  `Step` (slot `t`), `Face` of another direction (turn, slot `t+200`), `Face` of a third (turn, `t+350`), `Face` of a
  fourth (turn, `t+500`); at `t` three slots start in the future.
- A row that still holds queued inputs is served by the queue path whatever the mode: with Accept pinned, an intent
  row seeded with `queue = [Step(d)]` and `pos: None` gets a new `enqueue_move` appended to the queue (not applied),
  the tick drains one input per tick as today, and once the queue is empty the next input is applied at accept.
- Tick mode pinned: behaviour is today's; a tick-mode drain leaves `pos = None` on the intent row.
- `save_last_position` (last-out disconnect, `lib.rs::on_disconnect`): a pending relocation's tile first; otherwise in
  Accept mode with `pos = Some` the private zone, tile and facing, and `ready_at_ms = slot_start_ms + slot_dur_ms`;
  otherwise the `character` row's (`ready_at_ms = 0`). A disconnect with another connection of the identity still
  live deletes and writes nothing.
- Range (x.16). A party is "moving" when its intent row has `slot_start_ms > now + EFFECT_LEAD_MS` or a
  `pending_effect` (Accept mode, `pos = Some`); exactly `now + EFFECT_LEAD_MS` is not moving. Either party moving ->
  `Err("moving")` (at the place of today's out-of-range refusal). Neither moving -> range is judged on the private
  positions (private tile when `pos = Some` in Accept mode, else the `character` row): so a caller whose `character`
  row is still in range but whose private tile is out of range is refused as out of range (today's message), and one
  whose public row is out of range but whose private tile is in range is admitted. An NPC has no intent row and is
  never moving. Callers, one test group each: PvP challenge (`pvp.rs`, `characters_in_interact_range`), opening a trade
  session (`trading_session.rs`), NPC talk and the conversation step (`npc.rs`), shop buy/sell reach (`economy.rs`),
  heal reach (`raising.rs`). The tick's live-conversation check: an NPC in a conversation whose owner is moving stays
  pinned (does not wander on a tick where it otherwise would); with the owner not moving, the private position decides.

## Doctrine (testing-tdd.md binds; these are the traps this repo has hit)

- Behaviour tests only, through the reducers and the tables. Never read source text, never pin prose, no test of a test.
- Pin spec'd numbers as literals at least once (150, 50, 550, 150 for the constants; `MOVE_APPLY == Accept`), bound
  through `std::hint::black_box` (clippy `assertions_on_constants` is an error here).
- An accepted-path test also asserts the world it must not touch: `fx.writes_to("character") == 0` where the contract
  says no character write, and every other row of the tables it touches unchanged.
- One `fixture()` alive per scope (a second on the same thread deadlocks); a fixture inside a loop body is fine.
- Injected time only (`fx.run_as_at(sender, at(ms), |ctx| …)`), no wall clock, no unseeded randomness.
- Test names lead with the behaviour and end with the criterion tag as the last token: `_wr261204_x1` … `_wr261204_x16`
  (`_wr261204_x7` etc.). Tests for plan items with no criterion of their own (queue-path fallback, tick-mode `pos = None`,
  the mode default) end `_wr261204_x3`. No criterion ids in comments; no history words in comments ("no longer", "used to",
  "the old", "was"). Comments state current behaviour.
- Do not write `password`/`secret`/`api_key` followed by a string literal of 8+ characters.
- `cargo fmt` will reformat your code; clippy runs `--all-targets --all-features -D warnings`: no unused imports or
  variables, no needless borrows, no `assert!(true)`.
- Do not edit non-test code. Existing tests' assertions stay as they are; your only edits to existing tests are the
  struct-literal fix-ups listed for your run (add the new fields with the "no private walk state" values above, and
  `ready_at_ms: 0` on `LastPosition` literals), so the crate compiles.
- Report at the end, apart from the tests: (1) each test name with its criterion; (2) DEFECTS you believe the
  contract has; (3) QUESTIONS; (4) every existing-test edit you made. Keep the report under 60 lines.
