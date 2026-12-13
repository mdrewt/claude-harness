# wr261204-y — tester brief (red phase)

Worktree (the ONLY tree you read or write): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-y`
Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §`wr261204-y` (line 1410). Design: `specs/monster-realm-v2/movement-design.md` §3, §4 rule 7.

You write FAILING tests from the criteria below. You do not implement. You have no shell: you cannot compile or run. So: imitate the existing tests' imports and helpers exactly, call only names listed under Contracts or already used by neighbouring tests, and keep each test self-contained. The orchestrator runs them, proves each red on the scaffolding, and sends compile errors back to you.

The scaffolding is in the tree already: the table, the enum, the columns and the function signatures exist; the rule bodies are stubs that publish nothing, the reducers insert no event, the client subscribes nothing new.

## Rules for every test

- Behaviour only. No test of doc prose, of config text, of a source file's text, or of the checker. No snapshot of a generated file.
- Pin every spec'd number as a LITERAL in at least one test (3 a second, burst 4, the token cost 1000, the cap 4000, refill 3 per ms, `MOVE_EVENTS_KEPT` 8); do not only import the constant.
- An accepted path gets a world diff: assert the rows the call must not touch are unchanged (the `character` row is not written by an accepted input; no second event; other characters' `move_intent` rows untouched).
- Rust: one `Fixture` per test scope (the fixture holds a process-wide lock until drop; two live fixtures deadlock). No `std::time`, no ambient RNG.
- Rust test names end in the criterion tag: `_wr261204_y1`, `_wr261204_y2`, `_wr261204_y3`, `_wr261204_y6` (the acceptance ledger counts tests by `test(/_wr261204_y1$/)` and so on). TypeScript test titles carry `[wr261204-y.4]`.
- Repo scanners: no string of 8+ characters after `secret:`/`token:`/`password:` in a fixture; no `TODO`/`FIXME`; comments state what the test checks, never history ("now", "no longer", "previously", "after the fix" are refused by the comment scan).
- Do not edit any non-test file. Do not edit an existing test except where this brief says its pinned shape changed.
- Report at the end, apart from the tests: **defects** you believe exist in the contracts or scaffolding, and **questions**. Keep the report under 300 words. List every test you wrote by name with its criterion.

## Contracts

### A. game-core — `game-core/src/move_event.rs` (tests: `game-core/src/move_event_tests.rs`, already declared as `mod move_event_tests` with `#[path]`; it holds one doc line, add under it)

```rust
pub const EVENT_TOKEN: u16 = 1_000;        // what one published event costs
pub const EVENT_REFILL_PER_MS: u16 = 3;    // three events a second
pub const EVENT_BURST: u16 = 4_000;        // 4 * EVENT_TOKEN: an empty bucket's debt

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub struct EventLedger { pub run_open: bool, pub stepped_since_press: bool, pub debt: u16, pub debt_at_ms: i64 }

pub fn input_event(ledger: EventLedger, held: bool, prev: Option<MoveKind>, facing: Direction,
                   input: MoveInput, kind: MoveKind, now_ms: i64) -> (EventLedger, Option<MoveEventKind>);
pub fn stop_event(ledger: EventLedger, held: bool, now_ms: i64) -> (EventLedger, bool);
```

Types: `crate::{Direction, MoveInput, MoveKind, MoveEventKind}`. `MoveKind { Step(Direction), Turn(Direction), Bump(Direction), Jump }` (`game-core/src/world.rs:304`). `MoveInput { Step(Direction), Jump, Face(Direction) }`. `MoveEventKind { Move, Turn, Bump, Jump, StopReleased, StopLock, StopWarp, StopEncounter }` (flat, tail-append only, in that order).

`debt` is what published events have cost and the bucket has not earned back, as of `debt_at_ms`: 0 = full bucket, 4000 = empty. Settling to `now`: `settled = debt.saturating_sub(3 * max(0, now - debt_at_ms))` (saturating; a clock that stepped back earns nothing).

`input_event` — arguments: `held` = a held direction was in force BEFORE this input; `prev` = the kind of the move accepted before this one (`None`: none); `facing` = the facing before this input; `input` = what was sent; `kind` = what it resolved as. Steps, in order:
1. `L = ledger`. If `!held`: `L.run_open = false`.
2. If `input` is `Face(_)`: `L.stepped_since_press = false`.
3. **Steady** ⇔ `held && prev == Some(kind)` and (`kind` is `Step(_)`, or `kind` is `Bump(_)` and `input` is `MoveInput::Step(_)`). A steady move publishes nothing and leaves `debt` and `debt_at_ms` exactly as they were (not settled). A steady `Step` sets `L.stepped_since_press = true` and `L.run_open = true`. Return `(L, None)`.
4. Otherwise the candidate is `Move` for `Step`, `Turn` for `Turn`, `Bump` for `Bump`, `Jump` for `Jump`.
   **Exempt** ⇔ `L.run_open` and the kind's direction differs from `facing` (`Jump` carries no direction and is never exempt). An exempt event sets `L.run_open = false` and `L.stepped_since_press = false`.
   Then, if `kind` is `Step(_)`: `L.stepped_since_press = true`, and if `held`: `L.run_open = true`.
