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
  `client/src/main.ts` rule: `combat-carried-rules.md` first (all its lines are built), then
  `test-pins.md`. Three or more plans listing extractions ask no further
  ranking question while this order holds. The plans written by `st-58` and `st-59` are sectioned
  after `test-pins.md`, in the order those slices merged and not in file order (set by the
  structure pass of 2026-12-26): `client-join.md`'s one slice, then `desktop-bridge.md`'s. Every row of
  theirs, whatever its kind (a restructure, an interface or ownership change, a `type: docs` row), is
  sectioned as an extraction is, one of the next three a tick sections, and its slice deletes its plan
  line. `st-60`'s plan listed no slice and is deleted (monster-realm#1140; its text:
  `git show 25772808:docs/refactors/client-screens.md` in the game repo). Its rule for the next state
  of a screen or of the tactical shell is in the game's `docs/DECISIONS.md`.
  `tactics-content.md` (`lpw-27`) also lists slices, and none is sectioned: no order named it while its
  line 1 waited on the combat plan, whose last line is now built. Default, 2026-12-28: it comes last, after
  `desktop-bridge.md`, in the order of its own table.
- **Carried from `st-51` (its notes; monster-realm#1111)**, for the tactical weather wave: no
  `game-core` test pins the weather chip order (side A first, side B not chipped once the battle has
  ended) or the countdown clearing at 0: hand mutants of both survived before and after `st-51`. The
  wave's first test asserts the plan's values for them itself. From `st-64` (its note n2;
  monster-realm#1159): `rain_boosts_water_damage_known_answer` in `combat/weather_tests.rs` says it catches
  the weather modifier applied before variance, and it cannot: its fixture's variance of 100 gives 3 in both
  orders. A wave that changes where the modifier applies adds a case whose variance tells the two apart.
- **Carried from `st-57` (its section and notes; monster-realm#1119)**, for line 8 of `test-pins.md`, its last:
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

## Slices

The last lines of three plans, all measured at `1192b8fb`: line 8 of `docs/refactors/test-pins.md`, then the
one slice each of `docs/refactors/client-join.md` and `docs/refactors/desktop-bridge.md`. Each deletes its plan
file. After them: `tactics-content.md`'s. `docs/refactors/combat-carried-rules.md` lists nothing to remove any
more and keeps the values the tactical weather and entry-ability waves start from.

### st-67 — client tests: the help entries have one owner

type: refactor · tier: routine · size: S
touches: client/src/ui/helpModel.test.ts, client/src/ui/helpView.test.ts, client/src/main.help.test.ts, client/src/ui/screens/helpScreen.test.ts, client/e2e/ui-help.spec.ts, docs/refactors/test-pins.md, docs/DECISIONS.md, ARCHITECTURE.md
after: []

Line 8 of `docs/refactors/test-pins.md`, its last: tests only, and the tester makes the edit. The slice takes
every row of "Help entries" and the title changes the rows and the owner paragraph name. The hand-written list
`EXPECTED_ENTRY_KEYS` in `helpModel.test.ts` stays and is the one owner. All the rows still match their tests by
title and count: 4 sites in `helpModel.test.ts`, 4 in `helpView.test.ts`, 5 in `main.help.test.ts`.

The plan does not name `client/e2e/ui-help.spec.ts`, which counts 16 Encyclopedia rows at two sites: the "UIF14.4
the Encyclopedia lists sixteen terms" test and one later test of the same file. Both become
`ENTRY_KEYS.length`, imported from `client/src/ui/helpModel.ts` (other specs already import from `client/src`),
and the title loses its count. Without them a new help entry would still edit a file outside its module.

Pins: the open acceptance ledgers under the harness's `memory/projects/gates/` are searched for each title before
it changes. The fact is not protected. The tester still re-creates the section's defect (one key removed from
`ENTRY_KEYS`) on a scratch copy, and the PR shows the owner red on it.

The slice deletes the plan file, and with it the two sections that have no duplicate left ("Catalog keys", "The
locale registry"). In `docs/DECISIONS.md`, "Each client registry has one test that states its members" loses its
closing sentence, which points at the file. The two later plans that cite the file are deleted by their own
slices and are not edited here.

- **ST67.1:** WHEN the four unit files run (`npx vitest run src/ui/helpModel.test.ts src/ui/helpView.test.ts
  src/main.help.test.ts src/ui/screens/helpScreen.test.ts` in `client/`) IT SHALL pass with every row of the
  plan's section applied.
- **ST67.2:** WHEN `client/e2e/ui-help.spec.ts` runs through the project's e2e recipe IT SHALL pass with both
  counts read from `ENTRY_KEYS`.
- **ST67.3:** WHEN the client is type-checked and linted and its whole unit suite runs (the client recipes of
  `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; `EXPECTED_ENTRY_KEYS` is the
base's, key for key; no per-member expectation (a term, a definition, `related`) changes; the plan file is gone
and `docs/DECISIONS.md` no longer names it.

### st-68 — client: the join decision is `decideJoin` in `net/joinGate.ts`

type: refactor · tier: hard · size: M
touches: client/src/net/joinGate.ts, client/src/net/joinGate.test.ts, client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/net/claimCode.test.ts, client/src/shell/account.ts, client/src/main.ts, client/src/ui/claimModel.ts, client/src/ui/claimModel.test.ts, ARCHITECTURE.md, docs/DECISIONS.md, docs/refactors/client-join.md
after: []

An interface change: the one slice of `docs/refactors/client-join.md`. Its section 6 is the contract (symbols,
the shape it leaves, tests), with the names and shapes of 2.2, the owners of 5.2 and the rulings of 5.3 and 5.4.
In short: new `JoinFacts`, `JoinStep`, `decideJoin` and `needsAccount` in `client/src/net/joinGate.ts`; in
`connection.ts` the gate of the `onApplied` handler becomes the facts, the call and `runJoinStep`, a switch with
a case for each step and `step satisfies never;` after it; `claimAtGate` holds the claim arm's statements as
they are; `join()` asks `needsAccount`; and `attemptBuild` and `runScopeEffect` each gain one statement that
ties them to their union.

Re-measured: since the plan's commit `connection.ts` changed only where the OIDC renewal is shared
(`resolveCredential`, `sharedRenewal`, the attempt's watchdog; `rb-180`). The gate, `join()`, `attemptJoin`,
`runFirstContact` and `sendClaim` are as the plan reads them. `connection.runtime.test.ts` has changed since
(`rb-180`, `st-65`), so its tests are found by title.

Kept exactly: the claim code is read first, then the world's rows and only toward a world; `firstContactSpent`
is set before the contact starts; the gate runs before the world scope opens, and every callback before
`onReady` or `onReconnect`; the join goes through `wrapReducerLogging(c, opts.onSend)` and the claim goes on `c`,
so a claim code never reaches the logger. No `let` changes owner. `connect`'s options and returned object keep
their signatures.

Tests, written by the tester before the production edit, as section 6 lists them: `joinGate.test.ts`, with no
mock and every expected step written by hand (red until the module exists), and two tests in
`connection.runtime.test.ts` that pass at the base (the snapshot's join reaches `onSend` once; the gate's claim
send does not reach it). The tester sees each of the two fail once against a local edit that is never committed.
No assertion is edited, no mock widened, no test deleted.

Comment-only edits: the comments that name the `G18` pin or place the veto in `onApplied`, in `connection.ts`,
`claimCode.test.ts`, `shell/account.ts`, `main.ts`, `claimModel.ts` and `claimModel.test.ts`. In `ARCHITECTURE.md`
the passages section 6 names, one of which says the first ownership refusal teaches the connection toward any
target but an official one: a `local` or `private` world's refusal does not. In `docs/DECISIONS.md` the two
sentences of the plan's entry that point at the plan file.

Pins: none. No test, eval or script reads `connection.ts` as text, and no mutation run covers TypeScript.

- **ST68.1:** WHEN `npx vitest run src/net/joinGate.test.ts` runs in `client/` IT SHALL pass, with a case for each
  step, a pair for each fact that flips the answer, and a case for every two clauses that can both hold.
- **ST68.2:** WHEN the suites that reach the gate through `connect()` run (`npx vitest run
  src/net/connection.test.ts src/net/connection.runtime.test.ts src/net/connection.conversationCoalesce.test.ts
  src/main.protocolCheck.test.ts src/main.targetKindGate.test.ts` in `client/`) IT SHALL pass with the two logger
  tests added and no assertion edited.
- **ST68.3:** WHEN `client/e2e/signin-gate.spec.ts` and `client/e2e/local-identity.spec.ts` run IT SHALL pass
  unedited.
- **ST68.4:** WHEN `just desktop-e2e electron` runs with no argument IT SHALL pass with no file under `desktop/`
  edited.
- **ST68.5:** WHEN the client is type-checked and linted and its whole unit suite runs (the client recipes of
  `just ci`) IT SHALL pass.

Confirmed in the diff at merge, not by a criterion: `net/joinGate.ts` imports only the type `WorldEntry`;
`runJoinStep` has no default arm; each case makes the calls of its old arm on the same connection object;
`claimAtGate` is the base's statements; the six comment edits change no code; the plan file is gone and
`docs/DECISIONS.md` no longer names it.

### st-69 — desktop: `main` of the Electron shell is an outline of its named parts

type: refactor · tier: hard · size: M
touches: desktop/electron/src/main.ts, docs/DECISIONS.md, docs/refactors/desktop-bridge.md
after: []

A restructure of `main` in `desktop/electron/src/main.ts`: the one slice of `docs/refactors/desktop-bridge.md`,
whose sections 5 and 6 are the contract, as amended here. The plan was measured before the overlay's and the
keyboard's verbs were built (`sws-6` to `sws-8`; monster-realm#1142, #1153, #1163). Where it calls them unbuilt,
or cites the harness's deleted Steamworks spec (1.3, 1.5, 3.3, 5.4, 5.5, 6, 6.1, 9), what follows stands instead.

**`main` today** is 268 lines with 19 `ipcMain.handle` lines: five of the game page (open a link, save a file, the
account token, the world's ticket, the keyboard), then fourteen of the launcher (its keyboard first, then the
thirteen the plan lists). `overlayOpen` has no line: each preload answers it. `main` has two locals the plan does
not count: `steam`, the client `initSteam` returns, and `showKeyboard`, the one handler both pages ask.

**The shape it leaves.** Four private functions of the same file, `listedWorlds`, `gameBridge`, `launcherBridge`
and `openFirstWindow`, and the type alias `ListedWorlds`. `main` holds, in this order: the Chromium switches;
Steam and the account session; the schemes; `const worlds = listedWorlds();`; the three app events as they are,
the quit with its two flags among them; `const showKeyboard = showKeyboardHandler(…);` under its comment;
`gameBridge(account, showKeyboard);`; `launcherBridge(account, worlds, showKeyboard);`; and
`app.whenReady().then(openFirstWindow)` with today's `catch`. `loadSteam`, `steam`, `account`, `privileges`,
`worlds`, `stopping`, `stopped` and `showKeyboard` stay `main`'s; every other handler, each caller check and
`worldBusy` becomes a local of the one part that uses it. In a page's part a handler that page alone uses is
built directly above its line; every line keeps its arguments and its own page's caller check, and the lines
are in today's order. The world ticket's two statements stay two. Every statement is lifted as it is.

**One effect changes place.** The plan rests on no factory acting while it is built. `showKeyboardHandler`
(`steamKeyboard.ts`) does act: it joins the overlay's listeners. Built in `main`, as the decision entry asks of a
handler two pages share, it joins before the game page's first four registrations instead of after them. Nothing
can tell the two apart: `join` (`overlaySignal.ts`) adds a function to a set and tells nobody, no window has
joined yet, so it is still the first listener, and `main` runs to its end without awaiting, so neither a report
nor a call from a page can arrive between them. The builder checks this against the code, and the PR body states
it. If it does not hold, the slice parks with the reason. No other side effect changes place.

Tests: none is added, for the reason section 6 gives. The tester reads the parts against the table of 1.4 and adds
a test only for reshaped behaviour of a protected category that no test reaches at any level. The specs that start
the app are nine: `shell`, `host`, `worlds`, `friends`, `tls`, `pad`, `steam`, `overlay` and `bigPicture`.

Pins: none. No test reads `main.ts` as text, and no mutation run covers TypeScript.

The slice deletes the plan file, and corrects the two sentences of its `docs/DECISIONS.md` entry that point at it.

- **ST69.1:** WHEN `just desktop-test` runs IT SHALL pass with no test file edited.
- **ST69.2:** WHEN `just desktop-e2e electron` runs with no argument (the world-ticket build first, then the plain
  one) IT SHALL pass with no spec edited.

Confirmed in the diff at merge, not by a criterion: each of the four parts is a function in `main.ts` that `main`
calls; `main` takes and returns nothing and the file exports nothing, as at the base; all 19 registrations are
there, in the base's order, each asking its own page's check; no module-level binding changes owner; no other
production file is in the diff; the plan file is gone.
