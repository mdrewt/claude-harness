# wr261204-d — plan (slow-link walking speed)

Base: `origin/master` @ 371fa265. Worktree `.claude/worktrees/wr261204-d`, branch `slice/wr261204-d`.
Spec: `M-weekly-review-2026-12-04.spec.md` §wr261204-d. Declared touches:
`client/src/shell/movement.ts`, `docs/send-pipeline-depth.md`.

## Measured first (scratch probe, rebuilt from the doc's "How to repeat")

Scratch worktree of 371fa265 with a runtime switch, own SpacetimeDB 2.16.1 on :3741, headless
Chromium, the walker's socket behind `page.routeWebSocket` delay lanes, six probe copies at once.

- Baseline reproduced: one step in flight walks 2.50 tiles/s with a 200 ms own-avatar stop on
  every tile at 100 ms and 150 ms each way (18.00 stand-stills of 100 ms or more per 20-tile walk),
  60 Hz and 30 Hz. At 92 ms it is the same; at 85 ms 0.67 per walk; at 75 ms 0.17.
- Prototype (below): 5.00 tiles/s and 0.00 stand-stills of 100 ms or more in the steady walk at
  75, 85, 92, 100 and 150 ms each way, 60 Hz and 30 Hz; 0 of 30 mid-walk turns refused at local,
  100 and 150 ms; local hold table identical to one step in flight; the early path sent nothing on
  a local link (0 early sends in every local cell).
- A rejected variant: holding the first early step until one step interval after the press
  (instead of the commit threshold) made the step miss its tick when the press's own input was
  drained within about 20 ms of arriving: a 200 ms stall in about one walk start in ten. The
  early step goes at the commit threshold.
- A limit of two inputs in flight: at 150 ms each way the third input of a walk cannot leave
  before the first row arrives (300 to 500 ms after the press), so about one start in four
  pauses once for 100 to 150 ms between its first tiles. At 100 ms the pause stays under 50 ms.
  Removing it needs a third input in flight, which the predictor's bound (the server's queue cap,
  2) rules out: that is a design question, not this slice.

The remedy changes no server code and no queue: the slice proceeds.

## The change (client only, `shell/movement.ts`)

Frame-loop emitter only. The divergence emitter keeps `=== 0` (the teleport bound).

```
depth1 = predictor.outstandingSteps === 0 && owed.count === 0            // today, unchanged
ahead  = !depth1
      && predictor.outstandingSteps <= 1 && owed.count <= 1              // one input unanswered
      && rtt !== undefined && rtt >= STEP_MS - SEND_AHEAD_MARGIN_MS      // the link needs it
      && now - ownRowAt + rtt >= STEP_MS + SEND_AHEAD_GUARD_MS           // lands after the tick
      && predicted tile is not a warp tile                              // no input across a crossing
send when (depth1 || ahead) && movementGate() && reissueDir(...) !== undefined
```

`predictor.outstandingSteps` counts every unanswered input (a `Face` too) plus the server's
published queue, so "one input unanswered" covers a press's turn: a walk's first step leaves at
the commit threshold behind the press's `Face`.

- `rtt`: the smaller of the last two `enqueueMove` round trips (the reducer call's promise, the
  sample `telemetry.recordRtt` already takes). Undefined until two samples: one step in flight.
  The smaller of two keeps one late reply on a local link from opening the second step.
- `SEND_AHEAD_MARGIN_MS = 50`: one step in flight starts to miss ticks once the round trip plus
  the wait for a frame passes `STEP_MS`; 50 ms covers a 30 Hz frame. Below `STEP_MS - 50` the
  gate is today's, so a local link (and 60 ms each way) sends exactly what it sends today.
