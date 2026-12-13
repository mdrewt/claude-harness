# Tester brief — wr261204-x2 (red phase)

Worktree (write ONLY here): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-x2`
Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` lines 1309-1408 (criteria x2.1–x2.12).
Design: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/movement-design.md` §4 rule 4 (lines 208-217) and §5 (lines 318-374).
Standards: `~/.claude/harness/standards/testing-tdd.md` (the verification SSOT; read "Forbidden shapes").

You write failing behaviour tests. You do not implement, you have no shell, and nothing you write
is run before the orchestrator runs it: keep every test self-contained and follow the patterns of
the file you extend (read its header and two or three existing tests first). Nothing named under
"Contracts" exists yet unless marked (exists).

## What changes (one paragraph)

The server now applies a movement input in the reducer call that accepts it and dates it into a
slot (`next_slot`); its 200 ms tick only publishes the result. The client gets a second sender,
selected by a build flag and the default: `Face(d)` on a press, then one `Step(d)` on the frame
its own predicted slide ends while the key has been held `HOLD_COMMIT_MS` (150 ms), with at most
two `Step` calls unsettled (a call is unsettled from the reducer call to its promise settling,
either way). The old sender (paced by the row's ack) stays behind the flag value `'ack'`.

## Doctrine

- Test titles end with the criterion tag, e.g. `… [wr261204-x2.1]` (TS) or a fn name ending
  `_wr261204_x2_1` (Rust; note x2 then the criterion number). Criterion ids appear nowhere else:
  not in comments, not in describe names.
- Comments state what the test proves now. Never "no longer", "the old", "used to", "was", "now".
- No test reads a source file, a doc or a config as text; no test of a test helper.
- Each number the spec states is written as a literal in at least one assertion (150, 200, 2, 100,
  550, 167/184 where used); loops and derived bounds may import constants.
- Injected clock only: `performance.now` is the file's stubbed clock; no real timers, no sleeps.
- Rust: `just lint` runs clippy `-D warnings` on all targets; bind a constant through
  `std::hint::black_box` before asserting on it; no `unwrap` on a path that is the point of the test
  without a message.
- Report findings apart from tests, as two lists: DEFECTS (the contract or the code is wrong) and
  QUESTIONS (you had to guess). Say which tests you expect to be red and why.

## Contracts

### C1 game-core — `game-core/src/world.rs` (tests go in the existing `tests::slot_dating` module)

```rust
#[derive(Debug, Clone, Copy, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
pub struct DatedMove { pub state: CharacterState, pub slot: Slot }

/// apply_move, then move_kind, then next_slot, in one call.
pub fn apply_move_dated(state: &CharacterState, prev: Option<Slot>, input: MoveInput,
                        map: &TileMap, now_ms: i64) -> Result<DatedMove, TooEarly>
```
- `state` out = `apply_move(state, input, map, Millis(now_ms))` with `move_started_at` replaced by
  `Millis(slot.start_ms)`.
- `slot.kind = move_kind(state, input, &applied)`, `slot.dur_ms = kind.dur_ms()`,
  `slot.start_ms = next_slot(prev, kind, now_ms)?`.
- (exists) `next_slot`, `move_kind`, `Slot`, `MoveKind`, `TooEarly`, `TURN_MS = 150`,
  `ALLOW_MS = 50`, `TOO_EARLY_MS = 550`, `STEP_MS = 200`, `MOVE_APPLY`, `MoveApply`.
- `MOVE_APPLY` is `MoveApply::Accept`. The existing test
  `the_shipped_move_apply_mode_is_tick_wr261204_x1` states the opposite: replace it with
  `the_shipped_move_apply_mode_is_accept_wr261204_x2_1`.
Tests wanted (suffix `_wr261204_x2_1`): a step from rest (kind Step, 200, dated `now`, tile
moved, stamp = slot start); a press of an unfaced direction is a Turn of 150 that keeps the tile;
a step into a wall is a Bump of 200; a continuation within 50 ms of the previous end is dated at
that end and the state's stamp equals it; a move more than 550 ms ahead is `Err(TooEarly)`; a
proptest that for arbitrary state/prev/input/now the result equals the three calls composed by
hand (state fields other than the stamp equal `apply_move`'s; slot equals `next_slot`'s).

### C2 client — `client/src/convert/convert.ts` (types only)

```ts
export type WasmMoveKind =
  | { readonly Step: WasmDirection } | { readonly Turn: WasmDirection }
  | { readonly Bump: WasmDirection } | 'Jump';
