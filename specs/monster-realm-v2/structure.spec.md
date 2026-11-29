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

### st-33 — client platform: the menu and the sign-in gate

type: refactor · tier: routine
touches: client/src/main.ts, client/src/shell/menu.ts, client/src/shell/menu.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, client/src/ui/screens/mainMenuScreen.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-32]

Extraction 10 of `docs/refactors/client-platform.md` §4, a move.
`client/src/shell/menu.ts` takes the sixteen names the plan's row 10 lists: `menuState`,
`menuBadged`, `renderMenu`, `openMenu`, `profileSectionOf`, `socialTabOf`, `openMenuTarget`,
`applyMenuStep`, `handleMenuPointer`, `signInGate`, `saidGateLine`, `signInGateView`,
`showSignInGate`, `lowerSignInGate`, `applySignInGate` and `holdSignInGate`. It also takes the
part of the notices batch listener that follows the request badge (the `menuBadged` compare,
write and repaint) and the body of the listener that lowers the gate; both listeners still
register from `main` in the same order. Every writer of `menuState`, `menuBadged`, `signInGate`
and `saidGateLine` is among the moved names (measured: `applyMenuStep`, `showSignInGate`,
`lowerSignInGate`, `applySignInGate` and the badge part of the listener), so no owner function is
added. The menu's open order, the gate's transitions and every string either shows stay as they
are. Measured at `a5cdc22e`: all sixteen names are declared at the top level of
`client/src/main.ts` (four `let`, one `const`, eleven `function`); no `client/src/shell/menu.ts`
exists. The run measures the names again at its base.

Pins: `client/src/ui/screens/mainMenuScreen.test.ts` UIF15C.1 reads `main.ts`'s stripped source:
`toContain('menuState')` (anti-vacuity) and four `not.toContain` reads (`menuState.level`,
`step.state.level`, `MenuLevel`, `menuOptions`). Disposition: the anti-vacuity read and the four
absences read `main.ts` and `shell/menu.ts` concatenated, so neither a dead level read nor the
state can leave the scan with the code. The source path is the only edit; every expectation and
message stays byte-identical. `catalogParity.test.ts`: the resolver roster gains
`shell/menu.ts` if the module resolves a string, and those keys move from `main.ts`'s pinned
list to the new module's; the union is unchanged. Covering tests:
`client/src/main.menu.test.ts`, `client/src/main.signInGate.test.ts`; the run adds
`client/src/shell/menu.test.ts` for the module's exports.

- **ST33.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST33.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/menu.test.ts` and `mainMenuScreen.test.ts` UIF15C.1 passing and
  `catalogParity.test.ts`'s key union unchanged.

Confirmed in the diff at merge, not by a criterion: the sixteen names are declared in
`shell/menu.ts` and nowhere in `main.ts`; nothing outside the module assigns `menuState`,
`menuBadged`, `signInGate` or `saidGateLine`; `menu.ts` registers nothing on `store`, `window`
or `document`; its plan line is gone.

### st-34 — client platform: the world interaction

type: refactor · tier: hard
touches: client/src/main.ts, client/src/shell/interact.ts, client/src/shell/interact.test.ts, client/src/shell/views.ts, client/src/shell/views.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-33]

Extraction 11 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/shell/interact.ts` takes the nineteen names the plan's row 11 lists, from
`interactCandidatesFn` to `eligibleChallengeIds` (`worldCandidates`, `facedChip`, `hintChips`,
`runInteract`, `worldPort`, `interactVerb`, `interactChipText`, `ownPartyIds` among them), and
the body of the listener that counts the batch (`interactBatch++`); the listener still
registers from `main` in the same order. The interface: `evolutionNoticeOk`, which `worldPort`
reads and `main()` assigns at boot from the notice mount, becomes a handle of
`client/src/shell/views.ts` mounted through `mountViews`, beside `evolutionNoticeBanner`; `main`
passes it there instead of assigning the module-scope `let`. `runInteract` and `worldPort` keep
reaching `dispatch` through the command port (st-26). The candidate memo key, the chip text,
every verb and row label and the order of the picker rows stay as they are. Measured at
`a5cdc22e`: all nineteen names and `evolutionNoticeOk` are declared at the top level of
`client/src/main.ts` (three `let`, three `const`, thirteen `function`; `evolutionNoticeOk` a
fourth `let`); no `client/src/shell/interact.ts` exists, and `ViewHandles` in
`client/src/shell/views.ts` has no button handle. The run measures the names again at its base.

