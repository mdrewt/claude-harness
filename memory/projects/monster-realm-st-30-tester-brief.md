# st-30 tester brief — `client/src/shell/movement.ts` (refactor, tier hard)

You write the gating tests for a behaviour-preserving extraction. You have no shell: write the files, and the
orchestrator runs every red and green proof. Write directly in the slice worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-30` (paths below are relative
to it). Read `standards/testing-tdd.md` §Behavior-preserving changes
(`/home/mdrewt/projects/ai-apps/claude-harness/standards/testing-tdd.md`) first.

## What moves

28 top-level names leave `client/src/main.ts` for a new `client/src/shell/movement.ts`, with their bodies byte-identical
(read them at base, `git show 5fcb3dd6:client/src/main.ts`, or the copy at `/tmp/st-30-work/base-main.ts`):
`rawMap` (:452-453), `telemetry`, `frameWindow` (:505-508), `applyMove`, `predictor`, `owed`, `resolver`, `renderer`,
`lastCamX`, `lastCamY`, `sawFractionalOwnMotion`, `lastRendered` (:529-552), `worldRevealed` (:1969-1972),
`resetPredictionState`, `zoneSyncFailureCount`, `zoneWarpsById`, `zoneWarps`, `switchZone`, `reconcileFromStore`
(:1974-2154), `lastSentSeq`, `MOVE_REJECT_POLICY`, `moveRejectLimit`, `moveSendCount`, `moveRejectCount`,
`noteMoveRejection`, `sendIntent`, `step`, `jump` (:2169-2269). Five owner functions take over the writes `main.ts`
made: the world step of the frame loop (:4470-4544, verbatim), the DEV setter (:3264-3270), the scope callback's
assignment (:4182-4186), the renderer mount (:3763), the telemetry mount (:4037).

## Contracts

**Module:** `client/src/shell/movement.ts`, imported in tests as `./movement`.

**Runtime exports — exactly these 21, no others** (sorted):
`adoptRenderer`, `adoptTelemetry`, `jump`, `lastRendered`, `moveRejectCount`, `moveSendCount`, `owed`, `predictor`,
`rawMap`, `reconcileFromStore`, `renderer`, `resetPredictionState`, `revealWorldAfterScopeEdge`,
`sawFractionalOwnMotion`, `sendIntent`, `setRawMapZoneForTest`, `step`, `stepWorldFrame`, `switchZone`, `telemetry`,
`zoneWarps`.

```ts
export let rawMap: ReturnType<typeof zone_map>;     // = zone_map(ZONE_ID) at import (ZONE_ID = 0, shell/config.ts)
export let predictor: Predictor;                   // rebuilt by resetPredictionState
export let renderer: WorldRenderer | undefined;     // undefined until adoptRenderer
export let telemetry: ClientTelemetry;              // NOOP_TELEMETRY until adoptTelemetry
export let sawFractionalOwnMotion: boolean;         // false at import
export let moveSendCount: number;                   // 0 at import
export let moveRejectCount: number;                 // 0 at import
export let lastRendered: readonly RenderEntity[];   // [] at import
export const owed: OwedInputs;
export const step: (dir: WasmDirection) => void;   // sendIntent({ Step: dir })
export const jump: () => void;                      // sendIntent('Jump')
export function resetPredictionState(): void;
export function switchZone(newZoneId: number): void;
export function reconcileFromStore(): void;
export function sendIntent(input: WasmMoveInput): void;
export function zoneWarps(zoneId: number): readonly RawWarpDef[];
export function adoptRenderer(r: WorldRenderer): void;          // renderer = r
export function adoptTelemetry(t: ClientTelemetry): void;       // telemetry = t
export function stepWorldFrame(now: number): void;              // the frame loop's world step at `now`
export function setRawMapZoneForTest(zoneId: number): void;
//   try { rawMap = zone_map(zoneId) } catch (err) {
//     throw new Error(`[test] zone_map(${zoneId}) not found in content`, { cause: err }) }
export function revealWorldAfterScopeEdge(settled: boolean): void;
//   worldRevealed = revealAfterScopeEdge(worldRevealed, settled, store.ownCharacter(identity) !== undefined)
```

Private (never exported; reach them only through behaviour): `applyMove`, `resolver`, `frameWindow`, `lastCamX`,
`lastCamY`, `worldRevealed` (initially `true`), `zoneSyncFailureCount`, `zoneWarpsById`, `lastSentSeq`,
`MOVE_REJECT_POLICY` (`{ minGapMs: 3_000, cap: 16 }`), `moveRejectLimit`, `noteMoveRejection`.

`stepWorldFrame(now)` is, verbatim: `predictor.drain(now)`; the held re-issue (`sendIntent({ Step })` only while
`predictor.outstandingSteps === 0 && owed.count === 0 && movementGate()`, direction from
`reissueDir(held.committedActive(now), predictor.lastQueuedDir)`); `resolver.resolve({ characters: worldRevealed ?
store.characters() : [], ownEntityId, predicted, snapped, now, currentZoneId: rawMap.zone_id, reduceMotion:
motionPreference.reduceMotion, walkable: walkableIn(rawMap) })` → `lastRendered`; the fractional latch; the camera
hold (`lastCamX/Y` follow the own entity, held while it is unresolved); `renderer?.render(entities, lastCamX,
lastCamY, { nowMs: now, reduceMotion })`; `frameTick(frameWindow, now)` → on a sample,
`telemetry.recordFrameSample(sample)` and `telemetry.recordInterpGap(...)`.

The module's scope registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves
no catalog string at import.

**Dependencies the tests drive, all real (same registry as the module):** `./session` (`store`, `adoptIdentity`,
`adoptConnection`, `identity`), `./feedback` (`errorRing`, `eventRing`, `MOVE_REJECT_PREFIX`, the toast / status
notice that `route('zone-cue', …)` reaches), `./inputState` (`held`), `./frames` (`movementGate`, the stack the gate
reads), `./config` (`STEP_MS`, `QUEUE_CAP`), and the built client-wasm package (real `zone_map`, `apply_move`,
`set_active_zone`; measured in vitest at base: zone 0 is the boot map, 28x20, one warp `{ from: {x:1,y:5}, to_zone: 1, to_tile: {x:1,y:5} }`; zone 1 is 32x20 with one warp back to zone 0 at (1,5); tile (1,1) is walkable with walkable east and south neighbours in both; zones 2, 3 and 999 throw `no zone map for zone_id N`). A
fake renderer (`setMap`, `render`, `screenFor`, recording calls; one variant whose `setMap` throws) goes in through
`adoptRenderer`; a fake telemetry recording each `ClientTelemetry` call through `adoptTelemetry`; a fake connection
through `adoptConnection`: `{ linkFrozen: () => boolean, live: () => ({ reducers: { enqueueMove: (args) =>
Promise<void> } }) }` cast to the connection type (`enqueueMove` gets `{ input: <SDK MoveInput>, seq: bigint }`).
Store rows through `store.upsertPlayer`, `store.upsertCharacter(row, now)`, `store.upsertZoneName`, `store.flushBatch`
— read `client/src/net/store.ts` for the row shapes and how `ownCharacter` / `ownEntityId` find the own row. Stub
`performance.now` with `vi.spyOn(performance, 'now')` where a clock matters (the reject rate limit, the frame window);
restore in `afterEach`.

## Harness

- `// @vitest-environment happy-dom`. Copy the fresh-registry pattern of `client/src/shell/battleFrame.test.ts` /
  `client/src/shell/frames.test.ts`: `vi.resetModules()`, then dynamic `import('./session')`, `import('./feedback')`,
  `import('./inputState')`, `import('./frames')`, … and `import('./movement')` in one `fresh()` helper, so every test
  reads the instances the module reads.
