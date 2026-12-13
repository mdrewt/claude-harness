# wr261204-x plan — the server applies a step when it accepts it

Base: master 14f936cb. Worktree: projects/monster-realm/.claude/worktrees/wr261204-x (branch slice/wr261204-x).
Spec: specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md §wr261204-x; movement-design.md §4 rules 1-5, 8-10, 12, 13, §7.

## Shape

Functional core (game-core/src/world.rs): constants, `MoveKind`, `Slot`, `next_slot`, `move_kind`,
`future_slots`, `MoveApply` + `MOVE_APPLY`. Shell (server-module): `enqueue_move`/`set_move` apply at
accept when the mode is `Accept`; the tick publishes from the private row. The tick drain stays in the
tree behind the mode (`Tick`), untouched in behaviour.

## Contracts

### game-core (world.rs, re-exported from lib.rs)

```rust
pub const TURN_MS: i64 = 150;
pub const ALLOW_MS: i64 = 50;
pub const TOO_EARLY_MS: i64 = 2 * STEP_MS + TURN_MS;   // 550
pub const EFFECT_LEAD_MS: i64 = 150;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MoveApply { Tick, Accept }
pub const MOVE_APPLY: MoveApply = MoveApply::Accept;     // Tick only if the kill criterion fires

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]   // + SpacetimeType under the feature
pub enum MoveKind { Step(Direction), Turn(Direction), Bump(Direction), Jump }
impl MoveKind { pub const fn dur_ms(self) -> i64 }   // Turn => TURN_MS, every other kind => STEP_MS

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Slot { pub start_ms: i64, pub dur_ms: i64, pub kind: MoveKind }
impl Slot { pub const fn end_ms(&self) -> i64 }       // start + dur, saturating

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TooEarly;                                   // Display: "too early"

/// The start of the slot of move `this`, accepted at `now_ms`, after `prev` (None: no move yet).
pub fn next_slot(prev: Option<Slot>, this: MoveKind, now_ms: i64) -> Result<i64, TooEarly>;

/// What `apply_move(state, input, map, _)` does, as a kind:
/// Face(d), d != facing -> Turn(d); Step(d) or Face(d == facing): walkable target -> Step(d), else Bump(d); Jump -> Jump.
pub fn move_kind(state: &CharacterState, input: MoveInput, map: &TileMap) -> MoveKind;

/// How many of a walk's latest two slots start after `now_ms` (0, 1 or 2). `lock_allowance(n)` of it is x.7's allowance.
pub fn future_slots(slot_start_ms: i64, prev_slot_start_ms: i64, now_ms: i64) -> usize;
```

`next_slot` rules (rule 4): `prev = None` -> `now`. `prev_end = prev.end_ms()`.
- continuation = `this` is `Step(d)` and `prev.kind` is `Step(d)` with the same `d`:
  `now <= prev_end + ALLOW_MS` -> `prev_end` (it may lie up to ALLOW_MS in the past); later -> `now`.
- anything else -> `max(prev_end, now)`.
- a start later than `now + TOO_EARLY_MS` -> `Err(TooEarly)` (exactly `now + TOO_EARLY_MS` is accepted).
- all arithmetic saturating (overflow-checks are on).

### client-wasm (lib.rs)

`turn_ms() -> u32`, `allow_ms() -> u32`, `too_early_ms() -> u32` (pattern of `step_ms`), and
`next_slot(prev: JsValue /* Slot | null */, this: JsValue /* MoveKind */, now_ms: i64) -> Result<i64, JsValue>`
(serde path as `apply_move`; the error is the string "too early"). No TS caller in this slice.

### schema (server-module/src/schema.rs) — `move_intent`, appended, private

```rust
#[default(None)]              pub pos: Option<TilePos>,      // None: the walk state is the character row's (not seeded yet, or last written by the tick drain)
#[default(0u32)]              pub zone_id: u32,
#[default(Direction::South)]  pub facing: Direction,
#[default(ActionState::Idle)] pub action: ActionState,
#[default(0i64)]              pub slot_start_ms: i64,
#[default(0i64)]              pub slot_dur_ms: i64,
#[default(None)]              pub prev_kind: Option<MoveKind>,   // the kind of the latest accepted move
#[default(false)]             pub stepped_since_press: bool,     // declared for wr261204-y; this slice only ever writes false
#[default(None)]              pub pending_effect: Option<PendingEffect>,
#[default(0i64)]              pub prev_slot_start_ms: i64,       // plan-delta: the start of the slot before the latest (x.7 needs it)

#[derive(SpacetimeType, Clone, Copy, Debug, PartialEq, Eq)]
pub struct PendingEffect { pub kind: EffectKind, pub due_ms: i64, pub slot_ms: i64 }
#[derive(SpacetimeType, Clone, Copy, Debug, PartialEq, Eq)]
pub enum EffectKind { Warp }
```

