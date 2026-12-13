# DECISION ANSWER — issue 963 (OPEN)

## Question (issue title)
DECISION(wr261204-p-kill-criterion): wr261204-p (one server clock on write stamps) parked on its kill criterion (p.3/p.4/p.7/p.

## Operator response(s)

### 2026-12-06T06:45:23Z
## Operator decision (2026-12-06)

The operator (`mdrewt`) decided in session, after a design synthesis and red-team pass over the movement design (5 rounds, three-judge review per change, three impartiality audits):

> I am willing to accept the firm and recommended decision changes but would like to keep the weak decisions as-is until further evidence indicates one way or another. The weak decisions may also be overturned if they end up blocking a slice.
>
> I also accept your recommended ammendments to the existing `movement-design.md`

**This is option 2, as amended:**
- `wr261204-p` merges the write stamps and the server clock with the render default `adaptive`. The clock feeds the countdowns now; clock playback turns on with `wr261204-y2`, once `wr261204-x` dates steps on cadence. The measured stand-still rise came from replaying tick-era stamps (one step in 5–7 stamped 400 ms late on uneven links).
- **p.5 is answered:** the claim "`Delta` is downlink-only; one jittery walker cannot raise it" is withdrawn (measured: watcher `Delta` p95 17.5 → 43.7 ms with one jittery uplink among 15). Its cause is located on the rig before `wr261204-y2` relies on `Delta`.
- **p.3/p.4** are re-measured with the rig fixed: truth read per frame (`Date.now() − performance.now()`; the page time origin drifts on this host), and the delay switched on before the pages join; a new gate covers the delay-switch transient instead of excluding it.
- **p.7** moves to `wr261204-y2`, where playback is slot-dated.
- If p.4 still fails after the rig fix, the clock stays merged as the countdown estimate and `wr261204-y2`'s playback comes back to the operator.

**Weak items stay as recorded** until evidence decides them; any of them may be overturned if it blocks a slice.

The design amendment and the rewritten `wr261204-p`/`wr261204-w` spec text follow in a harness PR, which will link here. PR #962 resumes after that PR merges.

