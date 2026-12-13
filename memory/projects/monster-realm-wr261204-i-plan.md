# wr261204-i — plan (encounter kinds, the cost function and the fold)

Base: `origin/master` @ `554dbbf4`. Worktree `.claude/worktrees/wr261204-i`, branch `slice/wr261204-i`.
Spec: `M-weekly-review-2026-12-04.spec.md` §wr261204-i; design record §2.1, §2.2, §2.3, §2.9, §8.

## 1. What ships

game-core gains the countdown's pure rules. The server keeps today's behaviour (one roll per
encounter step) and reads the rate of the destination tile's kind. No client code changes.

### game-core/src/world.rs
- `pub const MAX_INPUTS_IN_FLIGHT: u8 = 2;` beside `MOVE_QUEUE_CAP`, with
  `const _: () = assert!(MOVE_QUEUE_CAP >= MAX_INPUTS_IN_FLIGHT as usize);`.
- `pub enum EncounterKind { None, Grass }` (`Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize`).
- `TileMap::encounter_kind_at(p) -> EncounterKind`: `Grass` where `is_grass(p)`, else `None`
  (off the map: `None`). One source for "which terrain class is an encounter tile" stays
  `TileKind::is_encounter` (`types.rs`, outside `touches:`), through the existing grass layer.
- `encounter_step_kind(prev, next, map) -> EncounterKind` REPLACES `stepped_onto_grass`:
  `None` when `prev == next`, else `map.encounter_kind_at(next)`. One geometry rule for the tick
  and for the cost.

### game-core/src/taming/types.rs
- `KindRate { kind: EncounterKind, rate: u16 }` (Deserialize).
- `EncounterTable { zone_id, rates: Vec<KindRate>, entries }` (`encounter_rate` is gone);
  `EncounterTable::rate_of(kind) -> u16` (first listed rate of that kind, 0 when not listed).
  Entries stay ONE list per zone (design §2.2 rule 4 reads "some entry of this zone's table").
- `EncounterHint { left: u32, grace: u8 }`, `CostState {}` (empty, `Default`), `Mover { Player, Npc }`,
  `PredictedStop { input_index: usize, zone_id: u32, tile: TilePos }`,
  `EncounterContent<'a> { maps: &'a ZoneTileMaps, tables: &'a [EncounterTable] }` (the fold's
  cross-zone lookup only). Every value type that crosses to wasm later derives serde both ways.

### game-core/src/taming/rules.rs (integer only: no float anywhere)
- `encounter_cost(rate: u16) -> u32` = `C(r)`: 0 for 0; `round(-ln(1 - r/1000) × 2^16)` for
  1..=999; `u32::MAX` for 1000 and above (the limit of the formula; validation refuses such content).
- `draw_budget(u: u32) -> u32` = `round(-ln((u + 1) / 2^32) × 2^16)`: `u` uniform over `u32` maps
  to `(0, 1]`; the largest value is 1,453,635, so nothing saturates.
- Both go through one private `neg_ln_q16(num, den)`: `log2` by 56 squarings of a Q63 mantissa in
  `u128` (the carry bit is read by a shift, no comparison), times `ln 2` in Q64, rounded to Q16.
  Measured against a 60-digit reference: all 999 rates round correctly (nearest tie: rate 71,
  3.4e-4 of a unit away); a long-double scan of all 2^32 `u` found 23 within 3e-9 of a tie
  (nearest 4.6e-11, `u = 156082936`) and all 23 round correctly; the error bound before rounding
  is 2^-39 of a unit. `u + 1` is formed in `u64`.
