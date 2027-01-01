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

### rb-186 — the tests hold what a tap, a button and a status do in the tactical battle (rv-20270101t0336z cluster 1; from st-60 NOTE05D2F2)
`touches: client/src/tactics/tacticsBattle.test.ts, client/src/ui/contextStack.test.ts, client/src/ui/screens/monstersScreen.test.ts, client/src/ui/screens/socialScreen.test.ts, client/src/ui/screens/optionsScreen.test.ts, game-core/src/tactics/outcome_tests.rs, game-core/src/tactics/resolve_tests.rs`
`after:` — · source: st-60 · residual: R-st-60-NOTE05D2F2
`category: gameplay · severity: MED`

type: feature · tier: routine · size: M
closes: R-st-60-NOTE05D2F2, R-st-62-NOTEC1235F, R-st-52-NOTE879FFC, R-st-57-NOTE3CD8B3

**What is at stake.** The battle behaves well today, and a change could break it with every unit test
green. For this review the code was broken on a scratch copy in the ways below, and nothing failed:

- a tap on a recruit target does nothing;
- a disabled menu row acts;
- A at rest opens the menu for a unit that is not the player's;
- Submit sends nothing;
- an aim stays on a target that has gone;
- an input that fails half way leaves the battle screen half changed;
- a hit applies a status its target already has;
- a player battle both sides lose to poison in one round is judged on 0 HP against 0 HP.

**Design notes**
- It is tests only. If a test shows a real fault, the fix needs a widen.
- The full list of breaks is findings 3 to 9 of section 9, and Appendix A, of
  `docs/refactors/client-screens.md` as it stood before `726e1108` deleted it
  (`git show 726e1108^:docs/refactors/client-screens.md`). Leave out the breaks it marks as reached by no
  input. The list predates rb-184, so try each break again first.
- The breaks of the Monsters, Social and Options screens (C1.3) come from that list and were not tried in this
  review. Its controls screen is `optionsScreen.ts` now.
- The double knock-out test at `game-core/src/tactics/outcome_tests.rs:354` is the model for C1.5.
- st-77 touches none of these files. It does touch `wasm.test.ts`, `queueStrip.test.ts` and
  `provisionalBoard.test.ts` beside the first.
- R-st-63-NOTE90B5E0 is left out: no battle uses those rules, and st-77 touches `weather_tests.rs`.

EARS:

- **C1.1** (R-st-60-NOTE05D2F2) WHEN the player taps a skill's aim tile, a recruit target, another of their
  units, or an empty tile with the menu open, or presses A on a disabled row, on Submit, or at rest over a
  unit that is not theirs, THE SYSTEM SHALL do what it does today, and a test SHALL fail when that outcome is
  removed.
- **C1.2** (R-st-60-NOTE05D2F2) WHEN a new battle row removes the aimed skill, the recruit target or the bait,
  shortens the open menu or replaces the selected unit, and WHEN an input or a render throws part way, THE
  SYSTEM SHALL leave the mode, cursor, selection and drafts as it does today, and a test SHALL fail for each
  write or restore removed whose loss an input or a render can show.
- **C1.3** (R-st-60-NOTE05D2F2) WHEN a held Start, Select or B, or a button a phase has no use for, reaches the
  Monsters, Social or Options screen, THE SYSTEM SHALL answer as it does today, and a test SHALL fail when
  that arm answers otherwise.
- **C1.4** (R-st-57-NOTE3CD8B3) WHILE the Social frame is open, THE SYSTEM SHALL refuse a deferred shop opening.
- **C1.5** (R-st-62-NOTEC1235F) WHEN status damage wipes out both sides of a player battle in one upkeep, THE
  SYSTEM SHALL judge the winner on the HP from before the damage.
- **C1.6** (R-st-52-NOTE879FFC) WHEN a skill hits a target that already has the status it applies, THE SYSTEM
  SHALL report no new status and leave the one it has as it was, the turns left of Sleep included.

Tests: unit tests in the files above, each seen red once with its own break, and the breaks listed in the
pull request. Lenses: `reviewer`, `red-team` (its own breaks, not these).

### rb-187 — five browser tests stop failing on a slow runner (rv-20270101t0336z cluster 2; from wr261225-b NPA9SETUPS)
`touches: client/e2e/remote-walk.spec.ts, client/e2e/heldStream.ts, client/src/e2eHeldStream.test.ts, client/e2e/remote-door.spec.ts, client/e2e/movement-input.spec.ts, client/e2e/ownRowTrail.ts, client/src/e2eOwnRowTrail.test.ts, client/e2e/recruit.spec.ts, client/e2e/my-battle-privacy.spec.ts, client/e2e/trade-interlock.spec.ts, docs/e2e-flakes.md`
`after:` — · source: wr261225-b · residual: R-wr261225-b-NPA9SETUPS
`category: loop-ops · severity: MED`

type: feature · tier: routine · size: M
closes: R-wr261225-b-NPA9SETUPS, R-ci-fix-20261226T2204-NPA9FIRSTSTEP, R-wr261204-y12-ci-flake, R-sws-9-NOTEF823BF, R-ci-flake-recruit-R1-no-wild-battle, R-ci-fix-20261212T1111-X6, R-ci-flake-movement-input-G-recorder-missed-row

**What is at stake.** Each of these has turned a pull request or master red with no fault in the game. Two did
since 2026-12-28: the recruit hunt (run 52210987842) and the movement recorder (run 52789220915).

