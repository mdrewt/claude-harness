# wr261204-i — tester brief (red phase)

You write the gating tests for slice wr261204-i of Monster Realm v2 and move the existing tests
onto the new shapes. You do NOT implement the feature and you never edit production code: in a
file that holds both, you edit only inside its `#[cfg(test)]` module.

Worktree (all paths below are relative to it):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-i`

A skeleton is committed there: every type and signature below exists; the four rule bodies
(`encounter_cost`, `draw_budget`, `encounter_step_cost`, `predicted_stop`) are stubs that return
0 or `None`, and `validate_encounters` still accepts a rate of exactly 1000. Your new tests must
FAIL on that skeleton for the right reason and pass on a correct implementation. You have no
shell: the orchestrator compiles and runs, and sends compile errors back to you.

## EARS criteria (the gates)

- **i.1** WHEN a step is not a player's, did not move, resolved as a warp, lands on a kind with
  rate 0, or the lead level is in no band of the zone's table (lead level 0 included), THE SYSTEM
  SHALL cost it 0; otherwise `C(r)` of the destination kind.
- **i.2** WHEN budgets are drawn from 100,000 seeded `u` and walked over steps of one rate `r`
  (200 and 150), THE SYSTEM SHALL fire after a number of steps whose distribution matches the
  geometric distribution with `p = r/1000` (chi-square over the first 30 bins at alpha = 0.001;
  mean within 1 %).
- **i.3** WHEN content declares a rate of 1000 or more, or a kind with rate > 0 and no entries,
  THE SYSTEM SHALL refuse the content at validation.
- **i.4** WHEN `predicted_stop` folds a hint over pending inputs that cross a warp, bump a wall,
  turn in place, or stay inside the grace, THE SYSTEM SHALL return the tile a fire would happen
  on, or none, equal to the tick's own outcome for the same inputs (a property test over random
  walks against a reference that drains them one tick at a time).
- **DoD guard**: zone 0's quiet-at-9+ behaviour unchanged (shipped content).

Test names: every test that gates criterion N ends with the token `_wr261204i_N` (for example
`fn a_bump_costs_nothing_wr261204i_1()`); the ledger selects tests by that suffix. Tests that are
not a criterion's (migrated legacy tests, helper pins) carry no such suffix.

## Contracts (read the skeleton for the exact code)

`game-core/src/world.rs`
```rust
pub const MAX_INPUTS_IN_FLIGHT: u8 = 2;      // beside MOVE_QUEUE_CAP (usize, 2)
pub enum EncounterKind { None, Grass }        // Debug, Clone, Copy, PartialEq, Eq, Hash, serde
impl TileMap { pub fn encounter_kind_at(&self, p: TilePos) -> EncounterKind }  // off the map: None
pub fn encounter_step_kind(prev: TilePos, next: TilePos, map: &TileMap) -> EncounterKind
// REPLACES stepped_onto_grass(prev, next, map) -> bool, which is gone:
//   old `stepped_onto_grass(a, b, m)`  ==  new `encounter_step_kind(a, b, m) == EncounterKind::Grass`
```

`game-core/src/taming/types.rs`
```rust
pub struct KindRate { pub kind: EncounterKind, pub rate: u16 }
pub struct EncounterTable { pub zone_id: u32, pub rates: Vec<KindRate>, pub entries: Vec<EncounterEntry> }
//   the old field `encounter_rate: N` is gone; the same table is
//   `rates: vec![KindRate { kind: EncounterKind::Grass, rate: N }]`
impl EncounterTable { pub fn rate_of(&self, kind: EncounterKind) -> u16 }   // not listed: 0
pub enum Mover { Player, Npc }
pub struct CostState {}                        // Default; no status exists yet
pub struct EncounterHint { pub left: u32, pub grace: u8 }
pub struct PredictedStop { pub input_index: usize, pub zone_id: u32, pub tile: TilePos }
pub struct EncounterContent<'a> { pub maps: &'a ZoneTileMaps, pub tables: &'a [EncounterTable] }
```

`game-core/src/taming/rules.rs` (all re-exported from the crate root, `game_core::…`)
```rust
pub fn encounter_cost(rate: u16) -> u32
//   C(r): 0 for 0; round(-ln(1 - r/1000) * 2^16) for 1..=999; u32::MAX for 1000 and above.
pub fn draw_budget(u: u32) -> u32
//   round(-ln((u + 1) / 2^32) * 2^16). u = u32::MAX gives 0; u = 0 gives 1_453_635 (the largest).
pub fn encounter_step_cost(map: &TileMap, table: Option<&EncounterTable>, from: TilePos, to: TilePos,
    warped: bool, mover: Mover, lead_level: u8, cost_state: CostState) -> u32
