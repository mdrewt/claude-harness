# wr261204-s — tester brief

You write the gating tests for slice `wr261204-s` of monster-realm. You do not implement the
feature and you do not touch any non-test file. You have no shell: you cannot run or compile
anything, so keep to the file's existing helpers and types, and read before you write.

Worktree (edit ONLY here, absolute paths):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-s`

Files you may edit, and no others:

- `client/src/render/renderResolver.test.ts`
- `client/e2e/pvp-accept-mid-walk.spec.ts`

Read first: `client/src/render/renderResolver.ts`, `client/src/render/interpolation.ts`,
`client/src/render/config.ts`, `client/src/net/store.ts` lines 500-760 (`StoredCharacter`,
`upsertCharacter`), and in `renderResolver.test.ts` the whole block
`describe('np-a remote continuation and slew (real store into the resolver)', ...)` (from about
line 1480 to the end of the file) with its helpers `row`, `run`, `track`, `frameAt`, `walkEast`,
`expectBoundedSpeed`, `toSegment`, `onPath`, `walkWithIdleRows`.

## What the slice changes (the behaviour under test)

Today a remote character on a straight walk is drawn on past its newest tile (up to 0.5 tile, at
the walk's cadence, toward a walkable tile, for at most three steps after its newest step) once
the render clock passes its newest snapshot, whatever its row says. Every walk that ends on open
ground is therefore drawn half a tile past its last tile and slides back.

The server publishes each character's undrained input queue on its `character` row
(`StoreCharacter.moveQueue`), and the store keeps it current: a same-tile row replaces
`StoredCharacter.row` (and adds no snapshot). The slice makes the continued walk depend on it.

### EARS criterion (the only one you gate with unit tests)

**wr261204-s.1:** WHEN a remote's newest row publishes an empty move queue, THE SYSTEM SHALL draw
that remote no farther than its tile along its walk (unit tests on the resolver and
`continueWalk`'s caller).

### EARS criterion for the e2e

**wr261204-s.3:** WHEN a challenged player is holding a walk at 0, 100 and 150 ms each way and the
challenge is accepted, THE SYSTEM SHALL draw that player's avatar on the challenger's screen ending
on its final tile with no backward move: the `-j` e2e's settle-back bound goes from
`CONTINUE_MAX_TILES` to zero (`--repeat-each=10`).

## Contracts

No signature changes. `RenderResolver.resolve(input: ResolveInput): RenderEntity[]` and
`continueWalk(newest, ahead, cadenceMs, renderTime)` keep their shapes. The resolver reads the
published queue from `c.row.moveQueue` (`readonly WasmMoveInput[]`, e.g. `[{ Step: 'East' }]`)
of each `StoredCharacter` it is handed, on every frame.

Behaviour the implementation will have (write tests to these, not to today's code):

- **C1.** A remote is continued past its newest tile only while its newest row publishes a
  non-empty `moveQueue`. Every other condition is as today: a straight walk (`walkOf`), the
  render clock past the newest snapshot, the tile ahead walkable, at most 0.5 tile at the walk's
  cadence, the three-step window.
- **C2.** While the newest row publishes an empty queue, the target past the newest snapshot is
  the newest tile. A remote whose rows all publish an empty queue is never drawn past its newest
  tile, on any frame, and a walk that stops is drawn onto its last tile with no backward move.
- **C3.** A row with an empty queue ends a continued walk. If the remote is drawn past its tile
  when a same-tile row with an empty queue arrives, then from the first frame at or after that
  arrival it is never drawn farther along the walk, it is walked back to that tile at no more
  than one tile per `STEP_MS`, and it is on the tile within half a `STEP_MS` plus one frame of
  the arrival (0.5 tile at one tile per step). It does NOT wait for the continuation window to
  run out. It is drawn `Walking` while off the tile and with the row's action once on it.
- **C4.** A straight-walking remote that is not past its newest tile still waits instead of
  moving backward when its target steps back, with either queue state. Example: continued to
  2.5 under a queued input, then the step to tile 3 arrives late on a row whose queue is empty:
  never backward, it walks on to 3, and is never drawn past 3 afterwards.
- **C5.** The queue is read from the newest row on every frame, not latched: after a row with an
  empty queue, a same-tile row (same facing) that publishes a queued input lets the walk be
  continued again.

## What to write in `renderResolver.test.ts`

### A. New tests, titles ending `[wr261204-s.1]`

Put them inside the np-a describe block so they use its helpers (a clearly commented section).
The gate counts tests whose title contains `[wr261204-s.1]`, so every new test carries the tag
and no reworked old test does. Cover at least:

1. A straight walk whose rows all publish an empty queue (the base walk A@1000 (0,0), B@1200
   (1,0), C@1400 (2,0), `walkable: OPEN`, 10 ms frames to well past the window) is never drawn
   past its newest tile and holds on it. Anti-vacuity in the same test: the same walk with rows
   that publish a queued step IS continued (to 2.5).
2. A walk that stops (the base walk plus the Idle same-tile row at 1600, all queues empty; and
   the 400 ms-cadence walk with Idle rows that stops): never past the last tile, drawn x never
   decreases over the whole run, ends on the tile showing the row action. These reverse the two
   np-a.4 "settles back" tests for the empty-queue case.
3. C3: continued under queued rows to 2.5 by 1700; a same-tile row (2,0), `Idle`, empty queue,
   arrives at 1750. Assert never farther, bounded speed, on tile 2 by 1750 + 100 + one frame
   (not at the window end, 2000), stays there, and the action rule.
4. C4: the example above (D (3,0) with an empty queue at 1750 after a continued C).
5. C5: C publishes an empty queue (holds on 2 from 1600), then a same-tile row with
   `[{ Step: 'East' }]` at 1650: drawn past 2 afterwards, never more than 0.5.
6. One case in another direction (a south or west walk) so an implementation that only handles
   `dx > 0` fails.

Pin numbers as literals (0.5 tile, 200 ms), as the block already does; do not import them.
Each test must fail on today's code for the behaviour it names, or state in a comment why it is
a regression guard that passes today (C4 and C5 may be such guards; say so).

### B. Rework of existing tests (fixture only)

With C1, these 18 existing tests of the np-a block fail only because their fixture rows publish
`moveQueue: []` (measured by applying C1 alone to the current code):

- np-a.1: "keeps walking past its newest tile...", "continues at the walk's own observed cadence..."
- np-a.2: "is drawn at most half a tile (Manhattan) past...", "holds short of a tile the
  walkability predicate rejects...", "a walk toward the edge of the map is not continued off it..."
- np-a.4: "with no position change within the window, returns to the newest tile within one
  STEP_MS...", "a walk at two STEP_MS per step that stops settles back onto its last tile the
  same way", "a same-tile row with another action than Idle is drawn with that action while the
  remote is off its tile", "after reset(), the next frame draws a remote at its target...",
  "a frame whose clock is earlier than the last frame draws the remote at its target..."
- np-a.5: the three "after a reversal / a perpendicular turn / a same-tile turn..." tests
- np-a.6: the three "a same-direction step arriving while continued (...)", "a south walk with a
  late same-direction step...", "a burst of steps followed by a late step..."

Rework them so the rows that must allow continuation publish a queued step in the walk's
direction (for instance an optional trailing `moveQueue` parameter on `row` and a way for
`walkEast` to pass it). Keep every assertion and every timing as it is: with a queued input the
continued walk behaves exactly as today, so each reworked test must still pass on today's code
(which ignores the queue) and after the change. Two of them need more than the fixture:

- "with no position change within the window, returns to the newest tile..." has an Idle
  same-tile row at 1600. An Idle row with a queued input is not a stream the server writes, and
  with an empty queue it would end the continuation (C3). Make the test what still exists: rows
  that publish a queued input and then stop arriving (a stall), the window running out at 2000,
  the settle back inside one `STEP_MS`, the row's own action once on the tile. Rename it to say so.
- "a walk at two STEP_MS per step that stops settles back..." uses `walkWithIdleRows`. Same
  treatment: either a stalled walk at that cadence without Idle rows, or fold it into the test
  above if nothing distinct is left; say which in your report.

Do not change tests outside these, and do not touch `walkOf`/`continueWalk` tests in
`interpolation.test.ts` (those functions do not change). The np-a.3 tests ("steps two STEP_MS
apart ... with Idle rows ... advance without a 100 ms stand-still") must stay as they are, empty
queues included: they pass with and without the change and guard the per-tile pause.

## What to write in `client/e2e/pvp-accept-mid-walk.spec.ts`

In `heldWalkAccepted` (the three link tests, tagged `[wr261204-j.2]`):

- The challenger's screen (A) must draw the walker (B) with no backward move at all and never
  past B's final tile: replace the two-part oracle ("no backward move before the furthest
  point" plus "settle-back at most `CONTINUE_MAX_TILES`") with a settle-back bound of zero
  (`EPS` tolerance) and an overshoot bound of zero. Keep "never behind the final tile after the
  furthest point" and "A's screen draws B on B's final tile at the end".
- Remove the `CONTINUE_MAX_TILES` import if nothing else uses it.
- Keep the `[pvp-accept-mid-walk measure]` console line and annotation (overshoot and
  settle-back are still recorded).
- Add the tag `[wr261204-s.3]` to the three link test titles, beside `[wr261204-j.2]`.
- Rewrite the file's header comment (lines 22-30) so it states the behaviour after the change:
  no sentence about the remote renderer drawing past the newest tile and settling back.
- Do not touch the two door tests or any helper they use.

Measured on a build with C1 applied: overshoot 0.0000 and settle-back 0.0000 in 9 of 9 link
runs; on today's code 0.5000 and 0.5000 in every run.

## Rules

- Behaviour tests only: no test that reads source text, comments, docs or config; no test of a
  mock; no `.skip`, `.todo`, `.only`.
- One `it` per behaviour; a failure message that says what was drawn and when (as the block
  does). Keep `ANTI-VACUITY` preconditions where a test could pass on an empty sample.
- Comments state what the test fixes in place now, never history ("was", "no longer", "used to").
- Biome formatting: 2 spaces, single quotes, trailing commas, lines up to 100 columns; a long
  `it` title may exceed it as the existing ones do.
- TypeScript strict with `noUncheckedIndexedAccess`: index reads need `!` as the block does.

## Report back (in your final message)

1. The list of new test titles, and for each: fails on today's code (and on which assertion), or
   a guard that passes today.
2. The list of reworked tests and what changed in each (fixture only, or the two rewrites).
3. **Findings**, apart from the tests: each a `defect` (the planned behaviour looks wrong or a
   contract point cannot hold) or a `question`.
