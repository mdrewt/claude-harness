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
  `test-pins.md` (all built, the file deleted by `st-67`; monster-realm#1167). Three or more plans
  listing extractions ask no further ranking question while this order holds. The plans written by `st-58` and `st-59` are sectioned
  after `test-pins.md`, in the order those slices merged and not in file order (set by the
  structure pass of 2026-12-26): `client-join.md`'s one slice (built, the file
  deleted by `st-68`; monster-realm#1169), then `desktop-bridge.md`'s (built, the file deleted by `st-69`;
  monster-realm#1171). Every row of
  theirs, whatever its kind (a restructure, an interface or ownership change, a `type: docs` row), is
  sectioned as an extraction is, one of the next three a tick sections, and its slice deletes its plan
  line. `st-60`'s plan listed no slice and is deleted (monster-realm#1140; its text:
  `git show 25772808:docs/refactors/client-screens.md` in the game repo). Its rule for the next state
  of a screen or of the tactical shell is in the game's `docs/DECISIONS.md`.
  `tactics-content.md` (`lpw-27`) comes last, in the order of its own table (default, 2026-12-28): its line 1
  is built (`st-70`; monster-realm#1172), line 2 is built (`st-71`; monster-realm#1173), and `st-72` (built; monster-realm#1174) restated the
  lines the encounter countdown had overtaken and set the order of the rest: 9, 3, 4, then 5 to 8. Line 9 is built
  (`st-73`; monster-realm#1175), and so is line 3 (`st-74`; monster-realm#1177).
- **Carried from `st-51` (its notes; monster-realm#1111)**, for the tactical weather wave: no
  `game-core` test pins the weather chip order (side A first, side B not chipped once the battle has
  ended) or the countdown clearing at 0: hand mutants of both survived before and after `st-51`. The
  wave's first test asserts the plan's values for them itself. From `st-64` (its note n2;
  monster-realm#1159): `rain_boosts_water_damage_known_answer` in `combat/weather_tests.rs` says it catches
  the weather modifier applied before variance, and it cannot: its fixture's variance of 100 gives 3 in both
  orders. A wave that changes where the modifier applies adds a case whose variance tells the two apart.

## Slices

Line 4 of `docs/refactors/tactics-content.md`, its literals counted again at monster-realm `3d5a68ae` (`st-74`).
Lines 5 to 8, the fold, are sectioned when it is built. `docs/refactors/combat-carried-rules.md` lists nothing to
remove any more and keeps the values the tactical weather and entry-ability waves start from.

### st-75 — tests: a species, an item and an encounter table are built in one place

type: refactor · tier: routine · size: S
touches: game-core/src/fixtures.rs, game-core/src/content.rs, game-core/src/combat/ability_tests.rs, game-core/src/tactics/content_tests.rs, game-core/src/tactics/recruit_tests.rs, game-core/src/taming/rules_tests.rs, game-core/src/taming/rules_countdown_tests.rs, game-core/src/grass_encounter_tests.rs, game-core/src/monster/rolls_tests.rs, server-module/src/marshal_tests.rs, server-module/src/raising_tests.rs, docs/refactors/tactics-content.md, ARCHITECTURE.md
after: []

Line 4 of `docs/refactors/tactics-content.md`, with its section 4.1 as the contract. Test scaffolding; the tester
makes the edit. No production function changes.

`game-core/src/fixtures.rs` gains `species(id, affinity, base_stats) -> Species`, `item(id) -> ItemDef` and
`encounter_table(zone_id, rates, entries) -> EncounterTable`. Every other field holds a value the checks of its own
row accept, spelt in the doc comment. An encounter table has no other field today, and its fixture never fills in a
rate or an entry. The feature and the server's dev-dependency are there since `st-70`.

| Type | Test literals that become calls |
| --- | --- |
| `Species` | 7: `content.rs` 2, `tactics/content_tests.rs` 2, and one each in `combat/ability_tests.rs`, `tactics/recruit_tests.rs` and `taming/rules_tests.rs` |
| `ItemDef` | 10: `content.rs` 6, `raising_tests.rs` 2, and one each in `monster/rolls_tests.rs` and `tactics/content_tests.rs` |
| `EncounterTable` | 16: `taming/rules_tests.rs` 4, `rules_countdown_tests.rs` 4, `content.rs` 3, `grass_encounter_tests.rs` 3, `marshal_tests.rs` 2 |

The literals of `content.rs` are all in its test modules. The frozen table in
`zone_0_shipped_encounter_table_is_frozen_wr261204r_4` (`world.rs`) stays a literal, so that file is not touched. A
per-file helper calls the fixture or goes. A value a test depends on is written at the test with struct-update
syntax, never left to the fixture: the empty `rates` or `entries` of a refusal test, an item's `sell_price`,
`cure_status`, `train_stat` or essence, a species' `ability`, `tier` or skills. The RON texts stay.

Pins: none. The PR states what `just mutate-diff` reports for the new functions.

The slice deletes line 4 from the plan and its row of the table. `ARCHITECTURE.md` names the three functions where it
names `fixtures::skill`.

- **ST75.1:** WHEN `cargo nextest run -p game-core` runs IT SHALL pass with the same number of tests as at the base
  and no asserted value edited.
- **ST75.2:** WHEN the server's suite runs with `--features monster-realm-module/open_join` IT SHALL pass with the same
  number of tests as at the base and no asserted value edited.
- **ST75.3:** WHEN the workspace is linted for all targets, with all features and with none named (`just lint` and
  `cargo check --workspace --all-targets`), IT SHALL pass.

Confirmed in the diff at merge, not by a criterion: outside test modules and `*_tests.rs` only `fixtures.rs` changes;
no literal of the three types is left in test code but the frozen table and those in `fixtures.rs`; the plan's line 4
is gone.
