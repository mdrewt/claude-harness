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
  nothing first), then `test-pins.md`. Three plans listing extractions asks no further ranking
  question while this order holds.

## Slices

### st-51 — game-core: the 1v1 swap, recruit and enemy-turn resolvers and their AI go

type: refactor · tier: hard · size: M
touches: game-core/src/combat/resolve.rs, game-core/src/combat/ai.rs, game-core/src/combat/mod.rs, game-core/src/lib.rs, game-core/src/combat/ability.rs, game-core/src/combat/ability_tests.rs, game-core/src/content.rs, game-core/src/taming/rules_tests.rs, game-core/src/combat/battle_core_tests.rs, game-core/src/combat/weather_tests.rs, game-core/src/combat/status_tests.rs, game-core/src/monster/battle_redteam_tests.rs, docs/refactors/combat-carried-rules.md
after: [st-50, wr261204-z]

Line 3 of `docs/refactors/combat-carried-rules.md`: `resolve_player_swap`,
`resolve_recruit_failure` and `resolve_enemy_turn` leave `combat/resolve.rs` with their 15 inline
tests, `combat/ai.rs` (`pick_best_skill`) is deleted with its 9, and the 6 tests of line 3 in the four test files go
with the function each drives. Whole items with whole tests: no product code that stays changes.
After `wr261204-z` because both edit `game-core/src/lib.rs`.

What each line of the plan carries: the private helpers and imports the deletions leave unused; the
`mod ai` declaration and the names in the two `pub use` lists (`combat/mod.rs`, `lib.rs`); and the
comments that name a removed function (`combat/mod.rs`, `combat/ability.rs`, `combat/ability_tests.rs`,
`game-core/src/content.rs`, `taming/rules_tests.rs`).

One more test goes, from `st-50`'s note:
`r08_heal_party_blocked_during_ongoing_battle_but_not_after_flee` (`combat/battle_core_tests.rs`)
asserts only that `BattleOutcome::Fled` is not `Ongoing`, which
`battle_outcome_fled_is_not_ongoing` in the same file asserts too and which stays. What its name
says, `heal_party` refused while a battle is ongoing, is executed by `server-module/src/battle_tests.rs`
`bn_side_b_of_an_ongoing_pvp_battle_is_blocked_everywhere`. The plan's "Stays" list for the file loses
the name and its counts follow.

Pins: entry 2 of `.cargo/mutants.toml` is pinned to `ability.rs:170:60`, so the comment edit in
`ability.rs` keeps the file's line count above that line. The files under `docs/debloat/` and
`.claude/hooks/quiet/fixtures/` that list the removed tests are recorded output and stay.
Survivors: the plan's section "The tests" names them; whoever merges confirms each.

The slice deletes line 3 of the plan and the rows that carry its number, and corrects the `combat`
row of `ARCHITECTURE.md` if it names a removed item. Its touches are read again against
`origin/master` before the launch, since `wr261204-z` lands first.

- **ST51.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with only
  the tests the plan lists under line 3 and the one `r08_` test above removed, and every other
  assertion unedited.
- **ST51.2:** WHEN the workspace is linted and its Rust suite and wasm build run (`just lint`,
  `just test`, `just wasm`) IT SHALL pass with none of the four functions defined.

Confirmed in the diff at merge, not by a criterion: the four functions and `combat/ai.rs` are gone,
no body of a function that stays changes, and the plan's line 3 is gone.

### st-52 — game-core: the four tactics tests hold their expected values as literals

type: refactor · tier: routine · size: S
touches: game-core/src/tactics/resolve_tests.rs, game-core/src/tactics/queue_tests.rs, game-core/src/tactics/upkeep_tests.rs, docs/refactors/combat-carried-rules.md, docs/refactors/tactics-content.md, ARCHITECTURE.md
after: []

Line 1 of `docs/refactors/combat-carried-rules.md`: a test change, made by the tester, that removes
nothing. Four tactics tests take their expected value from a 1v1 function that lines 4 and 5 delete.
Each gains the literal the plan's section "What the four tactics tests compare against" states, beside
the 1v1 comparison it keeps, so one commit proves the two equal:

- `the_status_gate_agrees_with_the_carried_resolver_bt2_5` compares the tactics result with its own
  `want` column as well as with `carried`.
- `an_applied_status_is_the_carried_m14_status_bt2_5` gains the five-row table of kind and status.
- `status_blocks_turn_matches_the_carried_pre_turn_rule_bt3_5` gains the count of blocking rolls per
  status, a count and not a restated comparison.
- `status_tick_damage_is_the_carried_dot_for_every_max_hp_bt2_7` gains the Poison and Burn amounts at
  the 13 listed `max_hp` values, the two sums, and `None` for the other three statuses.

