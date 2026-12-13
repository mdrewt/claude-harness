# Tester brief — wr261204-r (TDD red phase)

You write the gating tests for Monster Realm slice `wr261204-r` from its EARS criteria. You do NOT
implement the feature and you do not edit non-test code. You have no shell: you cannot compile or
run. The orchestrator compiles, runs and proves each test red, and sends compile errors back.

Worktree (write ONLY inside it): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-r`
Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` lines 347-389.
Standard: `/home/mdrewt/.claude/harness/standards/testing-tdd.md` (read "Forbidden shapes").

## What the slice does

The private `encounter` row drops its one `encounter_rate: u16` column (the Grass rate) and holds
`kind_rates: Vec<u16>`, one slot per encounter kind. Two kinds join `Grass`: `Water` (on the
shallow-water class `w`) and `Sand` (on the sand class `:`). Zone 1 gets a rate above 0 for both;
zone 0's table is frozen. Shallow water blocks movement, so no step lands on a Water tile in play
today; Sand is walkable and reachable in zone 1.

## EARS criteria (verbatim)

- **wr261204-r.1:** WHEN the module is built, THE SYSTEM SHALL hold a zone's encounter rates in one
  per-kind field of `EncounterRow` and no `encounter_rate` column, and the schema snapshot check
  SHALL pass only because the declared list names `wr261204-r` (with the marker removed it refuses).
  (The snapshot-check half is checked by the ledger, not by a test you write.)
- **wr261204-r.2:** WHEN a step lands on a `Water` or `Sand` tile of a zone whose table gives that
  kind a rate above 0, THE SYSTEM SHALL cost it `C(r)` of that kind, exactly as wr261204-i.1 does
  for `Grass`; a kind the table does not name has rate 0.
- **wr261204-r.3:** WHEN the server marshals shipped content into `EncounterRow`, THE SYSTEM SHALL
  store every kind's rate the content declares, and reading any kind back SHALL return the content's
  rate (a test over every shipped zone and every kind).
- **wr261204-r.4:** WHEN shipped content is loaded, THE SYSTEM SHALL give each of `Water` and `Sand`
  a rate above 0 with entries in at least one zone, and zone 0's table SHALL equal its frozen value.

(wr261204-i.1, for reference: WHEN a step is not a player's, did not move, resolved as a warp, lands
on a kind with rate 0, or the lead level is in no band of the zone's table (lead level 0 included),
THE SYSTEM SHALL cost it 0; otherwise `C(r)` of the destination kind.)

## Contracts

game-core. The enum lives in `game-core/src/types.rs` after this slice; `crate::world::EncounterKind`
and `game_core::EncounterKind` keep resolving (re-exports), so keep each test file's existing import.

    #[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Deserialize)]
    pub enum EncounterKind { None, Grass, Water, Sand }      // Water, Sand are new, in that order
    impl EncounterKind {
        /// Every kind a zone's table can give a rate, in the order a stored rate list holds them.
        pub const RATED: [EncounterKind; 3] = [EncounterKind::Grass, EncounterKind::Water, EncounterKind::Sand];
    }
    impl TileKind {
        pub fn encounter_kind(self) -> EncounterKind
        // TallGrass => Grass, ShallowWater => Water, Sand => Sand, the other seven classes => None
    }
    // `TileKind::is_encounter` does NOT exist after this slice.
    impl TileMap {
        pub fn encounter_kind_at(&self, p: TilePos) -> EncounterKind   // the tile's class's kind; off the map => None
        pub fn is_grass(&self, p: TilePos) -> bool                     // UNCHANGED: true on tall grass only
    }