//   0 unless ALL hold: mover is Player; from != to; !warped; the table's rate for the kind of
//   tile `to` (map.encounter_kind_at(to)) is above 0; some entry has min_level <= lead_level <=
//   max_level. Otherwise encounter_cost(that rate). `table == None` costs 0.
pub fn predicted_stop(row: &CharacterState, row_zone: u32, hint: Option<EncounterHint>,
    pending: &[MoveInput], content: &EncounterContent<'_>, lead_level: u8, cost_state: CostState,
    max_in_flight: u8) -> Option<PredictedStop>
pub fn resolve_encounter(table: &EncounterTable, kind: EncounterKind, seed: u32, player_level: Level) -> Option<WildSpawn>
//   the old 3-argument call `resolve_encounter(t, seed, lvl)` is now
//   `resolve_encounter(t, EncounterKind::Grass, seed, lvl)`: the trigger reads t.rate_of(kind).
pub fn resolve_spawn(table: &EncounterTable, seed: u32, player_level: Level) -> Option<WildSpawn>
//   the spawn with no trigger gate: equals resolve_encounter's result whenever the trigger hits.
```

`predicted_stop`, exactly:
- `hint == None` returns `None`.
- State: the character (`*row`), the zone (`row_zone`), `left = hint.left`, `grace = hint.grace`.
- For each pending input, in order, index `i`:
  1. the map is `content.maps.get(zone)`; a zone with no map ends the fold with `None`;
  2. `next = game_core::apply_move(&state, input, map, now)` (`now` does not matter);
  3. the step is a WARP iff the position changed and `map.warp_at(next.pos)` is `Some`;
  4. `cost = encounter_step_cost(map, table of this zone or None, state.pos, next.pos, warped,
     Mover::Player, lead_level, cost_state)` (a warp step costs 0);
  5. `left = left.saturating_sub(cost)`; `grace = grace.saturating_sub(1)`;
  6. on a warp: the position becomes the warp's `to_tile`, the zone its `to_zone`, the action
     `Idle`, facing kept, and `grace = max_in_flight + 1`. The arrival tile is NOT checked for a
     second warp. A warp relatches even when `to_zone` equals the zone it left;
  7. fire iff `cost > 0 && left == 0 && grace == 0`: return
     `Some(PredictedStop { input_index: i, zone_id: <zone after step 6>, tile: <position after step 6> })`.
- No input fires: `None`.

`game-core/src/content.rs` — `validate_encounters(tables, species, zones)` additionally refuses:
a rate of 1000 or more; a rate listed for `EncounterKind::None`; a kind listed twice in one table.
A table with no entries stays refused whatever its rates (so "a kind with rate > 0 and no
entries" is refused). `rates: vec![]` with entries is valid; a rate of 999 is valid; 0 is valid.
RON shape: `(zone_id: 0, rates: [(kind: Grass, rate: 200)], entries: [...])`.

`server-module/src/marshal.rs` — the private `EncounterRow { zone_id, encounter_rate: u16, entries }`
is UNCHANGED in shape; `encounter_rate` holds the Grass kind's rate:
`encounter_rows_from_table(t).encounter_rate == t.rate_of(EncounterKind::Grass)`, and
`table_from_encounter_row(row)?.rates == vec![KindRate { kind: Grass, rate: row.encounter_rate }]`.

## Verified literals (60-digit reference; pin them as literals, do not recompute them in the test)

`encounter_cost`: 0→0, 1→66, 2→131, 5→329, 10→659, 50→3362, 100→6905, 150→10651, 200→14624,
250→18854, 300→23375, 500→45426, 632→65515, 750→90852, 900→150902, 990→301804, 998→407281,
999→452707; the sum over 1..=999 is 65_249_412; strictly increasing over 0..=999;
1000 and `u16::MAX` → `u32::MAX`.

`draw_budget`: 0→1453635, 1→1408209, 2→1381636, 3→1362783, 255→1090226, 65535→726817,
65536→726816, 2147483647→45426, 2147483648→45426, 4294967294→0, 4294967295→0,
123456789→232607, 3000000000→23516, 3735928559→9139, 2654435769→31537.
Inputs whose exact value lies within 3e-9 of a rounding tie (they pin the precision):
156082936→217240, 164126045→213947, 259632748→183889, 685179834→120292, 1014981507→94540,
1202601458→83424, 1224058563→82265, 1336062640→76528, 1755069281→58650, 2461523402→36482,
2493010456→35648, 2617440818→32456, 2673712097→31063, 2677508968→30970, 3097681984→21416,
3321705326→16840, 3475915655→13866, 3497355929→13463, 3662849385→10434, 3905871239→6223,
3959457281→5331, 3981267077→4971, 4228992983→1015.

## What to write

### New file `game-core/src/taming/rules_countdown_tests.rs` (already declared `#[cfg(test)] mod` in `taming/mod.rs`)

