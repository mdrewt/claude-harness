# Movement: steps applied at accept, input changes published at once, a held walk continued one tile — design record

Status: proposed 2026-12-05 on PR mdrewt/claude-harness#336, which is open and unmerged. The
rulings in §1 are the operator's (Drew), given on decision issue mdrewt/monster-realm#954. On
2026-12-05 the operator accepted the recommendations for the design's open items, with two caveats
(ruling M7). What remains is the review of this PR and the provisional numbers named in §14.
Amended 2026-12-06 on decision issue mdrewt/monster-realm#963 (ruling M8, §1), after
`wr261204-p` parked on its kill criterion: the clock merges with playback off and playback turns on
in `wr261204-y2` (§6, §17); `Delta` is no longer claimed to be downlink-only (§6, §16); the run that
ends a held walk is never skipped by the bucket (§4 rule 7); disconnect and range checks are stated
as the code needs them after `wr261204-x` (§4 rules 10, 11 and 13); a reconnect resets the
sender, the own step onto a door is drawn before the swap (§5); render time never runs backward
and a two-tile row is back-dated (§6); the count is 36 (§11). Amended again 2026-12-06 (operator, in
session): the render target keeps monster-realm#967's 10 ms flat buffer, which raises the first-pixel
bounds by 10 ms (§16), and `Delta`'s percentile (P75, P90 or P95, P95 until then) is chosen by a
controlled experiment on deterministic link traces in `wr261204-y3` (§6, §7, §17). Amended
2026-12-15 (operator, in session; ruling M9): a held step that arrives more than `ALLOW_MS` late
is back-dated up to `ALLOW_MS`, tapering to none at 250 ms late; a press is dated as before, and an
arrival through a warp or a relocation ends a continuation (§4 rule 4, §7; slice
`wr261204-y6`). Amended 2026-12-16 (operator, in session; ruling M10): the flat render buffer is
20 ms for both renderers (§6, §7; `wr261204-y7`); the first-pixel bounds rise 25 ms and the
even-link stand-still and compressed bounds become small rates (§16); the watcher is switched on by
a three-arm night, not by the falsifiers alone (§16, §17; `wr261204-z1`, `wr261204-y8`).
Scope: the whole movement path — what the client sends, what the server applies and publishes, how
the own avatar is predicted and how a remote character is drawn. This record replaces §5 "Fork (c):
the remote timeline" of `encounter-countdown-remote-timeline-design.md` (this directory): A0, A1
and A5 stand as built; A2 is amended (write stamps only); A3 and A4 are replaced.
Code base: monster-realm `master` @ `98bd43f2` (every `path:line` below is at that SHA; a builder
re-measures at its own base, per `standards/spec-driven.md`'s measured-inventory rule, and folds
drift in as `plan-delta:`).
Slices: `M-weekly-review-2026-12-04.spec.md`, `wr261204-v`, `-p` (rewritten), `-w`, `-x`, `-x2`,
`-y`, `-y2`, `-l` and `-m` (rewritten) and `-z`; they cite this file as "movement design §N". This
file is deleted with the milestone spec once each decision lives in the project's
`docs/DECISIONS.md`.

How to read the numbers. Every number is labelled. **Measured** means the two-browser rig or the
byte bot of `docs/remote-timeline.md` and `docs/send-pipeline-depth.md` (one WSL2 host).
**Model** means a timeline simulation of the rules in this record. **Estimate** means arithmetic
from measured inputs. Two models exist, written independently: the design's own and the final
review's. Their scripts were kept in a scratch folder and are not committed. Neither models frame
jitter, crowds or encounters. The rig is the authority: a model figure is an estimate until the
rig measures it (§16, §17).

## 0. Intent and the judging criteria

The criteria were fixed on 2026-12-05, before any design was written. Reviewers and the judge
applied them as written.

Hard constraints (pass or fail, never traded for a score):
- **H1** Server authority: the client sends intent only; invalid input is refused, not clamped.
- **H2** Rules written once, in game-core, run on both sides through wasm.
- **H3** Bounded and self-healing: a client view is a bounded number of tiles from the
  authoritative tile and returns to it with no player action.
- **H4** The own avatar does not get worse: first pixel, teleports and refusals no worse than
  today's measured numbers on every measured link.
- **H5** Inside the budgets already decided (bandwidth, zone population, tick cost, idle zones).
- **H6** SpacetimeDB as it is at the pinned version; no mechanism the platform lacks.
- **H7** Reduced motion and accessibility keep working.

Scored factors. O1–O6 are the operator's six; G1–G8 fill gaps the operator asked to have filled.
- **O1** Remote response time, per kind of change and per link, at the median and at p95. A
  buffer added on purpose counts as response time.
- **O2** Smooth and intentional motion, own and remote: no unasked backward move, no overshoot, no
  stand-still mid-walk, no speed outside a narrow band, no teleport.
- **O3** Reliable, flexible, recoverable. **O4** Debuggable: one place to see why a character is
  drawn where it is; every refusal named; replay from recorded inputs and rows.
- **O5** Authoritative and accurate, with desync correction built in. **O6** Code quality.
- **G1** Agreement between screens: gameplay never acts on a position a screen did not show.
- **G2** Tail behaviour judged on its own (150 ms, uneven links, a stall). **G3** Abuse
  resistance. **G4** Cost at the scale target. **G5** Fit with what is built and planned.
  **G6** Migration in gated slices with a way back. **G7** Every claim testable. **G8** The same
  behaviour at 30 and 60 Hz, keyboard and pad.

Rules against gaming the criteria:
- **R1** No criterion is scored alone (response with smoothness and accuracy; simplicity with
  recovery).
- **R2** The scenario matrix decides, worst cells included.
- **R3** Relaxing a bound or narrowing a measure is never an improvement.
- **R4** Estimates are labelled and carry a kill criterion.
- **R5** Mechanisms are counted honestly, fallbacks included.
- **R6** Perception over arithmetic: a gain under one frame is worth nothing; a visible
  correction of a quarter tile or more is worth a lot.
- **R7** Evidence before verdict; like for like.

Order of importance when criteria conflict:
1. the hard constraints;
2. O5 and G1 (the game is never wrong about where someone is);
3. O2 for the own avatar, then O2 for remotes;
4. O1, within R6;
5. O3 and O4;
6. O6, G5 and G6;
7. G3, G4, G7 and G8 act as checks: a failure is a defect to fix, not a score to trade.

The design in two sentences: the server applies and dates each step when it accepts the input, and
publishes at once only what changes a watcher's drawing. A watcher continues a held walk by at most
one tile and stops exactly on a release.

## 1. Operator rulings (verbatim, with the source)

All from the operator (Drew): M1–M7 on 2026-12-05, decision issue mdrewt/monster-realm#954; M8 on
2026-12-06, decision issue mdrewt/monster-realm#963; M9 on 2026-12-15, in session; M10 on
2026-12-16, in session; M11 on 2026-12-20 and 2026-12-21, in session. Spelling is the
operator's.

