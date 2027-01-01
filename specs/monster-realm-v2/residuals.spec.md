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