- **No `vi.mock`, no `vi.doMock`, no module mock of any kind** (the slice brief: "no mock added"; `testing-tdd.md`: a mock of the destination is
  the moved code not running). Fakes enter only through the real owner functions above. Allowed, because they replace
  no module: `vi.spyOn` on a global (`performance.now`, `console.*`), on a dependency's class static or instance
  method taken from the fresh registry (`TileMap.fromRaw` of `../render/map`, `store.zoneName`), and `vi.stubEnv`
  before the fresh imports. Never spy on an export of `./movement` itself.
- Install the `performance.now` spy BEFORE `fresh()` / `import('./movement')`: the frame window is seeded at module
  scope. Use `mockImplementation(() => clock.t)` with a mutable clock, never `mockReturnValueOnce` sequences: the
  reconcile, the send and the reject path each read the clock too. A frame window longer than 2000 ms is discarded
  without a sample (`observability/frameWindow.ts` ~57-60).
- Install the world hint's host in `fresh()` exactly as `frames.test.ts:44-47` does (`installHintHost` of
  `./feedback`): `reportError('content-stale', …)` routes to the hint channel, which throws until the host is
  installed, and the reconcile path swallows that throw — without it a failure-report test passes vacuously. Every
  "no report" assertion needs its positive control in the same file: three consecutive failed switches put exactly one
  `content-stale` entry (the `chrome.status.contentStale` line) in `errorRing`.