- `ownRowAt`: when the own character row last changed (tile, facing, action, published queue
  length, ack, zone) — every such change is written by the zone's movement tick, so it dates the
  tick. `now - ownRowAt + rtt >= STEP_MS + guard` holds the early step until it lands after the
  tick that drains the input before it: the server's queue then holds one input of the walk at a
  time and a press has room. With a round trip of `STEP_MS` or more the wait is zero. With no
  recent row (a walk's start) it is zero too: the early step leaves at the commit threshold.
- Warp guard: when the predicted tile is a warp tile, no early step. `reissueDir` holds a
  same-direction step back while one is still queued locally, so `predicted` is where the input
  in flight lands. A zone crossing has what it has today in flight; without the guard the avatar
  is predicted one tile past the door before the zone switch.
- `SEND_AHEAD_GUARD_MS = 25`: the estimate is two samples and a tick is not exactly on time. An
  early step that lands before the tick leaves the server holding two inputs of the walk until
  it, and a press in that moment is refused. 25 ms covers about 10 ms of jitter on each leg; it
  costs at most 25 ms once, at a walk's start, on round trips under 225 ms.
- No server change, no predictor change, no new module: state is three module-scope values in
  `shell/movement.ts` (the two samples, `ownRowAt`), set in `sendIntent`'s `.then` and in
  `reconcileFromStore`.

## Functional core / shell

The decision is a pure predicate over five numbers and one boolean; it lives as a file-local
function in `shell/movement.ts` (YAGNI: one caller). The gating tests drive the real module
through its existing exports (`sendIntent`, `stepWorldFrame`, `reconcileFromStore`, the store,
a fake link whose `enqueueMove` promises the test settles), against a modelled server and link on
a stubbed clock — no new export, no test-only hook.

## Tests (tester, opus; never the implementer)

`client/src/shell/movement.slowLink.test.ts` (sibling test of the declared file), a deterministic
discrete-event simulation: server model (private queue cap 2, monotonic seq guard, 200 ms tick,
one drain per tick, Idle normalisation, publish-on-change, the wasm `apply_move` rule), a delay
link (each way), a 60 Hz or 30 Hz frame loop, key press/release through `sendIntent` + the held
stack as `shell/input.ts` does it.

| Gate | Test asserts |
|---|---|
| X1 | 100 ms each way: a step drained on every tick from the walk's second step to release; no own-avatar stand-still of 100 ms or more from first movement to release; 60 and 30 Hz, swept press phase, facing and turn starts |
| X2 | 150 ms each way: a step drained on every tick; no stand-still of 100 ms or more after the first acknowledgement row |
| X4 | no frame moves the own avatar 0.9 tile or more: local at 60 Hz; 100 and 150 ms at 60 and 30 Hz; swept phase, both starts |
| X5 | a second direction pressed mid-walk is never refused and the server never holds two inputs of the walk: local, 85, 100, 150 ms; swept phase |
| X6 | local and 60 ms each way: every continuation step leaves with no earlier input unanswered (also with one late reply); holds of 120/180/250 ms travel at most 1/2/3 tiles (facing) and 0/1/2 (turn) |
| W  | (design contract, no ledger gate) the step behind one that lands on a warp tile waits for its acknowledgement |

One Playwright spec, `client/e2e/slow-link-walk.spec.ts` (widen): a held walk through the real
client, SDK and server over a 150 ms each-way socket covers well over the tiles one step in
flight can (a bound between 2.5 and 5 tiles a second, so machine load cannot flip it). It protects the
one thing the simulation fakes: the SDK settling the reducer promise on the server's reply (the
round-trip sample). Runs in the remote e2e job; run locally red on master and green on the slice.

## Ledger

