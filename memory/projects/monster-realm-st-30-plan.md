# st-30 plan — client platform: movement (`shell/movement.ts`)

Spec: `structure.spec.md` §st-30 (`type: refactor · tier: hard`). Base `5fcb3dd6` (= origin/master, after st-29).
Worktree `.claude/worktrees/st-30`, branch `slice/st-30`. Work dir `/tmp/st-30-work`.

## Measured at base 5fcb3dd6

- All 28 names are top-level in `client/src/main.ts` (4578 lines): 15 `let` (rawMap :453, telemetry :506, frameWindow :508,
  predictor :531, renderer :540, lastCamX :543, lastCamY :544, sawFractionalOwnMotion :549, lastRendered :552,
  worldRevealed :1972, zoneSyncFailureCount :2007, lastSentSeq :2171, moveRejectLimit :2184, moveSendCount :2186,
  moveRejectCount :2187), 7 `const` (applyMove :530, owed :535, resolver :537, zoneWarpsById :2012,
  MOVE_REJECT_POLICY :2181, step :2268, jump :2269), 6 `function` (resetPredictionState :1977, zoneWarps :2013,
  switchZone :2026, reconcileFromStore :2076, noteMoveRejection :2189, sendIntent :2209). No `shell/movement.ts`.
- Baselines: full client vitest 265 files / 7412 tests; `main.*` family 36 files / 989 tests.
- Source pins: none reads a moved name (grep of every file-reading test). catalogParity PARITY-02: the resolver roster
  gains `shell/movement.ts`; **switchZone resolves two literal keys, not one**: `i18nT('chrome.status.contentStale')`
  (the failure report) and `tf('chrome.status.zoneEntered', …)` (the cue). Neither is resolved anywhere else in
  `main.ts`, so both leave `main.ts`'s pinned list for the module's; the union is unchanged (st-27's shape for
  `shell/notices.ts`). The spec names only `zoneEntered` (it counted `tf` calls): plan-delta + spec note.
- `client/src/net/switchZoneAtomicity.test.ts` reads no source; comment line 24 ("mirror the shapes main.ts depends on")
  is the one comment that names the moved code's home (re-pointed by the tester). Lines 238-240 name a
  `main.wiring.test.ts` tooth that no longer exists (stale at base; spec note). Line 369 is an assertion message
  (`main.ts:768`), frozen.
- The design is fixed by `docs/refactors/client-shell.md`: module map row 11 (imports `config`, `inputState`, `feedback`,
  `session`, `screenContext`, `battleFrame`, `frames` — exactly what the moved code needs), the Pumps row "the world
  step: drain, re-issue, resolve, latch, camera, render, frame sample", the Owners rows, and the proposed owner
  functions `adoptRenderer`, `adoptTelemetry`, `stepWorldFrame`, `setRawMapZoneForTest`, `revealWorldAfterScopeEdge`.

## Design

`client/src/shell/movement.ts` — the own character in its zone: the map, the predictor and its intents, reconcile, the
zone switch, the world step, and the renderer and telemetry handles.

### Exports (21 runtime names)

| Export | Kind | main.ts use |
|---|---|---|
| `rawMap`, `predictor`, `renderer`, `telemetry` | `export let` (live) | snapshot, projectKeyStore, downloadBugBundle, worldCandidates, paintPrompt, `renderer.init` arg, the telemetry `.then` |
| `sawFractionalOwnMotion`, `moveSendCount`, `moveRejectCount`, `lastRendered` | `export let` | snapshot |
| `owed` | `export const` (object, its own methods) | `owed.clear()` in onReconnect |
| `step`, `jump` | `export const` | snapshot; `jump()` in applyRouterEffect |
| `resetPredictionState`, `switchZone`, `reconcileFromStore`, `sendIntent`, `zoneWarps` | functions (moved) | onReconnect; onOwnWarp; the batch listener; applyRouterEffect; `connect({ zoneWarps })` |
| `adoptRenderer(r: WorldRenderer): void` | owner fn (NEW): `renderer = r` | `main()`, where `renderer = new WorldRenderer()` stood |
| `adoptTelemetry(t: ClientTelemetry): void` | owner fn (NEW): `telemetry = t` | the `.then` of `startClientTelemetry` |
| `stepWorldFrame(now: number): void` | pump (NEW): the frame loop's world step, verbatim | the frame loop, at the block's position |
| `setRawMapZoneForTest(zoneId: number): void` | owner fn (NEW): the DEV setter's body verbatim | snapshot's `setRawMapZoneForTest` property, by name |
| `revealWorldAfterScopeEdge(settled: boolean): void` | owner fn (NEW): the scope callback's assignment verbatim | `onScopeSettled` |

Private (12): `applyMove`, `resolver`, `frameWindow`, `lastCamX`, `lastCamY`, `worldRevealed`, `zoneSyncFailureCount`,
`zoneWarpsById`, `lastSentSeq`, `MOVE_REJECT_POLICY`, `moveRejectLimit`, `noteMoveRejection`.