Unchanged and usable: `encounter_step_kind(prev, next, &TileMap) -> EncounterKind`,
`encounter_step_cost(map, table: Option<&EncounterTable>, from, to, warped: bool, mover: Mover, lead_level: u8, cost_state: CostState) -> u32`,
`encounter_cost(rate: u16) -> u32`, `EncounterTable { zone_id, rates: Vec<KindRate>, entries }`,
`KindRate { kind, rate }`, `EncounterTable::rate_of(kind) -> u16`,
`resolve_encounter(&table, kind, seed: u32, level: Level) -> Option<WildSpawn>`, `resolve_spawn`,
`content::load_encounters()`, `content::parse_encounters_parts(&[(&str, &str)])`,
`content::validate_encounters(&tables, &species, &zones)`, `TileMap::from_rows(zone_id, &[&str])`.

`validate_encounters` after this slice: a listed kind must be one of `EncounterKind::RATED`; the
error for the `None` kind keeps its text (`encounter table for zone {z} lists a rate for the None kind`).
Its other rules are unchanged (a kind listed twice is refused, a rate of 1000 or more is refused, a
table needs an entry).

Cost literals (`C(r) = round(-ln(1 - r/1000) * 2^16)`): C(1)=66, C(45)=3018, C(60)=4055,
C(100)=6905, C(120)=8378, C(150)=10651, C(200)=14624, C(350)=28232. Pin literals, never recompute.

RON shape of a rate list: `rates: [(kind: Grass, rate: 150), (kind: Water, rate: 100), (kind: Sand, rate: 60)]`.
Shipped content after this slice: zone 0 unchanged (`rates: [(kind: Grass, rate: 200)]`, entries
`(species 1, weight 10, levels 3-7)`, `(2, 7, 3-7)`, `(3, 5, 4-8)`); zone 1 keeps Grass 150 and adds
a Water rate and a Sand rate, both above 0 (the two numbers are tuning data: assert `> 0`, never the
number). Zone 1's map (`game-core/content/zone_maps/000-core.ron`) is unchanged: sand tile (28,6)
east of floor tile (27,6); zone 0 has no sand tile.

server-module:

    // schema.rs — the private table `encounter`
    pub struct EncounterRow { #[primary_key] pub zone_id: u32, pub kind_rates: Vec<u16>, pub entries: Vec<EncounterEntryRow> }
    // marshal.rs
    pub(crate) fn encounter_rows_from_table(table: &game_core::EncounterTable) -> EncounterRow
        // kind_rates.len() == EncounterKind::RATED.len(); kind_rates[i] == table.rate_of(RATED[i])
        // (a rate the table lists for the `None` kind is stored nowhere)
    pub(crate) fn table_from_encounter_row(row: &EncounterRow) -> Result<game_core::EncounterTable, String>
        // Err when kind_rates.len() > RATED.len(); the message contains the zone id.
        // Otherwise Ok with rates == [KindRate { kind: RATED[i], rate: kind_rates[i] }] for i in 0..kind_rates.len()
        // (a shorter list leaves the later kinds unlisted, so their rate is 0; a stored rate is
        //  passed through as it is, 1000 included; entries and zone_id as before; an entry level
        //  outside 1..=100 is still Err)

## Doctrine

- Behaviour tests only. No test that reads a source, doc, RON or config file as TEXT (loading the
  shipped registries through `load_encounters()` and the zone-map loaders is behaviour, fine). No
  test of the checking apparatus. Hand-type every expected value; never derive an expectation from
  the function under test.
- Each test's doc comment names the wrong implementation it kills (`kills: …`).
- New test names end with the criterion tag: `_wr261204r_1`, `_wr261204r_2`, `_wr261204r_3`,
  `_wr261204r_4` (the ledger selects on that suffix; a wrong suffix is an unrun test). A criterion
  id appears ONLY there: never in a comment. Comments state what the code does today: no history
  words ("no longer", "the old", "used to", "was", "now", "previously", "renamed").
- `just lint` is clippy `--all-targets --all-features -D warnings`: no `assert!` on a bare constant
  (bind through `std::hint::black_box` or compare with `assert_eq!` on values), no unused imports,
  no `n % 2 == 0` (use `is_multiple_of`).
- Do not weaken or delete a test without saying so. Every legacy test you change is listed below;
  if you find another that the contracts make wrong, change it and report it under "Adjudicated".
- Report separately: **Tests written** (file, name, criterion), **Adjudicated** (legacy test, what
  changed, why), **Defects** (things in the contracts or code you believe are wrong), **Questions**.
- When done, create the marker file named in your task message as your LAST action.

## Group A — game-core (files: `game-core/src/types.rs` tests module, `game-core/src/world.rs` tests module, `game-core/src/grass_encounter_tests.rs`, `game-core/src/taming/rules_tests.rs`)

Read first: `game-core/src/types.rs:95-232` and its tests `:434-500`; `game-core/src/world.rs:86-235`
and its tests near `:2150-2200` (`tideglass_map`, `reachable_from_landing`, `wap7_2_*`, `wap7_3_*`)
and `:2528-2560` (`wap8_5_*`); `game-core/src/grass_encounter_tests.rs` (whole);
`game-core/src/taming/rules_countdown_tests.rs:1-225` (the i.1 fixtures and zero matrix you mirror);
`game-core/src/taming/rules_tests.rs:640-790` (validation and RON tests).

Legacy tests to adjudicate (the contracts make them wrong or weak):
1. `types.rs` `class_row`: its fourth column becomes the class's `EncounterKind` (hand-typed:
   TallGrass Grass, Sand Sand, ShallowWater Water, the other seven None), and
   `every_class_has_its_exact_walkable_and_encounter_flags_wap1_1` asserts
   `(k.is_walkable(), k.encounter_kind())` against it. Keep the test's name. It must fail if Sand and
   ShallowWater swap kinds.
