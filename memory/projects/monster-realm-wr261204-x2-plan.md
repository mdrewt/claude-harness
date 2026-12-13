# wr261204-x2 — plan (base master d2573ed1, worktree `.claude/worktrees/wr261204-x2`)

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-x2; movement design §5
(`specs/monster-realm-v2/movement-design.md`); decision monster-realm#974.

## Measured before planning

- Probe: `MOVE_APPLY = Accept` in `game-core/src/world.rs`, workspace nextest with `open_join`:
  4291 of 4292 pass; the one red test is game-core's own pin
  (`the_shipped_move_apply_mode_is_tick_wr261204_x1`). The server suites pin their mode.
- `mr-touches widen` granted: `client-wasm/src/lib.rs`, `game-core/src/lib.rs`,
  `sim-harness/src/bin/parity_vectors.rs` (the one dated-move function and its parity case, build
  note n4) and `server-module/src/movement.rs` (the server calls that function; no logic change).
- wr261204-x measured why Accept failed with the ack-paced sender: the ack arrives with the first
  tick after accept, so steps leave early and a quarter of them are dated more than a step ahead.

## Shape

Functional core: game-core `apply_move_dated` (apply, kind, date in one call) and the predictor's
dated mode (pure, injected rule). Imperative shell: `shell/movement.ts` (the cadence sender, the
unsettled count, the lead estimate, the effect hold, the reconnect reset), `main.ts` wiring.

### 1. game-core (`world.rs`, re-exported in `lib.rs`)

```rust
pub struct DatedMove { pub state: CharacterState, pub slot: Slot }   // serde, Copy, Eq
pub fn apply_move_dated(state: &CharacterState, prev: Option<Slot>, input: MoveInput,
                        map: &TileMap, now_ms: i64) -> Result<DatedMove, TooEarly>
```
`apply_move(state, input, map, now)`, then `move_kind`, then `next_slot(prev, kind, now)`; the
returned state's `move_started_at` is the slot start; `slot = { start, kind.dur_ms(), kind }`.
`MOVE_APPLY = Accept`; the pin test becomes `the_shipped_move_apply_mode_is_accept_wr261204_x2`.
`server-module/src/movement.rs::apply_at_accept` calls it in place of its three inline calls.

### 2. client-wasm

`apply_move_dated(state, prev, input, now: f64) -> { state, slot }` over the active zone's map
(the map lookup shared with `apply_move`); throws the string `"too early"`. `effect_lead_ms()` is
not exported: the client's constant is its own `EFFECT_SEND_LEAD_MS = 100` (`shell/config.ts`).
Parity: `parity_vectors -- dated` prints native cases (state, prev, input, now, out as JSON);
`evals/prediction-parity.eval.mjs` feeds each through the wasm export and compares, with its own
proof-of-teeth.

### 3. `shell/config.ts`

`resolveMoveSender(raw, isDev, warn): 'cadence' | 'ack'` over `VITE_MR_MOVE_SENDER` (unset or empty
is `'cadence'`; a value that is neither throws in a dev build and, in a production build, is
reported through `warn` and read as `'cadence'`, the shape of `resolveRemotePlayback`), exported
`MOVE_SENDER`; `TURN_MS = turn_ms()`; `EFFECT_SEND_LEAD_MS = 100`.

### 4. `prediction/predictor.ts` — dated mode

`new Predictor(applyMove, stepMs, queueCap, pendingCap?, applyMoveDated?)`. With the fifth
argument the instance is dated:

- `enqueueDated(input, now): IntentToSend | undefined` — applies the injected rule to the head
  state (the state after every move sent) with the chain's latest slot; records the pending op;
  schedules `{ state, startMs }`. Declined (`undefined`, no seq used): no head yet, pending at its
  cap, or the rule answers `"too early"`.
- `drain(now)` — `snapped` as today; every scheduled move with `startMs <= now` becomes
  `predicted`, in order; with nothing scheduled and the latest slot ended, `predicted.action`
  becomes `Idle`.
