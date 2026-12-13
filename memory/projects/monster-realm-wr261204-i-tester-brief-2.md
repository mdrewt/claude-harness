# wr261204-i — tester brief, round 2 (after the review lenses)

You own the tests of slice wr261204-i of Monster Realm v2. Round 1's tests are in the worktree and
pass on the implementation. This round closes the gaps four review lenses found. You never edit
production code: in a file that holds both, you edit only inside its `#[cfg(test)]` module. You
have no shell; the orchestrator compiles, runs and reports back.

Worktree (all paths relative to it):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-i`

Round 1's brief, for the contracts and the doctrine (both still hold except as changed below):
`/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-wr261204-i-tester-brief.md`

## What changed in production since round 1 (read the code: `game-core/src/taming/rules.rs`, `taming/types.rs`, `world.rs`, `content.rs`)

- `encounter_step_cost` asks `encounter_step_kind(from, to, map)` and costs 0 when the mover is not
  a player, the step warped, or the kind is `EncounterKind::None`. A step onto a `None` tile costs 0
  even when the table lists a rate for the `None` kind (content validation refuses such a table,
  but the struct can hold it).
- `EncounterEntry::holds(level: u8) -> bool`: whether `level` is in the entry's band, both ends
  included. `roll_encounter` and `encounter_step_cost` both use it.
- `predicted_stop`: a warp sets `grace = max_in_flight.saturating_add(1)` (a `u8`: 255 stays 255).
  The fold does not set the action after a warp (nothing reads it).
- `EncounterTable` and `KindRate` carry `#[serde(deny_unknown_fields)]`: a RON key the struct does
  not have is a parse error (for example a stale `encounter_rate: 200` beside `rates: [...]`).
- Derives trimmed: `EncounterKind` is `Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord,
  Deserialize`; `Mover` has no serde; `KindRate` has no `Serialize`.

## Work list

### A. `game-core/src/taming/rules_countdown_tests.rs` — add

1. `..._wr261204i_4`: **the relatch saturates at `max_in_flight = 255`.** One step onto a warp
   tile, then a long run of steps in the destination zone that alternate between two adjacent
   grass tiles (or any walk whose every step is a costed step), with a hint whose `left` is small
   enough to be 0 well before the grace is spent, lead in band, `max_in_flight = 255`. The warp is
   input `w`; it sets `grace` to 255; each later input takes 1; so the fire is on input `w + 255`
   exactly (the 255th input after the warp), provided that input is a costed step. Assert the exact
   `Some(PredictedStop { input_index: w + 255, .. })` and, beside it, that the same walk cut one
   input short gives `None`. Build the walk with a loop; make sure every step after the warp really
   moves onto grass (assert that precondition through `apply_move`/`is_grass` in the test, so a
   fixture change cannot make the test vacuous).
2. `..._wr261204i_1`: **a rate listed for the `None` kind charges nothing.** A table
   `rates: [Grass: 200, None: 200]` with an in-band entry: a player's moved, unwarped step from
   floor onto FLOOR costs exactly 0; the control beside it, the same table and a step onto grass,
   costs exactly 14624. And `..._wr261204i_4`: with that table, a walk over floor tiles only, hint
   `{ left: 0, grace: 0 }`, gives `None`, while the same hint with a first step onto grass fires at
   index 0.
3. `..._wr261204i_4`: **after a warp the cost is the destination zone's.** A pinned case: a walk
   that warps from the rate-200 zone into the rate-150 zone and then takes costed steps there, with
   `left` chosen so that the fire index differs between "each step costs 10651" (right) and "each
   step costs 14624" (the starting zone's table). Assert the exact stop. (Today only the property
   test catches a fold that keeps the starting zone's table.)

### B. `game-core/src/taming/rules_tests.rs`

4. Add (no criterion suffix): **an unknown key is a load error.** Through
   `parse_encounters_parts`: a table written with both `encounter_rate: 200` and
   `rates: [(kind: Grass, rate: 200)]` is `Err`; a rate written `(kind: Grass, rate: 200, extra: 1)`
   is `Err`; the same text without the extra key parses (`Ok`, and `rate_of(Grass) == 200`).