5. Bucket, with `settled` as above. Exempt: published; `L.debt = min(4000, settled + 1000)`. Not exempt: published iff `settled + 1000 <= 4000`, then `L.debt = settled + 1000`; otherwise skipped (`None`) and `L.debt = settled`. In all three cases `L.debt_at_ms = now_ms`.

Consequences worth a test each: a `Face` that resolves as a step with `prev == Some(Step(d))`, `held`, is steady; a `Face` that bumps is never steady (a press); `Step(E)`, `Jump`, `Step(E)` publishes the second step (`prev` is `Jump`); a turn is always a candidate; a `Bump` in the facing direction with a run open is not exempt and leaves the run open; a skipped event still applies the ledger changes of steps 1–4.

`stop_event` — `publish = held && ledger.stepped_since_press`. After it, always: `run_open = false`, `stepped_since_press = false`. If published: `debt = min(4000, settled + 1000)`, `debt_at_ms = now_ms`. If not: `debt`, `debt_at_ms` unchanged.

The property (criterion y.6, the rule's half): from an EMPTY bucket (`debt: 4000, debt_at_ms: T`) with time frozen at `T`, every published event is an exempt one. For any sequence of operations (an input with its resolved kind, or a stop) the count of published events in ANY contiguous window is at most 1 + the number of `MoveKind::Step` inputs in that window. Write it with `proptest` (already a dev-dependency; see `game-core/src/world.rs` tests for the house style of `proptest!`). The generator must keep the caller's bookkeeping honest: `prev` is the previous input's kind, `facing` is updated by Step/Turn/Bump to their direction, `held` is true after any `Step`/`Face` input until a stop, and a `Turn(d)` or direction-changing kind is generated only with `d != facing` for `Turn`. Include as fixed cases: a rolling-key staircase (`Face(N)`→`Turn(N)`, `Step(N)`→`Step(N)`, `Face(E)`→`Turn(E)`, `Step(E)`→`Step(E)`, … for 8 legs: each `Turn` is published as exempt from an empty bucket, each leg's `Move` is skipped) and a facing-direction tap (`Face(E)` resolving `Step(E)` from rest, then a stop: the `Move` is skipped on the empty bucket and the stop is published).

### B. server module — `server-module/src/movement.rs` (tests: `server-module/src/movement_tests.rs`)

Put the tests in a new `mod move_events { use super::*; … }` INSIDE the existing `mod apply_at_accept` (line ~11065), so its private helpers are in scope: read that module first (`walker`, `seeded`, `step`, `tick`, `row`, `accepted`, `plain_run`, `bump_spot`, `plain_step_from`, `ahead`, `idle`, `LastSlot`, `World`, the `_wr261204_x3`/`_x6` tests for warps and grass). Every test pins `let _mode = crate::movement::pin_move_apply(game_core::MoveApply::Accept);` first, except the one Tick test.

The table (`crate::schema::MoveEvent`, accessor `move_event`, public, an event table):
```rust
pub struct MoveEvent { pub entity_id: u64, pub zone_id: u32 /* btree */, pub seq: u64, pub kind: MoveEventKind,
    pub dir: Direction, pub from_x: i32, pub from_y: i32, pub from_slot_ms: i64, pub prev_dir: Direction, pub accepted_at_ms: i64 }
```
In the native host a reducer's insert into a table the test did not register ABORTS, and rows stay in the store for the whole fixture. Register it once per test and read every event published so far:
```rust
let events = fx.table_keyed::<crate::schema::MoveEvent, u32>("move_event", "zone_id", |r| r.zone_id).writable();
let published: Vec<crate::schema::MoveEvent> = events.rows();   // insertion order
```
New private columns on `MoveIntent` (all default 0/false): `run_open: bool`, `event_debt: u16`, `event_debt_at_ms: i64`; `stepped_since_press: bool` existed. Together they are the row's `game_core::EventLedger`.

Reducers and helpers (signatures): `enqueue_move(ctx, input: MoveInput, seq: u64) -> Result<(), String>`, `set_move(ctx, input, seq)`, `release_move(ctx) -> Result<(), String>`, `crate::movement::grant_lock_allowance(ctx, player: Identity, stop: MoveEventKind)` (called by a battle start: `StopEncounter` from a wild start, `StopLock` from a PvP start; existing tests call it as the module identity, see line ~11998), `movement_tick`.