export interface WasmSlot { readonly start_ms: number; readonly dur_ms: number; readonly kind: WasmMoveKind }
export interface WasmDatedMove { readonly state: WasmCharacterState; readonly slot: WasmSlot }
```

### C3 client — `client/src/shell/config.ts`

```ts
export type MoveSender = 'cadence' | 'ack';
export function resolveMoveSender(raw: string | undefined, isDev: boolean, warn: (msg: string) => void): MoveSender;
export const MOVE_SENDER: MoveSender;          // from import.meta.env.VITE_MR_MOVE_SENDER
export const TURN_MS: number;                  // wasm turn_ms(): 150
export const TOO_EARLY_MS: number;             // wasm too_early_ms(): 550
export const EFFECT_SEND_LEAD_MS = 100;
```
`resolveMoveSender`: `undefined`, `''` and `'cadence'` → `'cadence'`; `'ack'` → `'ack'`; any other
value throws in a dev build (`isDev`), and otherwise calls `warn` once and returns `'cadence'`.
Mirror the existing `resolveRemotePlayback` tests in `client/src/shell/config.test.ts`. Tag
`[wr261204-x2.1]`.

### C4 client — `client/src/prediction/predictor.ts`: class `DatedPredictor` (tests in `predictor.test.ts`)

```ts
/** Throws the string 'too early' when the move's slot would start too far ahead. */
export type ApplyMoveDated = (state: WasmCharacterState, prev: WasmSlot | null,
                              input: WasmMoveInput, now: number) => WasmDatedMove;