2. `grass_encounter_tests.rs` `encounter_kind_at_is_grass_only_on_tall_grass`: replace with a test
   (tag `_wr261204r_2`) that a map holding one tile of every class gives each class its exact kind
   (hand-typed per class, an exhaustive `match` on `TileKind` with no `_` arm) and `None` off the map.
3. `world.rs` `wap7_3_tideglass_anchors_and_e2e_route_tiles_are_walkable_and_grass_free` and
   `wap8_5_zone_0_route_anchors_stay_walkable_and_grass_free`: keep every assertion and ADD, per
   anchor tile, `map.encounter_kind_at(p) == EncounterKind::None` (a sand tile on an e2e route would
   start battles; `!is_grass` no longer says "no battle here"). Keep the names.
4. `world.rs:3022` test comment names `is_encounter`: re-word it to the kind (comment only).

New tests:
- `_wr261204r_2` (types.rs tests or grass_encounter_tests.rs): `EncounterKind::RATED` equals the
  literal `[Grass, Water, Sand]`; and, through a test-local exhaustive `match` over EVERY
  `EncounterKind` variant (no `_` arm, so a fifth variant stops the test compiling), each variant
  other than `None` appears in `RATED` exactly once and `None` never. kills: a reordered roster; a
  kind left out of it.
- `_wr261204r_2` cost of a step, in `grass_encounter_tests.rs` (or `rules_countdown_tests.rs`, a
  sibling of the rules file, if its fixtures fit better): a fixture map holding floor, grass, sand
  and shallow-water tiles (e.g. one row `".~:w."` between walls; positions are yours) and a table
  with THREE DIFFERENT rates (Grass 200, Water 100, Sand 60) and a band holding the lead level.
  Assert with literals: a player's moved, unwarped step onto the sand tile costs 4055; onto the
  water tile 6905; onto grass 14624 (so a rate read from the wrong kind fails). Then the i.1 zero
  matrix for EACH of Sand and Water: an NPC's step 0; a warped step 0; a step that did not move
  (`from == to` on the tile) 0; lead level 0 and a lead level in no band 0; the kind listed at rate
  0 costs 0; the kind not listed (table lists only Grass; table lists only the other new kind)
  costs 0; no table (`None`) 0. Each zero case sits beside a control that costs the literal.