| # | Ruling | What it binds here |
|---|---|---|
| M1 | "clean behavior in both cases matter more" [than shipping quickly]; "I am ok with refactoring the movement system as long as the new version is genuinely better." | the scope; §11 says plainly that the mechanism count does not fall |
| M2 | "I disagreed with the Judge's plan to not send a 'released' message, and it's plan to never guess past the last move. I also like the tip's recommendation to 'Send Intent' (input changes) immediately so that a remote player can continue walknig up to one tile if its last movement was a held down key, this could also be used to help reduce bandwidth." | `release_move` (§3); the one-tile continuation (§6); change-only events (§8) |
| M3 | "I did like two of the judge's previous suggestions: - The server applies a step the moment it accepts the input, and publishes it with a start time on the server's clock. Today it waits for the next 200 ms tick. - A step arriving up to 100 ms late is dated as if on time, so ordinary lag does not show as a pause." | apply at accept; `next_slot` and `ALLOW_MS` (§4, §7) |
| M4 | "There is also a problem with making the lateness allowance too high. A person on a fast connection might see new moves happen too quickly, suddenly accelerating or skipping past the first few pixels." | `ALLOW_MS` 50, not 100 or 150; no move starts in the past; `COMPRESS` 0.9 (§6, §7). Because no move starts in the past, the effect M4 warns of shows as acceleration, not as skipped pixels: a step back-dated past the watcher's render time is drawn as a catch-up at 1/0.9 speed, and its cost is the compressed share (§7, §16) |
| M5 | "I want 'every input change' to be published immediately, not 'every step'." | what counts as a change (§3); steady steps ride the tick row |
| M6 | "A short tap should mean 'turn' only if the direction is different fron the direction the sprite is currently facing. If the directions match, the sprite should be able to start moving immediately." | R-tap and R-turn-wait (§5) |
| M7 | "I accept your recommended solutions for the 11 open items the record puts as questions with the following caveats: Have the allowence be 50 ms, and decrease the time encounters and doors act early after a stall from 400 ms to 150 ms. The client side encounter predictions/countdown should be able to help as well. The held direction can also be public. Use your best judgement." | §14; `ALLOW_MS` 50; the effect-lead rule (§4 rule 12, §5); the held direction is public |
| M8 | 2026-12-06, decision issue mdrewt/monster-realm#963, after a synthesis and red-team pass over this record: "I am willing to accept the firm and recommended decision changes but would like to keep the weak decisions as-is until further evidence indicates one way or another. The weak decisions may also be overturned if they end up blocking a slice." Then, in session, of four further items from the synthesis (the reconnect reset, a render time that never runs backward, row back-dating, the own effect hold): "Add all four" | the amendments of 2026-12-06, listed in the status line at the top; the weak items kept (§14 item 13) |
| M9 | 2026-12-15, in session, after the first overnight run's uneven-link stand-stills were traced to gaps in the server's dating: "Add the smoother rule to y2. You may put some more thought into the smoother rule and improve it if you think you can make it better, or if you can think of (and fix) any potential problems with it. Have your plan reviewed before you implement it." Then, of plan v2 (held steps only, back-dated at most `ALLOW_MS`, tapering after a whole step): "Go ahead and record the spec amendment and do a final review pass." Then: "Go ahead and rewrite M4's reason (as you recommend)." | §4 rule 4; §7 `ALLOW_MS` and `LATE_STEP_SPAN_MS`; M4's "what it binds"; slice `wr261204-y6`. M7's 50 ms stands |
| M10 | 2026-12-16, in session, after the first overnight run: "I want to increase the buffer by another 10 ms in order to give the watcher a little more time to receive data about the other player's movement before it would have to start rendering them. I believe this would help prevent some of the extra pauses." "I want to Increase the response time bound by 25 ms (10 ms for the increased buffer and an additional 15 ms because I believe the bound was set too tightly). This means the no-delay bound would become 65 ms, which is still over 100 ms faster than the old renderer." "I want the test to run for both the old renderer and y2's new renderer so we can do an A/B comparison." "During the overnight test, fire the keys at a random point in the frame to help settle whether the even-link response misses are real." Then: "If the A/B test shows that the new renderer (y2 + the recent changes) is better than the old renderer and better than the original y2 used in the first overnight run, then I will want to enable the y2 renderer." Answers to the builder's questions (paraphrased, not verbatim): the buffer on both renderers; "better" as fewer excess stand-stills than both other arms on the jittery links and not worse on the even ones, a response faster than the old renderer's and "no more than ~10 ms worse than the old y2 response time", and not worse on any other row; the even-link zero bounds as rates of 3 walks in 100 (stand-stills) and 2 % at 60 Hz, 4 % at 30 Hz (compressed moves). Then: "~10 ms" judged as not shown to be more than 10 ms slower (the 95 % interval's lower end); comparisons pooled over the even and over the uneven links at each frame rate, with the even-link stand-stills judged by the rate alone, in place of §14 item 13's literal reading for this verdict; one night however long it runs; the crowd's undelayed walkers held to the same 3-in-100 rate; rows where the old renderer scores near zero by design (the stall rows, even-link compressed moves, the crowd) judged by their bounds and against the first night's watcher only; the "not worse" comparisons Holm-corrected | §6 and §7 `INTERP_FLAT_BUFFER_MS`; §16's first-pixel, stand-still, compressed and model rows and its last paragraph; §17; §14 item 13; §16's crowd row; slices `wr261204-y2` (y2.8, y2.9, y2.12, y2.16 and its switch-on amendment), `wr261204-y6` (its kill criterion's arms), `wr261204-y7`, `wr261204-z1` (z1.4–z1.10), `wr261204-y8` |
| M11 | 2026-12-20, in session, during the three-arm night: "Keep in mind that while optimizing all the metrics is important, the walkbacks, pauses, and locasl response times are slightly more noticable to players than the remote player's response times, and are more likely to be disruptive to a player's experience with the game. The highest priority is the overall player experience." Then, on 2026-12-21, after the night `20261220T032515-c3986e99` did not favour W2 by `wr261204-z1.10` and its door-walk failures were traced to the rig: "I want to switch W2 on. Go ahead and record my decision and the reasoning, including the priorities." "Then I want you to create and schedule a slice specifically for fixing the doors and other zone changes that can't be fixed by tuning. In addition, the slice should also include tuning the values in order to achieve the best reasonable player experience, and it should handle editing the overnight test by removing the two unnecessary arms (the old renderer and W1) in order to just measure whatever the current renderer happens to be when it is run. You may include the replay-tool work in the slice. The slice may also allow refactors. You may make edits to previous plans accordingly. The slice should be scheduled so that it is the next one the loop will pick up." | the watcher is on by default by this ruling, not by z1.10's verdict (`wr261204-y8`); tuning ranks walk-backs and pauses first, keeps the player's own response, and puts a remote's start delay last; zone changes drawn on the watcher's timeline, the client's values tuned by an offline replay, and the overnight runner reduced to the build it runs on (`wr261204-y9`); asked on 2026-12-21 whether the clock's miss of y2.20 on the night's uneven links at 60 Hz changed this, the operator answered "Switch it on first, then fix the clock" (`wr261204-y8`'s amendment, `wr261204-y9.10`) |

Earlier rulings that still bind: a held walk "must not slide back or stall at a stop the server
makes", and a remote is drawn "at, or minimally behind, the server's present" (the earlier record,
§0); item pt3-2026-10-159, a remote must not pause between the steps of a held walk; operator
choice #873, nothing is deployed, so a wire or schema break costs nothing now.

## 2. The problem

The client sends one `Step` at a time while a direction is held, and nothing on key release. The
server's 200 ms zone tick pops one input per character and writes the public `character` row. A
tick that finds no input writes the same same-tile `Idle` row whether the player stopped or the
next step is only late. A watcher cannot tell these four cases apart:

| | the walker's input is unchanged | the walker's input changed |
|---|---|---|
| the next step is late (lag) | case 1: should keep walking | case 2: a wrong guess shows a correction |
| the walker really stopped | case 3: stands still | case 4: should stop dead on the tile |

No stop signal exists anywhere:
- A key release sends nothing (`client/src/shell/input.ts:166`, `dirUp` → `held.release`). The
  client never calls `set_move` or `clear_queue` (`server-module/src/movement.rs:509`, `:527`).
- The server keeps no memory of a held direction. An empty queue mid-walk takes `publish_standing`
  (`movement.rs:435-444`) and the row's `action` becomes `Idle`.
- An accepted input writes only the private `move_intent` row (`movement.rs:451`,
  `server-module/src/schema.rs:109`). A neighbour learns nothing until the tick writes the row.
