# Structure — open refactor slices

The standing backlog of structural work on the game repo: moves, extractions, restructures and
interface changes that leave behaviour unchanged, and the design slices that decide how. Every section is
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
  the doc-only PR that deletes the milestone's spec), by the supervisor when a slice merges,
  from each `structure:` note that slice filed (next bullet), or by the operator. Never by a
  build run, and never invented to fill the share. Structural findings are not residuals.
- **A build's `structure:` note** (`build-loop-prompt.md` step 9) is answered when its slice
  merges. The supervisor lists the slice's notes (`mr-gates notes list --slice <id> --json`),
  reads each named function whole at `origin/master` and, in the doc-only PR that folds that
  slice's notes (a slice with no section to fold into: a doc-only PR of that tick), writes one
  restructure section, or one interface-change section (`type: refactor · tier: hard`) when the
  reshape needs what a restructure may not change (`standards/spec-driven.md` §Refactor slices;
  a `type: design` section in its `after:` only when that standard gives the choice a design
  slice), or declines the note (a function an open section or a `docs/refactors/` plan row
  already reshapes is declined with that section or row named). Each note gets one line in that
  tick's handoff entry, `structure-note: <slice> :: <function> ->` then `st-<n>` or
  `declined: <reason from the read>`, so an answered note can be told from a skipped one. A
  `carried:` row in a move's PR that names a function its section does not is answered the same
  way, and does not hold the move's merge.
- **Built** means the game repo's `origin/master` carries a subject naming `<slice id> —`,
  whatever its type, that no later revert undoes. A built section is deleted by the next
  doc-only PR that edits this file. Ids are never reused.
