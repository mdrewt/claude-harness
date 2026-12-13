# st-37 tester brief — `client/src/shell/input.ts`

You write the gating tests for a behaviour-preserving refactor (TDD red phase,
`~/.claude/harness/standards/testing-tdd.md` §Behavior-preserving changes). You have no shell: you cannot run
anything. The orchestrator runs every test and comes back with failures. Work only in the worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-37` (all paths below are
relative to it).

## The slice

Twenty-seven top-level names and the body of the `keyup` listener move, verbatim, from `client/src/main.ts` to a NEW
module `client/src/shell/input.ts`. Nothing a player can observe changes. `main.ts` keeps every listener
registration and imports back what it still reads. Three `let`s that `main()` assigned at boot are now assigned only
through three owner functions the new module exports.

The module does not exist yet (that is the red run: your new test file fails to resolve `./input`). Its code is
today's `client/src/main.ts`, base commit 701a30f6: lines 427-448 (`STOP_TYPING_TARGETS`, `stopTyping`), 482-891
(`routeCtx` … `handleKeyDown`), 908-914 (the keyup listener's body) and 921-1031 (`TerminalPhase` … `pollPad`).
Read those ranges in full before writing: they are the behaviour you test.

## Contracts

Module: `client/src/shell/input.ts`. Test file: `client/src/shell/input.test.ts` (new, yours).

Runtime exports, exactly these 13 (nothing else is exported at run time):

| Export | Signature | What it is |
|---|---|---|
| `routeCtx` | `(): RouteContext` (`../input/router`) | the router context, body = main.ts:485-531 |
| `applyRouterEffect` | `(effect: RouterEffect): void` | body = main.ts:534-563 |
| `controlsCapture` | `(): CaptureTarget \| null` (`../ui/controlsModel`) | main.ts:623-627 |
| `cancelControlsCapture` | `(): void` | main.ts:663-668 |
| `pointerPress` | `(button: VButton): void` (`../input/buttons`) | main.ts:704-712 |
| `pointerTop` | `(): PointerTop` (`../input/pointerSource`) | main.ts:716-722 |
| `worldCanvasEl` | `HTMLElement \| null`, a live `export let`, initially `null` | main.ts:741 |
| `handleKeyDown` | `(e: KeyboardEvent): void` | main.ts:883-891 (calls the private `onKeyDown`, 745-879) |
| `handleKeyUp` | `(e: KeyboardEvent): void` | NEW name for the keyup listener's body: `releaseNavHeld(e.code); syncStack(); for (const edge of keyboard.keyup(e)) routeEdge(edge);` |
| `pollPad` | `(): void` | main.ts:966-1031 |
| `mountWorldCanvas` | `(el: HTMLElement \| null): void` | NEW owner function: assigns `worldCanvasEl` |
| `mountPointerSource` | `(source: PointerSource): void` | NEW owner function: assigns the private `pointerSource` |
| `mountWorldPrompt` | `(paint: () => void): void` | NEW owner function: assigns the private `paintWorldPrompt` |

Private (NOT exported; reach them only through the exports): `STOP_TYPING_TARGETS`, `stopTyping`, `routeEdge`,
`runAccel`, `openAccelPath`, `endControlsCapture`, `settleControlsCapture`, `captureControlsKey`, `pointerSource`,
`paintWorldPrompt`, `pressEdges`, `suppressNativeMovementDefault`, `gameScreenEl`, `onKeyDown`, `TerminalPhase`,
`terminalPhase`, `padPhase`, `pollTerminalPad`.

The module imports these shell modules (same instances your test must import from the same fresh registry):
`./account`, `./battleFrame`, `./bugReport`, `./commands`, `./feedback`, `./frames`, `./inputState`, `./interact`,
`./menu`, `./movement`, `./screenContext`, `./screens`, `./session`, `./views`. It imports no catalog resolver and
registers nothing on `store`, `window` or `document` at import.

## Files you may write

1. `client/src/shell/input.test.ts` — new.
2. The comment re-points listed under "Comment edits" below — exactly those lines, exactly that text.

Nothing else. In particular do NOT touch: any assertion, title, message, mock or helper of an existing test;
`client/src/ui/i18n/catalogParity.test.ts`; `client/test-util/mainBootHarness.ts`; anything under `client/e2e`; any
non-test file. Do not create `client/src/shell/input.ts`.

## The harness to copy

- `client/src/shell/commands.test.ts` lines 1-200 is the house pattern for a shell-module test: `// @vitest-environment
  happy-dom` on line 1, `vi.resetModules()` + dynamic imports per test so every shell module the test drives is in
  the SAME fresh registry, `await import('../../../client-wasm/pkg/client_wasm.js')` first, a recording link through
  `session.adoptConnection`, recording views through `views.mountViews`, `installCommandPort`/`installHintHost`/
  `installMenuHost`/`installBattlePort` with the fresh modules' own functions. Read it and reuse its shapes (do not
  import from it).
- `/tmp/st-37-rt.Cu0ome/poc/input.redteam.test.ts` (71 lines) is a proof-of-concept that PASSES against a scripted
  copy of the module: a real `PointerSource` over a real `#game-screen`, `navigator.getGamepads` stubbed with a
  mutable buttons array, the session terminal raised through `adoptConnection({ sessionState })`, and `pollPad`
  driven poll by poll. Read it; it shows working code for the pad, the pointer hover mark and the session gate.