- On an even link every mid-walk row publishes an empty queue (measured: 1,080 of 1,080, in the
  PR monster-realm#953 run), so an empty queue is the normal mid-walk state, not a stop.
- The remote renderer reads tile, facing, action and zone only. No server timestamp is used for
  movement (`client/src/render/renderResolver.ts:198-251`; `client/src/net/serverClock.ts` is fed
  by battle clocks alone).

What each existing answer does with the four cases:
- The renderer on master guesses "still walking" from timing (`walkOf`, `continueWalk`): no pause
  in case 1, but every stop on open ground overshoots by up to half a tile and slides back
  (case 4; measured 84 of 84 walks in `docs/remote-timeline.md`, and 120 of 120 in the PR
  monster-realm#953 run; 0 at a wall).
- PR monster-realm#953 (slice `wr261204-s`, ruling #947; parked) guesses "stopped" whenever the
  published queue is empty. Measured in that PR's run (its branch's `docs/remote-timeline.md`,
  section "A walk continued only on a queued input"; not on `master`): overshoot 0 of 150;
  stand-stills of 50 ms or more on the uneven 40–120 ms link 1.23 per walk against 0.93; the e2e
  bound "no gap of 100 ms between the steps of a held walk" fails 10 of 10.
- The approved, unbuilt intent event (`wr261204-q`) carries no release either.

Measured today (`docs/remote-timeline.md`, `docs/send-pipeline-depth.md`):

| Measure | local | 100 ms each way | 150 ms each way | uneven 40–120 ms |
|---|---|---|---|---|
| A keydown → B first pixel, mean / p95 / worst (ms) | 132–141 / 219–243 / 272 | 333–336 / 421–431 / 490 | 431–448 / 526–534 / 604 | 384 / 474–513 / 552 |
| Held-walk gap, A-drawn minus B-drawn (ms) | 156–189 | 349–383 | 358–390 | 331–343 |
| Stand-stills ≥ 50 ms per walk | 0 | 0 | 0 | 0.9–1.0 |

Also measured: on the uneven link the server stamps one step in five to seven 400 ms after the
last (the step missed a tick). Own avatar: teleports 0 of 450 at 60 Hz and 3 of 450 at 30 Hz on a
local link, 0 of 400 at 100 and 150 ms; 25 of 480 second directions refused at 150 ms; a
walk-start pause in 64 of 200 presses at 150 ms; 5.00 tiles a second at 75–150 ms each way.

## 3. Protocol and tables

Client → server:
- `enqueue_move(input, seq)` — `MoveInput { Step, Jump, Face }`, unchanged
  (`game-core/src/types.rs:86`).
- `release_move()` — new. It cancels nothing. With nothing held it returns `Ok` and writes nothing.
- `set_move` and `clear_queue` are deleted (the client never called them).

| Table | Columns | Writer | Visibility |
|---|---|---|---|
| `move_intent` (the authoritative walk state) | kept: `last_input_seq`, `lock_allowance`, `pending_relocation`. New: `pos`, `zone_id`, `facing`, `action`, `slot_start_ms`, `slot_dur_ms`, `prev_kind`, `held: Option<Direction>`, `held_until_ms`, `stepped_since_press`, `pending_effect`, the event-bucket fields. Deleted: `queue` | the input reducers at accept, through one `write_intent`; the battle lock; `arrive`; relocation | private |
| `character` (publication) | as today: tile, `facing`, `action`, `move_started_at_ms` (now the slot start), `sprite_id`, `acked_seq`. New: `held: bool`, `written_at_ms`. Deleted: `move_queue` | the zone tick, one batched transaction per 200 ms; `join_game`; `arrive`, which the accepting reducer calls on a warp step (today the tick calls it) | public |
| `move_event` (an EVENT table; replaces `wr261204-q`'s) | `entity_id u64`, `zone_id u32`, `seq u64`, `kind`, `dir u8`, `from_x i32`, `from_y i32`, `from_slot_ms i64`, `prev_dir u8`, `accepted_at_ms i64` (47 B raw, estimate) | `write_intent`, at accept, for changes only | public, subscribed per zone |

`kind` is one flat enum on the wire, tail-append only like `MoveInput`:
`Move, Turn, Bump, Jump, StopReleased, StopLock, StopWarp, StopEncounter`. This record writes the
four stop kinds as `Stop{…}`.

What the event fields mean. `from` and `from_slot_ms` are the tile and the server time the change
begins. `prev_dir` is the direction of the run that reached `from`. For a stop, `from` is the exact
stop tile and `from_slot_ms` the time the last slot ends.

A change is:
- the first move after rest;
- a move whose kind or direction differs from the previous one;
- a turn or a jump;
- the first bump of a run against a wall (a later bump in the same direction from the same tile,
  with nothing in between, is steady: §4 rule 7);
- a stop. `Stop{Released}` is published only while `stepped_since_press` is set (§4 rule 7).

Steady steps and steady bumps are not changes. They ride the tick row.

A tap-turn followed by a release writes no event: no step was accepted since the press. The tick
row's `held = false` is the watcher's signal, and the watcher never continues after a pure turn
(§6), so nothing is drawn in between that needs taking back.

## 4. Server rules

1. **Guards** as today: admitted, not deleting, battle allowance, seq
   (`server-module/src/guards.rs:219`). Every refusal is named and passed to `log_reject`.
2. **Relocation.** While a relocation is pending, an input is refused `"relocating"`. The tick
   applies the relocation first (`movement.rs:751-756`) and clears the hold.
3. **Classify** with game-core `apply_move` (`game-core/src/world.rs:578`):
   - `Face(d)` with `d` ≠ facing → a turn, lasting `TURN_MS`;
   - `Face(d)` with `d` = facing, or `Step(d)` → a step, or a bump into a wall, lasting `STEP_MS`;
   - `Jump` as today.
4. **`next_slot` / `next_held_slot`** (game-core, pure). `prev_end` = the previous slot's start + its duration.
   - A continuation (a step in the previous step's direction) is dated `prev_end` if
     `now ≤ prev_end + ALLOW_MS`. Past that, a press (`Face`) is dated `now` (`next_slot`); a held
     step (`Step`, which the client sends while the key is held; the bounds do not rely on that) is
     dated by `next_held_slot` at `max(prev_end, now − b)` with
     `b = max(0, min(L, ALLOW_MS, LATE_STEP_SPAN_MS + ALLOW_MS − L))`, `L = now − prev_end`
     (ruling M9): it is back-dated up to `ALLOW_MS`, and not at all once it is a whole step
     and `ALLOW_MS` late, with no jump in its start at either edge.
   - An arrival through a warp or a relocation ends a continuation: the first step after it is
     dated at `max(prev_end, now)`, as the walker's own client dates it after a zone change
     (ruling M9).
   - Anything else is dated at accept: `max(prev_end, now)`.
   - A slot later than `now + TOO_EARLY` is refused `"too early"`, where
     `TOO_EARLY = 2·STEP_MS + TURN_MS` (550 ms). The bound covers the worst honest case: two held
     steps unsettled after a stall (a lead of up to 400 ms less the round trip), then a turn.
   - Starts are at least the previous move's duration apart (`STEP_MS` after a step, `TURN_MS`
     after a turn), so the long-run speed is at most 5 tiles a second, plus a one-time lead of at
     most `TOO_EARLY`.
5. **Apply** to the private state; the ack is the seq.
   - A warp calls `arrive` at once, which writes the `character` row (`movement.rs:186-202`) and
     so publishes the zone change. It is the one `character` write a reducer makes at accept.
   - Otherwise `roll_encounter_step` runs. A battle clears `held` and emits `Stop{Encounter}`.
   - Quality-Time accrual stays in the reducer (`movement.rs:478-501`).
6. **Held.** `Face(d)` and `Step(d)` set `held = d` and `held_until_ms = now + HELD_TTL_MS`; a
   bump at a wall renews it. A release, another press, a lock or `arrive` clears it. The tick
   publishes `held = false` once `held_until_ms` has passed.
7. **Events** go through a token bucket per character (3 a second, burst 4). An over-budget event
   is skipped, never the input; the tick row carries tile, slot and `held` within 200 ms. Two
   kinds of event are exempt: always published, still spending a token, so events that follow
   them are skipped.
   - **A stop**, because a skipped stop would cost watchers a one-tile withdrawal.
   - **The change that ends a held run, one per run** (amended 2026-12-06). An accepted `Step`
     accepted while `held` was already set before it (by the press, or an earlier step of the
     same hold) opens a run. The first of a stop, a `Turn`, or a `Move` or `Bump`
     whose direction differs from the previous accepted input's, accepted while `held` is still
     set and before any lock, `arrive`, relocation or release, is exempt. A lock, `arrive`,
     relocation or release with no stop closes the run with no exemption, so Step → release →
     `Face(d′)` publishes one exempt event, not two. A `Jump` does not end a run. Without this, a
     skipped `Turn` leaves watchers drawing an implied step in the old direction and then
     withdrawing it (O2, O5).
   - Exempt events in any window are never more than the moves onto a new tile accepted in it
     (a `Step`, or a `Face` that resolves as a step), plus one; so at most about 5 a second, and
     the hostile ceiling of §8 is unchanged (estimate; a native-host property test holds it).
   - **Steady bumps** publish nothing and spend no token. A bump is steady when the previous
     accepted input was a `Bump` in the same direction from the same tile, with no press,
     release, lock, `arrive` or relocation between (`prev_kind`). It is still applied and still
     renews `held`. Holding a key against a wall therefore publishes one `Bump`, not one a slot.
   - **`stepped_since_press`** (private): an accepted `Face` clears it first; that input or any
     later one that `apply_move` resolves as a step onto a new tile sets it (`Face(d)` with
     `d` = facing, `Step(d)` onto a walkable tile). A turn or a bump never sets it; a `Jump`
     neither sets nor clears it. It is cleared once a release has decided its stop, and whenever
     `held` is cleared. `Stop{Released}` is published only while it is set, so an honest
     facing-direction tap publishes its stop.
   - The cost is a stand at staircase corners (§10).
8. **The tick** (200 ms; idle when the zone is empty, as today):
   - relocation first;
   - one batched update per player character whose state or published `held` changed. `action`
     is `Idle` once the slot has ended, so no row stays at `Walking`; `written_at_ms` is the tick
     time; `held` is re-read after any encounter roll (the tick snapshots intents,
     `movement.rs:684-689`, `:792-795`);
   - then NPC wander, on the same dated columns.
9. **Locks.** A battle start sets the allowance to 2 minus the slots that start in the future,
   floored at 0, clears `held` and emits `Stop{Lock}`.
10. **Disconnect** deletes the rows only when it ends the identity's last live connection, as the
    code does today (`has_live_session` in `server-module/src/lib.rs`); otherwise the rows and
    `move_intent` survive untouched. Amended 2026-12-06: from `wr261204-x` on, the position saved
    for the next join is the private one (`pos`, `zone_id`, `facing` on `move_intent`), read through
    one "authoritative position" helper that falls back to `character` when no intent row exists
    or `MOVE_APPLY` is `tick`. Today `save_last_position` reads the public row
    (`server-module/src/movement.rs`), which after `-x` lags the private state by up to one tick,
    about one tile (estimate). A pending relocation still takes precedence, as today (a whiteout
    heal lands on rejoin). A rule-12 deferred effect is cancelled: the saved tile is the step's
    tile, never a deferred warp's destination.
11. **Abuse.**
    - Speed: the seq guard and `"too early"`.
    - Flooding: the bucket. An idempotent `release_move` means a release flood writes nothing
      public.
    - A lying client (a step, then silence, or a client that crashes mid-walk) shows watchers a
      phantom of at most one tile for at most `HELD_TTL_MS` plus one tick, then a one-tile
      withdrawal. A client alternating one step east and one step west every 1.9 s keeps watchers
      one tile off nearly all the time. Gameplay checks (range, interaction, encounters, warps)
      use the private state, never a watcher's drawing (range and interaction from `wr261204-x`
      on, rule 13; corrected 2026-12-06: today they read the public row).

12. **Effect lead** (ruling M7). A warp or an encounter roll on a step whose slot starts more
    than `EFFECT_LEAD_MS` (150 ms) after now is deferred.
    - The step is applied and dated as usual. The server records
      `pending_effect { kind, due = slot − EFFECT_LEAD_MS, slot }` on `move_intent`.
    - The effect is executed at the first tick or accepted input with `now ≥ due`. With a 200 ms
      tick it lands between 150 ms before the slot and 50 ms after its start.
    - An `enqueue_move` input that arrives before `due` is refused `"effect pending"`.
      `release_move` is still accepted.
    - A disconnect cancels the pending effect. The tick clears it when the zone changes
      (a relocation).
    - The lock allowance is computed at execution, not at accept.
    - The roll happens at execution. A refusal or a deferral therefore tells a client nothing
      about whether the step fires.
    - A player's zone always ticks, so "An empty zone does no work" still holds.
    - Rules 5 and 9 apply at once only when the slot starts within `EFFECT_LEAD_MS` of now.

13. **Range checks are dated like effects** (added 2026-12-06; lands with `wr261204-x`; the
    other-player half amended by `rb-171`, monster-realm#1143). The public `character` row can be a
    few tiles behind the private walk, by the tile changes accepted since the last tick: 1 to 3 for
    an honest walker, up to 5 for a hostile burst (a model of the dating rules, not measured on a
    host). So a range-gated action reads the private positions through rule 10's helper, and no
    action acts on a tile further ahead of the present than a door may (rule 12's timing applied to
    a check). Two predicates in `server-module/src/guards.rs` read the private walk:
    - **A character's own reach** (a shop, a heal, an NPC talk and its conversation steps;
      `standing_for_reach`) is refused `"moving"` through `log_reject` while its latest slot, of any
      kind, starts more than `EFFECT_LEAD_MS` after now, or it owes a warp or an encounter
      countdown; otherwise range is judged on its private tile.
    - **An action one player aims at another** (`challenge_pvp`, `open_trade_session`) judges range
      first, on both private tiles, so a caller out of range gets the range refusal whatever either
      walk is doing. In range it is refused `"moving"` while either character's tile is early
      (`either_tile_is_early`): the slot of the latest accepted move that changed its tile
      (`move_intent.tile_slot_start_ms`) starts more than `EFFECT_LEAD_MS` after now, or it owes a
      warp or a countdown. Turns, bumps and jumps in place never write that column, so a player
      standing on one tile cannot use them to stay `"moving"` to others. `last_position` carries the
      column too, so a rejoin neither hides an unarrived step nor makes turns count.
    - **The tick's live-conversation check** keeps a conversation only while its owner is in the
      NPC's zone, and there while the owner's tile is early or it stands in talk range.

    The cost: a walker who presses talk mid-walk, or within about 400 ms of releasing, is refused
    (estimate); `wr261204-x` records the honest refusal rate, and a stopped walker is never refused.
    A player who takes a real step at least every 399 ms reads `"moving"` to others for as long as it
    walks, and keeps a conversation in its own zone at any distance: an unarrived step still counts.

The server never walks by itself. It takes no step it did not receive (§12).

## 5. Own avatar

Gated requirements (slice `wr261204-x2`):
- **R-tap.** A tap in the facing direction moves at once: own first pixel no later than today's
  plus one frame. A tap in another direction turns only.
- **R-turn-wait.** A tap-turn followed by a tap waits at most `TURN_MS` plus one frame.
- **H4.** Own numbers no worse than today's (§2).

Today's verified behaviour, which R-tap keeps:
- A fresh press sends `Face(dir)` at once, ungated by the hold threshold
  (`client/src/shell/input.ts:162`).
- game-core's `apply_move` has one shared arm for `Step(d)` and for `Face(d)` when the character
  already faces `d` (`game-core/src/world.rs:593-603`): the character steps. `Face(d)` when it
  faces elsewhere turns in place.
- Own first pixel after a keydown, measured: 25–26 ms median at 60 Hz and 49–51 ms at 30 Hz, on
  every link (`docs/remote-timeline.md`, "From rest", the column "A's own first pixel").

Send rule:
- Press: `Face(d)` at once.
- Hold of `HOLD_COMMIT_MS` (150 ms) or more: `Step(d)` on the frame the own predicted slide ends,
  with at most two `Step` calls unsettled (counted by reducer promise). A press `Face` is not
  counted in the cap.
- A new key mid-walk is a fresh press: `Face(d′)` turns in place for `TURN_MS`, then `Step(d′)`.
- No key held (keyup, blur, a frame push, the battle gate): `release_move()`.
- Effect steps (ruling M7): a `Step` onto a warp tile, or onto the encounter countdown's predicted
  stop tile, is not sent while the client's estimated lead exceeds `EFFECT_SEND_LEAD_MS` (100 ms).
  The estimate replays game-core `next_slot` over the client's own steps. A settled step's accept
  time is its promise settle time less half the smallest round trip; an unsettled step's is its
  send time plus half the smallest round trip. It reads nothing from rows. Every other step is
  sent as before, so ordinary walking is not slowed.
- Nothing is sent from reconcile. The warp-tile send guard is kept
  (`client/src/shell/movement.ts:106-128`).
- **A reconnect resets the sender** (added 2026-12-06). Reducer promises never settle after a
  connection drop (ADR-0085), so a count of unsettled `Step` calls carried across a drop would stay
  at 2 and the player could not walk again. A new connection clears that count and the effect-lead
  estimate's samples. When a connection that replaces one this page held finds the old session's
  rows still alive (§4 rule 10), the server may still hold `held`; the client sends one
  `release_move` once the rejoin settles, unless a press has already gone out on the new
  connection. A first connection, such as a second tab, never sends it.
- **The own step onto a door or an encounter is drawn before its effect** (added 2026-12-06).
  Today the door acts at the next tick, so the own slide onto it is drawn first. After
  `wr261204-x` it acts at accept, and the own row with the new zone can arrive within a round trip:
  on a local link under 5% of the slide would be drawn before the map swaps (estimate). The client
  therefore holds the zone swap, and the battle intro of an encounter rolled on that step, until
  the predicted slide ends plus one frame, capped at `STEP_MS` + `TURN_MS` + two frames after the
  row arrives. A press made during the hold is replayed once at release, and refusals of those
  replays are recorded. The hold sits at the one zone-swap entry both warp paths reach. Lands with
  `wr261204-x2`; between `-x` and `-x2` the early swap is a known interval.

Unchanged: prediction through wasm `apply_move`; `SlideClock`; the replay reconcile on the own row
(`client/src/prediction/predictor.ts:265`); named refusals (drop the seq, rebase). The own chain
dates its predicted moves with the same game-core `next_slot`, `ALLOW_MS` included, so the client
and the server cannot date a move differently.

Deleted: the divergence re-issue (`movement.ts:323`), the measured source of every own teleport
(`docs/send-pipeline-depth.md:256`); the slow-link second step and its round-trip samples; the
owed-inputs list.

## 6. Watcher

- **Clock.** One per-connection server clock, sampling write stamps only, never slot times. A slot
  can lead its write by up to `TOO_EARLY`, so a slot stamp would let one walker push every
  watcher's clock. Amended 2026-12-06: it samples the `written_at_ms` of tick-written `character`
  updates in the zone the watcher draws — not inserts, not a zone-changing update, not a
  prefetched or lingering zone. Every measured `Delta` comes from row-update stamps at about 5
  samples a second. Event stamps (`accepted_at_ms`) are added as a source only if `wr261204-y2`
  measures, in one session on every link, a p95 lateness of event stamps no greater than the
  tick rows' over at least 640 samples of each; at 1–3 events per
  walker-second they would tie the 64-sample window to the zone's population (estimate).
  - `offset` = a windowed maximum of stamp − local time, as the earlier record's A2 defines it.
    `lateness` = arrival + `offset` − stamp. `Delta` = p95 of `lateness` over 64 samples; it rises
    at once and falls slowly; floor one frame, cap `STEP_MS`. The percentile is one constant, P95
    until `wr261204-y3` chooses between P75, P90 and P95 by the rule of y3.3.
  - The offset is a receive-only estimate. It reads behind the true offset by the link's smallest
    one-way delay; the bias is the same for every row and cancels in playback.
  - `Delta` is the shared delivery lateness of the zone's tick rows, not this watcher's downlink
    alone. The claim that one jittery walker cannot raise it was falsified on 2026-12-05: one
    walker on a 40–120 ms uplink among 15 raised a local watcher's `Delta` from a median of
    16.7 ms and a p95 of 17.5 ms to 31.4 ms and 43.7 ms (measured, one run;
    `docs/remote-timeline.md`, "One server clock on write stamps", on PR monster-realm#962's
    branch). The median rose under one frame; the p95 by 26 ms. The cause is unknown, and a rig
    cause is not excluded: every page's socket passes through the one test-runner process.
    `wr261204-y2` gates the effect on the other walkers (§16), not the cause.
  - After a path change (a delay switched on mid-session) `Delta` falls slowly: on the first run
    its largest value was still 52–53 ms on the 100 ms link and 75–79 ms on the 150 ms link at
    the second walk, against a bound of 21.7 ms (measured). The synthesis proposed shifting the
    smoothed state with the offset to speed this up; it is not adopted. y2.15 allows 35 s, looser
    than the synthesis's estimate of the clock's return (about 17 s), and the 100 and 150 ms links
    are the foreseeable miss. A miss returns to the operator (R3: stated, not hidden).
  - Render time `t` targets `serverNow − Delta − INTERP_FLAT_BUFFER_MS` (20 ms: the lead
    monster-realm#967 added to the adaptive delay, raised from 10 ms by ruling M10;
    y2.21) for `wr261204-y2`'s slot-dated moves, and
    never decreases (added 2026-12-06). `Delta` rises at once, so the target can step back; render time
    then runs at 0.9 of wall time until it meets the target, and at 1/0.9 when it is behind it after
    a fall, never crossing it. A forward target step larger than `STEP_MS` (a long stall's end) is
    taken at once. A move that starts late is still drawn at `COMPRESS`, but the two never stack:
    the drawn speed against the wall clock stays within [0.9, 1/0.9]. The tick-era
    playback `wr261204-p` keeps behind its flag reads at `serverNow − Delta − STEP_MS`, because a
    tick row's stamp is when its step starts, not when it reaches the tile.
  - Playback on this clock turns on in `wr261204-y2`, never earlier. `wr261204-p` merges the clock
    with the renderer's default left on the adaptive delay, and the battle countdowns read the
    clock. Measured on 2026-12-05: drawing tick-era rows at their write stamps stood still 2.80–3.50
    times a walk on the uneven links against 0.62–1.44 for the adaptive delay. This coincides with
    the server stamping one step in five to seven 400 ms after the last on those links, but the
    measurement did not separate that from two other causes (the hold of render time, and pauses
    the walker's own screen showed). After `wr261204-x` a
    write stamp no longer dates a step; the slot does.
- **Schedule.** A known move starts at `max(slot, previous end, t)` — never in the past, so no
  move begins part-way along its tile. A move that starts late runs at `COMPRESS` (0.9 of its
  duration, 1.11× speed). `COMPRESS` is decided per move: the next move is compressed only if it
  also starts late.
- **Continuation.** While `held` is true and the last known move was a step in that direction,
  draw one implied step at cadence. `held` is read in arrival order; the newest message wins.
  - Never more than one tile past the newest known move (`CONTINUE_TILES` = 1).
  - Only onto a walkable tile; never off a warp tile; never after a pure turn; never past a stop
    bound handed to the watcher. The bound is an input of the watcher (`wr261204-y2`);
    `wr261204-m` supplies `predicted_stop` as that bound once `wr261204-l` publishes the hint.
- **A change event.**
  1. If `from` is ahead of the known tile along `prev_dir`, the moves up to `from` become known.
     They are dated backwards from `from_slot_ms`: `STEP_MS` per step and `TURN_MS` per turn, so
     the step that reached `from` starts at `from_slot_ms − STEP_MS`. They are drawn by the
     schedule rule.
  2. An implied tile on that path is confirmed. An implied tile beyond `from` is withdrawn.
  3. Only then is the change drawn, from `from`.
  4. Placing (amended 2026-12-26, `rb-173`, monster-realm#1110). A `from` behind the known tile or
     off the line of `prev_dir` places the character at once. Otherwise the moves up to `from` wait for
     their dates like a row's: the character is placed only once it is two or more tiles behind a
     tile whose slot is over, after a withdrawal under way has ended, and the moves left are scheduled
     from the placing frame. The distance is measured to the last tile that is due, from where the
     finished moves end while no move is under way. A character that has left keeps the older rule:
     a `from` two or more tiles from the drawn position places it at once.
     Known limits: a walk out and back whose events arrive in one burst is drawn out and then placed
     back; a `StopWarp` that arrives before the other zone's row walks the character to the door, one
     that arrives after it places the character there. The figures behind the rule are an offline
     replay's, and in it recoils on the uneven links rise from 0.28 to 0.37 (60 Hz) and from 0.00 to
     0.19 (30 Hz) a 100 events; no rig night has run on it (the game repo's `docs/remote-timeline.md`).
- **A stop.** Draw to the stop tile at its time, then stand. A stop that arrives after the implied
  step began withdraws it.
- **Held expiry** (`held` false with no stop event): withdraw the implied tile.
- **Withdrawal** slides back along the path at walking speed. Two tiles or more, or a zone change,
  places the character.
- **A row more than one tile ahead** (added 2026-12-06). After `wr261204-x`, two steps accepted
  inside one tick publish as one row two tiles ahead, and steady steps carry no event. A straight
  row k tiles ahead along the facing makes the k − 1 moves before it known, dated back from its
  slot by `STEP_MS` each, and they are drawn by the schedule rule. Only a row that no straight
  walk reaches, or one two or more tiles from where the remote is drawn after back-dating, places
  the character.
- **Zone entry and reconnect.** Rows are level-triggered (tile, slot, `held`), so the watcher
  continues from its first row. A disconnected remote vanishes, as today.
- **No clock sample yet:** draw on tiles.
- **Reduced motion:** the authoritative tile only, no continuation (H7).
- **`__game().why(id)`:** the known moves, the implied tile, what set `held`, the stamps, `Delta`,
  the branch taken this frame and the last cause. Recorded rows and events replay through the pure
  watcher and reproduce its positions.

## 7. Tunables

| Name | Value | Why | What gates it |
|---|---|---|---|
| `STEP_MS` | 200 ms | unchanged | 5.00 tiles a second |
| `TURN_MS` | 150 ms | shortens tap-turn → tap | R-turn-wait |
| `HOLD_COMMIT_MS` | 150 ms | the tap/hold split, unchanged (`client/src/prediction/heldKeys.ts:36`) | R-tap |
| `ALLOW_MS` | 50 ms | keeps ruling M3's dating inside ruling M4's warning, which with no move starting in the past is acceleration: the more a step is back-dated, the more often a watcher draws it as a compressed catch-up. Model: against 0 ms, stand-stills are similar (0.27 against 0.30 per walk on 20–140 ms) and a release comes to rest 10–14 ms sooner. 0 is the fallback. It also caps how far a later held step is back-dated (ruling M9): in `wr261204-y6`'s replay of the watcher, a cap of 75 gained mainly on 20–140 ms uplinks, for more compressed moves and recoils | stand-stills; compressed share |
| `LATE_STEP_SPAN_MS` | 200 ms (`STEP_MS`) | a held step more than a whole step late (a stall, a wait for a warp or the lead) starts when it arrives; its back-dating tapers from `ALLOW_MS` to 0 over the next `ALLOW_MS`, so no start jumps. A judgment, unmeasured | compressed share on even links |
| `COMPRESS` | 0.9 | 0.85 drew 1.18× (model), outside a narrow band | compressed share |
| `HELD_TTL_MS` | 2,000 ms | covers a 1 s stall: withdrawals 100 of 100 → 0 of 100 (model). Cost: a lost release keeps its phantom for 2 s | the 1 s, 2.5 s and lost-release rows |
| `TOO_EARLY` | 2·`STEP_MS` + `TURN_MS` = 550 ms | the unsettled cap plus one turn: no honest refusal | the "stall, then a turn" row |
| Event bucket | 3 a second, burst 4; stops and the one change that ends a held run exempt; steady bumps publish nothing | bytes at 48 of 50; exempt events ≤ accepted `Step`s | the byte bot; the exemption property test |
| `EFFECT_LEAD_MS` | 150 ms | ruling M7: a door or an encounter acts at most this long before its slot | effect lead on the stall rows and the hostile burst |
| `EFFECT_SEND_LEAD_MS` | 100 ms | the client holds an effect step back before the server has to defer it; 50 ms of margin for the estimate's error (model) | deferral share; own pause |
| `CONTINUE_TILES` | 1 | ruling M2 | recoil maximum |
| `Delta` | p95 of 64 (`DELTA_PERCENTILE`), one frame … `STEP_MS` | the approved clock, on tick-row write stamps | `Delta` per link (`wr261204-p` records, `wr261204-y2` gates); the crowd row (§16); the percentile by y3.3 |
| `INTERP_FLAT_BUFFER_MS` | 20 ms | the operator's lead for a late final row (monster-realm#967), 10 ms until ruling M10 raised it for both renderers (`wr261204-y7`) | y2.8's first-pixel bounds (20 of their 35 ms above those of 2026-12-05, §16) |
| Unsettled cap | 2 `Step` calls | three in flight measured NO-GO (`wr261204-n`) | own-avatar numbers |

## 8. Bandwidth and commit rate

Inputs:
- Measured: tick rows cost a subscriber 1,572–2,094 B/s at 15 walkers and 4,840 B/s at 48; a
  small event transaction costs 81–83 B (`docs/remote-timeline.md`, "Bytes per walker").
- Estimate (a fit to those points; the doc states 80 to 100 B/s per further walker): 0.85 KB/s
  plus 0.077 KB/s per walker.
- Estimate: 0.085 KB/s per walker with the two new columns; a `move_event` 83–95 B.
- Model: 2 events per straight walk and 4 with a turn, so 1–3 events per walker-second while
  walking.

| | 15 of 50 walking | 48 of 50 walking | Public commits per zone per second (15 / 48) |
|---|---|---|---|
| Today (measured) | 1.6–2.1 KB/s | 4.84 KB/s | 5 / 5 |
| Approved `wr261204-q` (bytes measured; commits are arithmetic, 5 + 5 per walker, and arrived as 72–74 and 177 messages a second) | 7.7–8.3 KB/s | 24.3 KB/s | 80 / 245 |
| Every step at accept (estimate) | 0.85 + 75×(0.10–0.13) = 8.4–10.6 KB/s | 0.85 + 240×(0.10–0.13) = 25–32 KB/s | 75 / 240 |
| **This design (estimate)** | 0.85 + 15×0.085 + 15×(1–3)×(0.083–0.095) = **3.4–6.4 KB/s** | 0.85 + 48×0.085 + 48×(1–3)×(0.083–0.095) = **8.9–18.6 KB/s** | 5 + 15×(1–3) = 20–50 / 5 + 48×(1–3) = 53–149 |

- H5's 20 KB/s per client holds at 48 of 50 walking for honest play, up to the bucket rate of 3
  events a second (estimate).
- Platform-wide (1,000 players, 30% walking; estimate): 500 + 300×(1–3) = 800–1,400 public commits
  a second against 500 today, 1.6–2.8×.
- A hostile zone is not inside the budget. Stops are exempt from the bucket (so is one run-ending
  change per run, never more than the accepted steps, §4 rule 7), and a tap-walking bot
  can cause one stop per step, at most 5 a second: 5×95 B = 475 B/s per bot (estimate). A zone of
  48 such bots costs each subscriber 0.85 + 4.08 + 48×0.475 = 27.7 KB/s (estimate). With stops
  inside the bucket the ceiling is 18.6 KB/s, at the price of §4 rule 7's withdrawal (§14 item 10).
- A steady step is confirmed to watchers up to one tick later than an event would confirm it. In
  both models this is not visible: the implied step covers it.

## 9. Scenario walk (model figures)

Every figure in this section is a **model** figure: an estimate until the rig measures it. The
tables use the final review's independent model (200 walks per cell, 20 steps, release at a random
phase, one link per cell with the same delay up and down, 60 Hz). 30 Hz matches, except the first
pixel, which is 16–18 ms later. The design's own model agrees within 2× except where noted below
the table.

| | local | 100 ms | 150 ms | 40–120 ms | 20–140 ms |
|---|---|---|---|---|---|
| Keydown → watcher's first pixel, mean (ms) | 21 | 219 | 318 | 168 | 161 |
| Release → watcher at rest (ms) | 118 | 306 | 412 | 289 | 328 |
| Turn press → first pixel in the new direction (ms) | 288 | 484 | 584 | 481 | 514 |
| Case 1 (late, held): stand-stills per walk, ≥ 50 ms / ≥ 100 ms | 0 / 0 | 0 / 0 | 0 / 0 | 0.11 / 0 | 0.33 / 0.05 |
| Case 2 (late, turned): recoils per 100 turns, ≥ 3 px / ≥ ¼ tile | 0 / 0 | 0 / 0 | 0 / 0 | 0.5 / 0 | 1.0 / 0 |
| Case 3 (standing) | stands | stands | stands | stands | stands |
| Case 4 (walked, stopped): recoils per 100 stops, ≥ 3 px / ≥ ¼ tile (largest, tiles) | 0 / 0 | 0 / 0 | 0 / 0 | 0.5 / 0.5 (0.27) | 3.0 / 0.5 (0.29); at 30 Hz 2.5 / 1.0 (0.45) |
| `"too early"` refusals; end tile differs | 0; 0 | 0; 0 | 0; 0 | 0; 0 | 0; 0 |
| Moves drawn compressed (1.11×) | 0% | 0% | 0% | 20–34% | 20–34% |

Where the two models differ:
- The stand-still row above is raw. The design's own model counts excess stand-stills (§17,
  slice 0) and gives 0.12 on 40–120 ms and 0.27 on 20–140 ms.
- Recoils per 100 stops at ≥ 3 px on 40–120 ms: 2.0 in the design's model, 0.5 in the review's.
- Recoils per 100 turns at ≥ 3 px: 2.0–2.5 in the design's model, 0.5–1.0 in the review's.
- Largest recoil on 20–140 ms: 0.41 tile in the design's model.
- p95 first pixel, design's model only: 219 ms on 40–120 ms, 237 ms on 20–140 ms.
- Compressed share, design's model: 23–38% on 40–120 ms, 22–30% on 20–140 ms.
The design's model is the more pessimistic on recoil. Neither is more optimistic than the other
elsewhere.

Stalls and loss (model; the walker's uplink frozen, then released, on an otherwise local link, so
the times below carry no link delay; on a slower link add the watcher's one-way delay and
`Delta`):

| Row | What the watcher sees | Refusals per walk |
|---|---|---|
| 1 s stall, key held | walks one implied tile, stands for about the stall, then catches up compressed; **0 withdrawals** | 0 |
| 1 s stall, key released inside it | stands; at rest 1,120–1,420 ms after the release; 0 recoil | 0 |
| 1 s stall, then a turn | stands 1.0–2.2 times; at rest 360–520 ms after release | 0.95 local, 0.20 on 40–120 ms and 0.18 on 20–140 ms under a 400 ms bound. §4 rule 4's 550 ms bound is sized to clear this (lead 400 − round trip, plus `TURN_MS`). Neither model re-ran it; the rig row decides |
| 2.5 s stall, key held | **one tile withdrawn, 100 of 100**, when `held` expires | 0 |
| Lost release or a crash mid-walk | a one-tile phantom for 2,064–2,083 ms, then a one-tile withdrawal, 100 of 100 (by design) | 0 |

Effect lead (model; the review's model, 60–400 walks per cell, 60 Hz, 30 Hz the same; the watcher
is not modelled). Effect lead = slot start − the time the door or encounter acts. Rows: a 1 s
stall with the effect on the first, second or third step after it, three steps later, and after a
stall then a turn. The table gives the worst lead over those rows, in ms.

| Option | local | 100 ms | 150 ms | 40–120 ms | 20–140 ms | Honest `"effect pending"` or `"too early"` refusals | Own pause added after a stall | Hostile burst |
|---|---|---|---|---|---|---|---|---|
| No rule | 546 | 350 | 250 | 425 | 449 | 0 | 0 | 549 |
| The client holds back every step | 200 | 200 | 200 | 200 | 200 | 0 | 43–254 ms | 549 |
| The server defers the effect | 150 | 150 | 150 | 150 | 150 | up to 11.7 per walk on a local link; 0 at 100 and 150 ms | about 0 | 150 |
| The server refuses the step | 150 | 150 | 100 | 150 | 150 | 13.6 per walk on a local link; 0.4–1.1 elsewhere | 243–330 ms | 150 |
| The client holds back effect steps only | 200 | 200 | 200 | 200 | 200 | 0 | 43–254 ms | 549 |
| **Client holds back effect steps + server defers (this design)** | 149 | 150 | 145 | 150 | 149 | 0.00 | 43–254 ms | 150 |
| Client holds back effect steps + server refuses | 100 | 100 | 100 | 150 | 142 | 0.12–0.14 per walk | 200–384 ms | 150 |

- The 200 ms floor of the client-only rows is the second step sent before the stall began: it
  arrives with the first and is dated 200 ms ahead. In this design the server defers that step's
  effect (100% of the time on a local link, 84–94% on uneven links) with no refusal; no other
  honest effect step is deferred (model: 0–1%).
- The own pause comes once, before the door or predicted-encounter step after a stall: 254 ms on a
  local link, 114 ms at 100 ms, 43 ms at 150 ms, 175–200 ms on uneven links; 0 elsewhere.
- The worst lead with no rule is 546 ms, not 400 ms: a stall followed by a turn adds `TURN_MS`.

The scenario matrix (criteria R2), what a watcher sees:

| Scenario | Watcher sees | Worse on |
|---|---|---|
| Start from rest | a `Move` event; first pixel one transit + `Delta` after the walker's | uneven links: later, then compressed |
| Steady walk | contiguous steps from tick rows; the implied step covers a late row | 20–140 ms: 0.33 stand-stills per walk |
| Stop on open ground | `Stop{Released}`: the exact tile | jittery links: the recoil of case 4 |
| Stop at a wall | the walkable test ends the continuation; exact | none |
| Turn, reverse | confirm or withdraw the implied tile, then the turn from `from` | jittery links: the recoil of case 2 |
| Tap-to-face | a `Turn` event; no continuation after it | none |
| Late step, key held | keeps walking one tile | a stall: stands after one tile |
| Late step, key released | stops on the tile | a release that crosses late: recoil |
| Warp | no continuation off a warp tile; the row leaves the zone | after a stall: acts up to 150 ms early (§10) |
| Encounter stop | `Stop{Encounter}` gives the exact tile; `predicted_stop` bounds the continuation once `-l`/`-m` are built | before `-l`: the release race applies |
| Battle start mid-walk | `Stop{Lock}`; the allowed moves finish | 150 ms: the own slide-back of §10 |
| Zone entry beside a walker | continues from the first row | on tiles until the first clock sample |
| Reconnect mid-walk | vanishes, reappears on the saved tile (as today) | all |
| Reduced motion | tiles only | none |

Worst cells: the lost release (a 2 s phantom); a stall longer than `HELD_TTL_MS` (one tile
withdrawn); a release inside a stall (about 1 s standing); the 20–140 ms link (recoil of a quarter
tile or more on 0.5–1.0 per 100 stops).

## 10. What it does not fix

- **Transit.** A remote trails the walker's screen by one-way + one-way + `Delta`: about 1.5 tiles
  at 150 ms each way (estimate).
- **Inherent recoil.** At a slot end the watcher must decide before a release or a turn has
  crossed both links. When uplink plus downlink jitter exceeds `Delta` in that window, the implied
  tile is withdrawn. Only a larger `Delta` or no continuation (ruled out, M2) removes it. Model:
  0.5–3 per 100 stops at ≥ 3 px on jittery links; 0.5–1.0 per 100 at a quarter tile or more.
- **Stalls.** Nothing crosses a stalled link. A stall longer than `HELD_TTL_MS` withdraws one
  tile.
- **A lost release, a crash, a lying client.** A phantom of one tile for about 2 s (§4 rule 11).
- **Catch-up.** Late moves are drawn at 1.11× on jittery links (model: 20–38% of moves).
- **Effects ahead of the slot.** A door or an encounter acts at most 150 ms before its slot
  (§4 rule 12), where without the rule it could act up to about 550 ms early after a stall
  (model). The cost: after a stall the walker's own avatar pauses once, for 43–254 ms (model),
  before a door step or a predicted-encounter step only. Ordinary steps are unaffected. A hostile
  client that sends a burst is held to the same 150 ms by the server's deferral.
  Between `wr261204-x` and `wr261204-l` only doors are held to 150 ms: the per-step encounter roll
  still runs at accept, so an encounter can act earlier than that until `-l` builds its deferral.
- **Links slower than 150 ms each way.** Not gated; the rig reports them. Model at 250 ms each
  way: first pixel 519 ms; 4.9 stand-stills per walk; recoils of 3 px or more on 38 per 100 stops
  and 77 per 100 turns. The own avatar walks at about 4.0 tiles a second there (model), because
  the unsettled cap binds above a 400 ms round trip; today's cap is the same.
- **Own avatar.** The walk-start pause at 150 ms (measured 64 of 200) and the slide-back when a
  battle starts under a second step both stay.
- **Commit rate.** Public commits rise 1.6–2.8× (estimate, §8).
- **A hostile zone's bytes.** Tap-walking bots exceed the 20 KB/s budget (estimate, §8).
- **Leak.** The held direction is public at once.
- **Staircase corners.** 3 events a second is the bucket's publication rate, not an honest
  ceiling: a rolling-key staircase reaches about 5.7 change events a second. The exempt `Turn`
  takes the token and the `Move` after it is mostly skipped, so a watcher draws the new leg from
  the tick row: an extra stand of 0–200 ms (mean about 100 ms, estimate) at most corners (§4
  rule 7). Recorded in `wr261204-y2`, not gated.
- **A shared `Delta`.** One jittery walker can raise every watcher's `Delta` in its zone (§6).
  Its effect on the other walkers is gated (§16); its cause is not yet known.
- **Model blind spots.** Frame jitter and crowds.

## 11. Mechanism baseline and count

Baseline, today, fixed before counting: **31**.
- Server (9): S1 queue and cap, S2 seq guard, S3 tick drain, S4 publish queue and ack, S5 standing
  write, S6 lock allowance, S7 relocation first, S8 `set_move`, S9 `clear_queue`.
- Own avatar (11): C1 press `Face`, C2 hold commit, C3 ack-paced sender, C4 slow-link step, C5
  owed inputs, C6 divergence re-issue, C7 drain before re-issue, C8 warp guard, C9 replay
  reconcile, C10 refusal drop, C11 `SlideClock` snaps.
- Remote (11): R1 ring, R2 jitter average, R3 adaptive delay, R4 interpolation, R5 `walkOf`, R6
  `continueWalk`, R7 `slewToward`, R8 snap or place, R9 no-backward guard, R10 reduced motion, R11
  the Idle→Walking override.

This design as first written: **32** by the same counting (36 as amended, below).
- Server (13): kept S2, S4, S5, S6, S7; new `next_slot`, `"relocating"`, the change event,
  `release_move`, held and its expiry, the bucket, `written_at_ms`, the deferred effect.
- Own avatar (9): kept C1, C2, C8, C9, C10, C11; new the cadence sender, the release sender and
  the effect-step hold.
- Remote (10): kept R8, R10; new the write-stamp clock, the no-past schedule, the continuation,
  change-path resolution, the stop clamp, the withdrawal slide, arrival-order `held`, the
  no-sample fallback.

Amended 2026-12-06: **36**. Two server mechanisms are added: the run-ending exemption with the
steady-bump rule (§4 rule 7; one classification on `prev_kind` and a run-open flag), and the
`"moving"` range rule with its position helper (§4 rule 13). Two client mechanisms are added: the
render clock that never decreases (§6) and the own effect hold (§5). Four change existing paths
and add none: the disconnect save reading the private position (rule 10), the clock's sample
filter (§6), the reconnect reset of the sender (§5) and row back-dating, which reuses the event
back-dating rule (§6).
Not counted, because none survives `wr261204-z`: the flags that keep each previous behaviour as a
way back (§17), the adaptive delay among them.

**No reduction: five more than today.** 36 against 31, and the independent review counted 32–34
before the effect-lead rule added two. What the rewrite buys is behaviour, not fewer parts:
- a release signal and exact stops (case 4);
- a one-tile continuation that needs no timing guess (case 1);
- input changes published at accept, with no tick wait;
- a clock no walker can push through a slot stamp (one jittery walker can still raise `Delta`, §6);
- one place that explains a drawn position (`why()`), and replay.

## 12. Options considered and rejected

- **The server walks by itself** (runs under a lease, or a borrowed step while `held`). A late
  release makes the server act — encounters, warps — on tiles the walker never drew (G1); today
  that count is 0. A keyup inside a stall walks up to three undrawn tiles under a four-tile lease.
  A borrowed step is wrong on 1.4–2.4% of uneven-link stops (estimate) and in every stall. All
  three designs of this kind were withdrawn by their own authors after review.
- **Never drawing ahead of the last known move.** "Late" and "stopped" then look the same: the
  remote stands whenever a step is more than about 0.1–0.2 s late. Case 1 is hidden behind a
  buffer, not removed. Overruled by ruling M2.
- **Publishing every step at accept.** 8.4–10.6 KB/s at 15 of 50 and 25–32 KB/s at 48 of 50
  (estimate), over the 20 KB/s budget near 36–38 walkers, and about three times the public
  commits. Ruled out by M5.
- **A per-input intent event with owner-timeline drawing** (the approved `wr261204-q`). Measured
  7.7–8.3 KB/s at 15 of 50 and 24.3 KB/s at 48 of 50, crossing the budget at about 39 walkers;
  it carries no release, so it leaves the four cases as they are.
- **A 50 ms tick.** Four times the scheduled reducer cost, with nothing to gain once a step is
  applied at accept.
- **Three inputs in flight.** Measured NO-GO: a walk-start pause in 194 of 200 presses at 150 ms
  each way (shipped: 64); the paced variant stands still in 3 of 52 held walks
  (`docs/send-pipeline-depth.md`).
- **A large lateness allowance** (75–150 ms). The cost is ruling M4's acceleration: with no move
  starting in the past, a step back-dated past the watcher's render time is drawn compressed, not
  skipped. In `wr261204-y6`'s replay of the watcher, an allowance of 75 ms dated the way x.1 dates
  50 ms leaves more stand-stills than ruling M9's capped rule at 50 ms in every jittery cell, and
  capping at 75 ms instead of 50 gains mainly on 20–140 ms uplinks, for more compressed moves and
  recoils.
- **The held bit on the tick row alone, as the end state.** It fixes case 4 on even links and
  leaves response time and the uneven-link pauses where they are. It is kept as the first build
  stage (`wr261204-w`), not as the design.
- **Holding back every step while the lead is high** (to bound the effect lead on the client
  alone). It adds pauses to ordinary play: on a 20–140 ms link, 1.9 stand-stills of 50 ms or more
  per walk at a 100 ms threshold, 1.0 at 120 ms and 0.25 at 150 ms (model), because ordinary
  jitter already produces leads of 79–119 ms. It also leaves a hostile burst at 549 ms.
- **The server refusing an early door or encounter step.** A refused client resends, which gives
  13.6 refusals per walk on a local link (model). A refusal also tells a client that the step
  would have fired, so it could avoid or re-roll encounters.
- **The server deferring alone, with no client rule.** Up to 11.7 refusals per walk on a local
  link (model): the client keeps sending into the pending effect.
- **A WebTransport relay** (unreliable datagrams beside the socket). SpacetimeDB delivers over one
  WebSocket at the pinned version, so a relay is a mechanism the platform does not have (H6) and a
  second server between the client and the module. The measured delay is the tick wait and the
  display buffer (§2), not stalls on the socket. Not modelled.

## 13. Recorded decisions to amend (each lands with the slice that builds it)

By `docs/DECISIONS.md` title:
- **"Movement is public; only the raw input queue is private"** (titled "Movement intent is private; the tick publishes it" until monster-realm#983, 2026-12-11) — amended. The authoritative walk state
  is private and written at accept; `character` stays tick-only; `move_event` per input change is
  the one public accept-time write besides a warp's `arrive`. This narrows the exception approved
  for the intent event. Lands with `wr261204-x` (private state) and `wr261204-y` (the event).
- **"Held keys: commit threshold and warp continuity"** — amended. A release sends `release_move`;
  it cancels nothing, so "a step cancelled on keyup" stays ruled out. The cadence sender with at
  most two `Step` calls unsettled replaces one in flight plus the slow-link step. `TURN_MS` is
  added. Three in flight stays ruled out. Lands with `wr261204-w` (release), `wr261204-x`
  (`TURN_MS`) and `wr261204-x2` (the sender).
- **"Remote interpolation: adaptive delay; hold, except a bounded continued walk"** — replaced:
  the write-stamp clock and `Delta`, merged with the adaptive delay still drawing (`wr261204-p`);
  the `held`-gated continuation (`wr261204-w`); playback on the clock, the dated schedule and the
  one-tile bound (`wr261204-y2`).
- **"Battle lifecycle and PvP"** — the lock allowance is counted from future slots, not from the
  queue length. Lands with `wr261204-x`.
- **Kept:** "Bounded client prediction" (its bound becomes the unsettled cap when the queue is
  deleted, `wr261204-z`); "A fainted party whites out: a free heal, and a relocation only the tick
  applies"; "An empty zone does no work; no state depends on a tick having run"; "Rules are
  written once, in game-core".
- **Ruling #947** reads "not continued once released" (§14 item 9).
- ARCHITECTURE "Movement" and "Rendering" follow each slice.

## 14. Decided items and what stays provisional

The operator decided these on 2026-12-05 (ruling M7). Items 1–11 were put as questions with a
recommendation; the recommendation was accepted except where a caveat is noted.

1. **`HELD_TTL_MS`: 2,000 ms.** Provisional: re-read after `wr261204-y2` measures the 1 s, 2.5 s
   and lost-release rows.
2. **Inherent recoil on jittery links: accepted** (model: a quarter tile or more on 0.5–1.0 per
   100 stops; none on even links). It is the price of ruling M2's continuation.
3. **Catch-up at 1.11×: accepted.**
4. **Public commits 1.6–2.8× (estimate): accepted.** Provisional on the reducer-thread and tick
   numbers `wr261204-x` and `-y` measure.
5. **The held direction is public at once** (M7, stated outright).
6. **Effects ahead of the slot: at most 150 ms** (M7's caveat). This replaces the question of
   accepting 400 ms or refusing the step: §4 rule 12 defers the effect on the server, and §5
   holds the effect step back on the client, where the encounter countdown's prediction helps as
   the ruling asks. Provisional: `EFFECT_SEND_LEAD_MS` (100 ms) is raised if more than 2% of
   honest effect steps are deferred (§16).
7. **`TURN_MS`: 150 ms.**
8. **`ALLOW_MS`: 50 ms** (M7, stated outright). 0 stays the fallback.
9. **PR monster-realm#953 is closed when `wr261204-w` merges, and ruling #947 reads "not
   continued once released".**
10. **Stops are always published.** The byte bot in `wr261204-y` measures the hostile case
    (estimate: 27.7 KB/s with 48 tap-walking bots, §8). The third option — publish `held` as true
    only once a hold-committed `Step` is accepted, so a tap is never continued and needs no stop
    event — is modelled only if that measurement is over budget.
11. **`wr261204-l` and `-m` stay after `wr261204-y`.** `-l` rewrites the tick code `wr261204-x`
    replaces and emits `Stop{Encounter}` through `-y`'s event.
12. **The countdown's blind bound: `ENCOUNTER_HORIZON`, set from the rig. Provisional.** This item
    was not among the eleven the operator was shown; it is decided here under "use your best
    judgement". The approved countdown hides the budget until it is within M + 1 costed steps and
    holds a fire for M + 1 inputs, M being the inputs a client can have sent without seeing the
    newest state (2). With publication on the tick, a client's newest row is up to a tick plus a
    round trip old. Model: the inputs accepted past the newest row a client has seen number 2 on
    even links, 3 on 40–120 ms and 4 on 20–140 ms. The reveal and the grace are therefore 3 to 5
    steps, depending on what the rig measures on the gated links (`wr261204-x2.6`). The 150 ms
    effect-lead rule does not change this count: it is bounded by the unsettled cap and the tick.
    If the rig gives a reveal and grace of more than 5 steps, the question comes back to the
    operator before `wr261204-l` is built.
13. **Kept as recorded until evidence decides them** (ruling M8). The 2026-12-06 synthesis rated
    these changes weak, so the record stands as written:
    - relative gates ("no worse than …") are read literally (except ruling M10's three-arm verdict,
      `wr261204-z1` z1.10);
    - reduced motion draws the authoritative tile only (§6);
    - DECISIONS "Held keys…" and gamepad requirement gp-1.3 (a larger other axis breaks the hold);
    - DECISIONS "a breached budget becomes a follow-up";
    - "drawn at, or minimally behind, the server's present" (the earlier record, §0);
    - ruling M6's reading (a tap of a different direction turns) applies to mid-walk presses;
    - a disconnect cancels a pending warp (§4 rules 10 and 12), rather than saving its destination.
    Any of these may be overturned when it blocks a slice: the slice parks, names the item, and
    raises a decision issue with the measurement that blocks it.

## 15. Attribution

Six designs were written independently under different conditions, each reviewed and refined;
a judge synthesised; an independent red team and an intent review examined each synthesis; the
operator ruled on the central fork.

| Source | Adopted | Rejected |
|---|---|---|
| Failure-and-abuse lens | `next_slot`; the cadence sender; `why()`; `"relocating"`; a release event only after a step | a public row per step |
| Investigation-grounded | `held` as a level on the row; an idempotent release; arrival order; expiry; re-read after the roll; the first build stage (`wr261204-w`) | a half-tile cap; a crowd switch |
| Shipped-games research | change-only events; the exact stop; the bucket; the evidence that the divergence re-issue causes every teleport | a cap of three in flight; a start guard |
| Unbiased | `written_at_ms` | an 80 ms commit point |
| Established-netcode research | a private server-side `held`; the stamp filter; the reduced-motion arm | a borrowed step; a 50 ms tick |
| Watcher's-eye lens | the perception thresholds (3 px, a quarter tile, 50 ms); a named stop cause | server-walked runs |
| Judge (synthesis drafts) | apply at accept; dating; the place rule; the change/steady split; the one-tile bound | per-step publication; no continuation; a 600 ms expiry; a lead cap; a 150 ms allowance; 0.85 compression |
| Red team | the effect-lead model and its two-part rule; write stamps only; `Idle` at slot end; the longer expiry; the `"too early"` bound; self-sufficient events; the same-direction allowance; 0.9; the stall and stall-then-turn rows; gates with margin | dropping the implied tile on a stale row (it brings back the stall withdrawal) |
| Intent review | a fixed mechanism baseline; trade-offs stated; falsifiers that can fail | — |
| Operator | rulings M1–M7 (M7: the 150 ms effect lead, `ALLOW_MS` 50, the public held direction) | — |

Most valuable: the failure-and-abuse lens, then the investigation-grounded design. Most marginal:
the watcher's-eye lens, whose thresholds alone survived. Calibration: all three server-walked
designs were abandoned by their own authors after review, and the first synthesis was overturned
by the operator on the central fork.

## 16. Falsifiers

Each is measured on the rig and can fail there.

| Claim | Wrong if |
|---|---|
| The continuation removes mid-walk pauses | more than 3 walks in 100 with an excess stand-still on an even link (ruling M10), above 0.2 on 40–120 ms or above 0.5 on 20–140 ms |
| Recoil is rare and small | any recoil of 3 px or more on an even link; a quarter tile or more on over 1 per 100 stops or turns on 40–120 ms, or over 2 per 100 on 20–140 ms; any recoil over 0.5 tile outside the 2.5 s and lost-release rows |
| A stall under the expiry withdraws nothing | any withdrawal in the 1 s stall row with the key held |
| A stall over the expiry costs one tile, once | in the 2.5 s row or the lost-release row (both on a local link), more than one tile withdrawn, or a withdrawal that begins later than 2.3 s after the walker's last accepted input (expiry 2,000 ms + at most one tick + a frame) |
| Honest play is never refused `"too early"` | any `"too early"` in an honest row, the "stall, then a turn" row included |
| Events are self-sufficient | a turn drawn from a tile other than its `from`, or a watcher's end tile that differs from the walker's |
| The allowance does not show as acceleration | a compressed share above 45% on a jittery link, or above 2 % at 60 Hz or 4 % at 30 Hz on an even link (ruling M10) |
| A change reaches the watcher in one transit plus `Delta` | at 60 Hz, a mean keydown → first pixel over 65 ms local, 270 ms at 100 ms, 370 ms at 150 ms or 220 ms on the uneven links, or a p95 over 275 ms on 40–120 ms or 305 ms on 20–140 ms (20 ms more at 30 Hz; each 35 ms above the bounds of 2026-12-05: 10 ms for the flat buffer of 2026-12-06, and ruling M10's 25 ms, 10 for the buffer's raise to 20 ms and 15 judged too tight) |
| A door or an encounter acts at most 150 ms early | an effect lead outside −60 to 150 ms in any stall row, on any link, at 30 or 60 Hz, a walk that ends on a door tile included; or over 150 ms in a hostile burst of 8 steps 20 ms apart |
| The client's hold keeps honest play clear of the server's deferral | any `"effect pending"` refusal in an honest row; or more than 2% of honest effect steps deferred, the second step sent before a stall excepted (model: 0–1%; if it fails the estimate is leaking lead, and the margin is raised) |
| The hold costs one short pause and nothing in ordinary play | an own pause over 300 ms before an effect step after a stall; or any added own stand-still in ordinary walks on the 40–120 ms or 20–140 ms link |
| One jittery or hostile walker does not disturb the others (replaces "`Delta` is downlink-only", falsified 2026-12-05, §6) | in the fifteen-walker test on the post-`wr261204-x` server, with 1 or 3 walkers on 40–120 ms uplinks, or 1 hostile walker on a 20–400 ms uplink sending at the seq-guard and bucket limits, the local watcher draws the undelayed walkers with more than 3 walks in 100 with an excess stand-still (ruling M10) or any recoil of 3 px or more |
| Bytes | over 6.5 KB/s at 15 of 50, or over 19 KB/s at 48 of 50 |
| The own avatar is no worse | any H4 number worse than §2's, or a tap-turn → tap wait over `TURN_MS` plus one frame |
| The models | rig and model differ by more than 2× on stand-stills or recoils → re-plan before the next slice (since ruling M10 it does not block the switch-on; `wr261204-y8` raises it to the operator and `wr261204-z` waits on the answer) |

Three properties hold by construction in the pure watcher and in game-core, and so are
unit-tested, not offered as falsifiers: no move is scheduled to start in the past; scheduled
speed never exceeds 1/`COMPRESS`; a tap in the facing direction steps. A frame hitch can still
shorten what a screen shows; the rig's recoil and stand-still counts catch that. The quarter-tile
bound on 20–140 ms is 2 per 100 because the models give 0.5 at 60 Hz and 1.0 at 30 Hz, a cell is
200 walks, so one event is 0.5 per 100, and 2 is the model's worst figure doubled, the same factor
as the re-plan rule. The 20–140 ms stand-still bound is 0.5 because the models give 0.27–0.38, and a
bound of 0.4 would leave no margin; today's measured figure on the milder 40–120 ms link is
0.9–1.0. Since ruling M10 these falsifiers, the models row included, are recorded beside a
three-arm night's verdict (`wr261204-z1`, z1.10) and do not by themselves keep the watcher off: it
is switched on when that verdict favours it (`wr261204-y8`). A models ratio over 2× still goes to
the operator before `wr261204-z`.

## 17. Build order (slices in `M-weekly-review-2026-12-04.spec.md`)

Every rig gate runs on the local, 100 ms, 150 ms, 40–120 ms and 20–140 ms links and the stall
rows, at 30 and 60 Hz. The previous behaviour stays behind a flag until the last slice, so each
kill criterion has a real way back.

0. **`wr261204-v` — rig rows and `why()`.** Adds the 20–140 ms link; the stall rows (1 s held, 1 s
   released, "stall, then a turn", 2.5 s) and the lost-release row, all on an otherwise local
   link; recoils at 3 px and at a quarter tile; the compressed share; `Delta` per link; the
   multi-walker `Delta` test; commits per second. "Excess stand-stills" is defined there: drawn
   stand-stills of 50 ms or more on the watcher, minus those the walker's own screen showed in the
   same walk. Gate: reproduces today's table. Kill: stop.
1. **`wr261204-p` — one server clock on write stamps** (rewritten in place; amended 2026-12-06,
   ruling M8). Adds `character.written_at_ms` and the clock; the battle countdowns read it; the
   renderer's default stays the adaptive delay until `-y2`. Gate: p.3, p.8, p.9 (the offset; the
   default flag draws exactly what `master` draws). `Delta`'s bounds are recorded here and gated in
   `-y2`, because nothing draws by `Delta` until then. Kill: the slice parks; nothing drawn has
   changed.
2. **`wr261204-w` — `held`, `release_move` and expiry on tick rows.** `held` and `held_until_ms`
   are added to `move_intent` itself, set at accept and published by the tick. Master's continued
   walk is gated on the row's `held`. Replaces `wr261204-s` and PR #953. Gate: overshoot 0 of 150
   on even links; the 100 ms-gap e2e 10 of 10, unrelaxed. Kill: master's renderer.
3. **`wr261204-x` — the server applies a step at accept.** Server and game-core only; the client
   keeps its ack-paced sender and `-w`'s renderer, and the tick drain stays behind a flag. It
   also defers a door that would act more than 150 ms early (§4 rule 12), saves the private
   position on disconnect (rule 10) and dates range checks (rule 13). Gate: 0 `"too early"`;
   door lead at most 150 ms; the own avatar and the watcher no worse than `-w`. Kill: the flag.
4. **`wr261204-x2` — the cadence sender.** Client only; it holds a door step back while the
   estimated lead is over 100 ms, resets on a reconnect, and draws the own step onto a door or an
   encounter before its effect (§5). Gate: every H4 number; R-tap; R-turn-wait; 0 `"too early"`
   and 0 `"effect pending"`; the watcher no worse. Kill: the ack-paced sender, by its flag.
5. **`wr261204-y` — `move_event`.** The table, the bucket (with rule 7's run-ending exemption and
   steady bumps) and the per-zone subscription; nothing drawn changes. Replaces the server half of `wr261204-q`. Gate: bytes. Kill: park and re-plan.
6. **`wr261204-y2` — the watcher of §6.** Client only; takes an injected stop bound. Replaces the
   client half of `wr261204-q`. Playback on the clock turns on here, with render time that never
   runs backward and two-tile rows back-dated (§6). Gate: §16, y2.15 (`Delta`'s bounds) and y2.16
   (the crowd). Kill: the watcher flag off; a miss of y2.15 alone returns to the operator. Since
   ruling M10 the flag's default is decided by the three-arm night instead (`wr261204-y8`).
   Before it, independent of the chain: **`wr261204-y1` — recorded link traces** (tooling: a
   capture client, the trace format, seeded transforms). After it: **`wr261204-y3` — `Delta`'s
   percentile** chosen by a paired experiment on deterministic traces (y3.3's rule); no kill of
   its own, a re-gated miss reverts to P95. Then (ruling M10): **`wr261204-y7` — the flat buffer
   at 20 ms** for both renderers; **`wr261204-z1`'s three-arm night** (the old renderer, the
   watcher on `db32b1a7`, master before y6, the watcher on the head build); and **`wr261204-y8` — the watcher on by
   default** if that night's verdict favours it. Then (ruling M11): that night did not favour the watcher, and `wr261204-y8`
   switches it on by the operator's ruling; **`wr261204-y9`** draws a remote's zone change on the
   watcher's timeline (no vanishing before a door, no early appearance after one), tunes the client's
   values by an offline replay of the night's recorded walks, ranked by ruling M11, and reduces the
   overnight runner to the build it runs on. `wr261204-z` waits for it.
7. **`wr261204-l` — the encounter countdown,** rewritten under its id for apply-at-accept, its
   approved intent kept: the accepting reducer runs the countdown and is the only writer of the
   budget; the tick writes the public hint; a fire emits `Stop{Encounter}` through `-y`'s event;
   an encounter that would act more than 150 ms early is deferred like a door. Built after `-y`
   (§14 items 11 and 12).
8. **`wr261204-m` — the predicted stop,** rewritten under its id: the cadence sender is the choke
   point, it holds back a step onto the predicted stop tile as it does a door step, and
   `predicted_stop` is supplied to the watcher as its stop bound. Built after `-l`,
   `-x2` and `-y2`. Gate: own slide-back 0 of 200 encounters; remote encounter recoil 0 of 100.
9. **`wr261204-z` — deletion, and NPCs on dated publication.** Removes the drain, the queue,
   `set_move`, `clear_queue`, the old sender and the old renderer.

Each slice leaves the game playable on the slices before it: `-x` changes only where the server
applies a step, on rows the tick still publishes; `-y` adds events nothing draws yet; `-x2` and
`-y2` each sit behind a client flag.

Not built: `wr261204-n` (three in flight, NO-GO), `wr261204-q` and `wr261204-s` (replaced).
