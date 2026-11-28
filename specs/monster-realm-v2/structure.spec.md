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
  the doc-only PR that deletes the milestone's spec), or by the operator. Never by a build run,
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

### st-30 — client platform: movement

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/movement.ts, client/src/shell/movement.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, client/src/net/switchZoneAtomicity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-29]

Extraction 7 of `docs/refactors/client-platform.md` §4, an interface change (owner functions).
`client/src/shell/movement.ts` takes the twenty-eight names the plan's row 7 lists, from
`rawMap` to `zoneWarps` (`predictor`, `resolver`, `switchZone`, `reconcileFromStore`,
`sendIntent`, `resetPredictionState` and `owed` among them). The interface: `main` mounts
`renderer` and `telemetry`, writes the camera hold (`lastCamX`, `lastCamY`), the motion latch
(`sawFractionalOwnMotion`), `frameWindow` and `lastRendered` in the frame loop, and sets
`worldRevealed` from the scope callback, each through a function the module owns; `snapshot`
sets `rawMap` through one. `owed` keeps its own methods, so `main` goes on calling its `clear`
on reconnect. `resetPredictionState` calls the battle frame's reset (st-28) through that port, as
it does today. The move send order, the sequence numbers, the reject policy, the zone switch's
validate-then-commit order and the `chrome.status.zoneEntered` line stay as they are. Measured
at `5fcb3dd6`: all twenty-eight names are declared at the top level of `client/src/main.ts`
(fifteen `let`, seven `const`, six `function`); no `client/src/shell/movement.ts` exists. The
run measures the names again at its base. The zone switch and the intent send are the netcode
path, so the slice runs the end-to-end suite as well.

Pins: none in a source scan. `client/src/net/switchZoneAtomicity.test.ts` mirrors
`switchZone`'s steps in its own fakes and reads no source; its comments name `main.ts`, and a
comment that names the new home is its only permitted edit. `catalogParity.test.ts`: the
resolver roster gains `shell/movement.ts`, and `chrome.status.zoneEntered` (`switchZone`'s one
literal `tf` call) moves from `main.ts`'s pinned key list to the new module's; the union of keys
is unchanged. Covering tests: `client/src/main.input.test.ts`,
`client/src/main.zoneCue.test.ts`, `client/src/main.worldReveal.test.ts`,
`client/src/net/switchZoneAtomicity.test.ts`; the run adds `client/src/shell/movement.test.ts`
for the owner functions.

- **ST30.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST30.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/movement.test.ts` passing and `catalogParity.test.ts`'s key union unchanged.
- **ST30.3:** WHEN `just e2e` runs at the slice's head IT SHALL pass with no spec edited.

Confirmed in the diff at merge, not by a criterion: the twenty-eight names are declared in
`shell/movement.ts` and nowhere in `main.ts`; nothing outside the module assigns `rawMap`,
`lastSentSeq` or the move counters; `movement.ts` registers nothing on `store`, `window` or
`document`; its plan line is gone.

### st-31 — client platform: the account screens

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/account.ts, client/src/shell/account.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, client/src/net/connection.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-30]

Extraction 8 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/shell/account.ts` takes the twenty names the plan's row 8 lists, from
`claimModelState` to `SIGN_IN_OFFER` (`applyClaim`, `applySession`, `applyPrivacy`,
`exportAssembly`, `openProfile` and `ownNameModel` among them), and the bodies of the listener
that recomputes the export assembly and of the one that repaints the Name section; the listeners
still register from `main` in the same order. `SIGN_IN_OFFER` is built by `signInOffer` of
`client/src/ui/claimModel.ts`, which imports the catalog resolver, so it lives here and not in
`shell/config.ts`; the menu (row 10) and the commands (row 13) read it from this module. The
interface: `main` writes `claimModelState`, `lastPrivacyCountdown`, `livePrivacyCountdown` and
`exportAssembly` through functions the module owns. The claim code's storage delete, the single
`conn?.join()` on the claim's join effect and every string the screens show stay as they are.
Measured at `5fcb3dd6`: all twenty names are declared at the top level of `client/src/main.ts`
(seven `let`, two `const`, eleven `function`); no `client/src/shell/account.ts` exists. The run
measures the names again at its base.