- `client/src/shell/screens.test.ts` around line 221 and `client/src/shell/bugReport.test.ts` show `adoptConnection`
  and the fresh-registry pattern again.

## Rules for every test (each one is a measured trap in this module)

1. **No module mock.** No `vi.mock`, `vi.doMock`, `vi.hoisted` module replacement. Fakes enter only through the
   modules' own mounts and installs (`mountViews` with a recording stand-in for a view handle, `adoptConnection`,
   `adoptIdentity`, the port installs) and through globals (`navigator.getGamepads`, `performance.now`,
   `console.error`, `URL.createObjectURL`). Spies on a fresh module's exported object property are fine
   (`vi.spyOn(freshStore, 'onBatchApplied')`).
2. **Fresh registry per test.** `pointerSource`, `paintWorldPrompt` and `padPhase` are private and cannot be reset
   (`mountPointerSource`/`mountWorldPrompt` take no null). Every test does `vi.resetModules()` and re-imports
   `./input` together with every shell module it touches.
3. **happy-dom key events:** construct every `KeyboardEvent` with `{ bubbles: true, cancelable: true, code, key }`.
   Without `cancelable: true`, `defaultPrevented` stays `false` after `preventDefault()` and every "not prevented"
   assertion passes vacuously. Each "not prevented" assertion needs a positive control in the same test or its
   neighbour: the same key on the path that does prevent, reading `defaultPrevented === true`.
4. **Dispatch from a real element.** An undispatched event has `target === null`, which the code reads as
   router-owned. Mount `<div id="game-screen">…</div>` in `document.body`, register
   `window.addEventListener('keydown', input.handleKeyDown)` / `('keyup', input.handleKeyUp)` in the test (remove
   them in `afterEach`), and `dispatchEvent` from a focused element inside (or, for the outside case, outside)
   `#game-screen`. Without a `#game-screen` element `outsideGameScreen` is always false and that branch is
   unreachable.
5. **The session terminal:** `sessionGateBlocks()` is `conn?.sessionState() !== 'hidden'` and is `false` with no
   connection adopted. Raise it with `session.adoptConnection({ sessionState: () => state, linkFrozen, live } as …)`
   where the test flips `state`; control: `'hidden'` does not block. `sessionView?.applyRowOp` is a silent no-op
   until a session view is mounted (`mountViews({ sessionView: standIn })`); the `'armed'` phase needs the real
   `applySession` path (`./account`) to set `sessionModelState.confirmPending`.
6. **The pad:** `navigator.getGamepads` is undefined in happy-dom. Stub it with `Object.defineProperty(navigator,
   'getGamepads', { configurable: true, value: () => [pad] })` over one standard-mapping pad with 17 buttons and
   `axes: [0, 0]`; default table: A = button 0, B = 1, Y = 3, Start = 9 (read `client/src/input/padBindings.ts` for
   the D-pad indices). The FIRST `pollPad()` after the terminal's phase changes only lets everything go and returns
   (it eats a press held through the change): poll once, release, poll, then press fresh.
