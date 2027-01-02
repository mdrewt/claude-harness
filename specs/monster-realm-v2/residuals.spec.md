# Residuals — open follow-ups only

Open residuals only — a closed item's section is deleted; git history is the record;
categories/severity per standards/testing-tdd.md protected categories. When this file and the
append-only registry (mr-residuals.jsonl) disagree on category/severity, THIS file is the triage
record and wins.

New sections are written by `mr-gates residuals promote` from a DEFER that carried a
`[category/SEVERITY]` tag, and removed by `mr-gates residuals close` (or `residuals sweep
--apply`). Sections whose status says "carried by triage" descend from rb-* slices, so `promote`
refuses them by design (no follow-up chains): schedule them by HAND — fold into a milestone spec
or add a roadmap slice — and delete the section in that same doc-only PR. Every section carries
`EARS:` and `touches:` lines so a scheduled slice seeds a real acceptance ledger. Findings about
the checking apparatus are never tracked here.

<!-- PROMOTED SECTIONS APPEND BELOW THIS LINE -->

### rb-192 — Content validation refuses an NPC outside its wander disc and a Heal(_) NPC more than one  (from ts-6b-2 NOTE0BB6A2, deferred 2026-11-13)
`touches: game-core/src/content.rs, game-core/src/world.rs, game-core/src/lib.rs, game-core/src/load_test_zones_tests.rs, server-module/src/content.rs, server-module/src/content_tests.rs, ARCHITECTURE.md`
`after:` — · source: ts-6b-2 · residual: R-ts-6b-2-NOTE0BB6A2
`category: content · severity: LOW`

type: feature · tier: routine · size: M
closes: R-ts-6b-2-NOTE0BB6A2, R-eo-4-NOTECD94AD, R-wr261204-k-NOTEF7B0A6, R-wr261204-u-NOTE60C430, R-ts-6b-3-NOTE772D93,
R-st-77-NOTEEA18D2
Evidence: `memory/projects/residual-reviews/rv-20270102t0432z.md` ("Next cluster candidate: content checks"); every row was
read again at game `2da1970e`, and lines are at that commit.

**What is at stake.** `sync_content_inner` (`server-module/src/content.rs:27`) checks all content before it writes any.
It reads no placement: an NPC or a heal location on a wall, off the map or in a walled-off corner loads, and the player
finds an NPC nobody can reach or a healer that refuses. A reward above a cap never fits, so the server refuses the talk
or the quest's last step every time (`server-module/src/npc.rs:177`), and a misspelt optional species field is ignored.
The shipped content has none of these faults, so nothing changes for a player today; the next content edit, or a
modder's, gets an error that names the row.

**Design notes**
- The placement checks are one new pure function in `game-core/src/content.rs` over the NPCs, the heal locations and the
  zone maps, called in the server's validate phase after `validate_zone_maps`, `validate_npc_content` and
  `validate_npc_interactions`. Do not add a parameter to those: about forty test calls pass no maps.
- Every error names the `npc_id` or the `location_id`, and the tile.
- Reuse what is there: `map_for`, `TileMap::is_walkable`, `TileMap::terrain_at`, `spawn()`, `manhattan_distance`,
  `MAX_ITEM_STACK`, `MAX_BALANCE`. `npc/rules.rs` has a private `is_shallow_water`; share it, do not copy it.
- Reachable means: from `spawn()` in zone 0, by steps onto walkable tiles and by warps. A breadth-first walk over one zone
  exists as a test helper (`reachable_from_spawn`, `game-core/src/world.rs:2659`); the product function follows warps too.
  Stepping onto a warp's source moves the player away, so the walk continues from its target, not past its source.
  An NPC's own tile does not block the walk.
- A load-test zone has no warp, and no NPC or heal location either, so the checks ask nothing of it. A zone that no warp
  reaches is not a fault by itself.
- No content file changes and `CONTENT_VERSION` stays. If a shipped row fails a check, the check or the reading is wrong:
  stop and say so in the PR.
- Not here: R-wr261204-u-NOTE1D701F (four comment lines in content files). Correcting them changes the content hash, so it
  waits for the next content-version bump.

- **rb-192.1:** (R-eo-4-NOTECD94AD, R-wr261204-k-NOTEF7B0A6) WHEN an NPC's spawn tile, an NPC's home tile or a heal
  location's tile is outside its zone's map or not walkable, or its zone has no map, THE SYSTEM SHALL refuse the content.

- **rb-192.2:** (R-eo-4-NOTECD94AD) WHEN no walkable tile beside an NPC's home or beside a heal location's tile can be
  reached from the player's spawn by steps and warps, THE SYSTEM SHALL refuse the content.

- **rb-192.3:** (R-wr261204-u-NOTE60C430) WHEN an NPC's spawn or home tile is shallow water, THE SYSTEM SHALL refuse the
  content. A heal location on shallow water is not refused by this rule.

- **rb-192.4:** (R-ts-6b-2-NOTE0BB6A2) WHEN an NPC's spawn is further from its home than its `wander_radius` (Manhattan),
  THE SYSTEM SHALL refuse the content. WHEN an NPC with `interaction: Heal(id)` is in another zone than that heal location,
  or its distance from home to the heal tile plus its `wander_radius` is more than 1, THE SYSTEM SHALL refuse it: a player
  beside the NPC must be within `TALK_RANGE` (2) of the heal tile, which is what the heal reducer measures from.

- **rb-192.5:** (R-ts-6b-3-NOTE772D93) WHEN a quest's reward gives more than `MAX_ITEM_STACK` of one item, counted over all
  its entries for that item, or more than `MAX_BALANCE` currency, THE SYSTEM SHALL refuse the content. The same item limit
  holds for the `GrantItem` effects of one node's `auto_effects` and of one choice's `effects`, each list counted whole, as
  `apply_effects_to_db` counts it. Exactly the cap is accepted.

- **rb-192.6:** (R-st-77-NOTEEA18D2) WHEN a species row holds a key that `Species` does not know, THE SYSTEM SHALL refuse to
  load it, with an error that names the key.

- **rb-192.7:** THE SYSTEM SHALL accept the shipped content, and the content of the `load_test_zones` build, under every
  check above, and the server's content sync SHALL run the placement checks before it writes a row.

Documents, in the same PR: the doc comments that list the checks of each validator, and `ARCHITECTURE.md` only where it
lists what content validation refuses.

Tests: ordinary unit tests beside the validators in `game-core/src/content.rs`, one refused and one accepted case at each
boundary, on small maps built in the test; the load-test build's case goes in `game-core/src/load_test_zones_tests.rs`.
`game-core/tests/interact_reachability.rs` stays as it is.
Lenses: `reviewer`.
