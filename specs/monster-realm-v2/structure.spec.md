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
  nothing first), then `test-pins.md`. Three plans listing extractions asks no further ranking
  question while this order holds.

## Slices

### st-49 — game-core benches: the 1v1 `resolve_turn` bench and its budget go

type: refactor · tier: routine · size: S
touches: game-core/benches/hot_paths.rs, game-core/benches/budgets.rs, game-core/benches/budget_check_tests.rs, docs/refactors/combat-carried-rules.md
after: []

Line 2 of `docs/refactors/combat-carried-rules.md` ("Extractions, in order"), measured again at
`ae517c9a`. No player can reach the 1v1 engine, so the `resolve_turn` budget guards nothing; line 4 of
the plan cannot delete the function while the bench calls it.

What goes: the `resolve_turn` bench in `hot_paths.rs` with the fixtures only it uses (the `battle`
state, `variance`, `chart` with the type-chart load, `battle_monster`, and `foe_species` and
`skill_id` if nothing else reads them; the compiler and clippy decide) and their imports; the
`resolve_turn` row of `BUDGETS`; and its entry in `EXPECTED_IDS`, whose length becomes 7. The two
doc comments and the assertion message that say "the 7 hot paths OBS-5 names" say what is left: six of them,
and the tactical planner. No other budget, ceiling or bench changes, and nothing under `game-core/src`.

Pins: `EXPECTED_IDS` is the hand-written list, and it shrinks with the table. The tester makes that
edit. `every_ceiling_records_its_measured_provenance` reads `budgets.rs` as text and stays valid.
The nightly `perf-budget` job runs the bench by the recipe and names no id.

The slice deletes line 2 of the plan and the three rows of its "Gates and pins that name a removed
function" that carry the number 2, and takes "2" out of the plan's **Order** paragraph.

- **ST49.1:** WHEN `cargo nextest run -p game-core --test perf_budget_predicate` runs IT SHALL pass
  with `EXPECTED_IDS` and `BUDGETS` naming the same 7 ids.
- **ST49.2:** WHEN `just perf-budget` runs IT SHALL measure those 7 ids, each within its unchanged
  ceiling.
- **ST49.3:** WHEN the workspace is linted and its Rust suite runs (`just lint`, `just test`) IT SHALL
  pass with no file under `game-core/src` edited.

Confirmed in the diff at merge, not by a criterion: `resolve_turn` is in no file of
`game-core/benches/`; every remaining `ceiling_ns` is as at the base; the plan's line 2 is gone.

### st-50 — game-core: 21 tests that execute no product function go

type: refactor · tier: routine · size: S
touches: game-core/src/combat/battle_core_tests.rs, game-core/src/combat/status_tests.rs, game-core/src/monster/battle_redteam_tests.rs, docs/refactors/combat-carried-rules.md
after: [st-49]

Line 8 of `docs/refactors/combat-carried-rules.md`: a deletion in test files only, made by the
tester. The 21 tests are the plan's rows marked "Not a check": 5 in
`battle_core_tests.rs`, 1 in `status_tests.rs`, 15 in `battle_redteam_tests.rs`. Each body was read
at `ae517c9a`: every one asserts arithmetic on literals, or on a value or helper the test file
itself defines, so no product change can fail it (`standards/testing-tdd.md`, a check that runs no product code protects nothing).
With them go the test helpers, constants and imports nothing else reads, and the comment blocks
that belong to a removed test alone.

Built before line 3 of the plan, which edits the same three files and waits on another slice.

Pins: none. No recipe, eval or mutation exclusion names one of the 21 tests. No survivor is owed; where
the finding behind a test concerns a carried rule, the plan's row names the test that executes it,
and the slice confirms that each test so named exists.

The slice deletes line 8 of the plan and its rows for these tests, brings the plan's test counts for
the three files in line, and takes "8" out of its **Order** paragraph.

- **ST50.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with
  exactly 21 fewer tests than at the slice's base and no other test missing or renamed.
- **ST50.2:** WHEN `just lint` runs IT SHALL pass with no `allow` attribute added.

Confirmed in the diff at merge, not by a criterion: only the 21 listed tests are removed, no
assertion of another test is edited, no production file changes, and the plan's line 8 is gone.

### st-51 — game-core: the 1v1 swap, recruit and enemy-turn resolvers and their AI go

type: refactor · tier: hard · size: M
touches: game-core/src/combat/resolve.rs, game-core/src/combat/ai.rs, game-core/src/combat/mod.rs, game-core/src/lib.rs, game-core/src/combat/ability.rs, game-core/src/combat/ability_tests.rs, game-core/src/content.rs, game-core/src/taming/rules_tests.rs, game-core/src/combat/battle_core_tests.rs, game-core/src/combat/weather_tests.rs, game-core/src/combat/status_tests.rs, game-core/src/monster/battle_redteam_tests.rs, docs/refactors/combat-carried-rules.md
after: [st-50, wr261204-z]

Line 3 of `docs/refactors/combat-carried-rules.md`: `resolve_player_swap`,
`resolve_recruit_failure` and `resolve_enemy_turn` leave `combat/resolve.rs` with their 15 inline
tests, `combat/ai.rs` (`pick_best_skill`) is deleted with its 9, and the 6 tests of line 3 in the four test files go
with the function each drives. Whole items with whole tests: no product code that stays changes.
After `wr261204-z` because both edit `game-core/src/lib.rs`.

What each line of the plan carries: the private helpers and imports the deletions leave unused; the
`mod ai` declaration and the names in the two `pub use` lists (`combat/mod.rs`, `lib.rs`); and the
comments that name a removed function (`combat/mod.rs`, `combat/ability.rs`, `combat/ability_tests.rs`,
`game-core/src/content.rs`, `taming/rules_tests.rs`).

Pins: entry 2 of `.cargo/mutants.toml` is pinned to `ability.rs:170:60`, so the comment edit in
`ability.rs` keeps the file's line count above that line. The files under `docs/debloat/` and
`.claude/hooks/quiet/fixtures/` that list the removed tests are recorded output and stay.
Survivors: the plan's section "The tests" names them; whoever merges confirms each.

The slice deletes line 3 of the plan and the rows that carry its number, and corrects the `combat`
row of `ARCHITECTURE.md` if it names a removed item. Its touches are read again against
`origin/master` before the launch, since `wr261204-z` lands first.

- **ST51.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with only
  the tests the plan lists under line 3 removed and every other assertion unedited.
- **ST51.2:** WHEN the workspace is linted and its Rust suite and wasm build run (`just lint`,
  `just test`, `just wasm`) IT SHALL pass with none of the four functions defined.

Confirmed in the diff at merge, not by a criterion: the four functions and `combat/ai.rs` are gone,
no body of a function that stays changes, and the plan's line 3 is gone.