**i.1** (`_wr261204i_1`)
- The costed case: a player's moved, unwarped step onto a Grass tile, rate 200, lead in band →
  exactly `14624`; rate 150 → `10651`.
- One test per zero case, each with every OTHER condition satisfied (so only the named one can
  explain the 0), and each beside a control that costs > 0: `Mover::Npc`; `from == to` (on a
  grass tile); `warped == true`; rate 0 listed; kind not listed (`rates: vec![]`); destination
  tile of kind `None` (floor); `table == None`; lead level 0; lead below every band; lead above
  every band; lead in a gap between two bands. Band edges (`min_level`, `max_level`) cost > 0.
- `encounter_cost` literals above (all of them), the sum, monotonic, the ≥ 1000 saturation.
- Shipped content (`load_zone_maps`, `load_encounters`, `ZoneTileMaps::build`): a step onto a
  zone-0 tall-grass tile costs `14624` for lead levels 3..=8 and `0` for every lead level
  9..=100 and for 0, 1, 2 (zone 0 goes quiet at 9 and above); find a grass tile by scanning the
  shipped map with `is_grass`, never by a hard-coded coordinate.
- A proptest: random rate 0..=1200, lead 0..=100, mover, warped, `from`/`to` over a small fixed
  map; the result equals an inline model (`if all five conditions { literal-free: encounter_cost(rate) } else { 0 }`).