Pins: E1-MAIN in `client/src/net/connection.test.ts` reads `main.ts`'s source: E1-MAIN-02 for
the body of `function applyClaim(`, which moves, and E1-MAIN-01, -03 and -04 for the absence of
`joinGame` and of `reducers[`. Disposition: E1-MAIN-02 reads `client/src/shell/account.ts`;
E1-MAIN-01, -03 and -04 read `main.ts` and `shell/account.ts` both, so a direct join cannot move
out of the scan with the code. The source paths are the only edit; every expectation and message
stays byte-identical. `catalogParity.test.ts`: the resolver roster gains `shell/account.ts`, and
the keys the moved functions resolve move from `main.ts`'s pinned list to the new module's; the
union is unchanged. Covering tests: `client/src/main.claimCode.test.ts`,
`client/src/main.signInGate.test.ts`, `client/src/main.privacyWiring.test.ts`,
`client/src/main.privacyCountdown.test.ts`, `client/src/main.exportTransport.test.ts`; the run
adds `client/src/shell/account.test.ts` for the owner functions.

- **ST31.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST31.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/account.test.ts` passing, E1-MAIN's source paths its one change and
  `catalogParity.test.ts`'s key union unchanged.

Confirmed in the diff at merge, not by a criterion: the twenty names are declared in
`shell/account.ts` and nowhere in `main.ts`; nothing outside the module assigns the four model
states or `exportAssembly`; E1-MAIN's diff is its path lines only; its plan line is gone.

### st-32 — client platform: the screens

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/screens.ts, client/src/shell/screens.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-31]

Extraction 9 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/shell/screens.ts` takes the twenty-four names the plan's row 9 lists, from
`shopOpen` to `tradeOpenExpired` (`openSocial`, `openHelp`, `openControls`, `openTradeEditor`,
`resetTradeSessionState` and `pendingTradeOpen` among them), and the bodies of the listeners
that refresh a screen and of the trade-session listener; they still register from `main` in the
same order. The interface: `main` resets `questAckBaseline`; `dispatch` sets `pendingTradeOpen`
when it sends the open and clears it when the open is refused, each through a function the module
owns. `resetTradeSessionState` keeps calling the notices' owner functions (st-27) and
`openTradeEditor` keeps reaching `dispatch` through the command port (st-26). Every screen's
open order, `TRADE_OPEN_WAIT_MS` and every string a toast shows stay as they are. Measured at
`5fcb3dd6`: all twenty-four names are declared at the top level of `client/src/main.ts` (four
`let`, six `const`, fourteen `function`); no `client/src/shell/screens.ts` exists. The run
measures the names again at its base.

Pins: none known in a source scan; SO2 in `client/src/main.dispatch.test.ts` reads
`shell/frames.ts` since st-29, and no name it reads moves here. `catalogParity.test.ts`: the
resolver roster gains `shell/screens.ts` if the module resolves a string, and those keys move
from `main.ts`'s pinned list to the new module's; the union is unchanged. Covering tests:
`client/src/main.social.test.ts`, `client/src/main.shopBalance.test.ts`,
`client/src/main.dialogueDismiss.test.ts`, `client/src/main.controls.test.ts`,
`client/src/main.help.test.ts`, `client/src/main.dispatch.test.ts`; the run adds
`client/src/shell/screens.test.ts` for the owner functions.

- **ST32.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST32.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/screens.test.ts` passing and `catalogParity.test.ts`'s key union unchanged.

Confirmed in the diff at merge, not by a criterion: the twenty-four names are declared in
`shell/screens.ts` and nowhere in `main.ts`; nothing outside the module assigns
`pendingTradeOpen` or `knownSessionIds`; `screens.ts` registers nothing on `store`, `window` or
`document`; its plan line is gone.
