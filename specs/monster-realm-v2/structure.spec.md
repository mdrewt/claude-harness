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
  line 5 (`st-76`; monster-realm#1179) and line 6 (`st-77`; monster-realm#1181).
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

Line 7 of `docs/refactors/tactics-content.md`, the next of the fold, measured at monster-realm
`aafbf3f2` (`st-75`), before lines 5 and 6 (`st-76`, `st-77`) were built. Line 8, the zone's two fields, is
sectioned when it is built. The plan's sections 4.1 to 4.4 are the contract; where the section here and the plan differ, the section stands.
`docs/refactors/combat-carried-rules.md` lists nothing to remove any more and keeps the values the tactical weather and
entry-ability waves start from.

Common to lines 7 and 8:

- **Every value moves as it is.** No skill, species or item value changes, no check is dropped that can still fail, and no
  table, binding, protocol number or `client-wasm` export changes. Before the first production edit the tester writes, as
  literals, what the engine reads from the shipped content, and sees it green on the base; the production change leaves
  those literals alone. What the test calls to reach them may change with the interface.
- **A test of a state the types no longer allow goes**, and its `moved-tests:` row says so: an entry that appears twice,
  names a row that is not loaded, or is absent for a row that is. Its survivor is the RON test its section names, except
  for an entry that appears twice: two rows of the destination registry can still share an id, each with its own block, so
  the survivor there is the test that `validate_content` refuses a duplicate id in that registry (`st-76`'s note n1). Every
  other check keeps its test, re-pointed.
- **`CONTENT_VERSION` rises by one** in each and `evals/baselines/content-hash.json` is regenerated. Each closes the
  tactical battles in progress at the publish that carries it (the plan's 4.3), which the plan accepts.
- **Comments go with their rows.** What a deleted registry file's comments say about its rows moves beside the rows, inside the comment
  rules the destination file states (full-line comments, `id=N` for an id).
- **Text made false is corrected in the slice**: the last two sentences of the **Decision** paragraph of "Tactical content is part
  of the row it describes" in `docs/DECISIONS.md` (how many registries are left), the paragraph of `ARCHITECTURE.md` that
  counts them, and comments that cite a deleted file by line. The slice deletes its line from the plan and that line's row.

### st-78 — game-core, server: a battle item's reach joins its row

type: refactor · tier: hard · size: S
touches: game-core/content/items/000-core.ron, game-core/content/tactics_items/000-core.ron, game-core/build.rs, game-core/src/lib.rs, game-core/src/content.rs, game-core/src/fixtures.rs, game-core/src/tactics/content.rs, game-core/src/tactics/content_tests.rs, game-core/src/tactics/mod.rs, game-core/src/load_test_zones_tests.rs, game-core/tests/pt_d3_tuning.rs, server-module/src/content.rs, server-module/src/content_cache.rs, server-module/src/content_cache_tests.rs, server-module/src/tactics.rs, evals/baselines/content-hash.json, docs/economy-tuning.md, docs/refactors/tactics-content.md, docs/DECISIONS.md, ARCHITECTURE.md
after: []

An interface change: line 7 of the plan. `ItemDef` gains `battle_use: Option<TacticsItemDef>` with a serde default of
`None`, and `TacticsItemDef` loses `item_id` and keeps `deny_unknown_fields`. The one row of `tactics_items/` (item 3, the
Antidote: range 1, `Ally`) moves into `items/` and the directory goes, with its name in `build.rs`.

- `validate_tactics_items` takes the items alone. An item has a `battle_use` exactly when it has a `cure_status`:
  `NotBattleUsable` names the first item with a reach and no cure, and then `MissingItemEntry` the first with a cure and no reach.
  The order of the two checks stays.
- `load_tactics_items`, `DuplicateItemEntry`, `TacticsRegistries.tactics_items` and `cached_tactics_items` with its static
  and its two tests go. `cover` stays for zones.
- `fixtures::item` fills `battle_use: None`, which goes with its `cure_status: None`. A test that runs
  `validate_tactics_items` on an item with a cure writes the reach too.
- `every_battle_usable_item_sells_at_or_below_its_shop_median` in `pt_d3_tuning.rs` lists the items that have a
  `battle_use` from `items/` and still refuses an empty list. `docs/economy-tuning.md` names that directory in both
  places.

Nothing reads `range` or `target_filter` in a battle: the engine refuses every item action, and goes on refusing it.

The survivor of the deleted duplicate and not-loaded tests: a misspelt key inside `battle_use` is refused by the parser, and the
two rules above each keep their test. No test reaches `validate_content`'s refusal of a duplicate item id (measured at `81efc798`), so the
slice adds `rejects_duplicate_item_ids` in `content.rs`, in the shape of `rejects_duplicate_skill_ids`, as the survivor of the
duplicate-row test.

Pins: none. No exclusion in `.cargo/mutants.toml` names a file or function this slice changes.

- **ST78.1:** WHEN `cargo nextest run -p game-core` runs IT SHALL pass, with a test that holds as literals the shipped
  battle-usable items: item 3, range 1, `Ally`, and no other.
- **ST78.2:** WHEN an item has a `battle_use` and no `cure_status`, or a `cure_status` and no `battle_use`, THE SYSTEM
  SHALL refuse the content and name the item.
- **ST78.3:** WHEN the server's suite runs with `--features monster-realm-module/open_join` IT SHALL pass, with no
  asserted expected value edited.
- **ST78.4:** WHEN `just ci` runs IT SHALL pass, with the load-test build compiled, `CONTENT_VERSION` one above the base
  and no generated binding changed.

Confirmed in the diff at merge, not by a criterion: `item_row` and what `sync_content` writes to it are unchanged; the
plan's line 7 is gone; the row "A database that holds players" of the plan's 4.3 reads as the next paragraph says.

The slice corrects that row, which was loose before the fold began (`st-77`'s note n3). A tactical battle from before a rise
is not closed by any load: a load from `submit_queue` or a PvP forfeit only rejects the call, and the battle closes at
its next deadline or advance, or when its player disconnects. And the sync re-mints the auto-increment ids of the rows it clears
and inserts again (`type_relation_row.id`, `shop_item_id`, `path_id`), so "every value the sync writes equals the value it
replaces" holds for content fields, not for those ids. Check both against `server-module/src/tactics.rs` and `content.rs` first.
