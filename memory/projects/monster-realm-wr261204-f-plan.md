# wr261204-f — plan (type: design; measure, do not decide)

Base: monster-realm `origin/master` @ `5d4a109c`. Diff: `docs/send-pipeline-depth.md` (f.1, f.5) and a new
`docs/remote-timeline.md` (f.2, f.3, f.4). No code, no eval, no test is committed. Sandbox:
`/tmp/wr261204f.PRanls` (three detached worktrees of `5d4a109c`, probe specs, a bot, analyzers, raw JSON).

## Builds measured (scratch)

| Name | What differs from `5d4a109c` |
|---|---|
| `ship` | counters and logs only (`shell/movement.ts`, `net/connection.ts`); no logic. `?cr=on|off` sets confirmed reads. |
| `m3` | `MOVE_QUEUE_CAP` 3 and `frameLoopMaySend`'s bound `> 1` → `> 2` (the literal change the build slice's contract names). |
| `m3p` | `m3`, plus: with two inputs unanswered the frame loop's send waits until one `STEP_MS` after this client's previous send. A runtime switch in the `m3` tree. |
| `ev` | server module with the public EVENT table `move_intent_event { entity_id, zone_id (btree), seq, accepted_at_ms, queue }`, written by one `write_intent` used by `enqueue_move`, `set_move`, `clear_queue`. |

`m3p` is not in the design record: it was added after the first 50 presses of `m3` showed the literal change
making the walk start worse (three tiles predicted inside 180 ms, then a stand). Both are recorded.

## Measurements

- **f.1** Playwright probe (the earlier slow-link probe, kept in `/tmp/wr261204d-probe.QeIzs1`, adapted):
  three builds side by side in every wave, one process per (build, link); links local, 100 and 150 ms each
  way; 60 and 30 Hz; headless Chromium at a 480×270 viewport (nine copies at the default viewport saturated
  the 32 CPUs: a frame over 1.5× nominal in a third of 60 Hz presses; that run was thrown away).
  Runs: A 200 `facing` presses, B 150 `facing` shuffled, C 100 `turn` (teleports per 450 per link × rate);
  P 50 presses × 2 rates × 2 starts (pauses per 200 per link, the baseline's unit); T 30 mid-walk turns per
  link × rate; S 120 second directions pressed 150–215 ms after a walk's first key per link × rate; W 6
  held 20-tile walks per link × rate.
- **f.2** two browser contexts in one Chromium (one clock), both sockets through the delay route; local,
  100, 150 and 40–120 ms; 60 and 30 Hz; 50 presses and 8 held 20-tile walks per cell; disk-backed
  `spacetime start --data-dir` 2.16.1 on this host (WSL2).
- **f.3** a Node bot on the client's npm SDK (v3 BSATN, gzip) with bindings generated from `ev`:
  (i) two subscribers, each on `move_intent_event WHERE zone_id = Z`, two walkers in different zones;
  (ii) two subscribers standing in a zone of 50 with the client's subscription set, one also on the event,
  0 to 48 walkers at five steps a second, 30 s per level, bytes counted per WebSocket frame.
- **f.4** the same bot: one walker, three subscribers at once on the same rows (`confirmed=true`,
  `confirmed=false`, no preference), lateness = arrival − `move_started_at_ms`; three connect orders.
  Cross-check in the real client: watcher opened with `?cr=on` and `?cr=off`.

## Verdict rules (second fixing 2026-12-05T02:35:55Z, after the plan's reviewer and red-team; replaces the first)

First fixed 2026-12-05T02:25Z. Seen before this second fixing: run A in part (about 120 presses per
build × link × rate: pauses at 150 ms `ship` 30–34 %, `m3` 88–100 %, `m3p` 0; one teleport and one pause
in 120 on the local link at 30 Hz in `ship` and one pause in `m3p`; no refused or declined send), the
f.3 gate and byte tables, the f.2 matrix (not yet analysed beyond a smoke read). Not seen: runs B, C, P,
S, T, W, any f.4 sample. What changed and why: rule 1 now carries the build slice's own bar (0 of 200);
rule 2 gained a positive control (without one, 0 refused proves nothing); rule 3 lost its significance
test (it let 0 → 4 through) and names its control cells; f.4 reports both comparisons and runs each arm
in its own process.

- **fork-a** — a scratch build passes only if all four hold; `go` if `m3` or `m3p` passes, naming it.
  When only `m3p` passes the line reads `fork-a: go` followed by the build it rests on, and the doc says
  that the literal change failed and that the pacing rule is part of what `go` means.
  1. *pause gone:* at 150 ms each way, 0 of the 200 presses of run P (both rates, both starts) show a
     stand-still of 100 ms or more between the own avatar's first movement and the release (the
     baseline's measure and unit). Runs A–C (900 presses) are printed beside it; a count there above
     `ship`'s own count on the local link at the same rate also fails. Run W at 150 ms must hold
     walking speed (5.0 tiles a second from the third tile) with no more stand-stills of 100 ms or more
     per walk than `ship`. The longest stop per press is printed as a distribution, with the one-frame-
     longer reading beside the baseline's.
  2. *refused second direction gone:* in run S (north pressed 150–215 ms after east) `ship` must show at
     least 5 refused or declined second presses over its four slow-link cells (480 presses), or the run
     measured nothing and decides nothing. Given that, the scratch build shows 0 at 100 and 150 ms, both
     rates, in run S and in run S2 (the gap swept 100–600 ms, where a third queued input would move the
     window).
  3. *no rise in teleports:* a link × rate cell (of 450) in which the scratch build sent a third input
     is a test cell; the others are control cells (both builds ran one path there: no third send, no
     declined or refused send in either log), and their difference is printed as the rig's spread. In
     every test cell the scratch count is at or below `ship`'s; a cell over by 1 or 2 is re-run once for
     both builds with a fresh seed and decided on the pooled 900; over by 3 or more fails. Pooled over
     the test cells the scratch count is at or below `ship`'s. A control cell over by more than 3 fails
     the build too (the one-path claim would be wrong).
  4. *no rise in refused turns:* in no link × rate cell (of 30) does the scratch build have more turn
     presses refused or declined than `ship`.
  Tie-break: where two readings of a rule disagree, the stricter decides (no-go).
- **intent-event** — `go` only if (a) each zone-filtered subscriber receives `on_insert` for exactly the
  accepted inputs of the walker in its zone (the set of `seq` values, not the count) and none from the
  other zone, and (b) the subscriber's download with the event stays under 20,000 bytes a second at the
  DECISIONS entry's run of record: one zone filled to 50, 30 % walking (15 walkers at five steps a
  second, the others standing), counted as that entry counts (WebSocket stream bytes), with the walkers
  out of step with each other. This reading of "the population that entry names" was fixed after the
  first byte table was seen; the doc says so, gives the walker count at which the budget is crossed,
  and says what an all-walking zone gives. The all-walking zone does not decide.