5. Add (no suffix): **`EncounterEntry::holds`** on a band 3..=8: `holds(3)`, `holds(8)`,
   `holds(5)` are true; `holds(2)`, `holds(9)`, `holds(0)`, `holds(u8::MAX)` are false; a
   one-level band 4..=4 holds 4 only.
6. Delete three tests as REDUNDANT (the legitimate-deletion rule in
   `/home/mdrewt/.claude/harness/standards/testing-tdd.md`; name each with its survivor in your
   report so the verifier can adjudicate):
   - `shipped_encounters_validate_and_zone_0_grass_is_200_wr261204i_3` — survivors:
     `validate_encounters_passes_for_embedded` (the shipped registry validates) and
     `zone_0_goes_quiet_at_lead_9_and_above_wr261204i_1` (a zone-0 grass step costs exactly 14624,
     which only rate 200 gives).
   - `ron_rate_of_1000_parses_then_fails_validation_wr261204i_3` — survivors:
     `a_rate_of_1000_is_refused_wr261204i_3` (the bound) and item 4 above (the RON shape).
   - `rates_above_1000_are_refused_wr261204i_3` — survivors: `rejects_encounter_rate_above_1000`
     (1001) and `a_rate_of_1000_is_refused_wr261204i_3`. Before deleting it, move its
     `u16::MAX` assertion into `a_rate_of_1000_is_refused_wr261204i_3`.
   Check each survivor exists with that name and really asserts what is claimed; if one does not,
   keep the test and say so.
   KEEP `a_positive_rate_with_no_entries_is_refused_wr261204i_3` (it is the criterion's second
   clause under its own tag).

### C. `game-core/src/grass_encounter_tests.rs`

7. The function `stepped_onto_grass` is gone; the tests call `encounter_step_kind`. Rename the six
   tests `stepped_onto_grass_*` to `encounter_step_kind_*` (keep the rest of each name; where the
   name ends `_is_true`, use `_is_grass`), and fix the two comments that still name the removed
   function (the header near line 10 and the section title near line 279). No assertion changes.
8. Delete `resolve_encounter_reads_the_rate_of_the_asked_kind` as REDUNDANT — survivors:
   `resolve_encounter_unlisted_or_none_kind_is_none` and
   `rate_of_reads_the_listed_kind_and_zero_otherwise`. (It also pins that a rate listed for `None`
   triggers, a table validation refuses.) Same check as item 6.

### D. `game-core/src/world.rs` (inside `#[cfg(test)]` only)

9. `max_inputs_in_flight_is_2_and_fits_the_queue`: the queue-cap comparison repeats a
   compile-time `const` assertion in the same file, which cannot fail at run time. Reduce the test
   to the value pin and rename it `max_inputs_in_flight_is_2`. Keep clippy quiet (an `assert_eq!`
   of a constant against a literal is accepted; the neighbouring test does `assert_eq!(STEP_MS, 200)`).

### E. `server-module/src/marshal_tests.rs`

10. `every_shipped_encounter_table_round_trips_through_its_row` compares whole tables, so a valid
    shipped table with `rates: []` (it reads back as `[Grass: 0]`) would turn it red for no
    defect. Compare meaning instead: `zone_id` and `entries` equal, and for EVERY rate the shipped
    table lists, the table read back gives the same `rate_of(kind)`; and `rate_of(Grass)` equal
    both ways. A shipped kind with no column must still fail it (its rate reads back 0), so also
    assert the shipped registry lists at least one rate above 0 (otherwise the loop is vacuous).

## Doctrine reminders (unchanged)

- Exact values, public functions only, no source-text reads, no prose pins.
- Comments say what the test proves, present tense; no slice or criterion ids in comments (ids
  only as a test name's trailing token); none of "no longer", "used to", "the old", "previously", "was".
- `just lint` is clippy `--all-targets --all-features -D warnings`: no unused imports or helpers
  after your deletions (remove an import or helper a deleted test alone used).
- `cargo fmt` will reformat; a proptest writes no regression file for a passing run.

## Report (final message, under 400 words)

1. Tests added, per file, with names. 2. Tests deleted, each with reason and the survivor you
verified. 3. Renames. 4. Anything you could not do as asked and why. 5. Defects or questions.
