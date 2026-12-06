# Structure — open refactor slices

The standing backlog of structural work on the game repo: moves, extractions and interface
changes that leave behaviour unchanged, and the design slices that decide how. Every section is
a `type: refactor`, `type: design` or `type: docs` slice bound by `standards/spec-driven.md` §Refactor slices,
in build order. This file is standing: it is never
deleted and never counts toward a playtest gate, and an empty `## Slices` means nothing is open.

- **Scheduled by** the supervisor's structural share: the first unbuilt, non-`blocked:` section
  whose `after:` slices are built and whose quiet window is clear. When no earlier PLAN §9 item
  has a launchable slice, sections launch in file order.
- **Written by** a milestone spec author's structure pass (`milestone-loop-prompt.md`, at most
  three sections per spec PR), by the supervisor from a merged design slice (the next three
  extractions a plan file under the game's `docs/refactors/` lists, written per that structure
  pass as a doc-only PR), by the supervisor when a parked slice or a spec author names an
  internal-design choice nobody has recorded (one `type: design` section, doc-only PR; the
  parked slice gains it in `after:`), by the supervisor at a milestone's close, from the section
  `mr-prune close` wrote for it (the bundle's `prune_close`; one section per close, appended in
  the doc-only PR that deletes the milestone's spec), by the weekly review from a coherence
  finding (`mr-weekly-review-prompt.md`, at most one section per run, in its scheduling PR), or
  by the operator. Never by a build run,
  and never invented to fill the share. Structural findings are not residuals.
- **Built** means the game repo's `origin/master` carries a subject naming `<slice id> —`,
  whatever its type, that no later revert undoes. A built section is deleted by the next
  doc-only PR that edits this file. Ids are never reused.
- **Section shape:** heading `### st-<n> — <title>`; then the lines
  `type: refactor · tier: routine` (a move), `type: refactor · tier: hard` (an interface or
  ownership change) `type: design · tier: hard` or `type: docs · tier: routine`, `touches:`, `after: [...]`, and `blocked: <reason>` while an operator
  decision is open; then what moves (exported symbols, never line numbers), each pin with its
  disposition, the tests that already cover the moved behaviour, and id-led `SHALL` criteria
  whose checks are test-runner invocations (a `type: docs` section moves no code: its criteria
  are checked by reading, per `standards/spec-driven.md`).
- **`touches:`** names the source and destination files literally and test families as globs
  with a literal directory prefix (`client/src/main.*.test.ts`), never a bare directory. An
  extraction sectioned from a plan file also lists that plan file and `ARCHITECTURE.md`, and its
  confirm-at-merge line includes "its plan line is gone". A new section takes the id one above
  the highest `st-<n>` in this file or in a game-repo subject.
- **Design before dependence.** A slice that depends on an internal-design choice nobody has
  recorded lists, in `after:`, the `type: design` slice that makes it. The loop builds that
  slice itself. `blocked:` is only for the operator decisions `standards/spec-driven.md`
  §Refactor slices names.
- The doc set (`ARCHITECTURE.md`, `docs/DECISIONS.md`) never counts toward a quiet window.

## Slices

### st-23 — decision log: the desktop-shell entry left by st-20

type: docs · tier: routine
touches: docs/DECISIONS.md, ARCHITECTURE.md
after: [st-20, lpw-10]
- Supervisor, 2026-11-28 (st-20's section: an entry another open slice rewrites is left for that slice, then sectioned here `after:` it). st-20 (#913) left "The desktop shell is Electron; a preload script hands the client its connection" byte-identical, because lpw-10's DoD amends it. Once lpw-10 has merged, that one entry is brought to `standards/decisions.md` on st-20's terms: the claim, the reason and what it rules out, in 10 to 25 lines with one pointer; mechanics move to `ARCHITECTURE.md` under the subsystem's heading; a measurement moves to its record (`docs/local-play.md` §2) when one exists. The entry is not merged with another or deleted, and its title stays unless lpw-10's amendment changed it.

- **st-23.1:** WHEN the slice merges, THE SYSTEM SHALL state each reason and each "rules out" clause the entry held after lpw-10's amendment, or name its removal in the PR with the reason.

- **st-23.2:** WHEN the slice merges, THE SYSTEM SHALL hold every passage it moved out of the entry in the document the PR's `moved:` row names, and every fact kept in the entry SHALL match the code at the merge base.
- DoD: st-23.1 and st-23.2 answered by the reviewer with citations; no file but the two in `touches:` changed.

### st-36 — client platform: the commands

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/commands.ts, client/src/shell/commands.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/DECISIONS.md, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-35]

Extraction 13 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/shell/commands.ts` takes the thirteen names the plan's row 13 lists: `DONE`,
`careInFlight`, `ActionKinds`, `actionFeedback`, `SHOP_BUY`, `SHOP_SELL`, `RENAME`, `dispatch`,
`refusedShopQty`, `refusedInBattle`, `applyStack`, `closeFrame` and `endedLine`. The interface:
`main()`'s reconnect path calls `careInFlight.clear()` today (the SDK never settles a reducer
promise after a drop); it calls an owner function of `shell/commands.ts` instead, so nothing
outside the module touches the map. `dispatch`'s own `has`/`set`/`delete` on `careInFlight` move
with it. Every command's order of checks, its feedback line, its refusal and the frame it closes
stay as they are. `docs/DECISIONS.md` "Four message channels" names `main.ts` for the senders
this row moves; the run points it at `shell/commands.ts` and changes nothing else in the entry.
Measured at `72e43d3d`: all thirteen names are declared at the top level of `client/src/main.ts`
(six `const`, one `interface`, six `function`); no `client/src/shell/commands.ts` exists; the
one write to `careInFlight` outside `dispatch` is the `clear()` in `main()`. The run measures
the names again at its base.

Pins: none in a source scan; the `main.*.test.ts` files name `dispatch`, `RENAME` and the
others only in message strings, comments and their own fixtures. `catalogParity.test.ts`: the
resolver roster gains `shell/commands.ts`, and the literal keys the moved functions resolve
(`raising.feedback.cared`, `chrome.status.partyFull`, `chrome.rename.updated`,
`menu.disabled.inBattle`, the three `dialogue.ended.*`, and the four `shop.feedback.{buy,sell}.{item,count}`
`tf` keys) move from `main.ts`'s pinned list to the new module's; the union is unchanged.
Covering tests: `client/src/main.dispatch.test.ts`, `client/src/main.partyFull.test.ts`,
`client/src/main.shopBalance.test.ts`, `client/src/main.feedbackCore.test.ts`,
`client/src/main.reconnectStack.test.ts`; the run adds `client/src/shell/commands.test.ts` for
the module's exports, the owner function among them.

- **ST36.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST36.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/commands.test.ts` passing and `catalogParity.test.ts`'s key union unchanged.

Confirmed in the diff at merge, not by a criterion: the thirteen names are declared in
`shell/commands.ts` and nowhere in `main.ts`; nothing outside the module reads or writes
`careInFlight`; `commands.ts` registers nothing on `store`, `window` or `document`; the
DECISIONS entry changed only its file name; its plan line is gone.

### st-37 — client platform: the input

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-36]