- The wasm module keeps one global active zone. Every test that commits a switch to zone 1 calls the real
  `set_active_zone(0)` (import it from `../../../client-wasm/pkg/client_wasm.js`) in its cleanup, and `fresh()`
  asserts `rawMap.zone_id === 0`.
- The file's top-level suite uses the literal `describe(` token (a tripwire in `render/motionPreference.test.ts`
  scans for it): use `describe('…', { sequential: true }, () => …)` if you need sequencing, never `describe.sequential`.
- Copy the inertness test of `frames.test.ts:344-395` (spy `store.onBatchApplied`, wrap `addEventListener` on `window`
  and `document`, compare `document.body.innerHTML` before and after the import).

## What to test (behaviour reached through `./movement`)

The red run is the seam: every test fails until `shell/movement.ts` exists (the import does not resolve). Beyond that,
each test must fail on a wrong implementation of the moved code. The orchestrator ran a reach sweep at base: these
mutants of the moved code **survive every existing client test** (`main.*` + `net/switchZoneAtomicity`), so your file
is their first executing check.

**Required** (protected behaviour — determinism, client-state integrity — and the five owner functions): S6, S10, S11,
R1-R6, C2, C3, C9, Z1, Z2, Z3, Z4/X12, Z7, Z8, Z14, X1, X2, X3, X6, X11, X15, the drain order, F6, F7/F8, F10, F11,
D1, the reveal, the two mounts, the roster and the inertness. **Optional** (diagnostics and rendering details; write
them when the fixture is already there): S3, S7, C7, C8, Z5, Z9, P2, P4, P5, R7. **F9 is an equivalent mutant**:
`frameTick` mutates its state in place and returns the same object (`observability/frameWindow.ts` ~16-18, 54, 65),
so dropping `frameWindow = obsTick.state;` changes nothing — write no test for it.

Describe the wrong implementation each test kills in a comment above the `it` (an id like `Z7` may appear only after
the words, e.g. `kills: a switch that keeps the old predictor (Z7)`):

- **Zone switch (protected: client state integrity / determinism)**
  - Z1: a switch to the zone already drawn does nothing (no `setMap`, predictor instance unchanged, no telemetry
    `setZone`).
  - Z2/Z3: validate-then-commit. A renderer whose `setMap` throws leaves `rawMap` (same object, same `zone_id`), the
    predictor instance, the held stack and the telemetry zone as they were; no zone-change event in `eventRing`; the
    failure is counted (after enough consecutive failures `reportError('content-stale', …)` lands in `errorRing` —
    read `net/zoneSyncGuard.ts` for the threshold). A switch to a zone the content lacks (999) the same.
  - Z7: a committed switch rebuilds the predictor (`predictor` is a new instance) and floors it to the highest seq
    already sent (the next `sendIntent` after the switch issues a seq above every seq sent before it).
  - Z8: a success resets the failure streak (fail, fail, succeed, fail: the report threshold counts from the last
    success).
  - Z5/Z9/Z14: a committed switch calls `telemetry.setZone(newZoneId)` and pushes one zone-change event with the
    origin zone and the new zone, after `rawMap` changed; the held stack survives the rebuild (a held direction is
    still held).
- **Reconcile (protected: determinism)**
  - C2: after a reconcile against an own row whose `ackedSeq` is N (above anything sent), the next intent's seq is > N.
  - C3: when the own row is in a zone whose switch fails (a throwing renderer), the reconcile returns before seeding:
    the predictor stays unseeded (`predictor.predicted` stays as it was) and nothing is re-issued.
  - C9: an `ackedSeq` past `Number.MAX_SAFE_INTEGER` skips that batch's reconcile (no throw out of
    `reconcileFromStore`, predictor not seeded, `owed` not settled) — read `prediction/predictor.ts` `boundSeq`.
  - C7/C8: one `recordReconcile` per reconcile that reaches the predictor; `recordCorrection` only when the reconcile
    diverged.