- `_wr261204r_2` `encounter_step_kind`: a moved step onto sand is `Sand`, onto shallow water is
  `Water` (the function is pure geometry: it does not ask walkability), a standstill on either is
  `None`.
- `_wr261204r_2` `resolve_encounter` reads the kind's own rate: with rates {Sand: 1000} only,
  `resolve_encounter(&t, Sand, seed, lvl)` equals `resolve_spawn(&t, seed, lvl)` (Some) while
  `Grass` and `Water` give `None`; with {Grass: 1000, Water: 1000} only, `Sand` gives `None`.
  (Rate 1000 is the always-trigger value the existing tests use; such a table is built in the test,
  not validated.) A proptest over seeds is welcome; follow the file's existing proptest style.
- `_wr261204r_2` content rules in `rules_tests.rs`: a RON table whose `rates` names Water and Sand
  parses to those kinds (`rate_of(Water)`, `rate_of(Sand)` equal the RON numbers, `rate_of(Grass)`
  is 0 when unlisted); `validate_encounters` accepts Water and Sand rates of 0 and 999, refuses
  1000 for each, and refuses each listed twice. Use the file's existing helpers (`encounters_ron`,
  species/zone fixtures); read them first.
- `_wr261204r_4` shipped content (`grass_encounter_tests.rs`, or the `world.rs` tests module where
  `tideglass_map()` and `reachable_from_landing` live): (a) zone 0's shipped table EQUALS the
  hand-typed frozen value, whole-struct `assert_eq!` (zone_id 0; rates exactly `[Grass 200]`; the
  three entries above in order), and its `rate_of(Water)` and `rate_of(Sand)` are 0; (b) for each
  of Water and Sand: some shipped table has `rate_of(kind) > 0`, that table has at least one entry,
  the rate is below 1000, and the shipped map of that table's zone holds at least one tile whose
  `encounter_kind_at` is that kind; (c) for Sand: in zone 1 at least one Sand tile is reachable
  from the landing (`reachable_from_landing(&tideglass_map())` in the world.rs tests module);
  (d) zone 0's shipped map holds no Sand tile, and none of its Water tiles is walkable.
  Read how the existing tests load shipped maps (`map_for`, `load_zone_maps`/`zone_tile_maps`,
  `verdant_map()`, `tideglass_map()`) before choosing the file.

## Group B — server-module (files: `server-module/src/marshal_tests.rs`, `server-module/src/movement_tests.rs`, `server-module/src/tactics_tests.rs`)

Read first: `server-module/src/marshal.rs:104-147`; `server-module/src/marshal_tests.rs:360-680`;
`server-module/src/movement_tests.rs:2582-2800` (the `bt16_*` fixtures) and `:4470-4540` (a zone-1
trigger test: `nh_a_wild_start_fault_line_carries_its_zone_its_reason_and_the_suppressed_count`);
`server-module/src/movement.rs:867-960` (`roll_encounter_step`, unchanged by the slice);
`server-module/src/privacy_enforcement_tests.rs:4427-4460` (`columns_of` over `fx.module_def()`).

Legacy tests to adjudicate:
1. Row literals that name the removed column: `movement_tests.rs:2640`, `:2765`, `:3912` and
   `tactics_tests.rs:8380` (`encounter_rate: N` inside `EncounterRow { .. }`). Re-express each as
   the same table: `kind_rates: vec![N]` (one slot is the Grass slot; later kinds unlisted). Change
   nothing else in those tests. Comments there that name `encounter_rate` (`movement_tests.rs:2587`,
   `:2739`, `:2762`) are re-worded to the Grass rate.
2. `marshal_tests.rs`: the header comment at `:373-374`; `encounter_rows_from_table_flattens_correctly`
   (`:435`: the fixture table lists Grass 350 only, so `kind_rates == vec![350, 0, 0]`);
   `encounter_rows_from_table_empty_entries` (`:583`: `vec![100, 0, 0]`);
   `encounter_rows_from_table_without_a_grass_rate_writes_0` (`:597`, `:602`: an empty `rates` and a
   `rates` naming only the `None` kind both give `vec![0, 0, 0]`);
   `table_from_encounter_row_lists_grass_at_the_row_rate` (`:610`: for each rate, a ONE-slot row
   reads back as exactly `[Grass rate]`).
   `every_shipped_encounter_table_round_trips_through_its_row` stays as it is.