Extraction 14 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/shell/input.ts` takes the twenty-seven names the plan's row 14 lists, from `routeCtx`
to `pollPad` (`applyRouterEffect`, `routeEdge`, `runAccel`, `openAccelPath`, the four
controls-capture names, `pointerPress`, `pointerTop`, `suppressNativeMovementDefault`,
`gameScreenEl`, `onKeyDown`, `handleKeyDown`, `STOP_TYPING_TARGETS`, `stopTyping`,
`settleControlsCapture`, `pressEdges`, `TerminalPhase`, `terminalPhase`, `padPhase`,
`pollTerminalPad` among them), and the body of the `keyup` listener (`releaseNavHeld`,
`syncStack`, and routing each `keyboard.keyup` edge through `routeEdge`); the listener still
registers from `main` in the same order. The interface: `pointerSource`, `paintWorldPrompt` and
`worldCanvasEl` are `let`s that `main()` assigns at boot (the canvas from the world mount, the
pointer source over the pointer screen, the prompt painter from the world screen); `main` mounts
each through an owner function of `shell/input.ts` instead. `padPhase` is written only by the
pad poll, which moves with it. Every route, accelerator, capture transition, `preventDefault`
and pad phase stays as it is. Measured at `72e43d3d`: all twenty-seven names are declared at the
top level of `client/src/main.ts` (twenty-one `const`, four `let`, one `type`, one
`function`); no `client/src/shell/input.ts` exists. The run measures the names again
at its base.

Pins: none in a source scan; `main.a11yFocus.test.ts`, `main.input.test.ts` and
`main.accel.test.ts` name `worldCanvasEl`, `suppressNativeMovementDefault`, `routeCtx` and
`openAccelPath` only in comments and messages. `catalogParity.test.ts`: none of the moved names
resolves a string literal (measured), so the roster is unchanged; if the run finds one, the key
moves to the new module's list and the union stays unchanged. Covering tests:
`client/src/main.input.test.ts`, `client/src/main.remap.test.ts`,
`client/src/main.accel.test.ts`, `client/src/main.controls.test.ts`,
`client/src/main.hintBar.test.ts`, `client/src/main.a11yFocus.test.ts`; the run adds
`client/src/shell/input.test.ts` for the module's exports, the three owner functions among
them. The row moves boot wiring, so the full end-to-end suite runs as well.

- **ST37.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST37.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/input.test.ts` passing and `catalogParity.test.ts`'s key union unchanged.
- **ST37.3:** WHEN the client's full end-to-end suite runs IT SHALL pass with every spec
  unedited.

