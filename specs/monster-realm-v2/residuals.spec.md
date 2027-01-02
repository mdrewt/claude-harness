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

### rb-188 — after a rename, Escape and N are answered at once (UIF4B.2's rename test, red on CI three times)
`touches: client/e2e/ui-feedback.spec.ts, client/e2e/controls.ts, client/src/main.ts, client/src/input/router.ts, client/src/input/router.test.ts, client/src/ui/renameView.ts, client/src/ui/renameView.test.ts, docs/e2e-flakes.md`
`after: [acs-18]` · source: th-1 · residual: R-th-1-RENAME-HIDDEN
`category: loop-ops · severity: LOW`

type: feature · tier: routine · size: M
closes: R-th-1-RENAME-HIDDEN, R-st-46-ci-flake

**What is at stake.** The test has turned CI red three times with no fault in the diff: runs 43554594387 (PR #770),
51089443790 (master 19561a47) and 53221553967 (master a2f67d4f), each green on its rerun. The last two kept
traces, and both show presses lost in the game's own page. Whether a player can meet that is not known.

**What the two traces say** (read 2027-01-02; the first run kept none)
- The page loaded once and the first window, 1280x720, passed: N opened Profile, the rename landed, its toast showed.
- The failure is in the second window, 640x240. `closeAll` pressed Escape about 60 ms after the first window's last
  reads. The stack stayed world, `menuView`, `profileView` through seven reads over 4 s.
- The second Escape closed both frames at once. N went down 5 to 10 ms after the stack read world alone, and 10 s
  later the stack was still world alone.
- So entry 1 of `docs/e2e-flakes.md` is wrong on two points for these runs: the window is the second, and the press
  did not land on a page that had not joined. Its recipes stop at the first window's press.
- The traces are artifacts of `mdrewt/monster-realm`: `e2e-failure-4-1` of run 53221553967 (kept until 2027-01-16)
  and of run 51089443790 (until 2027-01-05). Each has the film strip, and no DOM snapshot.

**Design notes**
- The cause is not known. Two questions, perhaps with one answer: what held or dropped the first Escape, and what
  dropped N. Candidates to check, none of them tested: where the focus is after the rename commits, a press that
  arrives while a frame is opening or closing, and a resize between the two.
- The fix goes where the cause is. If the client drops a press a player could make, the client is fixed and a test
  below the browser holds it. If only the test's timing can reach it, the test waits for the state it needs.
  Neither a longer timeout nor a second press of N is a fix.
- `touches:` names both outcomes. `after: [acs-18]` is for `client/src/main.ts`, which that slice changes.

- **rb-188.1:** WHEN Escape is pressed on Profile after a rename has landed, THE CLIENT SHALL close it on that press; or, where the cause is the test's alone, THE TEST SHALL wait for the state in which it does.

- **rb-188.2:** WHEN N is pressed as soon as the stack is back to the world, THE CLIENT SHALL open Profile with the name field visible; or, where the cause is the test's alone, THE TEST SHALL wait for the state in which it does.

- **rb-188.3:** THE PR SHALL reproduce the failure before the fix and show it gone after, by the same recipe with its counts.
- DoD: rb-188.1 to rb-188.3 green; `just ci` green; entry 1 leaves `docs/e2e-flakes.md`. If no recipe reproduces the failure, the entry is corrected from the traces, with the recipes tried and their counts, and the criteria leave as a DEFER; no speculative fix is made.