Module scope (rule 5): `zone_map(ZONE_ID)`, `new Predictor`, `new OwedInputs`, `new RenderResolver`,
`createFrameWindow(performance.now())`, `NOOP_TELEMETRY`. Registers nothing, writes no DOM, resolves no string at import.
The two batch listeners (`reconcileStack`, then the `reconcileFromStore` belt) stay in `main.ts`, in place.

### The only rewrites (everything else byte-identical + `export`)

1. The world step (`// drain BEFORE…` through the frame-sample block) moves into `stepWorldFrame`, re-indented 6 → 2.
   No local it declares is read after it in the frame loop (`paintPrompt` reads `renderer` through the import).
2. `setRawMapZoneForTest`'s try/catch body moves verbatim; snapshot's property becomes `setRawMapZoneForTest,` (its
   12.5c-5 comment stays above it in snapshot).
3. `onScopeSettled`'s assignment moves verbatim into `revealWorldAfterScopeEdge`; the callback calls it.
4. `main()`: `const worldRenderer = new WorldRenderer(); adoptRenderer(worldRenderer);` and `worldRenderer.init(…)`,
   `installResizeHandler(worldRenderer, window)` (client-shell rule 3: an import does not narrow after a mount).
5. `.then((t) => { adoptTelemetry(t); telemetry.recordWasmReady(…); telemetry.setZone(rawMap.zone_id); })`.
6. Comments the diff makes false: the renderer's ("assigned once inside main()") and telemetry's ("re-assigned once by
   the init hunk") name the owner function; reconcileFromStore's "the batch listener below" → the one main.ts
   registers; main.ts's belt listener "(internal catch above)" → names shell/movement.ts. A one-line comment at the
   frame loop's `stepWorldFrame(now)`.
7. Imports pruned/added (biome sorts). The wasm import (`../../../client-wasm/pkg/client_wasm.js`) carries
   `apply_move`, `set_active_zone`, `zone_map` — all already stubbed by mainBootHarness and the inline mocks.

Registration order: unchanged (no listener moves). Evaluation order: movement.ts's module scope now runs when
main.ts's imports evaluate, before main's body (the locale block). zone_map(ZONE_ID) reads no locale. Modules first
reached through movement.ts evaluate earlier or later than at base — the red-team enumerated them: none has a
module-scope call or registration. One timing shift: `createFrameWindow(performance.now())` is seeded when
movement.ts evaluates (after `shell/inputState`, ~69 modules before main's body at base). A few ms; a first tick near the
1000 ms edge could emit a one-frame sample. Unasserted, unobservable in tests (they stub the clock before import); recorded
as a known evaluation-order change.

## Tests (tester, opus) — `client/src/shell/movement.test.ts`, no module mock

See the tester brief (`monster-realm-st-30-tester-brief.md`). Plus the two pin edits: catalogParity PARITY-02 (roster,
the two keys, the union over movement.ts too, union list unchanged) and switchZoneAtomicity.test.ts line 24's comment.

## Proofs beyond the suites

- move.py builds both head files from base line ranges; normdiff.py strips `export ` and the declared rewrites and
  diffs the moved ranges against the module (only the declared rewrites differ).
- Mutants on movement.ts (`/tmp/st-30-work/mutants_head.py`: the base set re-anchored, F1 as the real drain reorder and
  F11 with valid syntax, plus owner-function mutants) run against movement.test.ts; the survivors are reported, not
  claimed. Reach sweep of the new main.ts sites (each removed at head vs the same code removed at base).
- `just e2e` (ST30.3).

## Gates (hardened after the plan red-team)

- ST30.1 also fails on any changed or untracked file outside the eight paths, and on a switchZoneAtomicity diff that is
  not exactly one comment line. ST30.2 matches the unique `PARITY-02: I18N-27` title (two titles hold `PARITY-02:`),
  requires `'shell/movement.ts',` once, no fewer `expect(` than base, one union anchor each; counts pinned once the
  tests exist. ST30.3 also guards the justfile; P/S pinned from the base run.

- ST30.1: tsc + biome + main.* & test-util byte-identical to the merge-base + main.* family JSON → `ST30.1-GREEN files 36/36 tests 989/989`.
- ST30.2: full vitest JSON, movement.test.ts all passing, PARITY-02 passing by name, and the two union expectation
  lists byte-identical to the merge-base's → `ST30.2-GREEN files 266/266 tests T/T movement N/N parity-02 passed union same`.
- ST30.3: self-contained `just e2e` (st-28's CHECK, fresh port/db) → `ST30.3-GREEN clean true passed P failed 0 flaky 0 skipped S`.

## Expected not met / left for later (filed as notes)

- Comments outside touches naming main.ts as the home of moved code (e2e specs, render/, prediction/, net/ modules):
  listed in a note (a refactor never widens).
- Base-sweep survivors that are pre-existing coverage gaps not in a protected category: listed in a note.