Confirmed in the diff at merge, not by a criterion: the twenty-seven names are declared in
`shell/input.ts` and nowhere in `main.ts`; nothing outside the module assigns `pointerSource`,
`paintWorldPrompt`, `worldCanvasEl` or `padPhase`; `input.ts` registers nothing on `store`,
`window` or `document` (the `keydown` and `keyup` registrations stay in `main`); its plan line
is gone.

### st-38 — client platform: the dev hooks

type: refactor · tier: routine
touches: client/src/main.ts, client/src/shell/devHooks.ts, client/src/shell/devHooks.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-37]

Extraction 15 of `docs/refactors/client-platform.md` §4, a move. `client/src/shell/devHooks.ts`
takes `snapshot`, `mrTradeHook`, `mrPvpHook`, `mrTacticsHook`, `rowProbeState`,
`MrSessionOffer` and `mrSessionOffer`. The gated `window` assignments (`__game`, `__mrTrade`
and the rest) stay in `main.ts` and import the hooks. `snapshot` keeps handing out
`setRawMapZoneForTest`, imported from `shell/movement.ts` (st-30) as `main.ts` imports it now.
`rowProbeState` is written only by `mrTacticsHook`'s row-probe arm, which moves with it, so no
owner function is added. Every hook's fields, the BigInt crossings and the DEV gate stay as they
are. Measured at `72e43d3d`: all seven names are declared at the top level of
`client/src/main.ts` (three `const` hooks, one `const`, one `let`, one `interface`, one
`function`); no `client/src/shell/devHooks.ts` exists. The run measures the names again at its
base.

Pins: none in a source scan; the many `snapshot` hits in tests are their own locals and the
e2e's `window.__game.snapshot()` calls, which the move leaves as they are. `catalogParity.test.ts`:
the moved names resolve no catalog key (measured), so the roster is unchanged. Covering tests:
`client/src/main.dispatch.test.ts`, `client/src/main.worldReveal.test.ts`; the run adds
`client/src/shell/devHooks.test.ts` for the module's exports. The row moves DEV hooks, so the
full end-to-end suite runs as well.

- **ST38.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST38.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/devHooks.test.ts` passing.
- **ST38.3:** WHEN the client's full end-to-end suite runs IT SHALL pass with every spec
  unedited.

Confirmed in the diff at merge, not by a criterion: the seven names are declared in
`shell/devHooks.ts` and nowhere in `main.ts`; the `window` assignments are still in `main.ts`
under the same gate; `devHooks.ts` registers nothing on `store`, `window` or `document`; its
plan line is gone.