Behaviour under `Accept`:
- An accepted input is applied by `apply_at_accept`, which calls `game_core::input_event(ledger, held, prev, facing, input, kind, now)` with: `held` = the row's `held` was `Some` and `now <= held_until_ms` BEFORE this input (an input admitted under a battle's lock allowance finds `held` cleared, so false); `prev` = the row's `prev_kind` before; `facing` = the row's facing before; `kind` = the slot kind `apply_move_dated` gave. The ledger is stored on the row in the same `move_intent` write, and a published kind inserts ONE `move_event` row in that call:
  `entity_id`; `zone_id` = the character's private zone; `seq` = the input's seq; `kind`; `dir` = the move's direction (for a `Jump`: the facing); `from_x, from_y` = the tile BEFORE the move; `from_slot_ms` = the start of the move's slot; `prev_dir` = the facing BEFORE the move; `accepted_at_ms` = the call's time.
- Slot dating (`game_core::next_slot`, `world.rs`): a step in the previous step's direction is dated at the previous slot's end if `now <= prev_end + 50`, else `now`; anything else at `max(prev_end, now)`; a slot starting later than `now + 550` is refused `"too early"` and writes nothing. `STEP_MS = 200`, `TURN_MS = 150`, `HELD_TTL_MS = 2000`. Space your inputs so the ones a test needs accepted are accepted, and assert `Ok(())` on each.
- `release_move`: with a direction held, one `move_intent` write clears `held` and stores `game_core::stop_event(ledger, true, now)`'s ledger; if it publishes, one `StopReleased` row: `zone_id` = private zone, `seq` = the row's `last_input_seq`, `dir` = `prev_dir` = the facing, `from_x, from_y` = the private tile, `from_slot_ms` = the latest slot's end (`slot_start_ms + slot_dur_ms`), `accepted_at_ms` = now. With none held it writes nothing and publishes nothing.
- `grant_lock_allowance(ctx, player, stop)`: `stop_event(ledger, held.is_some(), now)`; a published stop is a row of kind `stop` with the same fields as a release's; `held` is cleared either way.
- A step onto a warp tile whose slot starts within 150 ms: the step's own event (if `input_event` publishes one) and then a `StopWarp` row (`stop_event(ledger, held.is_some(), now)` after this input's hold is set): `zone_id` = the zone LEFT, `from` = the warp tile, `from_slot_ms` = the end of the step's slot, `dir` = `prev_dir` = the facing after the step. A warp deferred as `pending_effect` publishes its `StopWarp` when it is taken (by the tick, or by the input that finds it due), and none if a release already stopped the walk.
- A relocation the tick applies, and every other arrival, closes the ledger (`run_open = false`, `stepped_since_press = false`) and publishes nothing.
- A refused input (stale seq, `"too early"`, `"relocating"`, `"effect pending"`, the battle lock) publishes nothing and leaves the ledger as it was.
- Under `MoveApply::Tick` no reducer inserts a `move_event` row: enqueue, `set_move`, `release_move`, the tick's drain, a lock.

