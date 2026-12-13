# wr261204-s — plan

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-s (operator ruling
monster-realm#947). Worktree `.claude/worktrees/wr261204-s`, branch `wr261204-s`, base `06d04e52`.

## What changes

`RenderResolver.#remotePosition` (`client/src/render/renderResolver.ts`), the one caller of
`continueWalk`:

1. The continued walk gets one more condition: the remote's newest row (`c.row`, which a
   same-tile row replaces) publishes a non-empty `moveQueue`.
2. The wait-instead-of-moving-backward guard lets a remote that stands past its newest tile, and
   whose newest row publishes an empty queue, walk back to that tile at the slew rate. Without
   it a continued remote whose queue empties on the same tile would stay past the tile until the
   continuation window runs out (up to three steps), against the contract's "a row with an empty
   queue ends it, and the remote holds on that row's tile".

`continueWalk`, `walkOf`, `interpolateHistory` and the store are unchanged. Comments made false
are rewritten in `interpolation.ts`, `renderResolver.ts`, `config.ts`; `docs/DECISIONS.md`
"Remote interpolation: adaptive delay; hold, except a bounded continued walk" is amended in
place and `ARCHITECTURE.md` "Rendering" follows.

Not built (owned elsewhere): a queue whose next input is a turn or a step another way is still
continued along the walk; wr261204-q.2 covers the turn in place and the wall.

## Measured before any test was written (scratch arms, `/tmp/wr261204-s.rMJOP5`)

Base arm `a67f3186`; contract arm `06d04e52` plus condition 1 only. Same rig, same session.

- `client/e2e/remote-walk.spec.ts --repeat-each=10`: base 20 of 20 passed; contract arm 10 of 10
  failed on "with a step every other tick and an Idle row between steps ... never pausing 100 ms
  [np-a.9]": the sprite stood still 133 ms (8 runs) and 117 ms (2 runs) on the first checked
  tile, against the 100 ms bound. That spec is outside `touches:`.
- A0 rig, 20 held walks per link and rate: overshoot and settle-back on open ground 0 of 80 on
  the contract arm (base 73 of 73); stand-stills of 50 ms or more: 150 ms link 3 in 40 walks
  (base 0), uneven link 60 Hz 27 in 20 walks (base 18), 30 Hz 10 (base 14).
- `client/e2e/pvp-accept-mid-walk.spec.ts --repeat-each=3` on the contract arm: overshoot 0.0000
  and settle-back 0.0000 in 9 of 9 link runs.

So s.1 and s.3 are reachable and s.2's stand-still clause is not: the spec's DoD parks the slice
with the numbers. The plan below builds the slice to that park.

## Steps

1. Tester (opus): `renderResolver.test.ts` (new `[wr261204-s.1]` tests; the 18 np-a tests whose
   fixtures publish an empty queue get a queued input where they pin continuation, and stay
   green on the base code) and `client/e2e/pvp-accept-mid-walk.spec.ts` (settle-back bound zero).
2. Red proof on the base code, then the two changes above.
3. A0 rig at the slice head, both arms; record in `docs/remote-timeline.md` (widened).
4. `pvp-accept-mid-walk.spec.ts --repeat-each=10` at the head; `remote-walk.spec.ts
   --repeat-each=10` at the head (the regression's own measure).
5. Park: push, PR open with the numbers, handoff, decision issue for the operator.

## Gates

- s.1: vitest JSON gate over `src/render/renderResolver.test.ts`, tag `[wr261204-s.1]`.
- s.2: a computation over the table recorded in `docs/remote-timeline.md` (the rig is a scratch
  build, not in the repository); prints NOT-MET while the recorded numbers show a regression.
- s.3: MANUAL, the saved `--repeat-each=10` log (30 two-browser runs take minutes).

## Expected not to be met

- s.2's stand-still clause (measured above). No DEFER: the spec says park.
- `client/e2e/remote-walk.spec.ts` np-a.9 goes red in remote CI's e2e job. Its 100 ms bound
  comes from operator ruling pt3-2026-10-159 (np-a.3); changing it is the operator's call.
