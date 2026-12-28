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
  ranking question while this order holds. The plans written by `st-58` and `st-59` are sectioned
  after `test-pins.md`, in the order those slices merged and not in file order (set by the
  structure pass of 2026-12-26): `client-join.md`'s one slice, then `desktop-bridge.md`'s. Every row of
  theirs, whatever its kind (a restructure, an interface or ownership change, a `type: docs` row), is
  sectioned as an extraction is, one of the next three a tick sections, and its slice deletes its plan
  line. `st-60`'s plan listed no slice and is deleted (monster-realm#1140; its text:
  `git show 25772808:docs/refactors/client-screens.md` in the game repo). Its rule for the next state
  of a screen or of the tactical shell is in the game's `docs/DECISIONS.md`.
- **Carried from `st-51` (its notes; monster-realm#1111)**, for the tactical weather wave: no
  `game-core` test pins the weather chip order (side A first, side B not chipped once the battle has
  ended) or the countdown clearing at 0: hand mutants of both survived before and after `st-51`. The
  wave's first test asserts the plan's values for them itself.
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

Line 7 of `docs/refactors/combat-carried-rules.md`, its last (lines 4 to 6, `st-61` to `st-63`, are built:
monster-realm#1146, #1147 and #1155), then lines 6 and 7 of `docs/refactors/test-pins.md`, all measured at
`9234c3c9`. After them: line 8 of `test-pins.md`, then `client-join.md`'s one slice and `desktop-bridge.md`'s.

### st-64 — game-core: `tick_status` takes one status and one roll, and the 1v1 event type goes

type: refactor · tier: hard · size: M
touches: game-core/src/combat/status.rs, game-core/src/combat/status_tests.rs, game-core/src/combat/types.rs, game-core/src/combat/mod.rs, game-core/src/combat/ability.rs, game-core/src/combat/ability_tests.rs, game-core/src/combat/weather_tests.rs, game-core/src/combat/battle_core_tests.rs, game-core/src/monster/battle_redteam_tests.rs, game-core/src/lib.rs, game-core/src/tactics/upkeep.rs, .cargo/mutants.toml, README.md, docs/DECISIONS.md, ARCHITECTURE.md, docs/refactors/combat-carried-rules.md, docs/refactors/tactics-content.md
after: [st-63]

An interface change, line 7 of the plan. `tick_status` becomes
`tick_status(status: StatusEffect, freeze_thaw_roll: u8) -> Option<StatusEffect>`, the status after one
end-of-round tick: Sleep counts down and cures at 1 or 0 turns left, Freeze thaws on a roll of 80 or more,
every other status is returned as it is. Its match stays exhaustive. Its one production caller,
`run_upkeep` in `tactics/upkeep.rs`, calls it directly in place of the one-slot store and the six-field
variance it builds today. The roll it passes, the order of its draws and the events it pushes do not change.

What goes: `BattleStatusStore`, `StatusVariance`, `tick_one_slot`, `combat::types::BattleEvent`, the
`StatusEffect` re-export in `combat/status.rs`, and their names in the two `pub use` lists. The server's
`battle_event` row type `BattleEvent` (`server-module/src/schema.rs`) and the client's are other types and
stay. `SideId` and `Effectiveness` stay: other production paths use them.

Tests, edited by the tester. Ten go, each with its reason in the plan's section "The tests": 7 in
`status_tests.rs`, `battle_event_switch_new_active_is_u32` in `battle_core_tests.rs`, and the two
`battle_event_*_serde_round_trip` in `types.rs`. Five in `status_tests.rs` stay
(`m14a_sleep_turns_decrement_each_tick`, `m14a_sleep_cures_when_turns_reach_zero`,
`m14a_freeze_thaws_when_roll_ge_80`, `m14a_freeze_persists_when_roll_lt_80`,
`rt_s14_02_sleep_zero_turns_remaining_cures_without_underflow`): their call takes the new form, their
assertions on the status after the tick keep their expected values, and their assertions on the returned
events go with `BattleEvent`. Four `use` items point at `combat::types`. No test of
`tactics/upkeep_tests.rs` is edited: those tests are the survivors, and reach the rule through `run_upkeep`.

Text that names a removed item is corrected: the docs of `status.rs`, `types.rs`, `mod.rs`, `ability.rs`
(`AbilityEffect` compares itself with `BattleEvent`) and `upkeep.rs` (the "scratch one-slot store"); in
`battle_core_tests.rs` the M7b-10 finding and the file's opening line, and in `battle_redteam_tests.rs`
finding 14, both about `BattleEvent` alone, go; the sentence of `ARCHITECTURE.md` that names
`StatusVariance`, and its `combat` row; line 1 of the slices in `tactics-content.md`, which waits on lines of
this plan. Four stale texts `st-63` found and left (its note n3) are corrected here too, comments, messages
and prose only: `README.md` "What exists today" lists abilities and weather among the battle features, and
neither has a rule that applies it; `battle_core_tests.rs` names the retired `start_battle` reducer;
`ability_tests.rs` says `sync_content_inner` does not call `validate_abilities` (it does), gives
`make_species` a doc that says `ability=None`, and has Regeneration messages that read as if the heal fires
in play, and `weather_tests.rs` says "produces 5 instead of 7" where the test asserts 2 and 3; entry 4 of
`.cargo/mutants.toml` says entries 1-3 are the permanent ones, and entry 2 is gone.

This is the plan's last line, so the slice does what "Extractions, in order" says of it: every section goes
but "Values the removed weather and ability rules produce", which stays word for word (the two tactical waves
take their expected values from it); the file's opening says what is left; and the decision entry "Battles run
on one engine at a time" stops saying that the plan lists what is left to remove.

Pins: no exclusion of `.cargo/mutants.toml` names a function or a line of these files. The `serde(skip)` ban
in `content.rs` reads `ability.rs` and `types.rs` as text and stays. Survivors: the plan's section "The
tests"; the red-team's two `BattleStatusStore::new` mutants of `st-63` (its note n2) go with the type.

- **ST64.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with only the
  ten tests named above removed, none added or renamed, and no expected value changed.
- **ST64.2:** WHEN each `cargo mutants` mutant of `tick_status` is run against `tactics/upkeep_tests.rs`
  alone, with that file unedited, THE tests SHALL catch every viable one.
- **ST64.3:** WHEN the workspace is linted and its Rust suite and wasm build run (`just lint`, `just test`,
  `just wasm`) IT SHALL pass with none of the removed items defined in `game-core` and no `allow` attribute
  added.

Confirmed in the diff at merge, not by a criterion: `run_upkeep` changes only where it calls `tick_status`,
and draws a roll for Freeze alone, as before; no stored type changes; the plan holds its new opening and the
one section, and that section's text is the base's.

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