Criteria (the spec text is the authority; quote it in each test's doc comment):
- **y.1** one test per case: publishes for the first move after rest, a move whose direction differs, a move after a jump (kind differs), a turn, the first bump of a run, a jump, a stop (`StopReleased` only while `stepped_since_press` is set: a facing-direction tap, `Face(d)` with `d` = facing onto floor then `release_move`, publishes a `Move` and a `StopReleased`); publishes NONE for a steady step, a steady bump, a refused input, a tap-turn followed by a release; and the Tick case above. Also `StopLock`/`StopEncounter` through `grant_lock_allowance` after a held step, and none for a character that stands.
- **y.2** (a) 20 alternating taps inside one second (`Face(E)`, `release_move`, `Face(W)`, `release_move`, … 50 ms apart): every accepted input is applied (seq and facing advance) whether or not its event was published, and the published `Turn`s are exactly the ones a bucket of burst 4 refilled at 3 a second pays for — compute the expected count from the accepted inputs' times with the literal arithmetic above, do not call `input_event`; refused (`"too early"`) inputs are skipped by the test, not asserted Ok. (b) 3 s held into a wall (`Step(d)` every 200 ms from `bump_spot()`, 15 inputs) publishes exactly one `Bump`, and the `Face(d′)` turn and the first `Step(d′)` away after it are both published. (c) `Step` → `release_move` → `Face(d′)` (the `Step` accepted while a direction was already held, so a run is open): with the bucket emptied first (seed the row with `event_debt: 4000, event_debt_at_ms: <the test's now>` and keep the three calls inside the same millisecond-scale window so nothing refills) exactly one event is published, the `StopReleased`; the `Turn` is skipped and still applied.
- **y.3** field values: a first move from rest; a turn after three steady steps (the `Turn` row's `from` is the tile three steps on, `from_slot_ms` the turn's slot start, `prev_dir` the walk's direction, `dir` the new one); a stop (`from` = the stop tile, `from_slot_ms` = the end of the last slot); `seq`, `zone_id`, `accepted_at_ms` on each.
- **y.6** a `proptest` over sequences of operations on open floor through the real reducers (`Step(d)`, `Face(d)`, `Jump`, `release_move`, each after a time advance drawn from {0, 50, 150, 200, 400} ms; refused inputs are skipped): seed the row's bucket empty (`event_debt: 4000, event_debt_at_ms` = start) and keep a shadow bucket in the test (literal arithmetic: refill 3 per ms to at most 4000 of credit, each published event costs 1000) to tell which published events the bucket could not have paid for; assert that in every contiguous window of the accepted operations, (published stops) + (published events the shadow bucket could not pay) ≤ 1 + (accepted inputs that moved the private tile in the window). Plus two fixed cases: a rolling-key staircase and a facing-direction tap. Keep the case count modest (`ProptestConfig::with_cases(64)`), one `Fixture` per case, and re-seed the walker in each case.

### C. client (tests: `client/src/net/worldScope.test.ts`, `client/src/net/store.test.ts`, `client/src/net/rowConvert.test.ts`, `client/e2e/zone-scope.spec.ts`)

`client/src/net/worldScope.ts`:
- `zoneEventQuery(zoneId: number): string` → exactly `SELECT * FROM move_event WHERE zone_id = <decimal>`; throws `RangeError` on anything `zoneQuery` throws on.
- A set carries a LIST of queries: `ScopeEntry.queries: readonly string[]` and the subscribe effect `{ kind: 'subscribe', key, queries }` REPLACE `query` (the existing tests that read `.query` change shape: update them to `.queries`, changing nothing else they assert). The own-row set is `[ownCharacterQuery(e)]`. A zone's set is `[zoneQuery(z), zoneEventQuery(z)]`, in that order: one set, so a zone's events are subscribed, applied, lingered and released with its `character` rows, and a client holds no other zone's events.
- `describeScope(state, moveEvents?: { cached: number; received: number })` → `ScopeSummary` gains `moveEvents: { cached: number; received: number }` (both 0 when the argument is omitted). `cached` is the SDK cache's `move_event` row count, `received` the number of event rows the connection has handed the store.

`client/src/net/store.ts`:
```ts
export const MOVE_EVENTS_KEPT = 8;
export type MoveEventKind = 'Move' | 'Turn' | 'Bump' | 'Jump' | 'StopReleased' | 'StopLock' | 'StopWarp' | 'StopEncounter';
export interface StoreMoveEvent { entityId: bigint; zoneId: number; seq: bigint; kind: MoveEventKind;
  dir: Direction; fromX: number; fromY: number; fromSlotMs: bigint; prevDir: Direction; acceptedAtMs: bigint; }
export type StoredMoveEvent = StoreMoveEvent & { readonly arrivalMs: number };
class AuthoritativeStore {
  addMoveEvent(event: StoreMoveEvent, arrivalMs: number): void;
  moveEvents(entityId: bigint): readonly StoredMoveEvent[];   // arrival order, oldest first; [] when none
}
```
(`Direction` is the string union the store's `StoreCharacter.facing` already uses.) `addMoveEvent` keeps an event only while a `character` row for its entity is held (an event for an unknown entity is dropped); it keeps the newest 8 per entity in arrival order; `removeCharacter(id)` drops that entity's events; `reset()` drops all. It changes nothing else in the store: no character row, no interpolation history, no version counter.

`client/src/net/rowConvert.ts`: `moveEventRowToStore(row: SdkMoveEventRow): StoreMoveEvent`, where `SdkMoveEventRow = { entityId: bigint; zoneId: number; seq: bigint; kind: { tag: MoveEventKind }; dir: { tag: Direction }; fromX: number; fromY: number; fromSlotMs: bigint; prevDir: { tag: Direction }; acceptedAtMs: bigint }` (read `characterRowToStore` and its tests for the house style; ids and stamps stay `bigint`).

`client/e2e/zone-scope.spec.ts` (Playwright; read the file's existing tests and helpers; `window.__game().worldScope` is `connection.worldScope()` passed through): add ONE test titled with `[wr261204-y.4]`: two players, one walks into zone 1 and away from the warp (so each holds its own zone alone, as an existing test arranges), then each player's `worldScope` is `settled` with exactly its own zone's set `active` (a zone set applies only if the host accepted both of its queries), and `worldScope.moveEvents.cached === 0` on both, sampled again after each player has walked a few steps. Poll with `expect.poll`; no fixed waits (the e2e lint refuses `waitForTimeout`), no new host or port literals. Add `moveEvents: { cached: number; received: number }` to the spec's `ScopeSnap` interface.
