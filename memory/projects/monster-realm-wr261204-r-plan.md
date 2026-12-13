# wr261204-r plan — per-kind encounter rates on the row, two more encounter kinds

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-r (operator ruling
monster-realm#946). Base: `origin/master` 98bd43f2. Worktree:
`projects/monster-realm/.claude/worktrees/wr261204-r`, branch `wr261204-r`.

## Measured at the base (plan-time probe, reverted; patches in /tmp/wr261204-r.probe.37E1Ri)

- game-core's rules are already per kind: `EncounterTable.rates: Vec<KindRate>`, `rate_of(kind)`,
  `encounter_step_kind`, `encounter_step_cost`, `resolve_encounter(table, kind, ..)`. The server
  tick (`movement.rs` `roll_encounter_step`) already passes the destination's kind. So
  `movement.rs` does not change.
- `TileKind::ShallowWater` (`w`) BLOCKS (`types.rs` `is_walkable`). Walkable classes: Floor,
  TallGrass, Path, Sand. The spec's premise "both glyphs … are walkable" is false for `w`.
- Floor and Path are the tiles of the e2e anchor routes in zone 1 (`zone_maps/000-core.ron` zone 1
  comment; `client/e2e/shop-npc.spec.ts` route through `=` at x=6; `zone-scope`, `zoneSync`,
  `movement-input`). A rate on either in zone 1 (the only non-frozen zone) starts wild battles
  on those routes.
- Zone 1 already holds reachable sand ((28,6) from floor (27,6)) and shallow water. Zone 0 holds
  no sand.
- A `Vec<u16>` column in place of `encounter_rate` compiles on SpacetimeDB 2.16.1 (E0493 was the
  `#[default]`, which a declared consolidation does not need). `just gen` changes one line of
  `client/src/module_bindings/types.ts`.
- With the change, `node evals/run.mjs` fails exactly one eval: `battle-schema-snapshot`
  (`[drift] table 'encounter' differs`). Six lines in two files outside `touches:` turn it green
  (`$MEM/gates/wr261204-r.blocked-two-files.patch`): `'wr261204-r'` added to
  `DECLARED_CONSOLIDATIONS` in `evals/battle-schema-snapshot.eval.mjs`, and
  `evals/baselines/table-schemas.json` regenerated plus the top-level `consolidation` key.
  `mr-touches` REFUSED both (the eval is a gate file; the baseline is structural while
  wr261204-s / PR #953 is unmerged). Note n1 records it.
- Legacy tests the change breaks: compile — `types.rs:494` (`is_encounter`), `marshal_tests.rs`
  (5 sites), `movement_tests.rs` (3 literals), `tactics_tests.rs` (1 literal); runtime —
  `grass_encounter_tests::encounter_kind_at_is_grass_only_on_tall_grass`,
  `types::tests::every_class_has_its_exact_walkable_and_encounter_flags_wap1_1`.
  `movement_tests.rs` and `tactics_tests.rs` are widened (compile-error proof).

## Decisions (each is a plan-delta line in the PR)

D1. Row shape. `EncounterRow { zone_id, kind_rates: Vec<u16>, entries }`. `kind_rates[i]` is the
    per-mille rate of `EncounterKind::RATED[i]`. Reading one kind's rate from the row is one
    indexed read; the list cannot name a kind twice or name `None`. A later kind is an enum
    variant, its `RATED` entry, its terrain arm and a content line: no column. (The spec's first
    suggestion, a list of `(kind, rate)` pairs, needs a scan and admits duplicates.)
D2. Kinds. `Sand` on `TileKind::Sand`, `Water` on `TileKind::ShallowWater`, as the spec default
    names them. `Sand` reaches players in zone 1 today. `Water` is DORMANT: its tiles block, so
    no step lands on one until shallow water can be entered. The spec's fallback ("another
    walkable non-grass class") has two candidates, Floor and Path, and both sit on e2e-pinned
    routes in zone 1, so the fallback is not taken. Reversible. A follow-up row and a
    non-blocking decision issue put the choice to the operator.
D3. Zone 1 rates: Grass 150 (unchanged), Water 100, Sand 60 (tuning data; tests assert > 0, not
    the numbers). Zone 0's table is untouched. No zone map row changes.
D4. `TileKind::is_encounter` is replaced by `TileKind::encounter_kind(self) -> EncounterKind`
    (one exhaustive match, the class table's encounter column). `TileMap`'s `grass` layer and
    `is_grass` stay tall grass only (the renderer's overlay reads that layer).
D5. `table_from_encounter_row` refuses (`Err`) a list longer than `RATED`; a shorter list leaves
    the later kinds at rate 0; a rate is passed through as stored, as today (native tests seed
    1000 to force a trigger).
D6. No protocol number moves (private table; operator waiver). The wire contract file is not
    edited.

## Contracts

game-core (`world.rs`):

    pub enum EncounterKind { None, Grass, Water, Sand }   // Water, Sand tail-appended
    impl EncounterKind {
        /// Every kind a zone's table can give a rate, in the order a stored rate list holds them.
        pub const RATED: [EncounterKind; 3] = [Grass, Water, Sand];
    }
    impl TileMap { pub fn encounter_kind_at(&self, p: TilePos) -> EncounterKind }  // from terrain; off-map = None

game-core (`types.rs`):

    impl TileKind { pub fn encounter_kind(self) -> EncounterKind }
    // TallGrass => Grass, ShallowWater => Water, Sand => Sand, every other class => None
    // `is_encounter` is removed.

Unchanged signatures used by the tests: `encounter_step_kind(prev, next, &TileMap)`,
`encounter_step_cost(map, table, from, to, warped, mover, lead_level, cost_state)`,
`encounter_cost(rate)`, `EncounterTable::rate_of(kind)`, `resolve_encounter(table, kind, seed, level)`,
`load_encounters()`, `validate_encounters`, `map_for`, `ZoneTileMaps`.

server-module:

    // schema.rs
    #[spacetimedb::table(accessor = encounter)]
    pub struct EncounterRow { #[primary_key] pub zone_id: u32, pub kind_rates: Vec<u16>, pub entries: Vec<EncounterEntryRow> }
    // marshal.rs
    pub(crate) fn encounter_rows_from_table(table: &EncounterTable) -> EncounterRow
        // kind_rates.len() == RATED.len(); kind_rates[i] == table.rate_of(RATED[i])
    pub(crate) fn table_from_encounter_row(row: &EncounterRow) -> Result<EncounterTable, String>
        // Err when kind_rates.len() > RATED.len() (message names the zone); otherwise
        // rates == [KindRate { kind: RATED[i], rate: kind_rates[i] }] for each stored slot

## Steps

1. Tester (opus): gating tests from r.1–r.4 and the legacy adjudications (brief:
   `$MEM/monster-realm-wr261204-r-tester-brief.md`). Orchestrator proves red at the base.
2. Implement: game-core (kinds, class table, comments), content (zone 1 rates, RON header
   comments), `CONTENT_VERSION` 30 -> 31 and `content-hash.json`, schema + marshal, `just gen`,
   the privacy pin (`kind_rates`, its comment), `EncounterRow`/`marshal.rs` comments.
3. Docs: DECISIONS "Schema changes are additive" amended in place (the `encounter` clause goes;
   #946 named as the authority for this consolidation and for the waived protocol raise);
   ARCHITECTURE lines the diff makes false ("grass encounters", "encounter flag", the class
   table sentence); the PR body names the wipe (`docs/runbooks/playtest-ops.md`, "A schema
   consolidation").
4. Lenses: reviewer, /simplify, red-team, reducer-security-auditor, desync-guard, verifier.
5. Gate: `just ci` in the worktree is expected RED at `battle-schema-snapshot` only; the same run
   with the two-file patch applied as an uncommitted probe (then reversed) is the evidence that
   nothing else blocks. Park with the PR open, the two files named.

## Expected not met, or left for later

- r.1 cannot be met in this run: its two files are refused (note n1). Not DEFERred: the criterion
  is the slice's core and nothing else replaces it. The slice parks with the PR open and the
  six-line patch stored for the resume.
- `Water` dormant (D2): follow-up row + decision issue; r.2 and r.4 are tested at the rule and
  the content, which is all a blocked tile allows.
- The marker rule accepts a spent id again: a baseline marked `lpw-32` passes layer 2 today
  (measured: `mergeBaseViolations(prev, {...next, consolidation:'lpw-32'})` is `[]`), because
  master's copy no longer carries it. Apparatus finding: note with a follow-up, not fixed here.
- Doc drift outside the set (`docs/art/style-guide.md` if it states the encounter flag,
  `docs/refactors/tactics-content.md:350`): a note, not a widen.

## Ledger CHECKs

- r.1: one `node` launcher: native tests `_wr261204r_1$` in `monster-realm-module`, then the
  snapshot eval passes, the baseline's marker is `wr261204-r`, the declared list holds it, and
  the same baseline with the marker removed (and with an undeclared one) is refused.
- r.2: `cargo nextest run -p game-core -E 'test(/_wr261204r_2$/)'`.
- r.3: `cargo nextest run -p monster-realm-module --features open_join -E 'test(/_wr261204r_3$/)'`.
- r.4: `cargo nextest run -p game-core -E 'test(/_wr261204r_4$/)'`.

## Plan review (reviewer + red-team, 2026-12-05): no blocker; changes taken

- `EncounterKind` and `RATED` move to `types.rs`, beside the class table that maps to them;
  `world.rs` re-exports the name, so every existing path resolves (reviewer 7).
- `validate_encounters` refuses a listed kind that is not in `RATED` (today: `None`, same message),
  so a kind added without its `RATED` entry cannot ship a rate that the row would drop (reviewer 2,
  red-team 7). Tests pin `RATED` as a literal and check it against an exhaustive variant list
  (reviewer 3, red-team 6, 8).
- The `grass` layer is built from `encounter_kind() == Grass`, not from the class (reviewer nit).
- r.3 is asserted as `rate_of(kind)` for every variant plus each listed pair plus the list length;
  the `rates` vectors are not compared whole (reviewer 4). r.2 repeats the i.1 zero matrix for each
  new kind (reviewer 5). The class-table test pins each class's exact kind (reviewer 6).
- The route-anchor pins (`wap7_3_*`, `wap8_5_*`) also assert `encounter_kind_at == None`
  (red-team 4). r.4 also asserts the rated zone's map carries a tile of the kind, and for Sand a
  reachable one (red-team 9).
- r.1's CHECK asserts the exact marker, no `manual_migration` on `encounter`, and that the
  marker-removed and undeclared-marker baselines are refused (red-team 12: an `lpw-32` marker and
  a `manual_migration` note both pass layer 2 today; the eval cannot enforce "only because").
- Plan-delta wording for D1: the row is read by index; the tick still rebuilds the table per
  encounter step and `rate_of` walks at most three pairs, as before this slice (reviewer 1).
- Doc lines the diff makes false, inside the set: DECISIONS:1244; ARCHITECTURE:350, 372, 429,
  1801; `world.rs` and `types.rs` comments; both RON headers (Water dormant stated). Outside the
  set, filed as a note: `client/src/render/world.ts:103`, `render/map.ts:26`,
  `docs/art/style-guide.md:320-327`, `client/art-src/README.md:63,130`,
  `client/e2e/zoneSync.spec.ts:125,339`, `docs/refactors/tactics-content.md:350`, the e2e
  preconditions that read the grass layer as "no battle here", `game-core/tests/solo_complete.rs:55`.
- Decision issue offers three ways to make a second kind reachable: shallow water enterable, a
  Path/Floor kind with re-routed e2e anchors, a new walkable class with art.