**What was measured for this review**
- **np-a.9, 25 CI runs from 2026-12-29 to 2027-01-01.** They held 31 walks, because four runs had to repeat
  one, two of them twice. A third late walk would have failed those two. Of 155 held steps the middle one
  arrived 156 ms after its tick and the earliest 92 ms; 18 arrived at 200 ms or later, which is late. The
  wait of 80 ms before a step is let go (`client/e2e/remote-walk.spec.ts:161`) was chosen on an idle machine, where
  the middle arrival was 107 ms.
- **A late walk is not chance.** In all six walks that had to be repeated the step onto tile 4 was
  late, so raising the number of tries helps less than it seems.
- **A wait of 55 ms fits the record.** With every step 25 ms earlier, 3 of the 155 would be late, and the earliest
  would arrive at 67 ms.
- **The door stand, 16 CI runs.** The watcher's stand was 83 to 150 ms and the walker's own 83 to 150 ms, with at most
  50 ms between them in one run. The limit on the watcher's is 200 ms, and a runner has measured exactly 200 twice.
  Before the change the test guards, the watcher's stand was 266 to 283 ms (`docs/remote-timeline.md:3160-3164`).
- **The recruit hunt** allows 80 steps, which misses about once in 7,500 hunts
  (`client/e2e/recruit.spec.ts:126-129`). Five other specs allow 120, which misses about once in 650,000.

**Design notes**
- **The wait.** The comment above it (`client/e2e/remote-walk.spec.ts:151-156`) gives a rule with two halves: the wait
  plus the median idle arrival is at most 100 ms, and the wait plus the least (11 ms) is at least 65 ms. 55 ms is the
  smallest multiple of 5 that keeps the second half, which guards the 50 ms floor. So the rule becomes "the smallest"
  and the first half goes. Do not go below 55.
- **The first step.** A test holds that it is left out of the list (`client/src/e2eHeldStream.test.ts:142`), because its
  lateness cannot be measured. Keep it. A late first step shows in the rows instead: the tile next to the start
  tile is first drawn Idle and never Walking.
- **The door.** The test also holds the watcher's stand to under 120 ms more than the walker's own
  (`client/e2e/remote-door.spec.ts:613-617`). That check stays as it is. Only the 200 becomes 240.
- **The recorder.** Its rule that a tile never arrives without its ack must not get weaker.
- **The odds of a hunt.** The figures above leave out the grace: no battle starts on the next three accepted inputs after the
  countdown meets a new character, zone or lead level (`docs/DECISIONS.md`, "A wild encounter is a countdown the
  server spends, not a roll per step"). With up to three grass entries lost to it, 80 steps miss about once in 3,900 hunts and
  120 about once in 330,000. Write the comment beside each count from the countdown, as
  `client/e2e/whiteout-zone.spec.ts` does, and not as a roll per step.
- **The hunts.** `trade-interlock.spec.ts` gives its whole test 240 s (`client/e2e/trade-interlock.spec.ts:430`) and
  `my-battle-privacy.spec.ts` works out a budget from 80 steps (`client/e2e/my-battle-privacy.spec.ts:309`). Both
  change with the count.
- **The flake register** holds only flakes that are not fixed (`docs/e2e-flakes.md:3-6`). Delete entry 6, its two table
  rows and its section. Entry 4 is another failure of np-a.9 and stays.

EARS:

- **C2.1** (R-wr261225-b-NPA9SETUPS) WHEN np-a.9's held walk has run 40 times on a hosted runner, THE SYSTEM SHALL
  have had at most 8 of its 200 held steps reach the server 200 ms or more after their tick (today's rate gives 23,
  and the record at 55 ms gives 4) and none at 50 ms or less. The comment on the wait SHALL give those figures and how
  many walks were repeated.
- **C2.2** (R-ci-fix-20261226T2204-NPA9FIRSTSTEP) WHEN two changes come on consecutive ticks, the first of them
  onto the tile next to the start tile, and that tile was first drawn Idle, THE SYSTEM SHALL count that one gap as
  explained. Every other short gap SHALL still need a late step on one of its two tiles, as today, and WHEN that tile was first drawn
  Walking THE SYSTEM SHALL judge the gap as it does today.
- **C2.3** (R-wr261204-y12-ci-flake, R-sws-9-NOTEF823BF) WHEN the watcher draws the walker on the arrival tile for
  under 240 ms, and for under 120 ms more than the walker's own screen does, THE SYSTEM SHALL pass; otherwise it SHALL
  fail.
- **C2.4** (R-ci-flake-recruit-R1-no-wild-battle, R-ci-fix-20261212T1111-X6) WHEN a spec hunts a wild battle on the
  (1,2) to (2,2) shuttle, THE SYSTEM SHALL allow 120 steps, in all three specs that allow 80.
- **C2.5** (R-ci-flake-movement-input-G-recorder-missed-row) WHEN one frame spans two rows of the walk, THE SYSTEM
  SHALL count both moves if the ack rose by two or more, and SHALL fail if it rose by fewer.

Tests: C2.2 by unit tests in `e2eHeldStream.test.ts`. C2.5 by unit tests of the count as a pure function in
`ownRowTrail.ts`, since vitest cannot import a Playwright spec. C2.1 by a commit on the pull request's branch that
repeats the test, reverted before the merge; its shard-union job fails, because it wants the listed tests exactly. C2.3
by the spec, seen red once with the zone change drawn when it arrives. C2.4 by reading and one green run of each
spec. Lens: `reviewer`.