`PROTOCOL_VERSION` 11 -> 12 by hand (`character.move_started_at_ms` now means the slot start);
`MIN_CLIENT_PROTOCOL` stays 11 (no public shape changes; the wire-contract test confirms entry 11 still decodes).
Widen at the measuring step (red check as proof): `client/src/net/wireContract.json` (entry 12),
`evals/baselines/spacetime-types.json` (three new SpacetimeTypes).

### server (movement.rs, guards.rs and the range callers)

Mode: `movement::move_apply() -> MoveApply` returns `game_core::MOVE_APPLY`; under `cfg(test)` a
thread-local override set by `movement::set_move_apply_for_test(MoveApply)` wins (nextest runs a
test per process; the native host runs reducers on the test's thread). Every test whose assertions
depend on the mode pins it; nothing else changes with the constant.

Accept mode, `enqueue_move(input, seq)` and `set_move(input, seq)` (one shared intake):
1. guards as today: admitted, not deleting, battle allowance (`"cannot move during an ongoing battle"`), seq (`"stale seq"`, `"not joined"`).
2. `pending_relocation` set -> `Err("relocating")` through `log_reject`; nothing written.
3. `pending_effect` set: `now < due_ms` -> `Err("effect pending")` through `log_reject`, nothing written;
   `now >= due_ms` -> the warp is executed first (`arrive`, published with the seq accepted before this input), then this input is applied on the destination.
4. private state not seeded (`pos = None`) -> seeded from the `character` row.
5. `kind = move_kind(..)`, `start = next_slot(latest slot, kind, now)`; `Err` -> `Err("too early")` through `log_reject`, nothing written.
6. `apply_move(private state, input, map, start)`; the row then holds: `pos = Some(tile)`, `zone_id`, `facing`, `action`,
   `prev_slot_start_ms = old slot_start_ms`, `slot_start_ms = start`, `slot_dur_ms = kind.dur_ms()`, `prev_kind = Some(kind)`,
   `last_input_seq = seq`, `queue` empty, held as wr261204-w (`hold_input` outside a battle; the allowance countdown inside one).
7. effects:
   - a step onto a warp tile (`warp_step`), `start <= now + EFFECT_LEAD_MS`: `arrive` in this call (the one `character` write a reducer makes: zone, tile, Idle, `held=false`, `acked_seq = seq`; private `pos`/`zone_id` = the destination, `held = None`, `pending_effect = None`; the slot columns are kept). No encounter roll.
   - a step onto a warp tile, `start > now + EFFECT_LEAD_MS`: no `character` write; `pending_effect = Some(PendingEffect { kind: Warp, due_ms: start - EFFECT_LEAD_MS, slot_ms: start })`; private `pos` = the warp tile in the source zone.
   - any other input: one `move_intent` write (`write_intent`), no `character` write, then `roll_encounter_step` (it rolls only for a step onto an encounter tile outside a battle). A battle start clears `held` and sets `lock_allowance = lock_allowance(future_slots(slot_start_ms, prev_slot_start_ms, now))`.
8. `enqueue_move` then accrues Quality Time as today (skipped for an input the battle allowance admitted); `set_move` does not.
`release_move` is unchanged (accepted with an effect pending). `clear_queue` is unchanged.

Accept mode, `movement_tick` per player character, in order:
1. `pending_relocation` -> `arrive` on it (lock allowance 0, `pending_effect` cleared), nothing else this tick (as today).
2. `pending_effect` with `now >= due_ms` -> `arrive` on the warp's destination, nothing else this tick.
3. publish from the private row, writing the `character` row only if a published field changes: tile = `pos`, `facing`,
   `action` = the private action while `now < slot_start_ms + slot_dur_ms`, `Idle` from the slot's end on,
   `move_started_at_ms = slot_start_ms`, `acked_seq`, `move_queue` (empty), `held` (`holds_at`), `written_at_ms` = the tick's time.
   An unseeded row (`pos = None`) is published as a standing character (`publish_standing`, as today).
No encounter is rolled in the tick. NPC wander is unchanged.

Tick mode: today's code path. Its drain write sets `pos = None`, so a later switch to Accept reads the character row.

Authoritative position (rule 10), `guards.rs`: one helper returns zone, tile, facing and latest slot start of a
character: the private row's when the mode is Accept and `pos` is `Some`, otherwise the `character` row's (slot start: not moving).
- `save_last_position`: a pending relocation first (as today), otherwise the helper's zone, tile and facing. A deferred warp is not followed: the saved tile is the step's.
- range callers (rule 13): `characters_in_interact_range` (callers `pvp.rs`, `trading_session.rs`), NPC `talk` and the conversation step (`npc.rs`), `require_shop_in_reach` (`economy.rs`), the heal reach (`raising.rs`):
  a party is moving when its latest `slot_start_ms > now + EFFECT_LEAD_MS`; either party moving -> `Err("moving")` through `log_reject`, at the place of today's range check; otherwise range is judged on the helper's positions. An NPC has no intent row and is never moving.
- the tick's `conversation_is_live`: the owner moving -> live (kept); otherwise judged on the helper's positions.

`grant_lock_allowance`: Accept -> from `future_slots`; Tick -> from the queue length (today).
`join_game`, `seed_intent`, `arrive`, `dev_place_character` write the private walk columns (seeded `Some`).

## Tests (tester, opus; three runs by file group, then a pin run)

- A (game-core/src/world.rs tests, client-wasm/src/lib.rs tests): x.1 unit tests, x.2 unit + proptest, `move_kind` against `apply_move` for every input class, `future_slots` table, constants; wasm accessors equal game-core.
- B (server-module/src/movement_tests.rs, native host, injected time, mode pinned Accept): x.3, x.4, x.5, x.6, x.7, x.13, the tick's live-conversation clause of x.16; the `MoveIntent` literal fix-ups in movement_tests, tactics_tests, accounts_tests, account_checks_tests, guards_tests, load_dev_tests.
- C (lifecycle_tests.rs: x.15 + its literals; pvp_tests, trading_session_tests, npc_tests, economy_tests, raising_tests: x.16, one per caller).
- D (after the implementation is measured against the existing suites): each existing test whose assertions depend on the tick drain pins `MoveApply::Tick` (one line, assertions untouched); a file outside `touches:` is widened with the red test as proof.
Red proof: contract stubs first (types, constants, columns, `next_slot` answering `now`, the mode function answering Tick), so every new test compiles and fails on behaviour.
Test tags: trailing `_wr261204_x<N>` per criterion for the ledger CHECKs.

## Rig (after the code is green)

Saved rig: $MEM/gates/wr261204-w.a0-rig (zzv.spec.ts, zzw9.spec.ts, patch-r2.mjs, ctrl.sh paired base+head, analyze-v2/analyze-w9).
- x.8, x.12: the twelve cells + stall rows, paired base (14f936cb) and head; `"too early"` refusals counted from the server log; end-tile agreement from the probe.
- x.11: zzw9 probe on head.
- x.9, x.14: new door/encounter rows; the slot lead is logged by a rig-only patch of the build tree, not by the product.
- x.10: the fifteen-walker recipe, base and head.
- x.16 rig clause: `"moving"` refusals per walk from the server log.
- np-a.9 e2e `--repeat-each=10`.
Kill criterion: any of x.8, x.10-x.12, x.14 worse than its bound -> ship `MOVE_APPLY = Tick` (tests pin their mode, so the suite is green either way) and DEFER the measured gates with the numbers.

## Expected not-met / risks (challenge these)

1. Two steps accepted inside one tick publish as a two-tile row (the slow-link second step); x.12 measures it.
2. A row that first publishes a step whose slot already ended reads `Idle` on a new tile (x.5's rule); the renderer's reaction is measured by x.12 and np-a.9.
3. An input sent before the client saw a warp is applied on the destination (today `arrive` drops the queue); the client's warp-tile send guard keeps honest play clear of it.
4. `stepped_since_press` is declared and never set (wr261204-y's rule 7 needs it; nothing reads it here).
5. `next_slot`'s wasm export has no parity case: the movement-parity eval is wired to `predict_move` and the evals set is closed.
6. Rig budget: if the door/encounter rows (x.9, x.14) or the fifteen-walker run cannot be built and run inside the budget, they are DEFERred with `MOVE_APPLY = Tick`.
7. The x.12 comparison "than wr261204-w recorded" is below rig noise on stand-stills (monster-realm#965's ruling was for w.6 only): the paired base run is printed beside the literal reading and the reading goes to the operator if they differ.

## Plan review (reviewer + red-team, 2026-12-11) — resolutions; these override the text above

1. `move_kind(before: &CharacterState, input: MoveInput, after: &CharacterState) -> MoveKind` derives the kind from
   `apply_move`'s own result (no second walkability rule): Jump -> Jump; Face(d), d != before.facing -> Turn(d);
   Step(d) / Face(d == facing): `after.pos != before.pos` -> Step(d), else Bump(d). The server applies with a
   placeholder time, derives the kind, dates the slot, then stamps `move_started_at` with the slot start.
2. `MAX_SLOT_LEAD_MS = TOO_EARLY_MS + STEP_MS` (750) in game-core. `next_slot`: a `prev` whose end is later than
   `now + MAX_SLOT_LEAD_MS` cannot have been dated by this clock (a legal chain never ends later): it is ignored and
   the move is dated `now` (a server clock that steps back must not refuse every walker). plan-delta + spec note.
3. Order inside an accepted `enqueue_move`: intent write -> Quality Time + auto-evolution (as today, skipped under the
   battle allowance) -> encounter roll. The roll never precedes the accrual.
4. `arrive` (every caller) also sets private `action = Idle`, and in Accept mode the row's `facing` = the private
   facing and `move_started_at_ms = slot_start_ms`, so the tick after an arrival has nothing to change.
   A relocation's arrival pulls a slot that starts after `now` back to start at `now`, keeping its end
   (`slot_dur_ms = old end - now`), and `prev_slot_start_ms = min(prev_slot_start_ms, now)`: a character just
   relocated is not "moving", and the chain's end is not shortened.
5. An accepted input that finds a due `pending_effect` executes the warp and is itself consumed: its seq is acked
   (published by `arrive`'s row), nothing is applied on the destination, no slot is dated, no encounter is rolled.
   One `character` write and one `move_intent` write. (Today's `arrive` drops the queue behind a warp step the same way.)
6. The deferred warp's destination is `map.warp_at(private pos)` in the private zone at execution; when content no
   longer has a warp there the effect is cleared and the character is published standing. A warp is any accepted
   input whose `warp_step(prev, next.pos)` is `Some` (a Jump onto a warp tile included). No encounter roll on a warp
   step, immediate or deferred.
7. x.7: "starts in the future" is strict (`start > now`), and the slot of the step that starts the battle counts
   when it starts after `now`.
8. A row that still holds queued inputs (a deploy over a running world) is served by the queue path until it is
   empty: the intake appends to it and the tick drains it, whatever the mode; the drain's write sets `pos = None`.
   A switch Accept -> Tick loses the steps accepted and not yet published (at most one tick's): stated in ARCHITECTURE.
9. A disconnect that is not the identity's last leaves every row, the pending warp included (rule 10). x.13's
   "drop on a disconnect" is the last-out disconnect: the rows go and the saved tile is the step's.
10. Rejoin must not reset the slot chain (3 tiles of lead per reconnect otherwise): `last_position` gets
    `#[default(0i64)] ready_at_ms: i64` (the latest slot's end at the save; the saved zone/tile/facing as planned), and
    `join_game` seeds `slot_start_ms = ready_at_ms` (or the join time when none is saved or it has passed),
    `slot_dur_ms = 0`, `prev_kind = None`, `prev_slot_start_ms = slot_start_ms`. The server always passes
    `Some(Slot { kind: prev_kind.unwrap_or(Jump), .. })` to `next_slot` (a Jump continues nothing). plan-delta (schema).
11. A character with a `pending_effect` is moving for the range callers and the live-conversation check, due or not.
12. Mode pin for tests: `movement::pin_move_apply(mode) -> impl Drop` (RAII, restores the constant). One test pins the
    literal `MOVE_APPLY == MoveApply::Accept`; one asserts the unpinned `move_apply()` equals `MOVE_APPLY`.
13. Phase D sorts each red existing test: drain mechanics -> pin Tick; a mode-independent invariant with no new Accept
    test -> ported (a twin under Accept), assertions kept.
14. Filed, not built (spec notes with a follow-up): the live-conversation check keeps a conversation of a "moving"
    owner at any distance (x.16's literal text; a bump bot can pin an NPC); `"moving"` is answered before range is
    judged (x.16's literal text; a far caller learns a target is mid-walk).
15. Docs step (close): DECISIONS "Movement intent is private; the tick publishes it", "Battle lifecycle and PvP",
    "A fainted party whites out…" (the tick-only-writer line), "Held keys…" (`TURN_MS`), ARCHITECTURE "Movement".