export class DatedPredictor {
  constructor(applyMove: ApplyMove, applyMoveDated: ApplyMoveDated, stepMs: number, pendingCap?: number /* 16 */);
  enqueue(input: WasmMoveInput, now: number): (IntentToSend & { readonly move: WasmDatedMove }) | undefined;
  dropRejected(seq: number, epoch: PredictorEpoch): boolean;   // as Predictor's
  seedSeq(seq: number): void;                                  // as Predictor's
  reconcile(authBaseline: WasmCharacterState, authQueue: readonly WasmMoveInput[], ackedSeq: number, now: number): boolean;
  drain(now: number): DrainResult;
  get predicted(): WasmCharacterState | undefined;   // what is drawn at the last drain
  get head(): WasmCharacterState | undefined;        // the state after every move sent
  get chainEndMs(): number;                          // the latest slot's end; -Infinity with no slot
  get pendingCount(): number; get queueDepth(): number /* moves sent and not yet begun */;
  get outstandingSteps(): number /* = pendingCount */; get lastQueuedDir(): WasmDirection | undefined;
}
```
Behaviour:
- Before the first `reconcile`, `predicted` and `head` are `undefined` and `enqueue` returns
  `undefined` (no seq used).
- `enqueue(input, now)` calls `applyMoveDated(head, latestSlot ?? null, input, Math.floor(now))`.
  It returns the intent (strictly increasing `seq`, the instance's `epoch`, `op: {kind:'Enqueue',
  input}`, and `move`, the rule's result), makes the result's state the new `head`, its slot the
  latest slot, and schedules the state to become `predicted` at `slot.start_ms`. `predicted` does
  not change in `enqueue`. When the rule throws `'too early'`, or `pendingCount` is at the cap, it
  returns `undefined` and changes nothing.
- `drain(now)`: every scheduled move with `start_ms <= now` becomes `predicted`, in order (after
  it `predicted` is the last of them). When nothing remains scheduled and `now >= chainEndMs`
  (true with no slot), a `predicted.action` other than `'Idle'` becomes `'Idle'`. `snapped` is true
  when more than `4 * stepMs` passed since the previous `drain` (never on the first).
- `reconcile(...)`: drops pending ops with `seq <= ackedSeq`; computes the replay = `applyMove`
  folded over `authQueue` then the remaining pending inputs, starting from `authBaseline`.
  - No `predicted` yet: `predicted` and `head` become the replay, no slot; returns `false`.
  - The replay's tile and facing equal `head`'s: nothing else changes (the scheduled moves, their
    dates, `predicted` and `chainEndMs` stay as they were); returns `false`.
  - Otherwise (a correction): scheduled moves are dropped; `predicted` and `head` become the
    replay; when the replay's tile differs from the pre-reconcile `predicted` tile the latest slot
    becomes `{ start_ms: Math.floor(now), dur_ms: stepMs, kind: 'Jump' }`, else there is no slot;
    returns `true`.
- `dropRejected(seq, epoch)` removes that pending op when `epoch` is the instance's own (returns
  whether it removed one); the caller then reconciles, which takes the correction path.
A test may inject a small fake `applyMoveDated` (for example: a turn when the input is `Face` of
an unfaced direction, 150 ms; otherwise a step of 200 ms that moves one tile; `start = prev ?
max(prev.start_ms + prev.dur_ms, now) : now`; throws `'too early'` when `start > now + 550`) and
a matching fake `applyMove`. Tag these `[wr261204-x2.1]`.

### C5 client — `client/src/shell/movement.ts`, cadence mode (tests in `movement.test.ts`)

The existing tests of `movement.test.ts` describe the ack-paced sender. Make the file's module
loader pin the sender: `fresh()` keeps its meaning for every existing test by stubbing
`vi.stubEnv('VITE_MR_MOVE_SENDER', 'ack')` before the imports, and a new loader (e.g.
`freshCadence()`) stubs `'cadence'`. Change no assertion of an existing test. Do the same in any
other test file of this brief that loads `shell/movement` or boots `main.ts`
(`movement.slowLink.test.ts` is entirely ack-era: pin it to `'ack'`).

New exports (all else exists and keeps its meaning):
```ts
export function unsettledStepCount(): number;      // Step calls of this connection not yet settled
export function estimatedLeadMs(now: number): number;
export function zoneSwapHeld(): boolean;           // a zone switch is waiting for the own slide
export function introHeld(now: number): boolean;   // a battle's first show should wait
export let holdReplayRejectCount: number;          // refusals of a kept press sent later
export function resetSenderForReconnect(sameIdentity: boolean): void;
export function noteRejoinHydrated(rowsAlive: boolean): void;
```
(`EXPORTS` in `movement.test.ts` lists the module's exports: add these.)

Frame = one call of `stepWorldFrame(now)`. In cadence mode a frame does, in order: drain; perform
a held zone switch or release a battle intro that is due; `releaseIfLetGo`; send a kept press if
one can go, else apply the held-step rule; drain again (skipped when the first drain moved the
tile); draw.

**Held-step rule (x2.1).** The frame sends `Step(d)`, `d = held.committedActive(now)`, when all
hold: the movement gate is open; the predictor is seeded; `now >= predictor.chainEndMs`; fewer than
2 `Step` calls are unsettled and fewer than 3 inputs of any kind are unsettled; the own avatar
has been drawn by an earlier frame since the last prediction reset or seed; no warp is awaited and
no zone switch is held (below); `estimatedLeadMs(now) <= 490`; and, when the step would land on a
warp tile of the drawn zone, `estimatedLeadMs(now) <= 100`.
- `sendIntent(input)` (a press calls it with `Face`): predicted with `predictor.enqueue(input,
  performance.now())` and sent, both or neither. A `Step` is refused (nothing predicted, nothing
  sent, `moveSendCount` unchanged) while 2 `Step` calls are unsettled; any input is refused while
  3 inputs are unsettled.
- `reconcileFromStore()` sends nothing in cadence mode, whatever the row says (also on a
  correction with a committed hold).
- Worked example, 60 Hz frames at `T, T+16.7, …`, own character seeded at rest facing East, an
  open run of floor to the east, promises settled at once: press East at `T` (`sendIntent({Face:
  'East'})` and `held.press('East', T)`) → 1 send (`Face`); no further send on any frame before
  `T+200`; the first frame at or after `T+200` sends `Step:East` (send 2); the first frame at or
  after `T+400` sends send 3; and so on, one per 200 ms. The predicted tile advances by one on
  the frame that sends. With promises never settled, sends 2 and 3 go out (two `Step` calls
  unsettled) and no fourth send happens on any later frame until one settles; on the first frame
  after one settles (and at or after the chain end) the next goes. The same at 30 Hz (33.3 ms).
- A tap (release before 150 ms) sends only its `Face`. A press of an unfaced direction is a turn:
  its slot is 150 ms, so with the key held the `Step` goes on the first frame at or after
  `press + 150`.
- A key pressed mid-slide: `Face(d2)` is sent at once; the predicted facing changes on the first
  frame at or after the running slot's end; `Step(d2)` goes on the first frame at or after that
  end + 150 (hold committed).

**The lead estimate (x2.8).** The sender logs each input it sent on this connection (kept to the
last 8): its kind and duration (from the dated rule), send time, and settle time once its promise
resolves; a rejected input leaves the log. `rt` is the smallest `settle − send` seen on this
connection (0 before any). The estimated accept time of a logged input is `settle − rt/2` when
settled, `send + rt/2` when not. Replaying the wasm `next_slot` over the log in order with those
accept times (a refused one skipped) gives an estimated chain end `E`; `estimatedLeadMs(now) =
max(0, E − (now + rt/2))`, and 0 with an empty log. It reads no row: feeding the store any own
or remote row (any `moveStartedAtMs`, `ackedSeq`, `writtenAtMs`, tile) and reconciling leaves the
value for a given `now` unchanged.
- Worked example for a held door step. Path `A → B → C → W` along `d`, `W` a warp tile. A first
  input settled in 10 ms earlier gives `rt = 10`. Press `d` at `t0` (the `Face` steps to `B`), the
  `Step` to `C` goes on the first frame at or after `t0+200`; neither promise settles until
  `S = t0+390`, when both resolve. Estimated accepts are `S−5` for both, so the estimated slots
  are `[t0+385, t0+585]` and `[t0+585, t0+785]`, `E = t0+785`. The own slide onto `C` ends at
  `t0+400`; the `Step` onto `W` is not sent on any frame while `785 − (now + 5) > 100`, i.e.
  before `now = t0+680`, and is sent on the first frame at or after it. A step that does not land
  on a warp tile is sent on the first frame at or after `t0+400` in the same situation.
- Find `W` and the run from the built map at run time (`wasm.zone_map(0).warps`, `walkable`): do
  not hard-code a tile. Existing tests in the file show how the own row is placed and a link's
  `enqueueMove` is settled on demand.

**The awaited warp and the kept press (x2.12).** When a sent input moves the head onto a warp
tile of the drawn zone, the sender awaits the warp: no held step is sent, and a press
(`sendIntent` with a `Face`) is kept, not sent or predicted (`moveSendCount` unchanged). A later
press replaces a kept one. The wait ends at the zone switch, on a correction, or 1,000 ms after
that move's slot ends. A kept press is sent once, on the first frame it can go (seeded, drawn
since the reset, nothing awaited or held, fewer than 3 inputs unsettled, lead at most 490); when
its promise rejects, `holdReplayRejectCount` rises by one.

**The held zone switch (x2.12).** `switchZone(z)` for a zone other than the drawn one (called by
`onOwnWarp` on the row's update and by `reconcileFromStore` on every batch) does not switch while
the own slide is still drawn: while the predictor holds a move not yet begun, or `now <
tileChangeAt + 200 + frameMs()`, where `tileChangeAt` is the clock reading of the frame on which
the predicted tile last changed. It records the zone (`zoneSwapHeld()` is true, `rawMap.zone_id`
unchanged) and the frame loop performs the switch on the first frame at or after that time, and
never later than `rowAt + 200 + 150 + 2 * frameMs()`, `rowAt` being the clock reading of the first
deferred `switchZone` call. With no slide running (`tileChangeAt + 200 + frameMs() <= now` and
nothing scheduled) the switch is immediate, as today. While held: the own entity is still in
`lastRendered` every frame (drawn from the prediction, although its row is in the other zone);
`reconcileFromStore` does not reseed; `switchZone` of the drawn zone drops the pending one. After
the switch the first frame reconciles (seeds) from the row; the kept press, if any, goes on the
frame after.

**The battle intro (x2.12).** `introHeld(now)` is true while the predictor holds a move not yet
begun or `now < tileChangeAt + 200 + frameMs()`, and never beyond `firstAskedAt + 200 + 150 +
2 * frameMs()` (`firstAskedAt` = the first call that returned true since it last returned false).
`client/src/shell/battleFrame.ts` gains `export function installIntroHold(held: (now: number) =>
boolean): void`; `refreshBattle()` asks it (with `performance.now()`) before a battle view's first
show (no battle view visible) and shows nothing while it answers true; a battle view already
visible is never hidden by it. The frame loop calls `refreshBattle()` on the first frame
`introHeld` turns false after having been true. Test the predicate in `movement.test.ts` and the
gate in `client/src/shell/battleFrame.test.ts` (read how that file stages a battle).

**Reconnect (x2.11).** `resetSenderForReconnect(sameIdentity)`: `unsettledStepCount()` is 0; the
log and `rt` are empty; a promise of a call made before it settling later changes no count; a
kept press, an awaited warp and a held zone switch are dropped; an owed release is forgotten.
After it and a fresh seed, a press and hold walk as in x2.1 (with `held` pressed again: the
prediction reset clears held keys). `noteRejoinHydrated(rowsAlive)`: sends exactly one
`releaseMove` (`releaseSendCount` + 1) when the last `resetSenderForReconnect` was called with
`true`, `rowsAlive` is true, and no `Face` or `Step` has been sent since that reset; in every
other case (never reset: a first connection or a second tab; `sameIdentity` false; `rowsAlive`
false; a press already sent) it sends none. A second call sends none.
`client/src/main.ts` wiring (test in `main.reconnectStack.test.ts`, its existing harness):
`onReconnect(id)` calls `resetSenderForReconnect(id === the identity held before this callback)`
beside `owed.clear()`; `onHydrated` calls `noteRejoinHydrated(store.player(identity) !==
undefined)`; `main()` calls `installIntroHold(introHeld)`. Observable there: on a reconnect whose
snapshot holds the own player row, exactly one `releaseMove` reducer call on the new link; none
when the snapshot holds no own player row; none on the first connection.

## Scope of each run

- **Run A (core):** C1, C3, C4. Files: `game-core/src/world.rs` (tests module only),
  `client/src/shell/config.test.ts`, `client/src/prediction/predictor.test.ts`.
- **Run B (shell):** C5. Files: `client/src/shell/movement.test.ts`,
  `client/src/shell/movement.slowLink.test.ts` (the `'ack'` pin only),
  `client/src/shell/battleFrame.test.ts`, `client/src/main.reconnectStack.test.ts`.