7. **Time:** a test that depends on the clock stubs `performance.now` (`vi.spyOn(performance, 'now')`); none sleeps.
8. **Test names lead with the behaviour.** No criterion id or slice id anywhere in a comment or a title; no history
   wording in comments ("no longer", "used to", "the old", "was"). Comments state what the code does now. No fixture
   line of the form `password|secret|api_key = '<8+ chars>'`. <!-- gitleaks:allow -->
9. **Forbidden shapes:** no test that reads a source file as text, pins prose, counts lines, or asserts only that a
   symbol exists (the export roster test below is the one allowed anti-vacuity guard, and it must not be the only
   test that reaches any export).
10. **Bite:** for each behaviour, write the positive control that makes the assertion fail if the behaviour were
    absent (a mounted vs unmounted source, a blocked vs unblocked gate, an inside vs outside target).

## Required cases (priority order; aim for roughly 35-50 tests, depth over count)

### 1. The module's surface
- The runtime export roster is exactly the 13 names (sorted `Object.keys` of the namespace), and each function
  export is a function.
- Import is inert: with every dependency module imported first, importing `./input` calls `store.onBatchApplied`
  zero times, adds no listener on `window` or `document` (wrap `addEventListener` on both, restore after), and
  leaves `document.body`/`document.documentElement` attributes and markup as they were. (`commands.test.ts` has this
  test for its module: same shape.)

### 2. The three owner functions (the interface this slice adds) — each through behaviour
- **`mountWorldCanvas`**: `worldCanvasEl` reads `null` before any mount, the mounted element after, and `null`
  again after `mountWorldCanvas(null)` (read it as `input.worldCanvasEl` through the namespace each time: it is a
  live binding). Behaviour: a key press that arrives while focus is stranded inside a hidden subtree
  (`document.activeElement` inside an element whose inline `style.display === 'none'`, see
  `frames.focusInsideHiddenSubtree`) moves focus to the mounted canvas; with no canvas mounted focus stays where it
  was; after a second mount the second element takes it. Same heal on a pad press (`pollPad`, main path).
- **`mountPointerSource`**: build a REAL `PointerSource` (`../input/pointerSource`) over the real `#game-screen`
  (constructor: `(screen, () => canvas, { top, press, capturing, cancelCapture })`; a `pointermove` with
  `pointerType: 'mouse'` puts class `mr-pointer-hover` on the screen; `keyPressed()` removes it). ALL FIVE call
  sites of `pointerSource?.keyPressed()` must each be proven, each with the control "no source mounted: the mark
  stays":
  1. `handleKeyDown` (any key press);
  2. `pollTerminalPad` (a pad press that maps to a terminal op while the session terminal is up);
  3. the pad-capture read in `pollPad` (a pad press while a Pad cell of Controls waits: stack top is the screen
     frame `controlsView` and `controlsView.capturing.slot === 'pad'`, focus inside the game screen);
  4. the pad's B while Controls waits for a KEY (`capturing.slot !== 'pad'`), focus inside the game screen: the
     mark is cleared and the capture is cancelled;
  5. the main pad path (a pad press at the world with focus inside the game screen).
  For 3 and 4 the stack top must really be `{ kind: 'screen', id: 'controlsView' }` (open it the way the shell does:
  read `./screens`/`./frames` for the open path, e.g. `openFrame`), and `controlsView` is a recording stand-in
  mounted through `mountViews` whose `capturing` getter the test sets.
- **`mountWorldPrompt`**: after a mounted painter, `pointerPress('A')` at the world runs it exactly once, after the
  press routed; under the session terminal `pointerPress` routes nothing and the painter does not run; with no
  painter mounted `pointerPress` does not throw. A painter that throws surfaces its own error and never masks a
  router error (read the comment at main.ts:710).

### 3. `handleKeyUp`
- A consumed press is recorded as nav-held and its keyup releases it (`inputState.navHeldCodes`).
- The release routes: a direction held by a key at the world (`held.isHeld(dir)` from `./inputState`) is let go by
  its keyup.
