# st-28 plan — client platform: the battle frame (`shell/battleFrame.ts`)

Spec: `structure.spec.md` §st-28 (`type: refactor · tier: hard`). Base `5a2eac1f` (= origin/master, after st-27).
Worktree `.claude/worktrees/st-28`, branch `slice/st-28`.

## Measured at base 5a2eac1f

- All 44 names, `resetPredictionState` (:2394) and `closeFrame` (:2304) are top-level in `client/src/main.ts` (5572 lines);
  no `client/src/shell/battleFrame.ts`. Declarations: 572-650 (views, memos, `resultsAwaitDrain`, `serverClock`, the
  frame helpers), 1892 `tradedIds`, 1901 `ownDeployLocked`, 2348-2351 (`dismissedBattleId`, `battleSynced`,
  `unrenderableReported`), 3324-3824 (`refreshBattle` .. `pumpClock`), listener bodies 3826 / 3829-3832.
- Baselines: `main.*` family 36 files / 989 tests; full client vitest 263 files / 7352 tests.
- Source pins: none read a moved name. SO2 (`main.dispatch.test.ts`) reads `movementGate`, `worldBaseLive` and the
  three mirrored tables; their rows (`battleView: () => battleFrameShown()`, `() => hideAllBattleViews()`,
  `() => activeBattleView()`) stay byte-identical (imported names). Whole-tree scans (hardcodedStrings,
  no-html-sink, catalogParity dynamic keys) cover a new shell file without edits. battleFrame.ts imports no catalog
  resolver, so PARITY-02's roster is unchanged.

## Design (fixed by `docs/refactors/client-shell.md`: rules 1-8, module map row 9, Ports, Owners, "Owner functions")

`client/src/shell/battleFrame.ts` — the battle frame: its three views, which one shows, the outcome latch, the tactics memos.