A literal that disagrees with the 1v1 function is a finding: the slice parks with it and never
changes the number to fit.

Pins: none reads these tests as text. The names stay.

The slice deletes line 1 of the plan with the HTML comment that splits the list, and takes "1" out of
its **Order** paragraph; "What the four tactics tests compare against" stays for lines 4 and 5, reworded
where it says line 1 is still to come. From `st-50`'s note, `docs/refactors/tactics-content.md` says "lines
3 to 8" of this plan where line 8 is gone: it says "lines 3 to 7".

- **ST52.1:** WHEN the game-core suite runs (`cargo nextest run -p game-core`) IT SHALL pass with the
  same test names as at the slice's base.
- **ST52.2:** WHEN `just lint` runs IT SHALL pass with no `allow` attribute added.

Confirmed in the diff at merge, not by a criterion: no assertion is removed or edited, only added;
no production file changes; the PR lists every `cargo mutants` mutant of `status_of`
(`tactics/resolve.rs`), `status_blocks_turn` (`tactics/queue.rs`) and `status_tick_damage`
(`tactics/upkeep.rs`) as caught by the changed test with its 1v1 comparison switched off for that
run; the plan's line 1 is gone.

### st-53 — client tests: the catalog's keys have one owner

type: refactor · tier: routine · size: S
touches: client/src/ui/i18n/catalog.test.ts, client/src/ui/i18n/resolver.test.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: []

Line 1 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. A slice that
adds one string changes the catalog's key count at a dozen sites of `catalog.test.ts`, beside the roster
that already fixes it. The roster test (its title opens "m24s3/21r-b/21r-b2 CAT-01") becomes the one owner; every other
assertion of the fact takes the disposition its row states. The slice takes the rows of these two files
in "Catalog keys", "The accessible-name keys", "Help entries" and "Pins that read source text", and
the title changes of those sections' owners and of the locale registry's owner.

The plan's counts are those of `485e8bca` (543 keys); at `21dca6dd` the sites say 587. The
dispositions hold, the numbers do not: each site is found by what it asserts. A count of the same
fact that a later slice added and no row names takes the disposition of the row like it, listed in
the PR.

Pins: a merged slice's ledger may select one of these tests by its title. The slice searches the
ledgers of open slices for a title before it changes one, as the plan's last paragraph says.
Survivors: each row names its own. For the deleted assertions of protected behaviour (accessibility,
i18n parity) the tester re-creates the section's defect on a scratch copy and the PR shows the named
survivor red; someone other than the tester adjudicates.

The slice deletes line 1 of the plan and the rows it took, and brings what is left of the plan in line.

- **ST53.1:** WHEN the two files run (`npx vitest run src/ui/i18n/catalog.test.ts
  src/ui/i18n/resolver.test.ts` in `client/`) IT SHALL pass with every row of the plan for them applied.
- **ST53.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client
  recipes of `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; each deleted
assertion has its row and its survivor at the head; no assertion or title in the two files states the
catalog's total; the plan's line 1 is gone.

### st-54 — client tests: the catalog scan drops its hand lists, and the locale registry has one owner

type: refactor · tier: routine · size: S
touches: client/src/ui/i18n/catalogParity.test.ts, client/src/ui/i18n/catalogShape.test.ts, docs/refactors/client-shell.md, docs/refactors/test-pins.md, ARCHITECTURE.md
after: [st-53]

Line 2 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. Every slice that
moves a string's caller edits the lists in `catalogParity.test.ts` that restate what its own scan
measured. The slice takes the rows of these two files in "Pins that read source text", "The
accessible-name keys" and "The locale registry". After `st-53`, which edits the same plan file and
gives the locale registry's owner its title.

One list is replaced before it goes. The list of the files that import the resolver is the only check
that the walk reaches every directory, so the test whose title opens "m24s7 PARITY-02: fixtures" first gains
a fixture tree with a file two directories down, run through the same walk, and is watched red on a
walk that does not descend.

`docs/refactors/client-shell.md`, "Tests and docs that follow the code": the slice rewrites the rows that
edit these lists, since nothing follows the code there once they are gone.

Pins and survivors: as `st-53`; the defect for the key lists is a scan that resolves no aliased import.

The slice deletes line 2 of the plan and the rows it took.

- **ST54.1:** WHEN the two files run (`npx vitest run src/ui/i18n/catalogParity.test.ts
  src/ui/i18n/catalogShape.test.ts` in `client/`) IT SHALL pass, and the fixture tree's nested file is
  found by the walk the scan uses.
- **ST54.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client
  recipes of `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; the scans for
dynamic, undefined and dead keys and the parse of the unions are as at the base; each deleted
assertion has its row and its survivor at the head; the plan's line 2 is gone.