- `reconcile(baseline, authQueue, ackedSeq, now)` — drops acked pending; replays `authQueue` then
  the pending inputs over the baseline with `applyMove`. No `predicted` yet: seed (`predicted` =
  head = the replay, no slot), `false`. Replay tile and facing equal the head's: nothing else
  changes (the chain keeps its dates), `false`. Otherwise a correction: scheduled moves dropped,
  `predicted` = head = the replay stamped `now`, the latest slot becomes
  `{ now, stepMs, 'Jump' }` (the corrective slide runs out before the next move starts), `true`.
- getters: `chainEndMs` (the latest slot's end; `-Infinity` with none), `head` (the head state).
  `outstandingSteps`, `queueDepth`, `lastQueuedDir` keep answering (pending count, scheduled
  count, the last sent direction).
- `enqueue` on a dated instance and `enqueueDated` on an undated one throw (a wiring error).

### 5. `shell/movement.ts` — the cadence sender (`MOVE_SENDER === 'cadence'`)

- `sendIntent(input)`: predicts with `enqueueDated(input, performance.now())`. A `Step` is
  declined, unpredicted, while two `Step` calls are unsettled (`unsettledSteps`, counted from the
  call to the promise settling either way, per connection). A `Face` or `Jump` is never counted.
- `stepWorldFrame(now)`: drain; release a due effect hold; `releaseIfLetGo`; then, through the
  movement gate, `Step(held.committedActive(now))` when `now >= predictor.chainEndMs`, fewer than
  two steps are unsettled, the head is not on a warp tile of the drawn zone, and, when the step
  would land on a warp tile, `estimatedLeadMs(now) <= EFFECT_SEND_LEAD_MS`; then a second drain so
  a step dated at or before `now` is drawn from this frame.
- `reconcileFromStore` sends nothing in this mode; `owed` is still kept (unused by the gate).
- Lead estimate (x2.8): a log of the last 8 own moves `{ kind, sentAt, settledAt? }` and the
  smallest round trip of the connection. `estimatedLeadMs(now, dir)` replays wasm `next_slot` over
  the log with accept time `settledAt - rt/2` (settled) or `sentAt + rt/2` (unsettled), a move the
  replay refuses being skipped, then dates the candidate at `now + rt/2`; the lead is its slot
  start less that accept time. With no round trip yet `rt = 0`. Reads no row.
- Reconnect (x2.11): `resetSenderForReconnect()` (called by `main.ts` `onReconnect` beside
  `owed.clear()`): a new sender generation (a promise of an older one changes no count),
  `unsettledSteps = 0`, the log and round trip cleared, any effect hold dropped, `releaseOwed`
  cleared, the rejoin release armed. `noteRejoinHydrated(rowsAlive)` (called by `main.ts`
  `onHydrated` with `store.player(identity) !== undefined`, read before the join answers): armed,
  rows alive and no `Face`/`Step` sent since the reset → one `releaseMove`; disarms either way. A
  first connection never arms.
- Own effect hold (x2.12): `switchZone(z)` for a zone other than the drawn one, while
  `now < predictor.chainEndMs + frameMs()`, records the pending zone and returns; the frame loop
  performs the switch on the first frame at or past that time, or at the cap `rowAt + STEP_MS +
  TURN_MS + 2 * frameMs()`, whichever is first, then reconciles. While it is held the own row
  (already in the new zone) is still drawn in the drawn zone from the prediction, and
  `sendIntent` keeps the last press instead of sending it; the press is replayed once after the
  switch, and a refusal of that replay counts in `holdReplayRejectCount`. Battle intro:
  `battleFrame.refreshBattle` asks an installed predicate before a battle view's FIRST show
  (`installIntroHold`, wired by `main.ts` to `movement.introHeld`); the same time rule; the frame
  loop calls `refreshBattle()` on release.
- `'ack'` keeps today's code path unchanged (the slow-link step, `owed`, the divergence re-issue).

### 6. Tests (tester, opus; the implementer edits none)

New, tagged `[wr261204-x2.N]`: `movement.test.ts` (x2.1 at 60 and 30 Hz frame schedules, x2.8,
x2.11, x2.12), `main.reconnectStack.test.ts` (x2.11 wiring), `predictor.test.ts` (dated mode),
`config` resolver (in `movement.test.ts`'s registry or a `config` sibling test), game-core
`world.rs` tests for `apply_move_dated` and the mode pin, client-wasm export test.
Existing suites that pin ack-paced behaviour and go red under the new default are pinned to
`VITE_MR_MOVE_SENDER=ack` by the tester, from the red list the orchestrator measures after the
implementation; no assertion in them changes.

### 7. Rig (scratch, never committed; `gates/wr261204-x.a0-rig` scripts)

Order (the deciding cell first): one paired cell, base d2573ed1 beside head, 100 ms each way,
60 Hz, 40 walks → `cornerOvershoot`, compressed share, aborted. Then batch a (none/100/150 ×
60/30), the jittery links, the stall rows, the send-pipeline probe.
Kill: a walk past its corner, or a bound of x2.2–x2.5/x2.7 missed → the PR ships `MOVE_APPLY =
Tick` and `MOVE_SENDER` default `'ack'` with the numbers, the measured gates DEFERred.

### 8. Docs (doc-keeper + orchestrator, after the rig decides)

`docs/remote-timeline.md` (the paired run; x's numbers kept), `docs/send-pipeline-depth.md` (the
probe), DECISIONS "Held keys: commit threshold and warp continuity" and "Movement intent is
private; the tick publishes it" (Accept in use; no own PROTOCOL_VERSION: the numbers follow wire
entries, entry 12 equals 11, and no client code reads `move_started_at_ms` to draw or predict),
ARCHITECTURE "Movement".

## Ledger

| Gate | CHECK |
|---|---|
| x2.1, x2.8, x2.11, x2.12 (vitest halves) | vitest JSON report of the named files, tag count, 0 failed, 0 pending |
| x2.2 | rig first-pixel medians (MANUAL, doc line) and `tap-to-turn.spec.ts --repeat-each=10` log |
| x2.4, x2.5, x2.7 | MANUAL: doc table lines, the paired run |
| x2.3, x2.6, x2.9, x2.10 and x2.12's rig half | need rig rows that do not exist (turn-then-tap pairs, the accepted-past-row count, the door rows of wr261204-v.6). Built if the budget holds after the deciding runs; otherwise DEFER -> backlog with the unit evidence named. |

## What may not be met (challenge these)

1. The door rows of `wr261204-v.6` were never built (v deferred them to x, x to x2). x2.9, x2.10's
   door half and x2.12's rig half depend on them.
2. x2.12's encounter half holds the battle view, not the frame stack: `shell/frames.ts` is outside
   `touches:`, so the stack takes the battle base when the row arrives and the movement gate
   closes then; only the view waits.
3. A press during an encounter hold never reaches `sendIntent` (the router sends it to the battle
   base), so only a warp hold has a press to replay.
4. A client at protocol 11 or 12 with the ack-paced sender is still admitted by an Accept server
   and draws the corner overshoot wr261204-x measured for its watchers. Nothing is deployed
   (operator choice #873); recorded, no number raised (DECISIONS "The module publishes its protocol
   numbers" rules out raising the oldest served protocol for a change that breaks no entry).
5. The refusal texts `"moving"`, `"too early"`, `"effect pending"`: movement refusals stay silent
   by design; `"moving"` reaches the PvP/trade/talk callers, whose text lives in the i18n catalogs
   outside `touches:` (residual R-wr261204-x-NOTE740EC5 stays open).

## After the plan review (reviewer + red-team, 2026-12-11) — these replace the lines above where they differ

- **A separate class.** `DatedPredictor` in `predictor.ts` (same read surface as `Predictor`:
  `predicted`, `pendingCount`, `queueDepth`, `outstandingSteps`, `lastQueuedDir`, `seedSeq`,
  `dropRejected`, `drain`, `reconcile`; plus `enqueue(input, now)`, `chainEndMs`, `head`).
  `Predictor` is not edited. `movement.ts` builds one or the other by `MOVE_SENDER`
  (`resetPredictionState` too).
- **Reconcile details.** "Latest slot ended" is true with no slot. A correction that keeps the
  tile (facing only) leaves no slot; one that moves the tile leaves `{ now, stepMs, Jump }`
  (a client-made slot: plan-delta).
- **The lead estimate is the sender's one guard against a server refusal.** `estimatedLeadMs(now)`
  = `max(0, estimated server chain end − (now + rt/2))`, the chain end from replaying wasm
  `next_slot` over the log (kind and duration taken from the `DatedMove` the wasm rule returned;
  a rejected move leaves the log; times floored). Uses: a step onto a warp tile waits while it is
  over `EFFECT_SEND_LEAD_MS`; ANY input waits while it is over `TOO_EARLY_MS − 60` (a press is
  kept and sent on the first frame it is not; a held step simply goes on a later frame). Without
  this a turn pressed early in a slide after a stall is dated up to `600 − RTT` ms ahead and
  refused `"too early"` on a fast link (red-team simulation: 5–25 % of such taps). x2.1's "on
  that frame" therefore has one exception, stated in the PR: a step the server would refuse.
- **At most three inputs unsettled** (two `Step` calls and one other), counted by promise: a
  fourth `Face`/`Jump` is declined unpredicted. Bursts after an uplink stall then fit `TOO_EARLY`.
- **`sendIntent` predicts only after the live link is known** (no pending op without a call).
- **Warp guard.** `awaitingWarp` is set when a sent move enters a warp tile (the head's tile
  changed and is a warp of the drawn zone), cleared by the zone switch, a correction, or 1 s
  after that move's slot ends. While set: no frame-loop step, and a press is kept, not sent
  (the server applies it in the other zone or refuses it). Standing on a warp tile by any other
  route does not block walking off it.
- **One kept press.** A press that cannot go now (awaiting a warp, a held zone swap, the lead
  over the bound) replaces any earlier kept one and is sent once on the first frame it can; a
  refusal of it counts in `holdReplayRejectCount`. It is sent after the seed reconcile.
- **The hold's time rule.** Held while the predictor has a scheduled move not yet begun, or
  `now < lastOwnTileChangeAt + STEP_MS + frameMs()` (the frame the drawn slide began, not the
  slot), capped at `rowAt + STEP_MS + TURN_MS + 2 * frameMs()`; `rowAt` is stamped at the first
  deferral only; a switch back to the drawn zone drops the pending one.
- **Drawing while held.** `stepWorldFrame` hands the resolver the own character with its row's
  zone rewritten to the drawn zone while a swap is pending (`renderResolver.ts` filters by zone
  before it asks whose row it is, and is outside `touches:`); a test asserts the own entity is in
  `lastRendered` during the hold.
- **No step on a frame that has not drawn the own avatar since a reset.** After a zone switch,
  a reconnect or a seed the frame loop sends no step until one frame has resolved the own entity
  (else the slide clock is seeded a tile on and the destination tile is never drawn). The second
  drain is skipped when the first one moved the tile.
- **Battle intro.** The predicate is asked before any first show (tactics shell arm included).
  It holds any battle's first show while the own chain runs, not only an encounter's
  (recorded). The frame stack is not held; a bare battle base with no view already exists today
  for a battle whose tactical row is late.
- **Reconnect.** `resetSenderForReconnect(sameIdentity)`: the rejoin release is armed only when
  the identity is the one the dropped connection had. Limits recorded: a live second tab of the
  same identity has its hold cleared for one tick by that release; a rejoin onto live rows does
  not know the server's leftover chain (up to `TOO_EARLY_MS` ahead), so its first door step can be
  deferred by the server.
- **e2e.** `MOVE_SENDER` is fixed per build, so no e2e spec can pin `'ack'`: the three declared
  specs are restated for the cadence sender by the tester; any other spec that goes red is
  widened with its red run as proof.
- **Kill gates.** x2.2–x2.5, x2.7, x2.9, x2.10, x2.12 all decide the mode. The rig gains a
  turn-then-tap row (x2.3) and door rows (x2.9, x2.10, x2.12); x2.10's jittery-link half needs no
  door row. Any kill gate still unmeasured at the PR is DEFERred AND put to the operator with
  `mr-ask-drew` (non-blocking), with the flip named as the default he may overrule.
- `MOVE_APPLY`'s doc comment in `world.rs` is rewritten with the constant.
