# st-28 tester brief — `client/src/shell/battleFrame.test.ts`

You write ONE new test file: `client/src/shell/battleFrame.test.ts` (the worktree is
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-28`; write only there).
You have no shell: the orchestrator runs it. Do not edit any other file. You implement nothing.

## Why this file exists

Slice st-28 is a `type: refactor · tier: hard` move (spec: `structure.spec.md` §st-28; refactor rules:
`~/.claude/harness/standards/testing-tdd.md` §Behavior-preserving changes). Forty-four names move out of
`client/src/main.ts` into a new module `client/src/shell/battleFrame.ts`, which does not exist yet. The bodies move
**verbatim** — read them at base in `client/src/main.ts`: 560-650 (views, memos, `resultsAwaitDrain`, `serverClock`,
the frame helpers), 1890-1905 (`tradedIds`, `ownDeployLocked`), 2304-2320 (`closeFrame`'s battle arm), 2345-2352
(`dismissedBattleId`, `battleSynced`, `unrenderableReported`), 2394-2427 (`resetPredictionState`), 3322-3833
(`refreshBattle` .. `pumpClock`, then the two battle batch listeners), 4744-4747 (the mount). Your file is the seam
test: it reaches the moved behaviour **through the destination module** and is red until the module exists. It is
the only proof of the module's interface to `main.ts` (the battle port, the mount, the reset, the latch); the boot
suites (`client/src/main.*.test.ts`) keep covering the wiring and are not edited.

## Contracts (the module under test)

```ts
// client/src/shell/battleFrame.ts
import type { Stack } from '../ui/contextStack';

/** What the battle frame reaches up into main.ts for. */
export interface BattlePort {
  /** The context stack as it stands at the call. */
  readonly stack: () => Stack;
  /** Null the outcome edge (`outcomeShownAtMs`, `autoContinuedAtMs`) while the results wait for the playback. */
  readonly clearOutcomeEdge: () => void;
}
export function installBattlePort(port: BattlePort): void; // until called, each member of the module's private port throws
                                                         // Error('shell/battleFrame: the battle port is not installed')
export function mountBattleFrame(mount: HTMLElement): void; // battleMount = mount
export function resetBattleFrame(): void;   // exactly these, in this order (from resetPredictionState):
  // dismissedBattleId = null; battleSynced = false; tacticsBattle?.reset(); tacticsBattle?.hide();
  // tacticsIngested = null; tacticsShown = null; lastTacticsVM = null; stillThereAnnouncedFor = null;
  // resultsAwaitDrain = null; serverClock.forgetWindows();
export function continueOutcome(): void;    // dismissedBattleId = continuedBattleId(store.latestPlayerBattle(identity), dismissedBattleId);
                                            // hideAllBattleViews();
export function feedServerClock(): void;    // const shown = tacticsShown;
                                            // if (shown !== null) serverClock.observeWindows(store.battleClocks(shown.battleId), Date.now());

export let deployPanel: DeployPanel | undefined;   // live bindings, built lazily by refreshBattle on the mount
export let resultsPanel: ResultsPanel | undefined;
export let tacticsBattle: TacticsBattle | undefined;
export let resultsAwaitDrain: bigint | null;       // starts null
export let dismissedBattleId: bigint | null;       // starts null
export let battleSynced: boolean;                   // starts false
export const serverClock: ServerClock;              // net/serverClock.ts

export const battleFrameShown: () => boolean;
export const hideAllBattleViews: () => void;
export const activeBattleView: () => DeployPanel | TacticsBattle | undefined;
export const tacticalOwnsStart: () => boolean;
export const battleHint: () => HintBattle | HintDeploy | undefined;
export function refreshBattle(): void;
export function pumpStillThere(serverNowMs: number): string | null;
export function pumpClock(serverNowMs: number): void;
export function tradedIds(): ReadonlySet<bigint>;
```

Exactly these 21 runtime exports (sorted): `activeBattleView, battleFrameShown, battleHint, battleSynced,
continueOutcome, deployPanel, dismissedBattleId, feedServerClock, hideAllBattleViews, installBattlePort,
mountBattleFrame, pumpClock, pumpStillThere, refreshBattle, resetBattleFrame, resultsAwaitDrain, resultsPanel,
serverClock, tacticalOwnsStart, tacticsBattle, tradedIds`. `BattlePort` is a type only.

Where the port is read (the only body rewrites of the move):
- `popOverBattleBeforeSwitch(target)`: when another battle view is visible and `target` is not, it calls
  `commandPort.applyStack(battlePort.stack(), popPlayerFramesOverBattle(battlePort.stack()))`.
- the results panel's Continue handler (built in `buildResultsPanel`): `if (outcomeOnTop(battlePort.stack())) void commandPort.dispatch({ kind: 'pop' })`.
- `holdResultsForPlayback(battleId)` (inside `refreshBattle`, renderer `results`, only while the VISIBLE tactical
  shell already fed this battle and is still `playing`): sets `resultsAwaitDrain = battleId` and calls
  `battlePort.clearOutcomeEdge()`.

The module imports `./session` (`store`, `identity`), `./commandPort` (`commandPort`, `installCommandPort`),
`./feedback`, `./inputState`, `./screenContext`, the real wasm package namespace, `../tactics/*`, `../ui/*`.
Its module scope registers nothing and writes no DOM.

## How to load it (copy the notices pattern)

Model: `client/src/shell/notices.test.ts` (fresh registry per test). Use `// @vitest-environment happy-dom`,
`vi.resetModules()` then dynamic `import('./battleFrame')`, `import('./session')`, `import('./commandPort')` in the
same registry, so `store`/`identity`/`commandPort` are the instances the module sees. Seed the store with
`session.adoptIdentity(ME)`, `session.store.upsertBattle(...)`, `store.reconcileTacticalBattlesFromView([...])`,
`reconcileBattleUnitsFromView`, `reconcileBattleClocksFromView`, `reconcileBattleDeploysFromView`,
`reconcileBattleEventsFromView`, `reconcileTradeSessionsFromView`, `upsertMonster`, `upsertSpecies`, `upsertProfile`
(read `client/src/net/store.ts` for the row types). Row fixture shapes you may copy (do not import test files):
`client/src/main.dispatch.test.ts` `battleRow` (:791), `bt12Tactical` (:5447), `bt12bUnit` (:5937), `bt12bTactical`
(:5965), `bt12bClock` (:6007), `ts7Row` (:9452); `client/src/main.battle-reseed.test.ts`. Install a recording command
port with `installCommandPort({ dispatch, applyStack })` and a recording battle port with `installBattlePort(...)`.

**No `vi.mock`, `vi.doMock` or module mock of any kind** in this file (the spec forbids adding a mock). The real wasm
package loads under vitest (see `client/src/shell/config.test.ts`), so the real tactics rules answer. Prefer paths that
need no rules call: a PvP / Practice Deploying battle (`deployVM` mode `pvp`, no `deploySlots`), a Finished battle
(results panel). An Active battle builds the tactical shell through `buildTacticsVM`, which calls the real rules
(`tactics_map`, `next_initiative`) with the store's board — use it only if you can build a board the real rules
accept (read `game-core/content` for a real tactics map id); otherwise leave `clearOutcomeEdge` to the boot suites and
say so in your report.

## What to cover (each its own `it`, behaviour through the module only)

1. The export roster: `Object.keys(module).sort()` equals the list above; `expectTypeOf<keyof Module>()` pins the same
   names (checked by tsc). `expectTypeOf` the four owner functions' and the port's signatures.
2. A fresh module: the three views `undefined`, `resultsAwaitDrain` null, `dismissedBattleId` null, `battleSynced`
   false, `battleFrameShown()` false, `activeBattleView()` undefined, `battleHint()` undefined, `tacticalOwnsStart()` false.
3. The mount: with a renderable battle in the store, `refreshBattle()` builds nothing before `mountBattleFrame(el)`;
   after it, the panel is built **inside `el`** and shown (`battleFrameShown()` true; the root is a descendant of `el`).
4. The battle port, not installed: an action that reads it (Continue on a shown results panel) throws the documented
   error — or, if the DOM swallows a listener throw, show that nothing was dispatched; installed: Continue reads
   `stack()` at the click (install a stack where `outcomeOnTop` is true → exactly one `{ kind: 'pop' }` dispatched; a
   stack where it is false → none), and a renderer switch with frames over the battle base calls
   `applyStack(stack, popPlayerFramesOverBattle(stack))` with the port's current stack (read `ui/battlePolicy.ts`,
   `ui/contextStack.ts` for the shapes).
5. `resetBattleFrame`: after state is built up (a shown battle, `dismissedBattleId`/`battleSynced` set by a refresh,
   a clock window fed), each reset line is observable: `dismissedBattleId` null, `battleSynced` false,
   `resultsAwaitDrain` null, the shown tactical memo gone (`feedServerClock()` then feeds nothing:
   `serverClock.now(x)` answers as with no windows), the clock windows forgotten. One test per observable is fine.
6. `continueOutcome`: with a terminal latest battle, `dismissedBattleId` becomes `continuedBattleId(latest, prev)`
   (assert the literal id), and every battle view is hidden (`battleFrameShown()` false).
7. `feedServerClock`: feeds `serverClock` only while a tactical view is shown (`tacticsShown` set by a deploy panel or
   shell build), with the shown battle's clock rows at `Date.now()` (spy `Date.now`); nothing when none shows.
   Observe through `serverClock.now(...)` (read `net/serverClock.ts` for what a window does to the estimate).
8. `tradedIds`: the own confirmed sides' monster ids of the player's trade sessions (`ui/tradeSessionModel.ts`
   `lockedSessionMonsterIds`), read live from the store at the call.

Pin the spec'd literals as literals (ids, the error message, the dispatched command), not through imported constants.

## Doctrine (repo scanners and test rules)

- No test reads a source file as text, pins doc prose, or tests a checker. Behaviour through the module only.
- `scripts/check-secrets.mjs` flags `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` on any line — avoid.
- `mr-comment-scan` flags in comments: criterion/slice ids (`st-28`, `ST28.2` …; allowed only as the trailing token of a
  test title), and history words ("no longer", "the old", "used to", "was", "moved", "previously"). Comments state what
  the code does now.
- Biome formats/lints the file (`client/biome.json`): no unused imports, `const` where possible, no non-null `!` on
  values you can narrow, import order sorted.
- Every test must fail today (no module) and pass against a verbatim move. Avoid order dependence between tests.
- Report, apart from the tests: any **defect** you see in the base code (we do not fix it here; we report it), and any
  **question** about the contracts.
- Finish with: the file path, the test count, and a one-line list of what each test proves.

## Additions from the plan review (bind these)

- **`feedServerClock`'s real condition is `tacticsShown !== null`**, not "a tactical view is visible". `tacticsShown` is
  set by `buildDeployPanel` (a deploy panel build) and by `refreshTacticsShell` *before* its VM build (so it stays set
  when the build throws); it is cleared when a results panel takes the frame (`if (panel.kind === 'results')
  tacticsShown = null` in `refreshBattle`), by `hideAllBattleViews`, and by `resetBattleFrame`. Assert on that.
- **Module scope registers nothing**: in a fresh registry import `./session` first, spy `store.onBatchApplied`,
  `window.addEventListener`, `document.addEventListener`, note `document.body.childElementCount`, then import
  `./battleFrame`: zero calls, no DOM change.
- **The port**: before `installBattlePort`, a call that reads it throws exactly
  `shell/battleFrame: the battle port is not installed` (not the command port's message — so install a recording
  command port in that test). With a spy port, `applyStack`'s first argument is `toBe` the spy's stack object and the
  second `toEqual(popPlayerFramesOverBattle(stack))` (import it from `../ui/battlePolicy`). A battle's first show (no
  other view visible) calls `applyStack` zero times. A second `installBattlePort` replaces the first at the next call
  (the port is read at the call, never cached). Results Continue dispatches `{ kind: 'pop' }` exactly once when
  `outcomeOnTop(stack)` is true and never when false.
- **`clearOutcomeEdge`**: called once when results arrive for the battle the visible shell already fed while it is
  still `playing`; not when it is not playing, and not when the shell fed another battle. `main.dispatch.test.ts`
  :9754-9815 drives this path in happy-dom (with its own wasm mock — you may not mock). With the real wasm, the shell
  path needs a board the real rules accept (`tactics_map`, `next_initiative`; content under `game-core/content/`). If
  you cannot make the real rules accept a board, skip this group and say so; the orchestrator then proves it by a
  reach sweep over the boot suites.
- **`resetBattleFrame`, observed through behaviour** (do each that the real wasm lets you reach): the shell is reset and
  hidden; the transcript is fed again from seq 0 at the next sighting; the same Wild deadline is announced again by
  `pumpStillThere` (a Wild deploy panel needs the real `deploySlots(mapId)`); an identical VM is painted again; a
  first sighting of a terminal battle is pre-dismissed again (`battleSynced` false → `decideBattleOverlay`); the clock
  windows are forgotten (`serverClock.now`). Negatives: a shown deploy or results panel is left as it is (the reset
  hides only the tactical shell).
- **`continueOutcome`**: kill the mutant `continuedBattleId(latest, null)` — set `dismissedBattleId` to X through a
  refresh, make the latest battle absent or Ongoing, call `continueOutcome()`, assert X is kept; and a Finished latest
  battle Y latches Y (read `continuedBattleId` in `ui/battlePolicy.ts`). Also: after it every view is hidden and
  `feedServerClock()` feeds nothing.
- **`mountBattleFrame`**: before it, a renderable battle builds no view and adds no DOM; after it the root is inside
  the given element; mounting does not build a view by itself (no eager build).
- Mutants your file should kill (the orchestrator will apply each): drop `tacticsBattle?.hide()` / swap `reset` and
  `hide` / drop `tacticsIngested = null` / drop `stillThereAnnouncedFor = null` / drop `serverClock.forgetWindows()` /
  drop `battleSynced = false` / drop `dismissedBattleId = null` / drop `resultsAwaitDrain = null` in the reset;
  `continuedBattleId(latest, null)`; a port default that does not throw; the port cached at install; a
  module-scope `store.onBatchApplied(...)`; `mountBattleFrame` that also builds; `feedServerClock` that always or never
  feeds, or passes a clock other than `Date.now()`. Where a mutant is unreachable with the real wasm, list it in your
  report as unreached, with why.
