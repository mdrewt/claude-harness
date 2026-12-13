# st-29 plan — client platform: the frames and the context stack (`shell/frames.ts`)

Spec: `structure.spec.md` §st-29 (`type: refactor · tier: hard`). Base `cef336f8` (= origin/master, after st-28).
Worktree `.claude/worktrees/st-29`, branch `slice/st-29`. Scratch: `/tmp/st-29-work.z7vOou`.

## Measured at base cef336f8

- All 36 names are top-level in `client/src/main.ts` (4945 lines); `contextStack` is a `let`; no
  `client/src/shell/frames.ts`. Ranges (base lines, inclusive): A 587-609 (the tables' comment, `overlayProbes`,
  `overlayHandles`), B 631-851 (`screenViews` .. `worldBaseLive`), C 1164-1174 (`socialPanelView`), D 1247-1283
  (`openFrame`, `openSeated`, `topSocialFrame`), E 1437-1440 (`worldIsBare`), F 2848-2883 (the stale-focus block ..
  `judgeCloseFocus`), G 3528-3534 (the care-tick comment, `CARE_READINESS_TICK_MS`, `lastCareTickAtMs`).
  `RECONNECT_RESETS` (611-629) sits between A and B and stays in `main.ts` (client-shell "What main.ts keeps").
- The moved code references no top-level name that stays in `main.ts` (script `measure.py`). Its imports:
  shell `battleFrame`, `feedback`, `inputState`, `screenContext`, `session`, `views` — exactly module-map row 10's
  column; non-shell `ui/battleModel`, `ui/battlePolicy`, `ui/contextStack`, `ui/overlayRegistry`,
  `ui/screens/index`, `ui/screens/types`, and the three view types. No wasm import, no catalog resolver: the
  catalogParity roster and the wasm stubs are unchanged.
