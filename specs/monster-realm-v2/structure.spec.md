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

### st-55 — client tests: the command kinds and their battle policy have one owner

type: refactor · tier: routine · size: S
touches: client/src/ui/battlePolicy.test.ts, client/src/ui/contextStack.test.ts, client/src/tactics/strings.ts, client/src/tactics/strings.test.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: []

Line 3 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. Every slice that
adds a command moves its counts (safe, refused, total) in both test files. The slice takes the rows and
the title changes of the plan's section "Command kinds and their battle policy", and no other row of
`contextStack.test.ts`: the rows of "Frame ids" are `st-57`'s.

The plan's counts are those of `485e8bca`; each site is found by what it asserts. A count of the same
fact that a later slice added and no row names takes the disposition of the row like it, listed in
the PR.

From `st-54`'s note, two comments name a list of resolver importers that no test holds any more: the
first line of `client/src/tactics/strings.ts` ("PARITY-02 roster") and the first comment of
"BT10-6-SCAN-LIVE" in `client/src/tactics/strings.test.ts` ("PARITY-02's roster is exact"). Both are
corrected: "BT10-6-SCAN-LIVE" itself holds the one importer. The two files change in those comments
only; their mentions of PARITY-02's dynamic-key scan are true and stay.

Pins: a merged slice's ledger may select one of these tests by its title. The slice searches the
ledgers of open slices for a title before it changes one, as the plan's last paragraph says.
Survivors: each row names its own. The fact is protected (gameplay: which commands a battle refuses),
so the tester re-creates the section's two defects on a scratch copy and the PR shows each named
survivor red; someone other than the tester adjudicates.

The slice deletes line 3 of the plan and the section it took, and brings what is left of the plan in
line (its cost table and its last paragraphs name these sites).

- **ST55.1:** WHEN the three test files run (`npx vitest run src/ui/battlePolicy.test.ts
  src/ui/contextStack.test.ts src/tactics/strings.test.ts` in `client/`) IT SHALL pass with every row
  of the plan's section applied.
- **ST55.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client
  recipes of `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes but the one comment in
`tactics/strings.ts`; each deleted assertion has its row and its survivor at the head; the two hand
lists of "CTL6C-3-REFUSAL-TABLE" are unedited; the plan's line 3 is gone.

### st-56 — client tests: the overlay ids have one owner

type: refactor · tier: hard · size: M
touches: client/src/ui/overlayRegistry.test.ts, client/src/ui/overlayA11y.test.ts, client/src/ui/overlayA11yWiring.test.ts, client/src/ui/a11yCopy.test.ts, client/src/ui/announcements.test.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: [st-55]

Line 4 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. A slice that adds
one screen changes the overlay count at about 36 sites in these five files. The roster test (its title
opens "UIF16B.7 OVERLAY_IDS is the exact") becomes the one owner; every other assertion of the fact takes
the disposition its row states. The slice takes the rows and the title changes of "Overlay ids", and the
`ui/a11yCopy.test.ts` row of "The accessible-name keys". After `st-55`, which edits the same plan file.

The rows of "Pins that read source text" and the per-member tables the plan's rule 3 keeps are not
edited. Counts and later-added sites: as `st-55`.

Pins: as `st-55`. Survivors: each row names its own. The fact is protected (accessibility), so the tester
re-creates the defects of both sections on a scratch copy and the PR shows each named survivor red;
someone other than the tester adjudicates.

The slice deletes line 4 of the plan and the rows it took, and brings what is left of the plan in line.

- **ST56.1:** WHEN the five files run (`npx vitest run src/ui/overlayRegistry.test.ts
  src/ui/overlayA11y.test.ts src/ui/overlayA11yWiring.test.ts src/ui/a11yCopy.test.ts
  src/ui/announcements.test.ts` in `client/`) IT SHALL pass with every row of the plan for them applied.
- **ST56.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client
  recipes of `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; each deleted
assertion has its row and its survivor at the head; no assertion or title in the five files states the
number of overlays; the tier lists are unedited; the plan's line 4 is gone.

### st-57 — client tests: the frame ids have one owner

type: refactor · tier: hard · size: M
touches: client/src/ui/contextStack.test.ts, client/src/ui/screens/index.test.ts, client/src/input/router.test.ts, docs/refactors/test-pins.md, ARCHITECTURE.md
after: [st-55, st-56]

Line 5 of `docs/refactors/test-pins.md`: tests only, and the tester makes the edit. The frame ids are the
overlay ids plus the Social frame, and three files write them out again or count them. The test whose
title opens "CTL2-1-POLICY: SCREEN_POLICY is total over the frame ids" becomes the owner; `PLAYER_IDS` and
the router's `PLAYER_FRAMES` derive; the slice takes every row of "Frame ids" and its title changes, and
the paragraph below that table (`FRAME_IDS` reads `SOCIAL_FRAME`). After `st-55`, which edits
`contextStack.test.ts`, and `st-56`, which gives the overlay ids the owner these rows name as a survivor.
The accelerator rows of `router.test.ts` belong to line 7 of the plan and stay.

The hand-written tables stay hand-written (the plan's rule 3): the kind of each player frame, the
safe and unsafe lists, the battle rule and the reconnect tables. Counts and later-added sites: as `st-55`.

Pins: as `st-55`. Survivors: each row names its own. The fact is protected (gameplay and accessibility),
so the tester re-creates the section's defects on a scratch copy and the PR shows each named survivor
red; someone other than the tester adjudicates.

The slice deletes line 5 of the plan and the section it took, and brings what is left of the plan in
line.

- **ST57.1:** WHEN the three files run (`npx vitest run src/ui/contextStack.test.ts
  src/ui/screens/index.test.ts src/input/router.test.ts` in `client/`) IT SHALL pass with every row of
  the plan's section applied.
- **ST57.2:** WHEN the client is type-checked and linted and its whole unit suite runs (the client
  recipes of `just ci`) IT SHALL pass with no other test file edited.

Confirmed in the diff at merge, not by a criterion: no production file changes; each deleted
assertion has its row and its survivor at the head; no value in a hand-written table changes; the
plan's line 5 is gone.