Pins: none in a source scan. `client/src/main.dispatch.test.ts` names `runInteract` and
`ownPartyIds` only in a message string and in comments. `catalogParity.test.ts`: the resolver
roster gains `shell/interact.ts`, and the literal keys the moved functions resolve
(`chrome.chip.ok`, `interact.chip`, `interact.choose`, `interact.healer`, the five
`interact.verb.*`, `interact.challenge.size`, `prompt.no`, `kit.sheet.close` and the three
`notice.sheet.*`) move from `main.ts`'s pinned list to the new module's; `interact.entry`, resolved
in `main()`, stays in `main.ts`'s. The union is unchanged. Covering tests:
`client/src/main.chips.test.ts`, `client/src/main.dispatch.test.ts`,
`client/src/main.input.test.ts`, `client/src/main.hintBar.test.ts`; the run adds
`client/src/shell/interact.test.ts` for the module's exports and a `views.test.ts` case for the
new handle.

- **ST34.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST34.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/interact.test.ts` and `client/src/shell/views.test.ts` passing and
  `catalogParity.test.ts`'s key union unchanged.

Confirmed in the diff at merge, not by a criterion: the nineteen names are declared in
`shell/interact.ts` and nowhere in `main.ts`; `evolutionNoticeOk` is declared nowhere in
`main.ts` and is read through `shell/views.ts`; nothing outside the module assigns
`interactBatch`, `interactMemo` or `lastInteractErrorMessage`; `interact.ts` registers nothing on
`store`, `window` or `document`; its plan line is gone.

### st-35 — client platform: the bug report

type: refactor · tier: routine
touches: client/src/main.ts, client/src/shell/bugReport.ts, client/src/shell/bugReport.test.ts, client/src/main.*.test.ts, client/test-util/mainBootHarness.ts, client/src/ui/i18n/catalogParity.test.ts, docs/refactors/client-platform.md, docs/refactors/client-shell.md, ARCHITECTURE.md
after: [st-34]

Extraction 12 of `docs/refactors/client-platform.md` §4, a move. `client/src/shell/bugReport.ts`
takes `projectKeyStore` and `downloadBugBundle`. Neither writes a binding: they read `store`,
`identity`, the two event rings and `rawMap`, which is `shell/movement.ts`'s (st-30) and is
already imported by `main.ts`. Both callers of `downloadBugBundle` (`dispatch`'s `reportProblem` case and
`onKeyDown`'s F9 accelerator) stay in `main.ts` and import it. The bundle's fields, its filename, the
console fallback and the `download-blocked` report stay as they are. Measured at `a5cdc22e`:
both names are declared at the top level of `client/src/main.ts` (two `function`); no
`client/src/shell/bugReport.ts` exists. The run measures the names again at its base.

Pins: none in a source scan; `client/src/main.exportTransport.test.ts` names
`downloadBugBundle` only in a comment. `catalogParity.test.ts`: the resolver roster gains
`shell/bugReport.ts`, and `chrome.status.bugBundleBlocked` (`downloadBugBundle`'s one literal
`i18nT` call) moves from `main.ts`'s pinned list to the new module's; the union is unchanged.
Covering tests: `client/src/main.help.test.ts`, `client/src/main.input.test.ts`,
`client/src/ui/bugBundle.test.ts`; the run adds `client/src/shell/bugReport.test.ts` for the
module's exports.

- **ST35.1:** WHEN the client is type-checked and linted and the `client/src/main.*.test.ts`
  suites run THEY SHALL pass with every assertion unedited.
- **ST35.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/shell/bugReport.test.ts` passing and `catalogParity.test.ts`'s key union
  unchanged.

Confirmed in the diff at merge, not by a criterion: both names are declared in
`shell/bugReport.ts` and nowhere in `main.ts`; `bugReport.ts` registers nothing on `store`,
`window` or `document`; its plan line is gone.