- **Send and reject (protected: determinism — sequence numbers, send order, reject policy)**
  - Sequence numbers: consecutive intents go out with seq 1, 2, 3 … as `BigInt`s, the SDK input shape from
    `convert/convert.ts` `moveInputToSdk`; `step(dir)` sends `Step`, `jump()` sends `Jump`; a frozen link or no
    connection sends nothing and enqueues nothing; `moveSendCount` counts each issued intent (S3).
  - S6: `owed.count` is 1 while the reducer call is pending (counted before the call is made: an `enqueueMove` fake
    that reads `owed.count` synchronously sees the seq already owed).
  - S7: a resolved send records one RTT (`recordRtt`) of `performance.now()` at settle minus at send.
  - Rejection: `owed` releases the seq; a dropped op triggers a reconcile, an op the live predictor does not hold
    (another epoch, after `resetPredictionState`) triggers none (S10); `moveRejectCount` counts every rejection (R1).
  - S11/R2-R7, the reject policy as numbers written as literals: the first rejection pushes one `errorRing`
    breadcrumb of kind `'reducer'` whose message starts with `MOVE_REJECT_PREFIX` and reads
    `seq=<n> dropped=<0|1> count=<pending> breadcrumb=<k>/16`; a second rejection 2999 ms later pushes none, one at
    3000 ms pushes one with `count=2`; after 16 breadcrumbs no 17th however far apart; `recordIntentReject` only for
    a dropped rejection.
- **The prediction reset**: P2 (the resolver forgets its remote draw state: a remote mid-walk is drawn at its target
  on the first frame after the reset — read `render/renderResolver.ts` `reset`), P4 (`sawFractionalOwnMotion` back to
  false), P5 (the camera hold back to 0,0: the first frame after the reset with the own entity unresolved renders at
  `(0, 0)`).
- **The owner functions**
  - `adoptRenderer` / `adoptTelemetry`: before them `renderer` is `undefined` and `telemetry` is the no-op; after, the
    live bindings read the adopted objects, and the world step draws through the adopted renderer.
  - `stepWorldFrame(now)`: F6 (the latch sets only for a fractional own position with a predicted state), F7/F8 (the
    camera follows the own entity and holds its last position while the own entity is unresolved — never jumps to 0,0
    mid-session), F9/F10 (`frameTick`: one `recordFrameSample` per completed window, not per frame — read
    `observability/frameWindow.ts` for the window length; the window is carried across calls), the render call's
    arguments (`nowMs: now`), `lastRendered` is what was resolved, characters hidden while the world is unrevealed.
  - `revealWorldAfterScopeEdge`: unsettled with no own character hides the world, settled reveals it, unsettled while
    the own character is held keeps it as it was (`net/worldScope.ts` `revealAfterScopeEdge`).
  - `setRawMapZoneForTest`: D1 (`rawMap.zone_id` becomes the asked zone, without the switch protocol: no `setMap`, no
    predictor rebuild); an unknown zone throws `[test] zone_map(999) not found in content` with a `cause`, and `rawMap`
    is unchanged.
- **Roster and inertness**: `Object.keys(await import('./movement')).sort()` equals the 21 names; `expectTypeOf` the
  owner signatures; the inertness test; a fresh module's state (`rawMap.zone_id === 0`, `renderer === undefined`,
  counters 0, `lastRendered` empty, `owed.count === 0`).