- Outside writers in `main.ts` (code, comments stripped): `contextStack` 1 (the `onReconnect` sweep, 4476-4481),
  `outcomeShownAtMs` 1 and `autoContinuedAtMs` 1 (the battle port's `clearOutcomeEdge` closure, 525-528),
  `autoContinuedAtMs` 1 (the frame loop's results auto-advance, 4753-4758), `lastCareTickAtMs` 1 (the frame loop's
  care tick, 4772-4775).
- Baselines: `main.*` family 36 files / 989 tests; full client vitest 264 files / 7391 tests.
- Pins: SO2 (`main.dispatch.test.ts:5293-5295`, `so2MainLines`) reads `main.ts` for `function movementGate(`,
  `function worldBaseLive(` (SO2-5) and `const overlayProbes|overlayHandles|screenViews` (SO2-6), each a column-0
  `startsWith` header. Disposition (spec): the path `'main.ts'` → `'shell/frames.ts'` on line 5294 is the only edit
  (99 columns, biome lineWidth 100, so it stays one line); every expectation and message byte-identical. Hence
  frames.ts keeps those five headers exactly: the two functions are exported by name (`export { movementGate,
  worldBaseLive };`), the three tables stay private. Other source scans: `mainMenuScreen.test.ts` reads `main.ts`
  for `menuState` (stays); hardcodedStrings / no-html-sink / catalogParity dynamic keys walk the whole tree.
- `docs/DECISIONS.md` "Context stack ownership" at base names no file for the stack (st-19 rewrote the entry to the
  decision-log shape and dropped "the three main.ts tables"); the spec's "names main.ts" is from af826856's
  client-shell.md list. The rewrite adds the home `client/src/shell/frames.ts` in place (the open path, the one
  assigner, the three tables) — spec note.

## Design (fixed by `docs/refactors/client-shell.md`: rules 1-8, map row 10, Ports, Pumps, Owners)

`client/src/shell/frames.ts` — the context stack and what sits on it: opens, syncs, the mirrored tables, the gates.
Body = ranges A, B, C, D, E, F, G in base order, byte-identical except `export ` on the exported declarations and the
declared comment rewrites. Module scope: the three tables, `frameOpens`, `screenHost = new ScreenHost(...)` (no
adapter code runs), the `let`s. Registers nothing, writes no DOM, resolves no string (rule 5).

### Exports — 28 runtime names + 1 type

| Export | Kind | `main.ts` use |
|---|---|---|
| `contextStack`, `outcomeShownAtMs`, `closeLeftFocusAdrift` | `export let` (live) | 43 stack reads; routeCtx's grace; the focus return |
| `screenHost` | `export const` (object, used through its methods) | 21 method calls |
| `syncStack`, `reconcileStack`, `openFrame`, `openSeated`, `frameOpenOf`, `hideFrame`, `overlayVerdict`, `shownOverlays`, `upperIds`, `panelShown`, `socialPanelView`, `topOverlay`, `menuPlace`, `topSocialFrame`, `inHiddenSubtree` | `export function` | callers in `main.ts` |
| `focusInsideHiddenSubtree`, `focusAdrift`, `worldIsBare` | `export const` arrow | callers |
| `movementGate`, `worldBaseLive` | `function` + `export { movementGate, worldBaseLive };` after B | SO2-5's column-0 headers |
| `FrameOpen` | `export interface` (type) | `socialOpen: FrameOpen` |
| `clearOutcomeEdge()` | owner fn (NEW, event) | `installBattlePort({ stack: () => contextStack, clearOutcomeEdge })` |
| `takeResultsAutoContinue(now: number): boolean` | owner fn (NEW, pump) | frame loop: `if (takeResultsAutoContinue(now)) void dispatch({ kind: 'pop' });` |
| `sweepForReconnect()` | owner fn (NEW, reset) | `onReconnect`, at the sweep's position (its comment stays at the call) |
| `pumpCareReadiness(now: number)` | owner fn (NEW, pump) | frame loop, at the care tick's position |

Private (11): `overlayProbes`, `overlayHandles`, `screenViews`, `frameOpens`, `runStackCommands`, `autoContinuedAtMs`,
`shownPlayerFrames`, `syncedTop`, `judgeCloseFocus`, `lastCareTickAtMs`, `CARE_READINESS_TICK_MS`.

Owner bodies (verbatim lines from main.ts):
- `clearOutcomeEdge`: `outcomeShownAtMs = null; autoContinuedAtMs = null;` (the port closure's two lines).
- `takeResultsAutoContinue(now)`: the `if (shouldAutoContinue(outcomeShownAtMs, now, resultsPanel?.visible === true,
  CAPS.resultsMs) && autoContinuedAtMs !== outcomeShownAtMs) { autoContinuedAtMs = outcomeShownAtMs; return true; }
  return false;` — the latch runs before the pop is dispatched, as at base.
- `sweepForReconnect`: 4476-4481 verbatim (sync, `reconnectSweep`, the resetRepeat line with its comment, assign,
  run the commands).
- `pumpCareReadiness(now)`: 4772-4775 verbatim.
New imports in frames.ts for these: `reconnectSweep` (ui/contextStack), `shouldAutoContinue` (ui/battlePolicy), `CAPS`
(tactics/presentation), `resultsPanel` (battleFrame), `screenCtx` (screenContext, already).

`now` is a plain number argument (the frame's clock reading): reading `performance.now()` inside would change which
reading the pump sees. client-shell.md's Pumps table says "nothing" for both pumps' parameter object; corrected.

### Declared rewrites (everything else byte-identical + `export `)

1. Moved comment, line 591: "because main.ts is coverage-excluded and a copy-pasted sibling thunk" → "because a
   copy-pasted sibling thunk" (frames.ts is measured; the clause would be false of the file it sits in).
2. Moved comment, lines 3531-3532: "The per-batch observe above stays the main path" → "The per-batch observe in
   `main.ts`'s last batch listener stays the main path" (rewrapped).
3. main.ts: the port's closure → `clearOutcomeEdge` (by name); the auto-advance `if` → the owner call; the sweep's
   six lines → `sweepForReconnect();` (the so-1 comment above stays); the care `if` → `pumpCareReadiness(now);`.
4. main.ts: imports pruned (used only by moved code) and one import of the 28 names added.
5. frames.ts: header comment; the export list line with a one-line comment.

Registration order unchanged (frames.ts registers nothing; every listener stays in main.ts). Evaluation order: main's
sorted import puts `./shell/frames` after `./shell/feedback`; frames' own imports pull `shell/screenContext` and
`shell/session` (and `ui/screens/index` with the adapters, `ui/overlayRegistry`, `ui/contextStack`) ahead of their
base positions. Rule 5/6: no module reads at import what another sets at import; measured by the verifier.

## Tests (tester, opus)

1. `client/src/main.dispatch.test.ts:5294`: `'main.ts'` → `'shell/frames.ts'`, nothing else.
2. New `client/src/shell/frames.test.ts` (happy-dom, fresh registry per test, NO mock): export roster
   (`Object.keys` + `expectTypeOf<keyof>`), owner signatures, module scope inert (own scope: no store/window/document
   listener, no DOM write), fresh state, and the four owner functions through behaviour:
   - `clearOutcomeEdge`: nulls `outcomeShownAtMs`; nulls `autoContinuedAtMs` (a constant `performance.now` makes the
     re-stamped edge equal the old one, so only the null lets the auto-advance fire again);
   - `takeResultsAutoContinue`: false with no edge, before the cap, with the results panel hidden; true exactly once
     per edge at `now - shown >= 3000`-style literal cap; again after a new edge;
   - `sweepForReconnect`: syncs first (a dialogue shown since the last sync is on the stack after and kept), pops and
     closes the reconnect-closing frames through their open's hide, keeps the dialogue, resets the repeat only when
     the stack shrinks;
   - `pumpCareReadiness`: observes (`screenHost.observe(contextStack, screenCtx)`) only with `boxView` on the stack
     and only once 1000 ms passed since the last observe; the clock starts at 0.
Red: `./frames` does not resolve; SO2's `readFileSync` ENOENT. Every other test file byte-identical.

## Proofs beyond the suites

- Normalized diff: head frames.ts and main.ts reproduced from base by the move script; a normalizer stripping only
  `export ` reports exactly the declared rewrites.
- Mutants on the four owner functions killed by frames.test.ts; reach sweep: each new main.ts call site removed at
  head vs the same code removed at base, against the main.* family (same tests fail per site).
- `just ci` full, once.

## Expected not met / left for later (file now)

- Comments outside touches naming main.ts as the home of moved code: ui/contextStack.ts:3, ui/overlayRegistry.ts:20,
  ui/overlayA11y.ts:69, ui/overlayRegistry.test.ts:40,850,891, ui/pvpView.test.ts:34,81,389,
  ui/dialogueView.test.ts:456, ui/privacyView.test.ts:29,322, ui/controlsView.test.ts:197,
  ui/screens/index.test.ts:1215; main.* comments/titles (ST29.1 freezes those files): main.privacyWiring:317,
  main.exportTransport:343, main.controls:3538 (a describe title), main.social:313, main.reconnectStack:10;
  shell/battleFrame.ts's port comments ("reaches up into main.ts") → `mr-gates notes add`.

## Gates

- ST29.1: typecheck + biome; no untracked/changed file under client/test-util; the only changed `main.*` test file
  is main.dispatch.test.ts with numstat 1/1 and exactly the two expected lines; main.* family JSON → one verdict line.
- ST29.2: full vitest JSON → `ST29.2-GREEN files 265/265 tests T/T frames N/N`.