X1, X2, X4, X5, X6: vitest CHECKs over the whole test file (JSON report, exit status, counters,
each required title passing exactly once). X7 (doc re-pointed and records the change): MANUAL.
X3 (150 ms: no stop between tiles, the walk's start included): DEFER -> backlog
[netcode-determinism/LOW], gap named (the start pause above; needs a third input in flight).

## Docs (in touches or lines the diff makes false)

- `docs/send-pipeline-depth.md`: re-point the emitters to `client/src/shell/movement.ts`; the
  verdict and "What a later change must hold" now record the shipped remedy, its measurements
  (walk, turn, hold, teleport tables at the new commit), its named limits (start pause at
  150 ms; an uneven link; a battle that starts under the second step refuses it; no early step
  onto a warp) and how to repeat.
- `docs/DECISIONS.md` "Held keys" (lines the diff makes false): one step in flight, plus a
  second from the frame loop on a slow link; the "Rules out" line.
- `ARCHITECTURE.md` "Prediction and reconciliation" sentence on the continuation gate.
- Comments in `shell/movement.ts`, `prediction/predictor.ts` (`outstandingSteps` doc),
  `prediction/owedInputs.ts`, `prediction/movementSim.test.ts` header where they state the gate.

## Found while planning (after the measurement)

- `client/e2e/remote-walk.spec.ts`, held walk: its fixture holds every send of the walker until
  the walker's own row is Idle, and releases all held sends at once. Each held step's reply then
  takes over 200 ms, the estimate passes the threshold, the walker sends a second step behind the
  first, both are released on one Idle row and land in one tick: the spec's own PRECONDITION (an
  Idle row between position changes, changes two steps apart) fails. Expected red once the change
  is in; the proof is running it. Then `mr-touches widen` with that red run, and the tester makes
  the fixture release one held send per Idle row (the stream it means to produce). No assertion
  changes.
- A second direction pressed within about 200 ms of a walk's first press, on a slow link: for
  under 50 ms in about one start in four the server's queue holds the press's `Face` and the
  walk's first step, and refuses a third input. The refusal is silent, and the held key walks the
  new direction at its commit threshold. Named in the doc; X5 covers presses once the walk's
  first step is acknowledged.
- The round-trip sample includes the main thread's delay before the reply's microtask runs. Two
  inflated samples in a row on a local link open the early step for one send (the next sample
  closes it): one tile further on release, at most, under a stalled main thread. Named in the doc.

## What might not be met (named now)

- X3 as above (DEFER).
- An uneven link (40 to 120 ms): measured 4.6 tiles/s with 2.5 stand-stills per walk against
  3.9 and 4.8 — better, not remedied; outside the EARS; recorded in the doc.
- A wild battle that starts under the second step: the server refuses that step ("cannot move
  during an ongoing battle"), the predictor drops it and the avatar slides back one tile as the
  battle frame opens. Named in the doc; no extra code.

## Order

plan review (reviewer + red-team) → tester (red proven on master by the orchestrator) →
implement → targeted vitest → lens batch → `just ci` → `mr-gates check` → PR.

## Plan review (reviewer + red-team), outcomes

No blocker. Taken:
- The guard gets a value (25 ms) and a reason, a test pins it (X5 under jitter), and the band
  runs (75 to 100 ms each way: walk, turn, press) are measured again with it.
- X3 now names both walk-start limits (the pause at 150 ms; a second direction pressed before the
  first acknowledgement) and defers as a design residual, MED: the bound that blocks it is the
  predictor's, not the server's.
- X5 says "whose first step the server has acknowledged"; X4 says local 60 Hz, with local 30 Hz
  resting on X6 and the measured samples.
- `queueDepth === 0` is dropped (no stated failure).
- Tests added to the brief: a battle that refuses the early step (one-tile slide back, no snap,
  nothing left owed), the warp contract (proved red without the guard), asymmetric links, jitter,
  a batch that does not change the own row, a link that turns fast or slow, a slow-link hold
  travels no further than a local one, an upper bound on speed in the steady walk.
- Named, not coded: a wild battle under the early step (full speed through grass is the default;
  the operator may overrule it); a reply slow for the server's or the main thread's reasons opens
  the early step until one fast reply; the first early step after a zone crossing is timed off
  the tick of the zone left.
- Docs made false, added to the list: ARCHITECTURE.md's "turns, waits for the row that drains the
  Face, then walks" and "behind the same checks"; the DECISIONS "Why" paragraph; `predictor.ts`
  comments at the gate; `movement.ts` comments at both emitters. `owedInputs.ts` is not edited.
- e2e: a literal bound (3.5 tiles a second, from the third tile), a precondition on the measured
  delay, and no refused input.