Shell imports: `./commandPort`, `./feedback` (`queueNotice`, `reportPaintError`, `statusNotice`), `./inputState`
(`keycap` — the map's import column gains `inputState`, row 3, legal under rule 7), `./screenContext`
(`motionPreference`), `./session` (`identity`, `store`). Non-shell: the wasm pkg namespace (`* as wasmPkg`, with its
comment), `../net/serverClock`, `../net/store` (`ownPerspective`, types), `../tactics/{clock,deployPanel,results,strings,
tacticsBattle,wasm}`, `../ui/battleModel` (`buildBaitItems`, `decideBattleOverlay`), `../ui/battlePolicy`,
`../ui/contextStack` (type `Stack`), `../ui/tradeSessionModel` (`lockedSessionMonsterIds`).

Module scope: the `let`s, `const serverClock = new ServerClock()`, `const tacticsMapFacts = new Map()`, the port
default. Registers nothing, writes no DOM, resolves no string (rule 5).

### Exports (exactly 21 runtime names)

| Export | Kind | main.ts use |
|---|---|---|
| `deployPanel`, `resultsPanel`, `tacticsBattle` | `export let` (live) | RECONNECT_RESETS rows, routeCtx hold/skip, submit-queue release, DEV tactics hook `owner`, frame loop auto-advance + `tick()` |
| `resultsAwaitDrain` | `export let` | `syncStack`, routeCtx, frame loop |
| `dismissedBattleId`, `battleSynced` | `export let` | `reconcileStack` |
| `serverClock` | `export const` (object, used through its methods) | frame loop `serverClock.now(Date.now())` |
| `battleFrameShown`, `hideAllBattleViews`, `activeBattleView` | functions (moved) | the three mirrored tables |
| `tacticalOwnsStart`, `battleHint` | functions (moved) | routeCtx, hint bar |
| `refreshBattle`, `pumpStillThere`, `pumpClock` | functions (moved) | batch listener, frame loop |
| `tradedIds` | function (moved) | `eligibleChallengeIds` (stays in main.ts, row 11) |
| `feedServerClock` | function (NEW name, the body of the listener at :3829) | `store.onBatchApplied(() => feedServerClock())`, same position |
| `installBattlePort(port: BattlePort)` | owner fn (NEW) | main.ts module scope, right after `installCommandPort`, before the first listener |
| `mountBattleFrame(mount: HTMLElement)` | owner fn (NEW): `battleMount = mount` | `main()` at :4746 |
| `resetBattleFrame()` | owner fn (NEW): resetPredictionState's lines 2405-2418 verbatim, in order (incl. their comments) | `resetPredictionState`, at the same position (after `sawFractionalOwnMotion = false`) |
| `continueOutcome()` | owner fn (NEW): `dismissedBattleId = continuedBattleId(store.latestPlayerBattle(identity), dismissedBattleId); hideAllBattleViews();` | `closeFrame`'s `battleView` arm (its comment stays there) |

Plus `export interface BattlePort { readonly stack: () => Stack; readonly clearOutcomeEdge: () => void }` (type only).
Private: the other 26 names and `battlePort` (default members throw `shell/battleFrame: the battle port is not
installed`, as commandPort's do).

### The only body rewrites (everything else byte-identical + `export`)

1. `popOverBattleBeforeSwitch`: both `contextStack` → `battlePort.stack()`.
2. `buildResultsPanel` onContinue: `contextStack` → `battlePort.stack()`.
3. `holdResultsForPlayback`: `outcomeShownAtMs = null; autoContinuedAtMs = null;` → `battlePort.clearOutcomeEdge();`
   (comment above it unchanged).
4. main.ts installs `{ stack: () => contextStack, clearOutcomeEdge: () => { outcomeShownAtMs = null; autoContinuedAtMs = null; } }`.
5. main.ts: the four owner-function call sites; the listener body → `feedServerClock()`; imports pruned/added.
6. Comments my diff makes false: main.ts :680-ish "battle-frame helpers above" → names `shell/battleFrame.ts`; the
   `wasmPkg` note moves with the import; the bt-12 note on `battleMount` ("the mount `main()` keeps in
   `battleMount`") → "the mount `main()` hands `mountBattleFrame`".

Registration order: unchanged — the two battle listeners stay at :3826/:3829 in main.ts; `installBattlePort` sits with
the other port installs before line 972's first listener. Evaluation order of imported modules shifts (battleFrame
sorts before commandPort) — every shell module scope is inert (rule 5), as with st-27's notices import.

## Tests (tester, opus) — `client/src/shell/battleFrame.test.ts`, no module mock, real wasm pkg

Fresh registry per test (`vi.resetModules` + dynamic import of `./battleFrame`, `./session`, `./commandPort`), happy-dom.
Targets: export roster (Object.keys + `expectTypeOf<keyof>`), fresh state, the battle port (throws before install;
`stack()` read by the results Continue and the renderer switch; `clearOutcomeEdge` when results wait for playback, if
reachable), `mountBattleFrame` (nothing builds before it; builds into the given element after), `resetBattleFrame`
(each line), `continueOutcome` (latch + hide), `feedServerClock` (fed only while a tactical view is shown),
`tradedIds`. Red: `./battleFrame` does not resolve. Main.* suites and other tests: byte-identical (no pin edit).

## Proofs beyond the suites

- Normalized diff: a script applies the declared rewrites to base `main.ts` and the moved declarations, reproducing
  head `main.ts` and `battleFrame.ts` (modulo `export`, imports, header) — moved bodies byte-identical.
- Mutants on battleFrame.ts's owner functions/port reads killed by battleFrame.test.ts; reach sweep of the four new
  main.ts call sites (gut each: which suites fail; compare to the same base site gutted).
- `just e2e` full suite green at head (ST28.3).

## Expected not met / left for later (filed now)

- Comments outside touches naming `main.ts` as the home of moved code: tactics/deployPanel.ts:6, tactics/results.ts:3,9,173,
  tactics/tacticsBattle.ts:36,133,147,498,516,525-526,534, tactics/wasm.ts:6,317,424, ui/battleModel.ts:33,
  net/serverClock.ts:14, net/viewReconcile.ts:86 → `mr-gates notes add` (a refactor never widens).

## Gates

- ST28.1 typecheck + biome + main.* files byte-identical to merge-base + main.* family via JSON → one verdict line.
- ST28.2 full vitest JSON → `ST28.2-GREEN files 264/264 tests T/T battleFrame N/N`.
- ST28.3 self-contained `just e2e` (sandboxed spacetime 2.16.1, dev_reducers wasm, e2e tree unchanged vs merge-base) → one verdict line.
