# Tester brief — ci-fix-20261211T0001 (gating preconditions for the held remote walk)

You write test code only, in ONE file, and you do not implement the fixture change. You have no shell: the
orchestrator runs your code. Work in this worktree only:
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/ci-fix-20261211T0001`

File: `client/e2e/remote-walk.spec.ts` (Playwright). Test to edit: the one titled
`with a step every other tick and an Idle row between steps, the remote keeps walking, never pausing 100 ms, and settles on the last tile [np-a.9]`.

## Background (read before writing)
- `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/gates/ci-fix-20261211T0001.proofs.md`
- the whole spec file (its header explains the fixture and what `arrivals`, `tiles`, `frames`, `releaseAt` are).

The test asserts "no stand-still of 100 ms (STEP_MS / 2)" for a remote that takes a step every other tick with an
Idle row between steps. The fixture that shapes that stream lets two steps reach the server together once per walk,
so the watcher receives two position changes on consecutive ticks (tiles 4 and 5, about 200 ms apart) and the gap
after them stands still 117 to 133 ms. The implementer will change the fixture so every step misses exactly one tick.
Your job is the gate that proves the stream is the stated one: preconditions that FAIL on today's fixture (the pair is
there on every run) and pass once the fixture delivers the stream.

## Criteria (EARS)
- C1: WHEN the held walk has been recorded, IF two consecutive position changes of the walker, the later one at or
  before the key release and neither of them the first change, reached the watcher less than 1.5 STEP_MS apart, THEN
  the test SHALL fail as a PRECONDITION naming each such gap, before the stand-still assertion runs.
- C2: WHEN the held walk has been recorded, IF the key release came before the third position change reached the
  watcher, THEN the test SHALL fail as INCONCLUSIVE (the checked span holds no whole gap between two changes),
  before the stand-still assertion runs.

## Contracts (names already in scope at the insertion point; use these, add no fixture code)
Inside the held test, after `const { tiles, arrivals, log } = arrivalsOf(w);` and `const { frames, releaseAt, stepMs } = w;`:
- `arrivals: number[]` — `arrivals[k]` is the watcher frame time (ms) at which the k-th tile of the walk first showed in
  the watcher's store; `arrivals[0]` is the start tile at the first recorded frame, `arrivals[1]` the first position
  change, `arrivals[2]` the second (the start of the checked span), `arrivals[3]` the third.
- `tiles: number[]` — `tiles[k]` is the x of the k-th tile.
- `releaseAt: number` — the key release on the same clock. `stepMs: number` — 200.
- `log: string` — the arrivals printed as `x@ms …`; every existing precondition message ends with `arrivals ${log}`.
- The existing `missedTwo` precondition (gaps of 2.5 steps or more, `k` from 3, `at <= releaseAt`) is the model for
  shape and message style.

Insertion point: directly after the `missedTwo` `expect(...).toEqual([])` statement and before the comment block that
begins `// np-a.9 for this stream.`

C1 shape: loop `k` from 2 to the last index; for each `arrivals[k] <= releaseAt` with
`arrivals[k] - arrivals[k - 1] < 1.5 * stepMs`, collect `` `${Math.round(gap)} ms ending at ${tiles[k]}@${Math.round(at)}` ``;
then `expect(list, message).toEqual([])`. The message MUST begin with the literal
`PRECONDITION: two position changes on consecutive ticks at or before the release` and include the gaps and
`arrivals ${log}`.

C2 shape: `arrivals[3]` must exist and be `<= releaseAt`. The message MUST begin with the literal
`INCONCLUSIVE: the key was released before the third position change` and include `Math.round(releaseAt)` and
`arrivals ${log}`. Put C2 before C1.

## Hard rules
- Add lines only. Do NOT change, move or delete any existing line: no existing assertion, message, bound, timeout,
  comment, helper or fixture code. In particular the `toBeLessThan(stepMs / 2)` assertion and `checkWalk` stay byte for
  byte. Do not touch the second test.
- No `.skip`, `.only`, `.fixme`, `.fail`, `.slow`, no `waitForTimeout`, no retries, no try/catch, no new helper outside
  the test body, no new import.
- Comments: one short comment per precondition saying what it guards and why, in the present tense. No criterion ids
  (C1, np-a.9, wr261204-…) in comments, and none of the words "no longer", "the old", "used to", "was", "now",
  "previously", "new". Lines at most 100 columns (biome format), two-space indent matching the file.
- TypeScript strict with `noUncheckedIndexedAccess`: index reads are `number | undefined`; follow the file's own
  `as number` casts.

## Report back
1. The exact lines you added (a fenced block), and where.
2. Findings apart from the tests: each as **defect** (something wrong in the file or criteria) or **question**.