- `encounter_step_cost(map: &TileMap, table: Option<&EncounterTable>, from, to, warped, mover,
  lead_level: u8, cost_state) -> u32`: 0 unless the mover is a player, `from != to`, not warped,
  the destination kind's rate in the table is above 0, and some entry's band holds `lead_level`;
  else `encounter_cost(rate)`. No table costs 0. The caller resolves the zone (the tick holds its
  zone's cached map and table; the fold looks both up).
- `predicted_stop(row: &CharacterState, row_zone, hint: Option<EncounterHint>, pending: &[MoveInput],
  content, lead_level, cost_state, max_in_flight: u8) -> Option<PredictedStop>`: `None` without a
  hint; else per input, in order: `apply_move` on the current zone's map; a moved step onto a warp
  tile is a warp (cost 0, position and zone become the warp's target, `Idle`); `left -= cost`
  (saturating); `grace -= 1` (saturating); a warp sets `grace = max_in_flight + 1`; fire iff
  `cost > 0 && left == 0 && grace == 0`. Takes the row's whole `CharacterState` (the design's
  `row_pos` alone cannot decide a `Face` or a `Jump`). A warp relatches whether or not it changes
  the zone (a same-zone warp is legal content). The arrival tile is not checked for a second warp
  (the tick does not chain). A zone with no map ends the fold with `None`. The replay goes on past
  a warp, as design §2.9 says: the tick drops what was queued behind a warp, and the answers agree
  because at most M inputs are pending and a grace of M + 1 outlasts them.
- `resolve_encounter(table, kind, seed, player_level)`: the trigger reads `table.rate_of(kind)`.
  `resolve_spawn(table, seed, player_level)`: the same four sub-rolls with no trigger gate (what
  `tactics.rs` built its rate-1000 copy of the table for).

### game-core/src/content.rs — `validate_encounters`
Refuses: a rate of 1000 or more; a rate listed for `EncounterKind::None`; a kind listed twice.
The existing "table has no entries" refusal stays unconditional, so "a kind with rate > 0 and no
entries" is refused by it.

### Content
`000-core.ron`: `encounter_rate: N` becomes `rates: [(kind: Grass, rate: N)]` (zone 0: 200,
zone 1: 150; entries untouched). `CONTENT_VERSION` 29 → 30; `content-hash.json` regenerated.

### server-module (FINAL: no schema change; see plan-delta 1)
- `schema.rs`: `EncounterRow` keeps its shape. `encounter_rate` IS the Grass kind's rate; a later
  kind appends its own `#[default(0)]` scalar column. Comment only: the content is public (compiled
  into game-core, which the client wasm is built from) and the table is private only because
  nothing subscribes it.
- `marshal.rs`: table -> row writes `rate_of(Grass)`; row -> table builds `rates: [Grass: encounter_rate]`.
- `movement.rs`: the trigger asks `encounter_step_kind`, then `resolve_encounter(&table, kind, …)`.
  Same guards, same order, same `ctx.random()` draws.
- `tactics.rs` (widen): `resolve_spawn` in place of the rate-1000 table clone.

### Pins and docs
`evals/client-surface-privacy.eval.mjs`: the `encounter_rate` pin keeps its name (the column did
not move); its annotation is added. DECISIONS "Table privacy…": the `encounter` clause. No bindings
regen and no schema baseline change (the module's schema is byte-for-byte the base's).

## 2. plan-delta (deviations from the spec text, each one line in the PR)

1. **No schema change (the spec asks for a per-kind field on the row).** A rename or retype is
   refused by `evals/battle-schema-snapshot.eval.mjs` layer 2 and DECISIONS "Schema changes are
   additive". The additive form, a tail `Vec` column of per-kind rates, does not compile on
   SpacetimeDB 2.16.1: `#[default(Vec::new())]` fails with E0493, because the macro checks a default
   inside a `const` and a `Vec` has a destructor (`$MEM/gates/wr261204-i.vec-default-e0493.log`).
   So the existing `encounter_rate` column is the Grass kind's rate, the one kind that exists, and
   a later kind appends its own `#[default(0)]` column. No bindings regen, no baseline change, no
   publish rehearsal. A default the operator may overrule (a declared consolidation could reshape
   the row).
2. **Files outside `touches:`** forced by the type change (each widened at the compile error or red
   eval that proves it): `server-module/src/tactics.rs`, `game-core/src/taming/mod.rs`,
   `game-core/benches/hot_paths.rs`, and test files `game-core/tests/{pt_d3_tuning,solo_complete}.rs`.
3. `predicted_stop` takes the row's `CharacterState`, not a bare position.
4. `stepped_onto_grass` is replaced by `encounter_step_kind`.
5. `encounter_step_cost` takes the zone's map and table in place of `(content, zone)`: wr261204-l's
   tick holds exactly those two, and a non-warp step never leaves its zone.

## 3. Expected not to meet / left for later (challenge these)

- Per-kind species pools: not built (entries stay per zone). Filed as a spec question.
- `encounter_step_cost` is not yet called by the server tick (wr261204-l calls it); this slice
  proves it by unit and property tests only.
- No client-wasm export of the new functions (wr261204-m's `touches:` has `client-wasm/src/lib.rs`),
  so no wasm parity case is added here.
- The i.3 clause "a kind with rate > 0 and no entries" is already refused at base; its test is a guard.
- `REVEAL(zone)` / `MAX_COST(zone)` (design §2.7) are wr261204-l's; not added here. Note filed for -l
  (its `touches:` has no game-core rules file).
- A second encounter kind needs one defaulted column and one marshal arm (design §2.1 reads as
  if content alone could add a kind). Filed as a note.

## 3b. Review outcomes folded in (reviewer + red-team + simplify, 2026-12-05)

- Cost signature per-zone (reviewer blocker) -> plan-delta 5. Bundle kept for the fold alone.
- Relatch on every warp; no warp chaining; unknown zone -> `None` (reviewer 4, red-team 4).
- The i.4 reference drains one arriving input per tick, so nothing sits behind a warp; walks run
  past M + 1 inputs to pin the relatch value exactly (reviewer 5, red-team 3).
- Carry by shift, `u64::from(u) + 1` (red-team A, 1). Near-tie `u` literals pin the precision.
- The trigger returns before any `ctx.random()` draw when the step enters no encounter kind (red-team 5).
- (Superseded by plan-delta 1: no `kind_rates` column, so no server test rows change and no
  publish rehearsal is needed.)

## 4. Tests (tester-owned; tags select them for the ledger)

- i.1 `_wr261204i_1`: cost zero cases and `C(r)` literals.
- i.2 `_wr261204i_2`: 100,000 seeded draws at rates 200 and 150, chi-square over 30 bins, mean within 1 %.
- i.3 `_wr261204i_3`: validation refusals.
- i.4 `_wr261204i_4`: `predicted_stop` property test against a one-tick-at-a-time reference, plus pinned cases.
- DoD guard: zone 0 quiet at lead 9 and above on shipped content.
- Server: marshal both ways (`marshal_tests.rs`), every shipped table survives table -> row -> table.
- Legacy tests are migrated to the new shapes by the tester (no assertion weakened).

## 5. Order

skeleton (types, signatures, base behaviour) → widen at the errors → tester round 1 → red proof →
implement → targeted loops → in-diff mutation → lenses → `just ci` → `mr-gates check` → PR.
