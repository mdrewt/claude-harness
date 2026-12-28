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

## Slices

Lines 6 and 7 of `docs/refactors/test-pins.md`, measured at `9234c3c9`. The last line of
`docs/refactors/combat-carried-rules.md` is built (`st-64`, monster-realm#1159): that file lists nothing to
remove any more and keeps the values the tactical weather and entry-ability waves start from. After lines 6
and 7: line 8 of `test-pins.md`, then `client-join.md`'s one slice, `desktop-bridge.md`'s and
`tactics-content.md`'s.

### st-65 — client tests: the subscription batch has one owner

type: refactor · tier: routine · size: S
touches: client/src/net/connection.runtime.test.ts, client/src/net/connection.test.ts, client/test-util/baseBatch.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: [st-64, rb-180]

Line 6 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. The slice takes the rows
of "Subscription batch" and the title changes they and the owner paragraph name. After `rb-180`, which edits
`connection.runtime.test.ts`.

The plan was measured before `rb-154`, and four things differ. The batch has 30 queries, not 29. The hand
list is a function, `baseBatchQueries`, and both files hold a copy of it, word for word. In the runtime file
two tests read that copy: the `zone_def` one compares the batch with it in order, and the one that finds the
base batch by its contents among a build's subscribe calls. So the list moves, as it is, to
`client/test-util/baseBatch.ts`, which both files import: a new subscription then edits one list. It stays
hand-written and imports nothing from `client/src` (the plan's rule 4: a list read from the product would
compare the batch with itself). Both comparisons in the runtime file stay. The bare counts of 30 in the three
tests the plan's rows name and in the owner go, with the comments that break the 30 down. Five more sites in
the runtime file, which no row names, check that a build's first subscribe call is the base set by counting 30
queries: each compares that call with the shared list instead, which is the stronger check.

Pins: the open acceptance ledgers under the harness's `memory/projects/gates/` are searched for each title
before it changes. The fact is protected (privacy: what a client subscribes to is what it is sent), so the
tester re-creates the section's four defects on a scratch copy and the PR shows the owner red on each;
someone other than the tester adjudicates.

The slice deletes line 6 of the plan and the section it took, and brings what is left of the plan in line
("What the pins cost" has a row for the batch).

- **ST65.1:** WHEN the two files run (`npx vitest run src/net/connection.test.ts
  src/net/connection.runtime.test.ts` in `client/`) IT SHALL pass with every row of the plan's section
  applied and one hand-written list of the batch between them.
- **ST65.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client recipes of
  `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; the moved list is the base's,
query for query; each deleted assertion is a bare count and its survivor is at the head; the five other
sites compare with the shared list; the plan's line 6 is
gone.

### st-66 — client tests: the menu's root rows and the accelerators have one owner each

type: refactor · tier: hard · size: M
touches: client/src/ui/menuModel.test.ts, client/src/ui/screens/mainMenuScreen.test.ts, client/src/ui/menuView.test.ts, client/src/main.menu.test.ts, client/src/ui/reachability.test.ts, client/src/input/router.test.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: [st-65]

Line 7 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. Five files write the eight
root keys out, and one of them the ten accelerators as well. The slice takes every row of "Menu root rows" and
"Menu accelerators" and the title changes they name; `ROOT_KEYS` in `menuModel.test.ts` and `EXPECTED_PATHS`
in `router.test.ts` stay hand-written and are the two owners. After `st-65`, which edits the same plan file.
All the rows still match their tests by title and count.

One word in `main.menu.test.ts` bounds a loop and is no pin: `i < 8` walks the cursor at most once round the
root, and becomes `ROOT_KEYS.length`. The press counts stay (the bound of 7, the 8 without the Close rule, 4
for `Y`): they are the behaviour. So do the hand-written tables of titles, descriptions and targets (the
plan's rule 3).

Pins: as `st-65`. Survivors: each row names its own. The facts are protected (keyboard reachability), so the
tester re-creates both sections' defects on a scratch copy and the PR shows each named survivor red; someone
other than the tester adjudicates.

The slice deletes line 7 of the plan and the two sections it took, and brings what is left of the plan in
line.

- **ST66.1:** WHEN the six files run (`npx vitest run src/ui/menuModel.test.ts
  src/ui/screens/mainMenuScreen.test.ts src/ui/menuView.test.ts src/main.menu.test.ts
  src/ui/reachability.test.ts src/input/router.test.ts` in `client/`) IT SHALL pass with every row of the
  plan's two sections applied.
- **ST66.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client recipes of
  `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; each deleted assertion has its
row and its survivor at the head; no press count and no value in a hand-written table changes; the plan's
line 7 is gone.
