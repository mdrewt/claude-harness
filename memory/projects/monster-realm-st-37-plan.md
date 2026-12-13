# st-37 plan — client platform: the input (`shell/input.ts`)

Spec: `structure.spec.md` §st-37 (`type: refactor · tier: hard`, an interface change). Base `701a30f6` (= origin/master,
st-36 merged as #930). Worktree `.claude/worktrees/st-37`, branch `slice/st-37`. Scratch: `/tmp/st-37-work.vzlMRH`.

## Measured at base 701a30f6

- **The twenty-seven names** are top-level in `client/src/main.ts`, as the spec says (21 `const`, 4 `let`, 1 `type`,
  1 `function`); no `client/src/shell/input.ts` exists. Three ranges:
  - A, 427-448: the stop-typing comment, `STOP_TYPING_TARGETS` (:431), `function stopTyping` (:432).
  - B, 482-891: `routeCtx` (:485), `applyRouterEffect` (:534), `routeEdge` (:566), `runAccel` (:574), `openAccelPath`
    (:602), `controlsCapture` (:623), `endControlsCapture` (:631), `settleControlsCapture` (:638), `captureControlsKey`
    (:654), `cancelControlsCapture` (:663), `let pointerSource` (:671), `let paintWorldPrompt` (:674), `pressEdges` (:683),
    `pointerPress` (:704), `pointerTop` (:716), `suppressNativeMovementDefault` (:730), `let worldCanvasEl` (:741),
    `gameScreenEl` (:743), `onKeyDown` (:745), `handleKeyDown` (:883).
  - C, 921-1031: `type TerminalPhase` (:922), `terminalPhase` (:923), `let padPhase` (:928), `pollTerminalPad` (:936),
    `pollPad` (:966).
  - The keyup listener (:908-914): its two comment lines and its three-statement body move; the registration stays.
- **What stays between the ranges:** the two keydown filter listeners with their capture-phase comment (:892-906),
  `blur` and `visibilitychange` (:916-919), `protocolMismatchLine`, `lastFrameErrorMessage`, the `error` pair, the
  reconcile batch listeners.
- **`main.ts`'s remaining readers of moved names:** the keydown filters (`handleKeyDown`); the keyup registration; in
  `main()`: the canvas assignment (:1636) and three reads of `worldCanvasEl` (:1638, :1794 the pointer source's canvas
  getter, :1877 the banner's `returnFocus`, :2273 the frame's `returnFocus`), the Controls handlers'
  `onCancelCapture: cancelControlsCapture` (:1757), the `PointerSource` construction (:1794-1799: `pointerTop`,
  `pointerPress`, `controlsCapture`, `cancelControlsCapture`), `paintWorldPrompt = paintPrompt` (:2224), the frame
  loop's `pollPad()` (:2231) and `inputRouter.tick(routeCtx())` + `applyRouterEffect` (:2253).
- **No hidden dependency.** Every binding the moved bodies read is a shell module's export or an `input/`/`ui/`
  module's, and the shell ones are exactly module-map row 18's column: `views` (boxView, controlsView,
  errorOverlayView, profileView, sessionView), `inputState` (applyBindings, applyPadBindings, bindings, held,
  inputRouter, keyboard, navHeldCodes, noteInputSource, noteNavHeld, pad, padBindings, releaseAllInput,
  releaseNavHeld), `feedback` (dismissErrorToast, route), `session` (identity, sessionGateBlocks), `screenContext`
  (screenCtx), `battleFrame` (resultsAwaitDrain, tacticalOwnsStart, tacticsBattle), `frames` (contextStack,
  focusInsideHiddenSubtree, inHiddenSubtree, menuPlace, movementGate, outcomeShownAtMs, screenHost, syncStack,
  upperIds), `movement` (jump, sendIntent), `account` (openProfile, sessionModelState), `screens` (toastControls),
  `menu` (applyMenuStep, menuState, openMenu, profileSectionOf, signInGateView), `interact` (worldPort), `bugReport`
  (downloadBugBundle), `commands` (applyStack, dispatch). No `main.ts` binding but the 27.
- **Catalog keys: none.** The ranges hold no `i18nT(`/`tf(` call (`outcomeText` resolves inside `ui/controlsModel`), and
  `input.ts` does not import the resolver: `catalogParity.test.ts` needs no edit (roster and key lists unchanged).
- **No wasm export** is imported by the moved code: `client/test-util/mainBootHarness.ts` is unchanged.
- **Source scans that read `main.ts` by path** (spec: "Pins: none"): `net/connection.test.ts` E1-MAIN-01/03/04 (no
  `joinGame`, no `reducers[` in main.ts + shell/account.ts): the moved code holds neither token. `ui/screens/
  mainMenuScreen.test.ts` UIF15C.1 (main.ts + shell/menu.ts hold `menuState`, read no `.level`, name no `MenuLevel`/
  `menuOptions`; length floor 5000): two `menuState` reads (`mainMenuStep(menuState, …)`, `mainMenuPick(menuState, …)`)
  leave its sight; menu.ts still satisfies the anti-vacuity and `MenuState` has no `level` field, so `tsc` refuses the
  read it pins. Disposition: none (st-36 precedent, note n2 there); a note for the merger.
- **Base counts:** client vitest 275 files / 7800 tests (16.5 s); `main.*` 39 files / 998 tests; catalogParity 18.

## Build

1. **`client/src/shell/input.ts`** (new), by script from base `main.ts`: a header comment, the imports, then A, B, the
   keyup body as a named export, C, then the three owner functions. Bodies verbatim; the only edits are `export` on
   the names `main.ts` still reads: `routeCtx`, `applyRouterEffect`, `controlsCapture`, `cancelControlsCapture`,
   `pointerPress`, `pointerTop`, `worldCanvasEl` (`export let`), `handleKeyDown`, `pollPad`. New:
   ```ts
   // A release ends a hold only when the last key or source holding that direction lets go. Synced
   // first, as a keydown is: a gate read does not sync (so-2).
   export const handleKeyUp = (e: KeyboardEvent): void => {
     releaseNavHeld(e.code);
     syncStack();
     for (const edge of keyboard.keyup(e)) routeEdge(edge);
   };

   // --- the owner functions main.ts calls ---
   export function mountWorldCanvas(el: HTMLElement | null): void { worldCanvasEl = el; }
   export function mountPointerSource(source: PointerSource): void { pointerSource = source; }
   export function mountWorldPrompt(paint: () => void): void { paintWorldPrompt = paint; }
   ```
   `pointerSource`, `paintWorldPrompt` and `padPhase` stay unexported `let`s (no reader outside the module; the
   owners table says so). `PointerSource` and `PointerTop` are `import type`. Module scope declares functions and
   four `let`s: it registers nothing on `store`, `window` or `document`, writes nothing to the document, resolves no
   string.
2. **`client/src/main.ts`**: ranges A, B, C gone; one import from `./shell/input` (biome's slot: after
   `./shell/frames`); the keyup registration becomes `window.addEventListener('keyup', handleKeyUp);` on the same
   position; `worldCanvasEl = mount.querySelector('canvas');` → `mountWorldCanvas(mount.querySelector('canvas'));`;
   `pointerSource = new PointerSource(…)` → `mountPointerSource(new PointerSource(…))` (same arguments);
   `paintWorldPrompt = paintPrompt;` → `mountWorldPrompt(paintPrompt);`. Unused imports drop (biome + tsc). The two
   keydown filters, `blur`, `visibilitychange` and every batch listener keep their order.
3. **Comments the move makes false** (comment-only; `touches-delta:`), production files (implementer):
   `ui/renameView.ts:8`, `ui/boxView.ts:69,446`, `ui/focusTrap.ts:22-23,38,145`, `ui/sessionView.ts:88`,
   `ui/controlsView.ts:32-34`, `ui/screens/index.ts:7-8,64`, `ui/screens/battleScreen.ts:11,84`,
   `ui/screens/mainMenuScreen.ts:2`, `input/glyphs.ts:4`, `shell/inputState.ts:51`, `shell/bugReport.ts:4`,
   `shell/movement.ts:7-8`, `shell/commands.ts:6-8`, `shell/menu.ts:4`; plus any shell header naming `main.ts` as the
   caller of an export `main.ts` stops importing (measured mechanically at head: per shell module, base imports of
   `main.ts` minus head imports, grepped in that module's header).
   Test files (tester): `main.remap.test.ts:520`, `main.a11yFocus.test.ts:3,49,1508`, `main.dispatch.test.ts:181`,
   `main.exportTransport.test.ts:106`, `main.privacyWiring.test.ts:132`, `main.accel.test.ts:698,740`,
   `ui/renameView.test.ts:98,576`, `ui/boxView.test.ts:2762`, `ui/menuView.test.ts:846`,
   `ui/screens/index.test.ts:414,419`, `ui/screens/battleScreen.test.ts:12`, `ui/overlayRegistry.test.ts:25`,
   `prediction/heldKeys.test.ts:321,364-366`, `prediction/movementSim.test.ts:16,276,310,326`,
   `tactics/deployPanel.test.ts:315`.
   **Not edited, filed as a note:** four `client/e2e` spec comments (`ui-help.spec.ts:96`,
   `movement-input.spec.ts:13-14`, `pad-battle.spec.ts:775-776`, `a11y.spec.ts:1269-1270`), because ST37.3 keeps
   every spec unedited; `docs/e2e-flakes.md:53-54`, a doc outside `touches:` that is neither `ARCHITECTURE.md` nor
   `docs/DECISIONS.md`.
4. **Docs**: `client-platform.md` §4 row 14 + item 14 gone, §2.3 row 17 "none: built", the "moves boot wiring" sentence
   names row 15 only; `client-shell.md`: the owner-function proposals table (its last row was `mountInput`) gives way
   to the three functions in the owners rows, the pump row's `worldCanvasEl`, registration-order item 8 (the keyup
   body is `handleKeyUp`); `ARCHITECTURE.md`: a `shell/input.ts` passage after `shell/commands.ts`'s, and the passages
   the move makes false (movement :1278, account :1304, menu :1361, bugReport :1396, commands :1411, frames :1257, the
   input paragraph at :1169-1175 and :1828 as read at head).

## Contracts — `client/src/shell/input.ts`

Runtime exports, exactly these 13:
`routeCtx(): RouteContext`, `applyRouterEffect(effect: RouterEffect): void`, `controlsCapture(): CaptureTarget | null`,
`cancelControlsCapture(): void`, `pointerPress(button: VButton): void`, `pointerTop(): PointerTop`,
`worldCanvasEl: HTMLElement | null` (live `export let`), `handleKeyDown(e: KeyboardEvent): void`,
`handleKeyUp(e: KeyboardEvent): void`, `pollPad(): void`, `mountWorldCanvas(el: HTMLElement | null): void`,
`mountPointerSource(source: PointerSource): void`, `mountWorldPrompt(paint: () => void): void`.
Private: `STOP_TYPING_TARGETS`, `stopTyping`, `routeEdge`, `runAccel`, `openAccelPath`, `endControlsCapture`,
`settleControlsCapture`, `captureControlsKey`, `pointerSource`, `paintWorldPrompt`, `pressEdges`,
`suppressNativeMovementDefault`, `gameScreenEl`, `onKeyDown`, `TerminalPhase`, `terminalPhase`, `padPhase`,
`pollTerminalPad`.

## Tests (tester, opus)

- `client/src/shell/input.test.ts` (new): the export roster; inertness at import; the three owner functions through
  behaviour (the mounted canvas is what a stale-focus press focuses and what `worldCanvasEl` reads; the mounted
  pointer source's hover mark is cleared by a key press, a pad press and a terminal pad press; the mounted painter
  runs once after a routed pointer press and never under the session terminal); `handleKeyUp` (releases the nav
  hold, syncs, routes the release); `handleKeyDown` reached through the module (session gate, chords, repeat,
  typing, F8/F9, accelerators); `pollPad` phases; the capture seam. No module mock; real shell state.
- Comment edits listed in Build 3 (test files). `catalogParity.test.ts` and `mainBootHarness.ts`: untouched.
- Red run: `input.test.ts` fails to resolve `./input` at the tests-only commit.

## Risks / what might not be met

- **Module evaluation order.** `main.ts` drops direct imports of `input/bindings`, `input/glyphs`,
  `input/keyboardSource` and part of `input/router`, `ui/*` models; `./shell/input` evaluates after `./shell/frames`.
  Measure the order with the client's own esbuild transform at base and head; read every module whose position
  changes for import-time effects.
- **ST37.3 flake.** The e2e suite has known timing flakes (`docs/e2e-flakes.md`). The CHECK runs the suite at base
  first (same script) to prove the environment; a head failure is compared with base before any conclusion.
- **`mr-touches scope`** judges whole lines: no trailing-comment edit on a code line is planned (st-36 n5).
- **The three new `main.ts` call sites and the keyup registration** must each be killed by `main.*` or e2e: measure
  by deleting each (never committed).

## Plan review (reviewer + red-team, round 1)

- **No blocker, no behaviour difference.** The red-team built head by script in `/tmp/st-37-rt.Cu0ome` (`gen-head.cjs`):
  `tsc` clean, `main.*` 39/998 at base and head, registration sequence identical except the keyup argument, full suite
  identical. `main.ts` also drops `boxView`, `errorOverlayView`, `sessionView`, `pad`, `ownership` and the whole of
  `input/bindings`, `glyphs`, `keyboardSource`, `router`, `sessionModel`, `optionsScreen`, `mainMenuScreen`,
  `battlePolicy` (my "part of `input/router`" was wrong).
- **Evaluation order (esbuild per-file transform, depth-first walk):** eight existing modules change relative
  position (`ui/i18n/catalog.en`, `catalog.fr`, `resolver`, `input/glyphs`, `ui/contextStack`, `input/router`,
  `input/keyboardSource` later; `ui/careAction` earlier); none has an import-time effect that reads the document,
  storage, a media query, wasm or the locale. Re-measure on the real head.
- **The e2e comments (reviewer M1).** `spec-driven.md` says a comment the move makes false is corrected in the slice;
  ST37.3 says every spec unedited. The criterion is the gate, so `client/e2e` stays byte-identical and the four
  comments are filed as a note with a follow-up; the PR names the conflict. `docs/e2e-flakes.md:53-54`: note.
- **`client-shell.md:365` (reviewer M2):** the UIF15C.1 row is re-worded: the scan no longer sees `shell/input.ts`'s two
  `menuState` reads, which the type checker protects.
- **Added to the re-point lists (reviewer m1, m5):** `ARCHITECTURE.md` interact passage (`worldPort` to the screen
  host), `ui/sessionView.ts:6-7`, `shell/interact.ts` header (`worldPort`), `shell/account.ts` header as read at head;
  `shell/inputState.ts:51` names both `pollPad` and the frame loop. The mechanical check (exports `main.ts` stops
  importing) runs over shell headers, `ui/` and `ARCHITECTURE.md`.
- **Dropped from the lists (reviewer m2):** `ARCHITECTURE.md:1828` (the capture-phase filter stays in `main.ts`) and the
  Pumps row (`returnFocus` stays in `main()` and reads the import).
- **`client-shell.md` (reviewer m3, m4):** the whole "Owner functions the extractions add" subsection goes (its one row
  was this extraction's); the owners rows keep "`main()` boot: mount" with no function names; the `controlsView` row
  gains `main` (the frame loop's `refreshPrompt`, true at base too) — rows checked mechanically at head.
- **Three owner functions, not `mountInput`:** the three assignments sit at three points of `main()` (:1636, :1794,
  :2224); the spec orders one each. Each gets a doc comment.
- **Tester brief lines (red-team 1-3):** every case dispatches a cancelable event from a real element under a mounted
  `#game-screen`; `navigator.getGamepads` is stubbed; the session gate comes from `adoptConnection`; a fresh registry
  per test; all five `pointerSource?.keyPressed()` sites; `handleKeyUp`'s sync proven by a stack that differs across it
  or the claim dropped. Old gaps, not created by the move: the keyup's `syncStack` (deleting it survives at base) and
  three `keyPressed` sites (terminal pad, pad capture read, pad B cancelling a key capture).
