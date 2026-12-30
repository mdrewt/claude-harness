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
  `tactics-content.md` (`lpw-27`) comes last, in the order of its own table (default, 2026-12-28): its lines 1
  and 2 are `st-70` and `st-71`, and `st-72` restates the lines the encounter countdown has overtaken.
- **Carried from `st-51` (its notes; monster-realm#1111)**, for the tactical weather wave: no
  `game-core` test pins the weather chip order (side A first, side B not chipped once the battle has
  ended) or the countdown clearing at 0: hand mutants of both survived before and after `st-51`. The
  wave's first test asserts the plan's values for them itself. From `st-64` (its note n2;
  monster-realm#1159): `rain_boosts_water_damage_known_answer` in `combat/weather_tests.rs` says it catches
  the weather modifier applied before variance, and it cannot: its fixture's variance of 100 gives 3 in both
  orders. A wave that changes where the modifier applies adds a case whose variance tells the two apart.

## Slices

The first lines of `docs/refactors/tactics-content.md`, measured at `2ee3a3cd`. The plan's counts are of
`26e1e085`, before the combat plan was built and before a wild encounter became a countdown: where a section and
the plan differ, the section stands. Line 3 no longer describes the code, so a design slice restates it, with the
parts of lines 4 and 8 that rest on it, before any of the three is sectioned.
`docs/refactors/combat-carried-rules.md` lists nothing to remove any more and keeps the values the tactical
weather and entry-ability waves start from.

### st-70 — game-core tests: a skill is built in one place

type: refactor · tier: routine · size: S
touches: game-core/src/fixtures.rs, game-core/src/lib.rs, game-core/Cargo.toml, server-module/Cargo.toml, game-core/src/combat/battle_core_tests.rs, game-core/src/combat/damage.rs, game-core/src/combat/weather_tests.rs, game-core/src/content.rs, game-core/src/monster/battle_redteam_tests.rs, game-core/src/tactics/content_tests.rs, game-core/src/tactics/resolve_tests.rs, docs/refactors/tactics-content.md, ARCHITECTURE.md
after: []

Line 1 of `docs/refactors/tactics-content.md`, with its section 4.1 as the contract. Test scaffolding and the
module it needs; the tester makes the edit. No production function changes.

New `game-core/src/fixtures.rs` holds `fixtures::skill(id, affinity, power, accuracy) -> SkillDef`, compiled under
`any(test, feature = "fixtures")`. `game-core/Cargo.toml` gains the feature, outside `default`, and
`server-module/Cargo.toml` a dev-dependency on `game-core` that enables it. No server test builds a `SkillDef`
today: the server's first use comes with line 4, and the manifest line is here so that the proof below is made
once. The function's other fields hold values the checks of a skill's own row accept, spelt in its doc comment.

The plan's 48 test literals are 15 now, in seven files: `damage.rs` 7 (all in its `mod tests`, one of them the
helper `fire_skill_40`), `weather_tests.rs` 2, `battle_redteam_tests.rs` 2, and one each in
`battle_core_tests.rs`, `content.rs` (`fixture_skill`, in its `mod tests`), `tactics/content_tests.rs` (`sk`) and
`tactics/resolve_tests.rs`. Each becomes a call, with struct-update syntax where the test needs another value. A
per-file helper calls the fixture or goes. A value a test depends on is written at the test, never left to the
fixture: `f9_validate_content_accepts_zero_power_skill` keeps its power of 0 in sight. The two production literals
(`dmg_ref` in `tactics/content.rs`, `skill_def_of` in `tactics/resolve.rs`) stay, and so do the RON texts.

Pins: none. No test or eval reads these files or the two manifests as text for what changes here. No mutation
exclusion names them; the PR states what `just mutate-diff` reports for the new function.

The slice deletes line 1 from the plan, its row of the table and the sentences of section 5 that speak of line 1
alone. `ARCHITECTURE.md` says where a test builds a content row.

- **ST70.1:** WHEN `cargo nextest run -p game-core` runs IT SHALL pass with the same number of tests as at the base
  and no asserted value edited.
- **ST70.2:** WHEN the workspace is linted for all targets, with all features and with none named (`just lint` and
  `cargo check --workspace --all-targets`), IT SHALL pass.
- **ST70.3:** WHEN `cargo tree -e normal,build -f '{p} [{f}]'` runs for `monster-realm-module` (target
  `wasm32-unknown-unknown`, no default features, once with `world` and once with `official`) and for `client-wasm`
  IT SHALL print a `game-core` line whose features do not hold `fixtures`.

Confirmed in the diff at merge, not by a criterion: outside `mod tests` blocks and `*_tests.rs`, only the module's
declaration in `lib.rs`, `fixtures.rs` and the two manifests change; no `SkillDef` literal is left in test code
except the one in `fixtures.rs`; the plan's line 1 is gone.

### st-71 — game-core, server: the monster rules take the species id and base stats they read

type: refactor · tier: hard · size: M
touches: game-core/src/monster/rolls.rs, game-core/src/monster/rolls_tests.rs, game-core/src/evolution/transform.rs, game-core/src/evolution/eligibility_tests.rs, game-core/src/tactics/recruit.rs, game-core/benches/hot_paths.rs, game-core/tests/pt_d3_tuning.rs, server-module/src/evolution.rs, server-module/src/evolution_tests.rs, server-module/src/marshal.rs, server-module/src/marshal_tests.rs, server-module/src/movement.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/tactics_settle_tests.rs, docs/refactors/tactics-content.md, ARCHITECTURE.md
after: [st-70]

An interface change: line 2 of `docs/refactors/tactics-content.md`, with the "`game-core` rules" row of its 4.3 and
the `species_from_row` and `join_with_kit` rows of its 4.4. `evolve`, `build_monster` and `roll_starter` take a species id
and a `&StatBlock` where they take a `&Species`. Each reads only those two today and returns what it returns today
for the same values. The plan's count still holds: 54 call sites in 14 files, four of them the server's production
code (`apply_evolution` in `evolution.rs`, `join_with_kit` in `movement.rs`, and the wild rebuild and
`wild_anchor_monster` in `tactics.rs`). `rebuild_recruited` keeps its `&Species` and passes the two values on.

`species_from_row` goes. `marshal.rs` gains one `pub(crate)` function that builds the `StatBlock` of a
`SpeciesRow`; `apply_evolution`, `join_with_kit` and `loser_base_stat_total`, which spells the same six fields in
that file, call it. `content.rs`, `raising.rs` and `battle.rs` spell them too and are not in this slice: the PR
names them. The `Species` literal in `join_with_kit` goes, and with it the `ability: None` it invents.

Kept exactly: in `apply_evolution` and `join_with_kit`, the order of reads, the error text for a missing species,
and the one `ctx.random()` draw in its place; the tier of the public row still comes from the species row. The
error arm of `species_from_row` never ran, since it always returned `Ok`.

Tests: a test that built a `Species` only to call one of the three passes an id and a `StatBlock`. A test that uses
the species for anything else keeps it. `eg1_species_from_row_carries_tier` goes with its function; the PR's
`moved-tests:` row names `nh_evolve_success_dual_writes_and_files_one_notice` in `evolution_tests.rs`, which holds
the public row to the target's fresh tier, and the tester sees it fail once against a constant tier in
`apply_evolution`, on an edit that is never committed.

Pins: none. The mutation exclusions of `.cargo/mutants.toml` that name `tactics.rs` are keyed on the function
`dev_arm_deadline` and a column, and stay true.

- **ST71.1:** WHEN `cargo nextest run -p game-core` runs IT SHALL pass with no asserted value edited.
- **ST71.2:** WHEN the server's suite runs with `--features monster-realm-module/open_join` and with
  `--features monster-realm-module/dev_reducers` IT SHALL pass, the evolution, starter-grant, wild-start and
  recruit tests among them, with no asserted value edited.
- **ST71.3:** WHEN `just ci` runs IT SHALL pass, with the bench compiled and no generated binding changed.

Confirmed in the diff at merge, not by a criterion: no production site builds a `Species` from a table row; the
bodies of the three rules differ from the base only in the two names they read; no reducer reads a table it did
not read, or reads one in another order; the plan's line 2 and its two rows of 4.4 are gone.

### st-72 — design: what the encounter rules take now that a wild encounter is a countdown

type: design · tier: hard · size: S
touches: docs/DECISIONS.md, docs/refactors/tactics-content.md
after: [st-70, st-71]

Line 3 of `docs/refactors/tactics-content.md` was written when a grass step rolled an encounter. Since then
(`wr261204-r`, monster-realm#957; `wr261204-l`, monster-realm#1014) a zone has a rate for each encounter kind and the
server spends a budget step by step. What the plan says and what the code does at `2ee3a3cd`:

| The plan | The code |
| --- | --- |
| The grass trigger calls `resolve_encounter` with the row's rate | No production code calls `resolve_encounter`: a bench and `grass_encounter_tests.rs` do. The countdown calls `encounter_step_cost` and `encounter_reveal`, each with an `Option<&EncounterTable>` |
| `start_wild_tactical` builds an `EncounterTable` with the rate replaced | It passes the registry's table to `resolve_spawn`; the literal is gone |
| `entries_from_encounter_row` replaces `table_from_encounter_row`, since the trigger needs only entries | `encounter_step_cost` reads the kind's rate and the entries' level bands, and `encounter_reveal` the rates, from a table built out of the `encounter` row |
| Only the server reads an encounter table | `client-wasm` replays the same cost through `predicted_stop`, over the embedded tables in `EncounterContent` |
| `fixtures::encounter_table(zone_id, encounter_rate, entries)` | `EncounterTable` holds `rates: Vec<KindRate>` |

One production site still builds an `EncounterTable` from a row, and line 8 gives that struct two fields the row
has no column for. The recorded rule stands ("a rule takes the values it reads") and Z3 stands: the two fields join
`EncounterTable`, and the `encounter` row, its reader and the schema do not change. The questions left:

1. What do `encounter_step_cost`, `encounter_reveal`, `resolve_spawn` and `roll_encounter` take, so that the server
   builds no `EncounterTable` from a row and the client and the server go on pricing a step by one rule? At least two
   shapes are scored, the smallest among them (each rule takes the slices it reads).
2. Does `resolve_encounter`, with its bench and its budget line, stay, change or go, given that nothing ships it?
3. What does `fixtures::encounter_table` take?

The slice rewrites lines 3, 4 and 8 of the plan and every passage of its sections 1 to 4 that the answers make
false, with call sites and literals counted again, and leaves the lines it does not reach. It changes the
decision's entry, "Tactical content is part of the row it describes", only where the answer changes what that entry
says.

- **ST72.1:** WHEN the design is recorded THE SYSTEM SHALL answer the three questions in the plan, each with the
  judged alternatives and what the choice rules out, and list the slices left with their symbols, files and order.
- **ST72.2:** WHEN lines 3, 4 and 8 are read against the code at the slice's base THE SYSTEM SHALL name no function,
  field, call site or count that is not there.

Both are checked by reading. Confirmed at merge: no code changes; no table, column or binding is proposed for change.
