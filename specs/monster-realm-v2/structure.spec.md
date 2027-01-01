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
  (`st-73`; monster-realm#1175), and so are line 3 (`st-74`; monster-realm#1177), line 4 (`st-75`; monster-realm#1178),
  line 5 (`st-76`; monster-realm#1179), line 6 (`st-77`; monster-realm#1181) and line 7 (`st-78`; monster-realm#1183).
  Line 8, its last, is `st-79`, which deletes the plan file.
- **Carried from `st-51` (its notes; monster-realm#1111)**, for the tactical weather wave: no
  `game-core` test pins the weather chip order (side A first, side B not chipped once the battle has
  ended) or the countdown clearing at 0: hand mutants of both survived before and after `st-51`. The
  wave's first test asserts the plan's values for them itself. From `st-64` (its note n2;
  monster-realm#1159): `rain_boosts_water_damage_known_answer` in `combat/weather_tests.rs` says it catches
  the weather modifier applied before variance, and it cannot: its fixture's variance of 100 gives 3 in both
  orders. A wave that changes where the modifier applies adds a case whose variance tells the two apart. From `st-76`
  (its note n2; monster-realm#1179): no behavioural test asserts the tier and geometry of the four weather setters
  (skills 7 to 10, in no kit), only the content hash. The wave's first test that puts a setter in a kit asserts its
  `tactics` block with the kit.

## Slices

Line 8 of `docs/refactors/tactics-content.md`, the last of the fold, measured at monster-realm `85d5e515` (`st-78`). The
plan's sections 4.1 to 4.4 and its line 8 are the contract; where the section here and the plan differ, the section stands.
`docs/refactors/combat-carried-rules.md` lists nothing to remove any more and keeps the values the tactical weather and
entry-ability waves start from.

### st-79 — game-core, server: a zone's pack weights and battle maps join its encounter table

type: refactor · tier: hard · size: M
touches: game-core/content/encounters/000-core.ron, game-core/content/tactics_zones/000-core.ron, game-core/content/battle_maps/000-core.ron, game-core/build.rs, game-core/Cargo.toml, game-core/src/lib.rs, game-core/src/content.rs, game-core/src/fixtures.rs, game-core/src/world.rs, game-core/src/load_test_zones.rs, game-core/src/load_test_zones_tests.rs, game-core/src/taming/types.rs, game-core/src/taming/rules_tests.rs, game-core/src/tactics/content.rs, game-core/src/tactics/content_tests.rs, game-core/src/tactics/encounter.rs, game-core/src/tactics/mod.rs, game-core/tests/pt_d3_tuning.rs, server-module/src/content.rs, server-module/src/content_cache.rs, server-module/src/content_cache_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/tactics_settle_tests.rs, .cargo/mutants.toml, evals/baselines/content-hash.json, docs/economy-tuning.md, docs/refactors/tactics-content.md, docs/DECISIONS.md, ARCHITECTURE.md
after: []

An interface change: line 8 of the plan. `EncounterTable` gains `pack_weights: PackWeights` and `battle_map_pool: Vec<u32>`,
which RON must spell. The two rows of `tactics_zones/` (both zones 600/300/100; zone 0's pool 1, 3, 4, 6 and zone 1's
1, 2, 4, 5) move into `encounters/`, and the directory goes, with its name in `build.rs`. Zone 0's rates, weights and entries
stay as they are: the recruit e2e depends on them.

- **Every value moves as it is.** No zone or encounter value changes, no check is dropped that can still fail, and no table,
  binding, protocol number or `client-wasm` export changes. Before the first production edit the tester writes both zones'
  weights and pools as literals and sees them green on the base; the production change leaves those literals alone. What the
  test calls to reach them may change with the interface.
- `validate_tactics_zones` takes the encounter tables and the maps, and keeps its three per-row checks in their order: the
  weights' sum, an empty pool, a pool map that is not loaded or is for PvP. Zones stay the last step of `validate_tactics_content`.
  `TacticsRegistries` holds `species`, `skills`, `items`, `encounters`, `battle_maps` and `tuning`.
- `validate_encounters` alone refuses a second table for a zone and a table for a zone that is not loaded. `sync_content` and the
  tests of the shipped content run it; `load_content` in `tactics.rs` does not, and the slice does not add it there.
- `start_wild_prepared` reads both fields from the registry table whose entries it gives `resolve_spawn`. The `encounter` row
  keeps its three columns and its reader, and `encounter_rows_from_table` writes what it wrote.
- Gone: `TacticsZoneDef`, `load_tactics_zones`, `DuplicateZoneEntry`, `UnknownZone`, `MissingZoneEntry`, `cover`,
  `cached_tactics_zones` with its static and its two tests, `TacticsContent.zones` and `TacticsContent::zone`, and the
  `tactics_zones!` hook with `generated_tactics_zones`. A load-test zone has no encounter table and needs nothing.
- `fixtures::encounter_table` keeps its three parameters and fills the two fields with values their own checks accept, spelt in
  its doc comment; a pool's map ids are the test's to set when it joins them to maps.
- The frozen table in `world.rs` and `ENCOUNTERS_GOLDEN` in `content.rs` gain the values the shipped rows carry, written by
  hand. The other RON texts of encounter tables in `content.rs` and `taming/rules_tests.rs` gain the two keys; a text that is
  refused stays refused for the reason its test names.

**Tests that go, and their survivors.** A test of a state the types no longer allow goes, with a `moved-tests:` row. For a zone
listed twice the survivor is `rejects_duplicate_zone_in_encounters`, for a zone that is not loaded
`rejects_dangling_zone_in_encounter`, both in `taming/rules_tests.rs`. A loaded zone with no row has none: a zone may have no
encounter table, as it may today. The tests of the generated tactics rows go with the rows; the one that runs the whole content
gate on the load-test build (`the_load_build_passes_the_content_gate_sync_content_runs_sr9b_1`) stays. Every other check keeps
its test, re-pointed. An expected value changes only where it names a thing that goes: a test of the check order that used one of
the three variants takes another bad row, and `tactics_content_zone_finds_the_zone_with_that_id_mutw3` goes on to check
`TacticsContent::encounter`, whose refusal reads `no encounter table for zone N`. The PR names each.

**What no test sees any more** (`st-78`'s notes n4 and n5; monster-realm#1183): a server shell that hands the gate an empty list.
At the base an empty `tactics_zones` is refused; afterwards an empty `encounters` passes, as an empty `items` does since
`st-78`. The PR says so. The shells have no seam for a behavioural test of it, and a check that reads their source is not added.

Pins: in `.cargo/mutants.toml` the exclusion that names `generated_(zones|zone_maps|tactics_zones)` loses its third name (and
`tactics` in its type pattern, if nothing else needs it), and the one for `generated_tactics_zones` alone goes, with what the
comments above them say of it.

**Text made false is corrected in the slice.** `CONTENT_VERSION` rises by one, which closes the tactical battles in progress at
the publish that carries it, and the content-hash baseline is regenerated. What the deleted registry file's comment says of its
rows moves beside the rows, inside the comment rules of the `encounters/` file. The plan file goes: its decision and what it rules out
stay in "Tactical content is part of the row it describes" of `docs/DECISIONS.md`, whose **Decision** paragraph then says the
target is reached and cites no plan, as does the paragraph of `ARCHITECTURE.md` that counts the registries. A rule of the plan's
section 6 that the entry does not hold yet, and that still binds, joins the entry in a sentence.

- **ST79.1:** WHEN `cargo nextest run -p game-core` runs IT SHALL pass, with a test that holds as literals the pack weights
  and the battle-map pool of zones 0 and 1, and no other zone's.
- **ST79.2:** WHEN an encounter table's RON row omits `pack_weights` or `battle_map_pool`, or misspells either, THE SYSTEM
  SHALL refuse to parse it.
- **ST79.3:** WHEN the server's suite runs with `--features monster-realm-module/open_join` IT SHALL pass, with no asserted
  expected value edited but those the section names.
- **ST79.4:** WHEN `just ci` runs IT SHALL pass, with the load-test build's tests run, `CONTENT_VERSION` one above the base
  and no generated binding changed.

Confirmed in the diff at merge, not by a criterion: zone 0's rates and entries are byte-identical; the `encounter` table and
what `sync_content` writes to it are unchanged; a wild start draws its pack, its map and its spawns from the same seeds in the
same order; `docs/refactors/tactics-content.md` is gone and nothing in the game repo cites it.
