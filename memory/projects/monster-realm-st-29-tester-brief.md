# st-29 tester brief — `client/src/shell/frames.test.ts` + the SO2 path line

Worktree: `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-29` — write only
there. You have no shell: the orchestrator runs everything. You implement nothing.

You make exactly TWO edits:

1. **`client/src/main.dispatch.test.ts` line 5294** — the one path line of `so2MainLines`:
   `    readFileSync(pathJoin(pathDirname(fileURLToPath(import.meta.url)), 'main.ts'), 'utf8'),`
   becomes
   `    readFileSync(pathJoin(pathDirname(fileURLToPath(import.meta.url)), 'shell/frames.ts'), 'utf8'),`
   Nothing else in that file changes — not a message, not a comment, not the `main.ts` wording in the failure
   messages (the spec freezes every byte of SO2 but the path). Use an exact single-line Edit.
2. **A new file `client/src/shell/frames.test.ts`.** No other file.

## Why

Slice st-29 is a `type: refactor · tier: hard` move (spec `structure.spec.md` §st-29; rules
`~/.claude/harness/standards/testing-tdd.md` §Behavior-preserving changes). Thirty-six names leave
`client/src/main.ts` for a new module `client/src/shell/frames.ts`, which does not exist yet. The bodies move
**verbatim** — read them at base in `client/src/main.ts`: 587-609 (the three tables' comment, `overlayProbes`,
`overlayHandles`), 631-851 (`screenViews` .. `worldBaseLive`), 1164-1174 (`socialPanelView`), 1247-1283
(`openFrame`, `openSeated`, `topSocialFrame`), 1437-1440 (`worldIsBare`), 2848-2883 (`inHiddenSubtree` ..
`judgeCloseFocus`), 3528-3534 (`CARE_READINESS_TICK_MS`, `lastCareTickAtMs`). Four new owner functions take over the
writes `main.ts` makes today: read their base code at 521-529 (the battle port's `clearOutcomeEdge` closure),
4466-4482 (the `onReconnect` sweep), 4748-4759 (the results auto-advance) and 4772-4775 (the care-readiness tick).
Your file is the seam test: it reaches the moved behaviour **through the destination module** and is red until the
module exists. It is the proof of the module's owner functions; the boot suites (`client/src/main.*.test.ts`) keep
covering the wiring and are not edited (apart from the SO2 path line).

## Contracts (the module under test)

```ts
// client/src/shell/frames.ts
import type { ScreenHost } from '../ui/screens/index';
import type { FrameId, Stack, UpperFrame } from '../ui/contextStack';
import type { CanOpenVerdict, OverlayId } from '../ui/overlayRegistry';
import type { SocialPanelId } from '../ui/screens/types';

export interface FrameOpen {            // type only
  readonly probe: () => boolean;
  readonly hide: () => void;
  readonly view: () => unknown;
}
// live bindings (assigned only inside frames.ts)
export let contextStack: Stack;                 // WORLD_STACK ([{ kind: 'world' }]) at load
export let outcomeShownAtMs: number | null;     // null at load
export let closeLeftFocusAdrift: boolean;       // false at load
export const screenHost: ScreenHost;            // new ScreenHost(SCREEN_ADAPTERS, viewOf, reportPaintError)

// moved, bodies verbatim from main.ts
export function frameOpenOf(view: () => { readonly visible: boolean; hide(): void } | undefined): FrameOpen;
export function overlayVerdict(id: OverlayId): CanOpenVerdict;
export function shownOverlays(): OverlayId[];
export function syncStack(): void;
export function upperIds(): FrameId[];
export function panelShown(panel: SocialPanelId): boolean;
export function socialPanelView(panel: SocialPanelId): TradeView | PvpView | LeaderboardView | undefined;
export function hideFrame(id: FrameId): void;
export function topOverlay(): OverlayId | null;
export function menuPlace(): 'top' | 'covered' | 'absent';
export function reconcileStack(): void;
export function movementGate(): boolean;        // declared `function movementGate(` and exported by name
export function worldBaseLive(): boolean;       // declared `function worldBaseLive(` and exported by name
export function openFrame(id: FrameId, open: FrameOpen, show: () => void): UpperFrame | undefined;
export function openSeated(id: FrameId, open: FrameOpen, show: () => void): void;
export function topSocialFrame(): UpperFrame | undefined;
export function inHiddenSubtree(start: Element | null): boolean;
export const focusInsideHiddenSubtree: () => boolean;
export const focusAdrift: () => boolean;
export const worldIsBare: () => boolean;

// owner functions (NEW) — exact bodies
export function clearOutcomeEdge(): void {
  outcomeShownAtMs = null;
  autoContinuedAtMs = null;
}
export function takeResultsAutoContinue(now: number): boolean {
  if (
    shouldAutoContinue(outcomeShownAtMs, now, resultsPanel?.visible === true, CAPS.resultsMs) &&
    autoContinuedAtMs !== outcomeShownAtMs
  ) {
    autoContinuedAtMs = outcomeShownAtMs;
    return true;
  }
  return false;
}
export function sweepForReconnect(): void {
  syncStack();
  const swept = reconnectSweep(contextStack);
  if (swept.stack.length !== contextStack.length) inputRouter.resetRepeat();
  contextStack = swept.stack;
  runStackCommands(swept.commands);     // 'close' → hideFrame(id); 'clearHeld' → held.clear() + resetRepeat
}
export function pumpCareReadiness(now: number): void {   // CARE_READINESS_TICK_MS = 1000; lastCareTickAtMs = 0 at load
  if (now - lastCareTickAtMs >= CARE_READINESS_TICK_MS && upperIds().includes('boxView')) {
    lastCareTickAtMs = now;
    screenHost.observe(contextStack, screenCtx);
  }
}
```

**Exactly these 28 runtime exports (sorted):** `clearOutcomeEdge, closeLeftFocusAdrift, contextStack,
focusAdrift, focusInsideHiddenSubtree, frameOpenOf, hideFrame, inHiddenSubtree, menuPlace, movementGate,
openFrame, openSeated, outcomeShownAtMs, overlayVerdict, panelShown, pumpCareReadiness, reconcileStack,
screenHost, shownOverlays, socialPanelView, sweepForReconnect, syncStack, takeResultsAutoContinue,
topOverlay, topSocialFrame, upperIds, worldBaseLive, worldIsBare`. `FrameOpen` is a type only. Private (not
exported): `overlayProbes`, `overlayHandles`, `screenViews`, `frameOpens`, `runStackCommands`, `autoContinuedAtMs`,
`shownPlayerFrames`, `syncedTop`, `judgeCloseFocus`, `lastCareTickAtMs`, `CARE_READINESS_TICK_MS`.

Imports of frames.ts (so you know which instances it reads): `./battleFrame` (`activeBattleView`,
`battleFrameShown`, `battleSynced`, `dismissedBattleId`, `hideAllBattleViews`, `resultsAwaitDrain`,
`resultsPanel`), `./feedback` (`paintWorldHint`, `reportPaintError`), `./inputState` (`held`, `inputRouter`),
`./screenContext` (`screenCtx`), `./session` (`identity`, `sessionGateBlocks`, `store`), `./views`
(`dialogueView`, `leaderboardView`, `menuView`, `pvpView`, `tradeView`), `../tactics/presentation` (`CAPS`,
`resultsMs` is 3000), `../ui/battleModel`, `../ui/battlePolicy` (`outcomeOnTop`, `renderableBattle`,
`shouldAutoContinue`), `../ui/contextStack`, `../ui/overlayRegistry` (`canOpen`), `../ui/screens/index`
(`SCREEN_ADAPTERS`, `ScreenHost`).

## How to load it

Model: `client/src/shell/battleFrame.test.ts` and `client/src/shell/notices.test.ts` (fresh registry per test).
`// @vitest-environment happy-dom`; `vi.resetModules()`, then dynamic-import, in one registry:
`./session`, `./views`, `./feedback`, `./inputState`, `./screenContext`, `./battleFrame`, `./commandPort`, then
`./frames`. Then **install the hint host** — `syncStack` calls `paintWorldHint`, which throws
`shell/feedback: the hint host is not installed` until then — exactly as `main.ts` does:
`feedback.installHintHost({ menuOnTop: () => frames.menuPlace() === 'top', repaintMenu: () => {} })`. When a test
shows battle views, install the battle port as `main.ts` will:
`battleFrame.installBattlePort({ stack: () => frames.contextStack, clearOutcomeEdge: frames.clearOutcomeEdge })`.
Views: `views.mountViews({ dialogueView: fake, menuView: fake, ... })` takes a `Partial<ViewHandles>`; a fake is a
plain object with the members the code touches (`visible`, `hide()`, `setCovered()`), cast through `unknown`.
A player frame is opened with `frames.openFrame(id, open, show)` where `open` is a `FrameOpen` whose `probe` reads a
local `shown` flag your `show` sets (a probe that reads false makes the closing `syncStack` pop the frame again —
`hiddenPops`). Read `client/src/ui/contextStack.ts` (`openEdge`, `contextStep`, `reconnectSweep`,
`RECONNECT_CLOSES`, `WORLD_STACK`, `MIRRORED_IDS`) for which frames a reconnect closes and which it keeps.

**No `vi.mock`, `vi.doMock` or module mock of any kind** in this file (the spec forbids adding a mock). `vi.spyOn`
on an object's method (`inputRouter.resetRepeat`, `screenHost.observe`, `performance.now`, `store.onBatchApplied`,
`window.addEventListener`) is fine. The real client-wasm package loads under vitest.

The terminal-outcome path, for the auto-advance and the outcome edge: `battleFrame.mountBattleFrame(el)`, a Finished
battle in the store for the own identity (`session.adoptIdentity(ME)`; anchor + tactical row — copy the fixture
shapes in `client/src/shell/battleFrame.test.ts`, which builds a results panel; do not import test files), then
`battleFrame.refreshBattle()` shows the results panel; `frames.syncStack()` then mirrors `battleView` over the
world base (`outcomeOnTop`) and stamps `outcomeShownAtMs = performance.now()` (spy it to a constant). Read
`client/src/ui/battlePolicy.ts` (`outcomeOnTop`, `shouldAutoContinue`) and `client/src/tactics/presentation.ts`.

## What to cover (each its own `it`; behaviour through the module only)

1. **Roster:** `Object.keys(module).sort()` equals the 28 names; `expectTypeOf<keyof FramesModule>()` pins the same
   set (tsc checks it); `expectTypeOf` the four owner functions' signatures.
2. **Module scope is inert:** with every other shell module already imported in the fresh registry, spy
   `store.onBatchApplied`, `window.addEventListener`, `document.addEventListener`, snapshot `document.body.innerHTML`;
   then import `./frames`: no call, no DOM change.
3. **Fresh state:** `contextStack` deep-equals `[{ kind: 'world' }]`, `outcomeShownAtMs` null, `closeLeftFocusAdrift`
   false, `upperIds()` `[]`, `menuPlace()` `'absent'`, `topOverlay()` null, `worldIsBare()` true.
4. **`clearOutcomeEdge`:** with the outcome edge stamped (results shown, synced), it sets `outcomeShownAtMs` to null
   (read through the live import). And it nulls `autoContinuedAtMs`: with `performance.now` held at one constant,
   after the auto-advance fired once for edge E, `clearOutcomeEdge()` then `syncStack()` re-stamps the same E, and
   `takeResultsAutoContinue(E + 3000)` is true again — without the second null it would stay false.
5. **`takeResultsAutoContinue`:** false with no edge (fresh); false at `shown + 2999`; true at `shown + 3000`
   exactly once (a second call at any later `now` is false for the same edge); false while the results panel is
   hidden even past the cap; true again for a new edge (the outcome leaves the top — a frame over it, or the panel
   hidden then shown — and comes back, re-stamped at a different `performance.now`). Pin 3000 as a literal.
6. **`sweepForReconnect`:**
   - a reconnect-closing player frame on the stack (e.g. `menuView`, or a frame opened over a battle) is popped and
     closed through its open's `hide` (called once), and `contextStack` ends as the base;
   - it syncs first: a dialogue shown since the last sync (fake `dialogueView.visible` flipped true without a sync)
     is on the stack afterwards and kept (the sweep never closes the dialogue; its `hide` is never called);
   - `inputRouter.resetRepeat` is called when the sweep shrinks the stack, and not by the sweep itself when nothing
     is swept (count calls across the sweep only; the sync's own mirror edges may call it — set the fixture so the
     sync raises no edge in the no-sweep case);
   - frames `reconnectSweep` keeps (read `RECONNECT_CLOSES`) stay on the stack and are not hidden.
7. **`pumpCareReadiness`:** with `boxView` opened on the stack (`openFrame('boxView', open, show)`), spy
   `screenHost.observe`: `pumpCareReadiness(999)` no call; `(1000)` one call with `(contextStack, screenCtx)` (assert
   both args `toBe` the module instances); `(1999)` no further call; `(2000)` a second call. Without `boxView` on the
   stack: no call at `(5000)`, and the clock is not advanced — opening `boxView` then and pumping at `(5001)` calls
   observe at once (the tick is measured from the last observe, which never happened past 0). Pin 1000 as a literal.

Pin spec'd literals as literals (3000, 1000, the error message if you assert one), never through imported constants.

## Additions from the plan red-team (bind these — each kills a measured surviving mutant)

The red-team patched each base site with wrong implementations and ran the `main.*` family: these survive every
boot test, so **your file is their only protection**. Write the case that kills each:
- **`clearOutcomeEdge`:** dropping either null, or the whole body. Assert both nulls separately (the constant-clock
  case above for `autoContinuedAtMs`; the direct `outcomeShownAtMs` read for the other). Also prove it through the
  battle port the way `main.ts` wires it: install `{ stack: () => frames.contextStack, clearOutcomeEdge:
  frames.clearOutcomeEdge }` and drive `holdResultsForPlayback` (a results switch while the visible tactical shell
  still plays the battle — see `client/src/shell/battleFrame.test.ts`'s results-wait cases) if you can reach it
  without a mock; if not, say so in your report.
- **`takeResultsAutoContinue`:** no latch (true twice for one edge); no `!==` guard; ignoring the results panel's
  visibility; reading `performance.now()` instead of `now`. So: false at `shown + 2999` THEN true at `shown + 3000` on
  the same edge (kills a latch set unconditionally); a second call false; every `now` you pass must DIFFER from the
  value your `performance.now` spy returns (else a fresh-clock mutant survives); false with the panel hidden past
  the cap; true again only after a genuinely new edge.
- **`sweepForReconnect`:** no `resetRepeat`; `resetRepeat` unconditional; commands run before the assignment. So:
  the closing frame's `hide` records `frames.contextStack` when it fires, and the test asserts that stack is
  already the swept one; spy the real `inputRouter.resetRepeat` and count exactly one call when the sweep shrinks
  the stack, zero when it does not (with a fixture whose sync raises no edge).
- **`pumpCareReadiness`:** interval 999, interval 1001, `>` for `>=`, the stamp outside the `if`, the stamp from
  `performance.now()`. So: from a fresh module (clock 0) `(999)` silent, `(1000)` observes, then `(1999)` silent,
  `(2000)` observes; separately: `(1500)` with no `boxView` on the stack, then open `boxView` and `(1501)` observes
  (a stamp outside the `if` would make it silent); hold `performance.now` at a value far from every `now` you pass.
- **The gates' names:** `frames.movementGate.name === 'movementGate'` and `frames.worldBaseLive.name ===
  'worldBaseLive'` (an aliased export, `export { other as movementGate }`, would still pass the SO2 source pins).

Note: frames.ts imports no wasm module itself, but `./battleFrame` does (the real client-wasm package), so it loads
in your registry exactly as in `battleFrame.test.ts`. Do not reach for a mock: copy that file's Finished-battle
fixtures (anchor + tactical row + units) to get a real, visible `ResultsPanel`.

## Doctrine (repo scanners and test rules)

- No test reads a source file as text, pins doc prose, or tests a checker. Behaviour through the module only.
- `scripts/check-secrets.mjs` flags `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` on any line — avoid.
- `mr-comment-scan` flags in comments: criterion/slice ids (`st-29`, `ST29.2`, `so-2` …; allowed only as the trailing
  token of a test title) and history words ("no longer", "the old", "used to", "was", "moved", "previously").
  Comments state what the code does now.
- Biome formats/lints the file (root `biome.json`, lineWidth 100, single quotes): no unused imports, `const` where
  possible, import order sorted.
- Every test must fail today (no module) and pass against a verbatim move. No order dependence between tests.
- Report, apart from the tests: any **defect** you see in the base code (not fixed here; reported), and any
  **question** about the contracts.
- Finish with: the file path, the test count, and a one-line list of what each test proves.