New tests:
- `_wr261204r_1` (`marshal_tests.rs`): the row a table marshals into, destructured with NO `..`
  (`let EncounterRow { zone_id, kind_rates, entries } = row;`), so a second rate column stops the
  test compiling; a table rating all three kinds differently (Grass 350, Water 120, Sand 45) gives
  `kind_rates == vec![350, 120, 45]` whatever order the table lists them in (try two orders).
- `_wr261204r_1` (native host, `movement_tests.rs` inside `mod nh`, where `fixture()` is in scope):
  the GENERATED module definition's `encounter` table has exactly the columns
  `["zone_id", "kind_rates", "entries"]` in that order. Copy the shape of `columns_of`
  (`privacy_enforcement_tests.rs:4443-4460`) into a local helper; one `Fixture` only.
- `_wr261204r_3` (`marshal_tests.rs`): over EVERY table of `game_core::load_encounters()`:
  `row = encounter_rows_from_table(t)`; `row.kind_rates.len() == EncounterKind::RATED.len()`;
  `back = table_from_encounter_row(&row)` is Ok; for EVERY `EncounterKind` variant from a
  test-local exhaustive list (`None` included; build it so a fifth variant stops compiling)
  `back.rate_of(kind) == t.rate_of(kind)`; each pair the content lists reads back at its rate;
  `back.zone_id`, `back.entries` equal the content's. Non-vacuity in the same test: at least two
  shipped tables, at least one with a Water rate above 0 and one with a Sand rate above 0, and
  zone 0's row is exactly `vec![200, 0, 0]`. Do not compare the two `rates` vectors whole (a row
  reads back listing every stored slot, zeros included).
- `_wr261204r_3` (`marshal_tests.rs`): the slot of each kind, with a built table: only Water rated
  (120) gives `vec![0, 120, 0]`; only Sand (45) gives `vec![0, 0, 45]`; reading each of those rows
  back gives `rate_of` 120 / 45 for its kind and 0 for the other two and for `None`.
- `_wr261204r_3` (`marshal_tests.rs`): list length. A three-slot row reads back Ok; a FOUR-slot row
  (`vec![1, 2, 3, 4]`, zone 7) is `Err` and the message contains `7`; an empty list reads back with
  every kind at 0; a one-slot row gives Grass only; a two-slot row gives Grass and Water and Sand 0;
  a stored rate of 1000 reads back as 1000 (the trigger tests rely on it).
- `_wr261204r_2` (native host, `movement_tests.rs` `mod nh`): the tick rolls a player's step onto
  SAND at the row's Sand slot. Zone 1, the walker on floor (27,6) with one queued `Step(East)` onto
  sand (28,6) (assert the precondition from the shipped map: (27,6) walkable with kind `None`,
  (28,6) kind `Sand`, no warp on either). Arm 1: zone 1's row is `kind_rates: vec![0, 0, 1000]`
  with the `bt16_always()` entries: the tick opens exactly one tactical wild battle (use
  `bt16_counts`, as BT16.1 does). Arm 2: `vec![1000, 1000, 0]`: the step is applied and nothing is
  opened. Mirror the zone-1 setup of the fault-line test at `:4470-4540` (replace zone 1's shipped
  row, seed the player, the party `bt16_lead()`, the character in zone 1, the intent, a zone-1
  `MovementTickSchedule`). ONE `Fixture` alive at a time: give each arm its own block scope or loop
  iteration (shadowing `let fx` does not drop it, and a second live fixture deadlocks).
  If the existing helpers cannot place a walker in zone 1 without a new production hook, do not
  invent one: report it under Questions instead.