- **Section shape:** heading `### st-<n> — <title>`; then the lines
  `type: refactor · tier: routine` (a move or a restructure of size S),
  `type: refactor · tier: hard` (an interface or ownership change, a move of code that writes
  state its old file keeps, or size M or L),
  `type: design · tier: hard` or `type: docs · tier: routine`, each ending
  `· size: S|M|L` (`standards/spec-driven.md`; a refactor always takes its spec'd tier), `touches:`, `after: [...]`, and `blocked: <reason>` while an operator
  decision is open or a restructure's re-measure hold applies; then what moves, or which function is reshaped and the shape it leaves
  (symbols, never line numbers), a move's `Carried whole:` line, each pin with its
  disposition, the tests that already cover the moved or reshaped behaviour, and id-led `SHALL` criteria
  whose checks are test-runner invocations (a `type: docs` section moves no code: its criteria
  are checked by reading, per `standards/spec-driven.md`).
- **`touches:`** names the source and destination files literally and test families as globs
  with a literal directory prefix (`client/src/main.*.test.ts`), never a bare directory. An
  extraction sectioned from a plan file also lists that plan file and `ARCHITECTURE.md`, and its
  confirm-at-merge line includes "its plan line is gone". A move `st-<n>` whose `Carried whole:`
  line names a restructure `st-<m>` is sectioned in the same PR as `st-<m>`, which does not
  count toward that PR's three sections. The move's confirm-at-merge line includes "`st-<m>` is open
  with this slice in `after:`". `st-<m>` carries `blocked: its touches are re-measured once
  st-<n> has merged (by whoever merges st-<n>, in the doc-only PR that follows; retired with
  st-<n> if st-<n> is)`, and that PR deletes the line. A restructure's `touches:` name its one production
  file and no test family (`standards/spec-driven.md` lists what else; one sectioned from a
  plan row also lists that plan file, with "its plan line is gone"), and its confirm-at-merge
  line states the shape it leaves. A new section takes the id one above the highest `st-<n>` in
  this file or in a game-repo subject.
- **Design before dependence.** A slice that depends on an internal-design choice nobody has
  recorded lists, in `after:`, the `type: design` slice that makes it. The loop builds that
  slice itself. `blocked:` is only for the operator decisions `standards/spec-driven.md`
  §Refactor slices names and a restructure's re-measure hold.
- The doc set (`ARCHITECTURE.md`, `docs/DECISIONS.md`) never counts toward a quiet window.
- **Plan order (operator decision claude-harness#410, 2026-12-22: the recommendation taken).**
  When several `docs/refactors/` plans list extractions, sectioning keeps file order after the
  `client/src/main.ts` rule: `combat-carried-rules.md` next (its extractions that depend on
  nothing first), then `test-pins.md`. Three or more plans listing extractions ask no further
  ranking question while this order holds. The plans written by `st-58` to `st-60` are sectioned
  after `test-pins.md`, in the order those slices merged and not in file order (set by the
  structure pass of 2026-12-26); every row of theirs, whatever its kind (a restructure, an
  interface or ownership change, a `type: docs` row), is sectioned as an extraction is, one of
  the next three a tick sections, and its slice deletes its plan line.
- **Carried from `st-51` (its notes; monster-realm#1111)**, for lines 4 to 7 of `combat-carried-rules.md`:
  - Whoever sections line 4 or 6 gives the slice these comments in test code, which describe the 1v1
    flow as live: the "FINDING 7" banner of `taming/rules_tests.rs`, and the M7b-5, R-04 and R-09
    banners of `combat/battle_core_tests.rs`. The `AbilityStore` "populated at battle start" text in
    `combat/ability.rs` and `combat/ability_tests.rs` goes with line 6. The module
    `recruit_and_ordering` of `combat/weather_tests.rs` holds no recruit test now; renaming it
    changes the paths of the tests that stay.
  - No `game-core` test pins the weather chip order (side A first, side B not chipped once the
    battle has ended) or the countdown clearing at 0: hand mutants of both survive before and after
    `st-51`. The tactical weather wave's first test asserts the plan's values for them itself.
- **Carried from `st-57` (its section and notes; monster-realm#1119)**, for lines 6 to 8 of `test-pins.md`:
  - The plan's counts are those of `485e8bca`, so a slice finds each site by what it asserts. A count
    of the same fact that a later slice added and no row names takes the disposition of the row like
    it, listed in the PR.
  - For a protected fact, a survivor counts only once it has been seen red on the assertion its row
    names. Where it stays green, the PR names the test that does go red; where none does, the
    assertion stays. `st-56` and `st-57` each measured rows whose named survivor stayed green, because
    both sides of its equality follow the same registry. In `st-57` what went red was the overlay
    ids' hand-written roster and the hand-written tables.
  - "Catalog keys" and "The locale registry" have no slice line and no duplicate left. They go with
    the file when the last line does.
- **For `st-58` to `st-60`** (operator, 2026-12-26: a structure pass over function shape, read at
  game `5095cebd`). Each section takes one family: functions that share a shape and keep taking
  the same kind of feature. Its plan decides where the next such body lands. All three families
  are TypeScript, which no mutation run covers. While these sections are open, the remaining
  lines of `combat-carried-rules.md` and `test-pins.md` are not sectioned. The doc-only PR that
  deletes `st-60`'s section deletes this bullet.
  - For each remedy its section lists and each commit the section names that it would have
    changed, the plan sketches the commit's change twice: as it landed, and as it would land on
    the function reshaped at the plan's base. A `judge` scores the remedy from those sketches on
    four questions. Does the change then touch one obvious place? Does the remedy follow
    something the repo already does, named by file and symbol? Is it no more general than the
    variation that exists today? Is behaviour kept under the existing gate, with no assertion
    edited and no module mock added or widened, and does each part whose control flow it
    rewrites have a test that asserts its outcome?
  - No plan offers these, and a plan says so where a reader would expect one: cosmetic splitting
    (`standards/principles.md`); a move as the remedy, with no row that reshapes what it carries
    whole; a table or lookup harder to read than the branches it replaces (in TypeScript, one
    that needs a cast at the call because the compiler cannot tie the key to its argument); a
    change to a result, an error value or the order of side effects, whether or not a test
    asserts it; an edited assertion, an added or widened module mock, or a test deleted without
    its named survivor.
  - Each plan reads the earlier plans' decisions and says where it follows them and where it
    differs. A plan whose choice needs no slice lists none and says why. Once `st-60` is built
    the supervisor deletes each such plan file in a game doc-only PR, correcting any line that
    cites it, and the harness PR that deletes `st-60`'s section and this bullet names that PR.
  - A `structure:` note on a function that a section's first criterion (ST58.1, ST59.1, ST60.1)
    has its plan rule on, or that the section lists under "Left alone", is declined with that
    section named while it is open.

## Slices

### st-58 — the client's join gate: where a rule on who may join lives (design)

type: design · tier: hard · size: M
touches: docs/refactors/client-join.md, docs/DECISIONS.md
after: []

- The family. A decision is written as an if-chain inside the function that also carries out
  each outcome, and it reads mutable bindings declared elsewhere, most of them written by other
  functions. A new rule is then one more binding, one more clause and one more write somewhere
  else, tied together only by the binding's name.
- The gate is in `client/src/net/connection.ts`: the `onApplied` handler of `openBaseSet`, in
  `build`, in `connect`. From the world's two rows, whether a ticket source was given, the
  credential's kind, the claim code, the own account row and the bindings `joinsUnchecked`,
  `firstContactSpent`, `lastRaised` and `accountRequired` it picks one of: report a move, run
  first contact, say the world's gate again, ask for an account, join, send the claim, await the
  claim. Parts of the same question sit elsewhere: `attemptJoin`, `runFirstContact`, `join` in
  the returned object (a second copy of the account-required clause) and `ingestAccount` inside
  `wireTables`.
- What lands there: any slice that changes who may join. acs-7, wr261127-c, lpw-24 and rb-176
  each added an outcome or a clause, with a binding. Neighbouring facts have tested modules that
  need no connection (`net/worldTicket.ts`, `net/protocolCheck.ts`), and the credential's choice
  is pure too (past its two anonymous returns, `resolveCredential` returns what
  `decideConnectCredential` or `decideShellCredential` decides). The place where those facts
  meet has no module of its own and no test that runs without a connection: its tests drive it
  through `connect()` over mocked bindings (`connection.test.ts`,
  `connection.runtime.test.ts`), and `client/vite.config.ts` leaves the file out of coverage.
  The refactors that have worked in `connect` since (st-40 and st-43, on `wireTables`) left the
  gate as it was.
- Commits to replay: rb-176 (`5095cebd`, a world with no check), acs-7 (`5616a510`, the
  account-required outcome) and lpw-24 (`b1fde336`, the world's gate).
- Remedies to score.
  - (a) The smallest: a restructure. `onApplied` becomes an outline of named parts, the gate one
    of them with each outcome one call. `listenBeyond` in `desktop/electron/src/hostGate.ts` and
    `serve` in `desktop/electron/src/server.ts` are such outlines.
  - (b) The gate's decision as a pure function in a module of its own under `client/src/net/`,
    with its own test, returning one of a closed set of outcomes that `onApplied` carries out
    through a switch with no default arm. `syncScope` returns the `ScopeEffect`s that
    `runScopeEffect` carries out; `worldEntryFor` and `decideConnectCredential` decide this
    way. The gate sends the claim only when the own account row is in the store or the cache; a
    send that returns no code falls back to awaiting, which the function cannot foresee.
  - (c) An object that owns the world gate's bindings (`firstContactSpent`, `lastRaised`,
    `joinsUnchecked`, `contactGen`), built once in `connect` as `createOwnerViewReconciler` and
    `createAuthTokenGate` are.
- Fixed. A restructure's parts are functions of the file that take what they read
  (`standards/spec-driven.md`): a part that would take most of `connect`'s bindings is cosmetic
  splitting, or it is the ownership change of (c). The world scope's state in `build` (`scope`,
  `scopeHandles`, `scopeConn`, `scopeTimer`) stays per build. These orders in `onApplied` stay:
  the stale check first; the gate before the world scope opens; `onAccountRequired` and the
  claim callbacks before `onReady` and `onReconnect` (`connection.test.ts` asserts
  `onAccountRequired` ahead of both); `snapshotApplied` set before either.
- The plan decides: for each outcome of the gate, the test that asserts it, or that none does;
  whether `join` and `ingestAccount` read the gate's answer or keep their own clause; whether
  `attemptBuild`'s chain over the credential's kind, which carries out a decision already pure,
  becomes a switch with no default arm; whether any check still reads the two statements that
  comments say `G18` pins (the claim call in `sendClaim`, the gate's `codeUnconsumed` line);
  which of its rows edit the two test files `test-pins.md` line 6 works in (line 6 is sectioned
  first).
- Left alone: `wireTables` except `ingestAccount`, and the base query list (a registration list,
  and a privacy roster with one owning test); `resolveCredential` (it gathers the inputs of
  decisions already pure in `net/credentialDecision.ts`); `openCheck` (one part called for both
  server checks, its verdicts pure in `net/protocolCheck.ts`); `handleDrop`, `wipeLink`,
  `supersede`, `failAttempt` and `scheduleRebuild` (one job each).

- **ST58.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/client-join.md`, for each function of `connection.ts` this section names, what it holds and either the row that reshapes it or the reason it is left alone; for each remedy this section lists, a `judge`'s scores on the header's four questions and the sketches the header and this section ask for; its answer to each item under "The plan decides"; and the slices still to make in order, or that none is, each with its kind, tier and symbols, a restructure with the shape it leaves, and a slice that changes owners or the module map with what it leaves.
- **ST58.2:** WHEN the design is recorded, THE SYSTEM SHALL record the choice in `docs/DECISIONS.md` with what it rules out, naming each recorded decision the choice amends.
- DoD: ST58.1 and ST58.2, checked by reading the plan against the code; `just ci` green.

### st-59 — the desktop shell's bridge: where a verb the page may call is built and registered (design)

type: design · tier: hard · size: M
touches: docs/refactors/desktop-bridge.md, docs/DECISIONS.md
after: [st-58]

- The family. A function a page may call in the shell is written by hand once per layer: its
  type in `desktop/launcher/src/bridge.ts`, its channel in `desktop/electron/src/channels.ts`,
  its line in `launcherPreload.ts` or `gamePreload.ts`, its checks in `bridgeHandlers.ts`, and
  its construction and its `ipcMain.handle` line in `main` of `desktop/electron/src/main.ts`.
  A game-page verb also has `ShellHost` and `VERBS` in `client/src/platform/shellHost.ts`. The
  compiler checks each preload's object against its bridge type, an optional member aside
  (both replay verbs are optional). No type and no unit test checks that a channel has a
  registration (the e2e spec that calls the verb does, as each replay verb has one), and
  nothing checks that `ShellHost` lists what `ShellBridge` does: there only the reader ties the
  layers together.
- `main` is where a verb is hardest to find. It is the shell's composition root, and most shell
  slices since lpw-11 wrote it have added to it. It sets the Chromium switches, starts Steam and
  the account session, declares the schemes privileged, builds the worlds handler from a
  literal of its dependencies (it holds the delete dialog and the removal sequence), wires
  three app events (the quit one reads that handler), builds the other handlers, registers
  every channel behind `fromGame` or `fromLauncher`, and once the app is ready serves the
  schemes, hardens the default session and opens the first window. A verb's construction and
  its registration sit in two separate runs of that body. No unit test reaches `main`; the
  specs under `desktop/e2e/` that start the app do.
- What lands there: a shell feature a page calls is a verb. lpw-13, lpw-14, lpw-16, acs-12 and
  rb-176 each went through the chain, and sws-6, sws-7 and sws-8 are specced to add verbs. The
  plan reads the chain as those three left it, or names the ones still open.
- Part of the repetition is a boundary and stays: a preload forwards the arguments it names and
  nothing else, and a handler is told whether its sender is its page (`senderIs`, asked in the
  registration line) and trusts nothing the page sent (`docs/refactors/client-platform.md`
  §1.5, `docs/refactors/desktop-shells.md` §4; `standards/principles.md`, no DRY across
  marshaling boundaries). Which handler answers which channel, and where in `main` a verb is
  built, are not a boundary.
- Commits to replay: rb-176 (`5095cebd`, the game page's `worldTicket`) and lpw-16 (`ea2db501`,
  the launcher's `worlds.telemetry`). The plan also sketches the keyboard verb of sws-7 and
  sws-8 (`showKeyboard`) while it is unbuilt. The three slices' contracts are in the harness's
  `specs/monster-realm-v2/M21b-3-steamworks-shell.spec.md`, and as specced none has the built
  verbs' shape: sws-6's `overlayOpen` is answered in the preload from the state the shell last
  told the window and has no handler, sws-7's check is in a new `steamKeyboard.ts`, and sws-8's
  launcher verb is answered by sws-7's handler. The plan says where its choice needs one of
  those contracts changed.
- Remedies to score.
  - (a) The smallest: no code. The bridge row of `desktop-shells.md` §2, which today names
    `bridge.ts` and the checks behind `openExternal` and `saveFile`, lists per page the places
    a verb is written (a `type: docs` row). sws-6 is already told to add the missing verbs to
    that document's list of the game page's bridge.
  - (b) A restructure of `main` into an outline of named parts, one of them per page that builds
    that page's handlers and registers their channels, so a verb's two lines are adjacent. The
    `ipcMain.handle` lines stay statements. st-48 lifted named parts out of `serve` in
    `desktop/electron/src/server.ts` the same way.
  - (c) An interface change: `channels.ts` holds one constant record per page keyed by the
    bridge member, and `main` registers from a handlers object the compiler checks against it,
    so a verb with a channel and no handler does not compile. `OVERLAY_TIERS` in
    `client/src/ui/overlayRegistry.ts` is a total record its id list is derived from; `VERBS`
    in `shellHost.ts` and `COMMANDS` in `desktop/tauri/src-tauri/src/commands.rs` are verb
    lists. It is scored against the header's rule on casts and against Fixed: the registrations
    pass on none, one or two arguments, and one handler type passes on whatever the page sent.
- Fixed. No preload and no registration forwards what it was not told to: a generic forwarder
  is not offered. Each registration asks `fromGame` or `fromLauncher` for its own page. The
  world-ticket channel stays unregistered in a build that names no account service for worlds.
  Steam starts, the Chromium switches are set and the schemes are declared privileged before
  the app is ready, and every channel is registered before the first window opens.
- The plan decides: which orders inside `main` a spec under `desktop/e2e/` asserts (an order
  none asserts stays as well); whether the parts of (b) can take `main`'s local bindings
  (`account`, the handlers) without becoming cosmetic splitting, given that every part can
  already read the module-level ones (`world`, `gameWindow`, `launcherWindow`); whether the
  Tauri shell's four commands take the same answer or stay as they are.
- Left alone: `worldsHandlers` and its sibling factories (one member per verb already; lifting
  the methods would pass their shared closures through every one); each handler's checks and
  each preload line (the boundary); `openListed` and `openHosted` (a world's opening, not a
  verb: both replay commits add an option there); `playListed`, `admitWhenConnected` and
  `knockAtDoor` (one job each).

- **ST59.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/desktop-bridge.md`, for `main` and for each layer of the chain this section names, what it holds and either the row that reshapes it or the reason it is left alone; for each remedy this section lists, a `judge`'s scores on the header's four questions and the sketches the header and this section ask for; its answer to each item under "The plan decides"; and the slices still to make in order, or that none is, each with its kind, tier and symbols, a restructure with the shape it leaves, and a slice that changes owners or the module map with what it leaves.
- **ST59.2:** WHEN the design is recorded, THE SYSTEM SHALL record the choice in `docs/DECISIONS.md` with what it rules out, naming each recorded decision the choice amends.
- DoD: ST59.1 and ST59.2, checked by reading the plan against the code; `just ci` green.

### st-60 — client screens and the tactical shell: where one state's answer to a button lives (design)

type: design · tier: hard · size: L
touches: docs/refactors/client-screens.md, docs/DECISIONS.md
after: [st-59]

- The family. A handler branches on the state the screen is in, then on the button, and holds
  the body for each pair inline. The screens cut that matrix by state; the tactical shell cuts
  it by input.
- Screens. `ScreenAdapter` gives a screen one input method, so each sub-list, confirm, page or
  shortcut a slice adds is another arm or case inside `onButton` (a row that opens none is a
  case in `act` or `commandOf`), with a block in that screen's `settle`, a paint field and a
  layout row beside it. `monstersScreen.onButton` (`client/src/ui/screens/monstersScreen.ts`) is
  a switch over the phase; one slice (`b95fc62f`) added the food list, the Evolve list and its
  confirm to it. `socialScreen.onButton` is the same shape written as an if-chain over the
  phase.
- The tactical shell, `TacticsBattle` in `client/src/tactics/tacticsBattle.ts`. `#move`, `#back`
  and `#activate` are total switches over the mode, and `#chooseRow` over the menu level.
  `#pointToInner`, `#confirmAim` and the revalidation inside `#frame` are if-chains over the
  mode, so the compiler asks nothing of a new mode there. `#chooseRoot` switches on a row key
  held as a string, with a default arm that returns: a root row with no case does nothing, and
  nothing says so. A new menu level is an arm in `#chooseRow` and `#menuRows` and a case in
  `#chooseRoot`.
- What lands there: a UI slice's new button, sub-list or confirm, and in battle a new menu
  command. M-battle-tactics depth and M19 are the milestones that add them next.
- Commits to replay: ts-6b-5 (`2170be97`, X is quick Move), the Evolve confirm of `b95fc62f`,
  and bt-15 increment B (`632f25ed`, the Forfeit confirm). The plan also sketches the Item row,
  a battle command not yet built (`MenuRowId` already has `item`).
- Remedies to score.
  - (a) The smallest: no slice now. The next phase arrives as a function of its own that the
    handler calls in one line, as `mainMenuStep` calls acs-7's `gateStep` in
    `ui/screens/mainMenuScreen.ts`.
  - (b) A restructure per function. `onButton` keeps its opening steps and its switch, and each
    arm becomes one call to a private function in the same file, named for its phase, returning
    the same pair that `act` and `moveOf` return. Social's if-chain becomes that switch. In the
    tactical shell each if-chain over the mode becomes a total switch whose arms are calls.
    Arms that share the settled state, `vm`, the looked-up monster or row and the `done` and
    `to` closures would be cosmetic splitting: the plan offers (b) only for arms it shows do
    not share them.
  - (c) A total record keyed by phase or by mode. It is scored against the header's rule on
    casts: `SCREEN_ADAPTERS` holds adapters typed over `unknown`, and `ACCEL_PATHS` holds data.
  - (d) A sub-list or a prompt as a pure model with its own state and step under
    `client/src/ui/`, as `sheetStep` in `ui/actionSheetModel.ts` is for the world's action
    sheet. The Yes/No prompt written out in `monstersScreen`, `shopScreen`, `socialScreen`,
    `tradeSessionScreen` and `healScreen` would share its Up/Down rule: a fresh press flips the
    answer and a held arrow does not. The copies differ in their default answer and in what
    another button returns, and those stay with each screen. `controlsScreen`'s Reset all
    confirm steps through `navStep` with no check for a repeat, so a held arrow moves its
    answer, and the tactical menu's `clear` and `forfeit` levels are menu rows, which a held
    arrow walks. Row D17 of
    `docs/refactors/client-platform.md` declined a shared helper for each screen's Start, Select
    and B because a helper returns a result each caller still branches on: (d) is scored
    against that.
  - (e) A pure model of the tactical shell's mode and its transitions, in a file beside
    `tactics/commandModel.ts`. Its step returns the next mode and what the shell does, as
    `battleScreen.onButton` returns a `BattleOp` the view applies.
- Fixed. A Monsters sub-list, its confirm or Summary as a sheet root, an overlay or a frame of
  its own is ruled out by the decision "The Monsters action sheet is one corner-anchored
  ContextSheet; Summary is a page in the frame", and a per-panel Social frame by "Context stack
  ownership"; the plan offers no frame per phase elsewhere either. In `monstersScreen` and
  `socialScreen`, `settle` returns the object it was given when nothing changed (as Monsters'
  `withShown` does) and keeps the phase object when the phase did not change: after a batch
  the host repaints only on a different state object, and both `onButton`s compare the phase
  by identity to drop a press aimed at a phase that is gone. `#atomic` leaves the in-flight
  keys out on purpose, and `#compute` saves what `#reconcile` writes and the `#vm` it sets
  itself.
- The plan decides: whether the screens and the tactical shell take the same answer; for each
  arm, the test that asserts its outcome, or that none does; which blocks of each of those two
  `settle`s depend on the ones before them; whether `#chooseRoot`'s key becomes the row's id
  type so that its switch can be total, which changes `MenuRowVM` and is an interface change;
  whether running `#menuRows` once a frame, where menu mode runs it twice, changes anything a
  caller can observe (no test counts its calls); where the hint for a screen's own button lives,
  which ts-6b-5 put in `ScreenHost.monstersQuickMove` and `ui/hintBarModel.ts`; whether its
  answer covers `helpScreen.onButton` (`ui/screens/helpScreen.ts`) and `controlsScreen.onButton`
  (`ui/screens/optionsScreen.ts`), the same shape in small. `controlsScreen`'s confirm moving on
  a held arrow, and `#atomic` restoring `#clearHoldable` but not `#hint` though `#commit` writes
  both, are reported as findings and never fixed in a reshape.
- Left alone: the `onButton` of `shopScreen`, `tradeSessionScreen`, `bagScreen`,
  `journalScreen`, `dialogueScreen` and `healScreen` (one or two slices each, for one feature;
  (d) would touch only the Yes/No prompt of `shopScreen`, `tradeSessionScreen` and
  `healScreen`); `act`, `moveOf`, `commandOf` and `questionOf`
  (already the one place for what a row does); `worldButton` (an ordered chain where the order
  is the behaviour); `battleScreen.onButton` (a total switch over the button, with no branch on
  state);
  `DeployPanel.applyBattleOp` (two modes behind one `if`, a total switch for each); each
  screen's `viewModel` and `paint` (mappings at the screen's own boundary).

- **ST60.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/client-screens.md`, for each `onButton` and each method of `TacticsBattle` this section names, and for the `settle` of `monstersScreen` and of `socialScreen`, what it holds and either the row that reshapes it or the reason it is left alone; for each remedy this section lists, a `judge`'s scores on the header's four questions and the sketches the header and this section ask for; its answer to each item under "The plan decides"; and the slices still to make in order, or that none is, each with its kind, tier and symbols, a restructure with the shape it leaves, and a slice that changes owners or the module map with what it leaves.
- **ST60.2:** WHEN the design is recorded, THE SYSTEM SHALL record the choice in `docs/DECISIONS.md` with what it rules out, naming each recorded decision the choice amends.
- DoD: ST60.1 and ST60.2, checked by reading the plan against the code; `just ci` green.