**i.2** (`_wr261204i_2`)
- `draw_budget` literals above (edges and near-ties), each as an exact `assert_eq!`.
- The distribution, once per rate (200, then 150): 100,000 `u32` from a PRNG WRITTEN IN THE TEST
  with a fixed seed chosen before any run (a splitmix or xorshift is fine; do not call the
  crate's private mixers). For each: `budget = draw_budget(u)`, `c = encounter_cost(rate)`, then
  count steps: each step does `budget = budget.saturating_sub(c)` and fires when `budget == 0`
  (so the smallest count is 1). Bins k = 1..=30 with expected `N * p * (1-p)^(k-1)`,
  `p = rate/1000` (f64 is fine in a test). Assert the chi-square statistic over those 30 bins is
  below `58.301` (the 0.999 quantile at 29 degrees of freedom) and the mean step count is within
  1 % of `1000/rate`. Also assert every drawn budget fired within a bounded number of steps.
  Do not tune the seed to the outcome; if a correct implementation fails your seed, the
  orchestrator will tell you and that is reported, not hidden.

**i.4** (`_wr261204i_4`)
- A fixture of two small zones built from `ZoneMapDef`/`WarpDef` (see `game-core/src/content.rs`
  lines 30-55 and existing tests in `world.rs` for the pattern) through `ZoneTileMaps::build`:
  walls, floor, several grass tiles, a warp each way between the zones (one landing on or beside
  grass; the arrival tile of one is itself a warp source, as shipped content has), and one
  same-zone warp. Two tables with different Grass rates (200 and 150) and different bands.
- The reference, written in the test and sharing no code with `predicted_stop`: a loop that
  drains ONE input per tick with explicit state (`CharacterState`, zone, `budget`, `grace`),
  calling `apply_move` and deciding the warp, the cost (from the fixture's own facts: the tile is
  grass, the position changed, the lead level is in a band → the LITERAL cost of that zone's rate,
  14624 or 10651), the saturating subtractions, the relatch to `max_in_flight + 1` on a warp, and
  the fire test, in the order given under Contracts.
- A proptest over random walks: start tile (walkable), facing, pending inputs of length 0..=12
  drawn from `Step(dir)`, `Face(dir)`, `Jump`; hint `None` or `left` in {0, 1, c-1, c, c+1, 2c,
  3c, random}, `grace` 0..=4; lead level in {0, 2, 5, 9, 15}; `max_in_flight` in {2, 3}. Assert
  `predicted_stop(..) == reference(..)`. Give it at least 2,000 cases.
- Pinned cases, each an exact `assert_eq!` on `Option<PredictedStop>`:
  a straight grass walk fires on the exact input whose cost empties `left`; a bump into a wall
  costs nothing but still spends one grace; a `Face` toward a direction not faced turns in place
  (no cost, one grace spent) and a `Face` toward the faced direction is a step; a `Jump` onto
  grass costs; `left == 0` with `grace` 2, 1 and 0 fires on input index 1, 0 and 0; a step onto
  a warp tile costs 0 and the first fire after it is exactly `max_in_flight + 1` inputs later
  (with 2: three inputs after the warp; with 3: four), carrying the destination's `zone_id`; the
  arrival tile that is a warp source does not warp again; the same-zone warp relatches; no hint,
  lead level 0, lead outside every band, an unknown `row_zone`, and an empty pending list all
  give `None`; a warp into a zone with no map gives `None`.
- Shipped content: from a walkable zone-0 tile beside a tall-grass tile (found by scanning),
  one `Step` onto it with `hint { left: 14624, grace: 0 }` and lead 5 fires at index 0 on that
  tile; with lead 9 it gives `None`.

### `game-core/src/taming/rules_tests.rs` (existing) — i.3 (`_wr261204i_3`) and migration
- New: rate 1000 → `Err`; 1001 and `u16::MAX` → `Err`; 999 → `Ok`; 0 → `Ok`; a rate listed for
  `EncounterKind::None` → `Err`; a kind listed twice → `Err`; a rate > 0 with `entries: vec![]`
  → `Err`; `rates: vec![]` with entries → `Ok`; and through RON: `parse_encounters_parts` on a
  table written `rates: [(kind: Grass, rate: 1000)]` parses, then fails validation. Each refusal
  beside the same table made valid (the control). The shipped registry validates, and zone 0
  lists Grass at exactly 200.
- Migrate `make_table` (line 41) and `rejects_encounter_rate_above_1000` (line 659).

### Migration of existing tests (no assertion weakened or deleted)
Compile errors on the skeleton, by site:
```
game-core/src/content.rs            3343, 5369, 5383, 5392   (also RON text in tests near 2427, 2963, 2972: `encounter_rate: N` → `rates: [(kind: Grass, rate: N)]`)
game-core/src/grass_encounter_tests.rs  23 (import), 47 (make_table), and every resolve_encounter call (386..595); every stepped_onto_grass use
game-core/src/taming/rules.rs       295, 339, 436   (the inline `m8_7c_tests` module)
game-core/src/taming/rules_tests.rs 44, 663
game-core/src/world.rs              2310, 2912, 2922, 2926   (stepped_onto_grass in the inline tests)
game-core/tests/pt_d3_tuning.rs     280, 284   (`table.encounter_rate` → `table.rate_of(EncounterKind::Grass)`)
game-core/tests/solo_complete.rs    54
server-module/src/marshal_tests.rs  384, 566   (+ the assertions at 431, 576 and the comment at 373/412/416)
```
Rules for the migration:
- Mechanical only: the same inputs and the same expected values through the new shapes.
- ONE adjudicated change: tests that pin "a rate of exactly 1000 is valid" (content.rs near
  5359-5395, and any twin) contradict i.3. Rewrite them to the new boundary (999 valid, 1000
  refused) and list them in your report under "Adjudications".
- Tests that used rate 1000 only to force a trigger in `resolve_encounter` stay as they are
  (the struct can hold 1000; only validation refuses it).
- Add to `grass_encounter_tests.rs`: `resolve_encounter(t, Grass, s, l) == resolve_spawn(t, s, l)`
  for every seed when the Grass rate is 1000; `resolve_encounter` is `None` for every seed for a
  kind the table does not list and for `EncounterKind::None`; `encounter_kind_at` is `Grass` on
  `~` and `None` on every other terrain class and off the map; `rate_of`.
- Add to `world.rs` tests: `MAX_INPUTS_IN_FLIGHT` is 2 and `MOVE_QUEUE_CAP` is at least it (bind
  the constants through `std::hint::black_box`).
- Add to `marshal_tests.rs`: a table with no Grass rate writes `encounter_rate: 0`; a row reads
  back as `rates == [Grass: row.encounter_rate]`; every SHIPPED table (`game_core::load_encounters`)
  survives table → row → table unchanged (a kind with no column would fail this).

## Doctrine
- Test behaviour through the public functions. Never read a source file's text, never test a
  checker, never pin prose.
- Exact values (`assert_eq!` on literals), not "is some" / "greater than zero", wherever the
  contract gives a number. The crate's mutation gate allows zero surviving mutants.
- `just lint` runs clippy with `--all-targets --all-features -D warnings`: no `assert!` on a
  bare constant (bind it through `std::hint::black_box`); no unused imports, variables or
  helpers; no `as` casts that clippy's default lints reject. `cargo fmt` will reformat your code.
- Comments state what the test proves, in the present tense. No slice, milestone or criterion
  ids in comments (ids appear only as the trailing token of a test's name), and none of the
  words "no longer", "used to", "the old", "previously", "was".
- A proptest must not write a regression file for a passing run; do not commit any.

## Report (your final message)
1. Files written or edited, with the test names added per criterion.
2. The legacy tests migrated, by file, and anything you could not migrate mechanically.
3. Adjudications (assertions whose expected value you changed, each with the reason).
4. Findings, apart from tests: **defects** you believe the contract or skeleton has, and
   **questions** about the spec. Keep the report under 500 words.