**More wrong implementations no client test catches at base (red-team, measured against `main.*` +
`switchZoneAtomicity`)** — one test each:
- **The drain order (the base sweep's F1 was a broken mutant):** the world step drains BEFORE the held re-issue
  ("Do NOT move this back below the block"). With a hold-committed direction, nothing outstanding and nothing owed,
  one `stepWorldFrame(now)` issues the Step and leaves it undrained (`predictor.outstandingSteps === 1`, the predicted
  tile not yet advanced). Draining after the re-issue would advance it in the same call.
- **Z2 (validate before any mutation):** `vi.spyOn(TileMap, 'fromRaw').mockImplementationOnce(() => { throw … })` on
  the fresh `../render/map` class: the switch leaves `rawMap`, the renderer (`setMap` never called), the predictor
  instance and the telemetry zone untouched and counts a failure. A throwing `setMap` and zone 999 never reach
  `fromRaw`, so they cannot prove Z2.
- **Z4 / X12 (`set_active_zone` is called, and only after the draw):** observable only through the real wasm
  `apply_move`, which walks against the active zone (`client-wasm/src/lib.rs` ~65, 145-200). Find, at run time from
  `zone_map(0)` and `zone_map(1)`, a tile walkable in one zone and a wall in the other, and an own position next to it
  that is walkable in both. After a committed switch to zone 1 a predicted step obeys zone 1; after a switch whose
  `setMap` throws, a predicted step still obeys zone 0 (`set_active_zone` before the draw would make it obey zone 1).
- **R7 (the fate line):** `vi.stubEnv('VITE_MR_DEVLOG', 'send')` before the fresh `./config` import makes
  `fateLogger` defined (`shell/config.ts` ~49, `net/devLog.ts`); spy the console sink it writes to and assert one
  `enqueueMove` `rejected` line with `[{ seq, dropped }]` per rejection. Unstub in `afterEach`.
- **X1:** a resolved send whose `telemetry.recordRtt` throws still counts as a success: no rejection path (no
  `owed.rejected`, no reconcile, `moveRejectCount` stays 0); a rejected send records no RTT.
- **X2 (`owed.rejected` before the forced reconcile):** a dropped rejection whose forced reconcile diverges re-issues
  the held direction; that needs `owed.count === 0` inside the reconcile.
- **X3:** an own character row with no player row: the reconcile does nothing (predictor unseeded, `owed` unsettled).
- **X6:** with a frame on the stack (`movementGate()` false — open one through `./frames` `openFrame`), the world step
  re-issues nothing for a held direction.
- **X11:** a zone cue that throws (`vi.spyOn(store, 'zoneName')` throwing) never counts toward the zone-sync failure
  streak: after several committed switches with a throwing cue, one failed switch does not report `content-stale`
  (read `net/zoneSyncGuard.ts` for the threshold and write the literal).
- **X15:** an intent the predictor declines at the queue cap (`QUEUE_CAP` undrained intents, then one more) sends
  nothing, is not counted in `moveSendCount` and does not move the seq floor.
- **F11:** on a completed frame window, `recordInterpGap` gets `undefined` with no own entity, and a number when a
  remote in the drawn zone has gaps.
- P5 and F8: use an own tile whose x and y are both non-zero, so a reset of one axis only is caught.

The mutants the sweep found killed already (by the `main.*` suites) need no new test, but a cheap one through the
module is welcome where the fixture is shared.

## The two pin edits (yours)

1. `client/src/ui/i18n/catalogParity.test.ts`, test `PARITY-02` — follow st-27's edit for `shell/notices.ts` exactly
   (`git show 5a2eac1f -- client/src/ui/i18n/catalogParity.test.ts`):
   - the resolver roster gains `'shell/movement.ts'` (sorted, after `'main.ts'`, before `'shell/notices.ts'`), with a
     one-line comment like the notices entry's;
   - `const movement = census.find((f) => f.file === 'shell/movement.ts')` with the same missing-file throw;
   - `main.ts`'s pinned list loses `'chrome.status.contentStale'` and `'chrome.status.zoneEntered'` — the zone switch
     resolves both (`i18nT` for the failure report, `tf` for the cue) and is the only `main.ts` code that does; add a
     comment line beside the `chrome.status.disconnected` / `notice.request.*` ones naming `shell/movement.ts`;
   - a pinned assertion that `shell/movement.ts` resolves exactly `['literal t chrome.status.contentStale', 'literal tf
     chrome.status.zoneEntered']` (sorted set of `kind orig key`, like notices) and makes no a11y-bound call;
   - `unionOfLiteralKeys` concatenates `movement.calls` too, and the two union messages and the comment name the five
     files. **The two union `toEqual([...])` lists stay byte-identical** (ST30.2's CHECK compares them with the base).
2. `client/src/net/switchZoneAtomicity.test.ts` line 24: the comment "mirror the shapes main.ts depends on" names
   `shell/movement.ts`. Nothing else in that file changes (line 369 is an assertion message: leave it).

**Never edit** `client/src/main.*.test.ts`, `client/test-util/**`, `client/e2e/**`, or any production file.

## Doctrine

- Test names lead with the behaviour; no slice or criterion id in a title or comment (`mr-comment-scan` flags ids in
  comments and history words: "no longer", "the old", "used to", "was"). Mutant ids (Z7, C2…) in a comment are fine
  only as `kills: Z7` — prefer describing the wrong implementation in words.
- Forbidden shapes: no test reads a hand-authored file as text, pins prose, or tests another check. (The catalogParity
  edit is the spec's named pin, not a new one.)
- The spec's numbers are literals in at least one test each: the 3000 ms gap, the cap of 16, the seq floor.
  Loop bounds may import constants.
- `scripts/check-secrets.mjs` flags `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` anywhere: avoid such
  literals.
- Determinism: every clock is stubbed; no real timers; await microtasks (`await Promise.resolve()` / a flush helper)
  for the `.then` / `.catch` legs.
- Type-check in your head: the file must pass `tsc` (strict) and `biome check` (no unused vars, `const` where
  possible, no non-null assertion where biome forbids it — read `biome.json`).

## Report

Return: the files written; per test group, the mutants it targets; and, apart from the tests, any **defect** you
believe the moved code has (reported, never fixed — this is a refactor) and any **question** about the contract.