- **confirmed-reads-off** — each arm (on, off, no preference) in its own process, same rows, same clock.
  `go` only if p95 lateness with confirmed reads off is at least 1 ms under p95 of the connection the
  client opens today (no preference), in every repeat. The off − on difference (the spec's literal
  words) is printed beside it with which arm the server's default matches; if the two comparisons
  disagree the line follows the decided one (off against today's connection) and the disagreement goes
  to the supervisor.
- **f.5** follows fork-a's line.

## Ledger

Each gate's CHECK is a `node -e` computation over the committed doc's own tables: it finds every required
cell, recomputes the verdict from the stated numbers by the rule above, and prints one line ending
`CONSISTENT` only when the doc's verdict line matches.

## Expected not to meet / left for later

- What a watcher draws of a walker under `m3p` was not measured (f.1 is the walker alone).
- f.4's absolute lateness includes a whole-millisecond stamp; only differences between arms are exact.
- Sibling slices share the host; each record carries its long-frame count.

## Addendum 2026-12-05T03:33:08Z — run W2 (sample size only; no rule changed)

Seen at this point: runs A–C, T, S and W in full; not P, S2, the quiet f.2 matrix or the quiet f.4 run.
Run W has 6 walks per cell. At 150 ms each way and 30 Hz the paced build's six walks took 2867, 2833,
2800, 2833, 2833 and 2800 ms over tiles 3 to 17 (median 4.94 tiles a second; shipped 5.00), one frame
of the 2.8 s measured. Rule 1's walking-speed clause is judged as written, on the strict reading: the
median walk at 150 ms each way, pooled over W and W2 (26 walks per build and rate), must print as 5.0
tiles a second at one decimal (4.95 or more), at both rates. W2 = 20 more walks per build and rate at
150 ms each way, run beside S2.
