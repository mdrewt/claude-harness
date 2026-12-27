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

The next is line 6 of `docs/refactors/combat-carried-rules.md`, measured at `75a345a2` (lines 4 and 5,
`st-61` and `st-62`, are built: monster-realm#1146 and #1147): the plan's test rows match the test files
name for name, and no test it keeps, or gives to line 7, calls a function it removes. It is a deletion
of whole items with whole tests. Nothing outside `game-core` calls any of them, and neither does a test
or a bench outside `game-core/src`.

### st-63 — game-core: the 1v1 entry abilities, weather chip and active-slot helpers go

type: refactor · tier: hard · size: M
touches: game-core/src/combat/ability.rs, game-core/src/combat/weather.rs, game-core/src/combat/types.rs, game-core/src/combat/mod.rs, game-core/src/lib.rs, game-core/src/combat/status.rs, game-core/src/combat/battle_0hp_tests.rs, game-core/src/combat/ability_tests.rs, game-core/src/combat/weather_tests.rs, game-core/src/combat/battle_core_tests.rs, game-core/src/content.rs, game-core/src/world.rs, .cargo/mutants.toml, docs/DECISIONS.md, ARCHITECTURE.md, docs/refactors/combat-carried-rules.md
after: [st-62]

Line 6 of the plan. From `ability.rs`: `apply_entry_ability`, `apply_ability_modifiers`,
`AbilityStore` and `StatusKind::matches`. From `weather.rs`: `apply_weather_damage`, `tick_weather`,
`sandstorm_immune`, `hail_immune`, `WEATHER_DEFAULT_TURNS`, `WeatherEffect::from_kind`,
`WeatherEffect::kind` and `WeatherEffect::turns_remaining`. From `types.rs`:
`BattleSide::active_monster_mut`, `next_conscious_index`, `set_active` and `SwapError`. 55 tests go:
`battle_0hp_tests.rs` with its last one, 23 in `ability_tests.rs`, 15 in `weather_tests.rs`, 2 in
`battle_core_tests.rs`, and inline 9 in `types.rs` and 5 in `weather.rs`. The private helpers, test
helpers and imports nothing else reads go too, with `mod battle_0hp_tests` and the names in the two
`pub use` lists.

What stays: `StatusKind`, `AbilityEffect`, `WeatherKind`, `WeatherEffect` and
`weather_attack_modifier`, with every stored type's fields and variants as they are, and `StatusKind`
in `ability.rs`. The plan's section "Values the removed weather and ability rules produce" is not
touched: the two tactical waves take their expected values from it.

Text that names a removed item is corrected: the module docs of `ability.rs`, `weather.rs`, `types.rs`
and `status.rs`; the doc of `status_token_key` in `content.rs` (`StatusKind::matches`); the comment in
`world.rs` that gives `SwapError` as its pattern; the `combat` row of `ARCHITECTURE.md`; and the entry
"Reject, don't clamp" of `docs/DECISIONS.md` if it still gives `set_active` or `SwapError` as an example.
Two of those docs need more than a name taken out (found by st-62): the doc of `BattleEvent` in
`types.rs` lists the variants the weather rules emit, and once they go only `StatusCured` is emitted;
`ability.rs` speaks of pre-turn action-blocking checks in its module doc and in the doc of
`apply_ability_modifiers`, and those checks are gone.

The tester adds one test, ST63.3: the tests that held `active_monster` at a non-zero index drove the
turn driver and went with line 4 (R-st-61-NOTEEBD5B3, LOW). Its one reader outside `game-core`,
`write_back_battle_results`, takes the loser's species from it. In `battle_core_tests.rs` the tester
also corrects the comments and assertion messages that still describe the 1v1 turn flow (they name
`submit_attack` or `ctx.random()`); no comparison changes.

Pins: entry 2 of `.cargo/mutants.toml` (its comment and its `exclude_re` row) goes with
`apply_entry_ability`; the other entries keep their numbers and text, and the opening line's "entries
1-17" stays true of those left. The ban on `serde(skip)` in `content.rs` reads `ability.rs` and
`types.rs` as text and stays. Survivors: the plan's section "The tests".

The slice deletes line 6 of the plan and the rows that carry its number, and brings its test counts
and **Order** paragraph in line. Line 7 stays, so the plan file does.

- **ST63.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with only
  the 55 tests the plan gives to line 6 removed, none renamed, none added but the one of ST63.3, and
  no assertion edited.
- **ST63.2:** WHEN the workspace is linted and its Rust suite and wasm build run (`just lint`,
  `just test`, `just wasm`) IT SHALL pass with none of the removed items defined and no `allow`
  attribute added.
- **ST63.3:** WHEN `BattleSide::active_monster` is read on a two-member side whose `active` is 1 THE
  function SHALL return the second member (one inline test in `combat/types.rs`, seen red on a body that
  returns the first member for every index in range).

Confirmed in the diff at merge, not by a criterion: every item named above and
`combat/battle_0hp_tests.rs` are gone, no body of a function that stays changes, no stored type
changes, entry 2 and only entry 2 leaves `.cargo/mutants.toml`, and the plan's line 6 is gone.