- The sync comes BEFORE the routing. This needs a state where the stack differs across the sync and the routed
  edge's outcome depends on it (the router's context is built from the stack: `nav`, `hold`, `worldActive`). A bare
  D-pad release does NOT prove it (the router always answers a release with `dirUp`). If you can build a case that
  fails when the sync is deleted AND when it is moved after the loop, write it; if you cannot, do not claim it in a
  title or comment and say so in your report.

### 4. `handleKeyDown`, reached through the module (one or two cases per branch, with controls)
- Target outside `#game-screen` (and not `<body>`): nothing routes, nothing is prevented; the same key inside routes.
- The session terminal: a bound movement key is prevented and not routed (no `Face` sent, nothing held).
- A Ctrl/Alt/Meta chord: not prevented, not routed.
- An OS repeat (`repeat: true`) of a movement key: prevented, and no second `Face`.
- A movement key at the world: one `Face` through the recording link for the first press of a direction, the
  direction marked held; a second key for the same held direction sends nothing.
- The stack is synced on both sides (`handleKeyDown`'s `try`/`finally`): after a press whose routing throws, the
  second sync still ran. Build the throw without a module mock (for example a mounted stand-in view or adapter that
  throws when the screen host asks it), and prove the sync by its effect on the stack.
- Typing: Escape in a focused text field inside an `aria-modal="true"` frame blurs the field, focuses the next
  shown, enabled, non-text control, is prevented and does not propagate further; Enter in the field presses A.
- F9 downloads the bug bundle and is prevented (observe the download through a global, e.g.
  `URL.createObjectURL`); F8 is prevented only while the mounted error overlay is visible.
- One accelerator through the live table (read `client/src/input/bindings.ts` for the defaults): prevented, and its
  path opens from the base; behind the sign-in gate it opens nothing.

### 5. `pollPad`
- The first poll after the terminal opens or closes only lets everything go (a button held through the change does
  not act until released and pressed again).
- At the world: a D-pad press routes (held / `Face`), a release alone routes as a keyup does, a press with focus
  outside the game screen routes nothing and lets everything held go.
- Under the terminal: the D-pad and A work the session view's rows (`applyRowOp` on the mounted stand-in), every
  other button does nothing, and a press with focus outside the game screen is dropped.
- A pad accelerator runs after the edges and the stack is synced after it.

### 6. The capture seam and the pointer
- `controlsCapture()` is `null` unless the top frame is the screen `controlsView` and the view is capturing.
- `cancelControlsCapture()` does nothing when no slot waits; when one waits it toasts the cancelled line and ends
  the capture through the screen's B.
- A key pressed while a Key slot waits is the capture's (Escape, Enter and Backspace included), ahead of every
  other path; a refused key keeps the slot waiting and shows its reason as the frame's hint; the Cancel chip's own
  activation key is left to the chip.
- `pointerTop()`: `'world'` at the bare world base, `'other'` while the world sheet is open, `'frame'` over a
  screen or prompt frame, `'other'` over any other top.
- `applyRouterEffect`: `dirDown` sends one `Face` and marks the direction held, and sends nothing for a direction
  already held; `dirUp` releases; `command` runs the command and hands the Monsters frame's feedback line only when
  `boxView` is the top upper frame.
- `routeCtx()`: `worldActive` follows the movement gate; `nav` is absent at the bare world and present with the
  menu on top / covered; the `screen` callback skips the tactical playback on A, B or Start while the results wait.

Where a case needs wiring you cannot establish from reading the code, write the cases you can prove, and list the
rest in your report under "not written", with the reason. A smaller file of tests that bite beats a larger one with
guesses.

## Comment edits (yours; comment-only; one line for one line; change nothing else on the line)

Each row: file, line number at base, the exact text to replace → the replacement. If the line does not hold the
old text exactly, do not edit it and report it.

| File (under `client/src/`) | Line | Old → New |
|---|---|---|
| `main.remap.test.ts` | 520 | `a main.ts that never calls learnKey` → `a keydown that never calls learnKey` |
| `main.a11yFocus.test.ts` | 3 | `RUNTIME gate over main.ts's world-focus hotkey guard` → `RUNTIME gate over the shell's world-focus hotkey guard` |
| `main.a11yFocus.test.ts` | 49 | `every key: main.ts's keydown handler returns early on` → `every key: shell/input.ts's keydown handler returns early on` |
| `main.a11yFocus.test.ts` | 1508 | `every key. main.ts looks` → `every key. shell/input.ts looks` |
| `main.dispatch.test.ts` | 181 | `outcome line. main.ts ends it on` → `outcome line. shell/input.ts ends it on` |
| `main.exportTransport.test.ts` | 106 | `swallowed by main.ts's session gate` → `swallowed by the keydown's session gate` |
| `main.privacyWiring.test.ts` | 132 | `swallowed by main.ts's session gate` → `swallowed by the keydown's session gate` |
| `main.accel.test.ts` | 698 | `a tab table in main.ts that swaps two of` → `a tab table in the shell that swaps two of` |
| `main.accel.test.ts` | 740 | `tab table in main.ts that bound` → `tab table in the shell that bound` |
| `ui/renameView.test.ts` | 98 | `main.ts's typing rule owns Escape` → `shell/input.ts's typing rule owns Escape` |
| `ui/renameView.test.ts` | 576 | `main.ts's typing rule owns Escape` → `shell/input.ts's typing rule owns Escape` |
| `ui/boxView.test.ts` | 2762 | `types into the page: main.ts's` → `types into the page: shell/input.ts's` |
| `ui/menuView.test.ts` | 846 | `before main.ts's ladder sees them.` → `before shell/input.ts's ladder sees them.` |
| `ui/screens/index.test.ts` | 414 | `main.ts's battleButton opens the menu` → `shell/input.ts's battleButton call opens the menu` |
| `ui/screens/index.test.ts` | 419 | `main.ts's battleButton still opens` → `shell/input.ts's battleButton call still opens` |
| `ui/screens/battleScreen.test.ts` | 12 | the trailing `main.ts's` → `shell/input.ts's` |
| `ui/overlayRegistry.test.ts` | 25 | `unconditionally in main.ts (pinned` → `unconditionally in shell/input.ts (pinned` |
| `prediction/heldKeys.test.ts` | 321 | `main.ts filters \`e.repeat\`` → `shell/input.ts filters \`e.repeat\`` |
| `prediction/heldKeys.test.ts` | 364 | `forgets to empty. main.ts calls` → `forgets to empty. The shell calls` |
| `prediction/heldKeys.test.ts` | 366 | `(main.ts:308/851/884/965/1114); a surviving stamp` → `(shell/inputState.ts, shell/frames.ts, shell/movement.ts); a surviving stamp` |
| `prediction/movementSim.test.ts` | 16 | `the POST-FIX main.ts wiring` → `the POST-FIX shell wiring` |
| `prediction/movementSim.test.ts` | 276 | `the model tracks main.ts,` → `the model tracks the shell,` |
| `prediction/movementSim.test.ts` | 310 | `/** main.ts keydown movement branch (:1093-1099) —` → `/** shell/input.ts's keydown movement branch (\`applyRouterEffect\`) —` |
| `prediction/movementSim.test.ts` | 326 | `/** main.ts keyup (:1107-1110). */` → `/** shell/input.ts's keyup (\`handleKeyUp\`). */` |
| `tactics/deployPanel.test.ts` | 315 | `opens the main menu through main.ts)` → `opens the main menu through shell/input.ts)` |

If, while reading, you find another TEST-file comment that names `main.ts` as the home of code in the moved ranges,
do not edit it: list it in your report (file:line, the text) and the orchestrator decides. Assertion messages and
test titles that name `main.ts` are never edited.

## Report (your final message)

1. Files written, with the test count of `input.test.ts` and its describe/it titles.
2. **Defects**: anything in the moved code that looks wrong (reported, never fixed here).
3. **Questions**: anything in this brief or the contract that was ambiguous, and the reading you took.
4. **Not written**: required cases you left out, each with the reason.
5. Every comment edit applied (file:line), and any row you could not apply.
6. For each required case in "The three owner functions" and "`handleKeyUp`": which test proves it and what its
   positive control is.
