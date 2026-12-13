# DECISION ANSWER — issue 983 (OPEN)

## Question (issue title)
DECISION(wr261204-y): wr261204-y byte bound holds; a zone of 48 tap-walkers is 27.6 KB/s (over budget, as estima

## Operator response(s)

### 2026-12-11T14:42:18Z
Two more points from the security review of this slice. Neither blocks the merge; both are now written in `ARCHITECTURE.md` under "Accepted exposures".

`move_event` is public, and any client may subscribe any zone's rows, as it may `character`'s. Two things in a row are in no other public row:

1. **`accepted_at_ms`** is the millisecond the server accepted each change of input. A watcher can time another player's key presses to the millisecond. The tick's row gives the same changes to the nearest 200 ms.
2. **The kind of a stop.** `StopEncounter` says a wild battle began on that tile, and `StopLock` a battle with another player. Today a watcher sees only that the character stopped.

Both are columns and kinds the spec names, and the design draws from them (`wr261204-y2`). No row is published while `MOVE_APPLY` is `Tick`, so nothing is exposed until `wr261204-x3` turns `Accept` on.

**Options**

- **Keep as built** (recommended). The stop kinds let a watcher's client stop a walk on the right tile for the right reason, and the accept time is what the drawing is timed from.
- **One public stop kind.** Publish every stop as one kind and leave the reason private. `wr261204-y2` would then need another way to tell a warp's stop from a battle's.
- **Coarser accept time.** Round `accepted_at_ms` to the slot. Costs the timing precision the events exist for.


### 2026-12-11T15:16:01Z
Having 48 players in a single that all simultaneously tap a direction 5 times per second for an extended period of time is not a realistic scenario. While it might be good for load testing in order to figure out where some things begin to break down, or where some bottlenecks are, the odds of this case occurring are not significant enough to worry about an extra ~7 KB/s. Though this judgement may change for situations that occur more commonly or have a higher cost.

Merge as built. (1) An honest zone is inside the budget at every level measured; the over-budget cases need a full zone of 48 clients all tapping or reversing five times a second, and nothing draws from the events yet. File the third option's modelling as a follow-up before wr261204-y2 depends on stops. (2) Keep Direction. (3) Keep the tighter rule; wr261204-y2 draws from it.

### 2026-12-11T15:23:18Z
Thank you — the ruling is written into `docs/DECISIONS.md` ("Movement intent is private; the tick publishes it"), and the modelling follow-up is filed (`R-wr261204-y-NOTEF7E1BF`).

One more place the build is tighter than the design text, found by the verifier. It is the same rule as point 3, seen from the stop's side, so I read your "keep the tighter rule" as covering it; say so if not.

**A battle start or a warp publishes its stop only when there is something to stop.** `StopLock`, `StopEncounter` and `StopWarp` are published only for a character that has stepped onto a new tile since its last press and whose hold is still in force. The design's §4 rule 9 reads as "a battle start emits `Stop{Lock}`" with no condition. A character that stands still, or one whose hold has lapsed (the tick has already published `held = false`), gets no stop row: a watcher has no walk of it to stop. Without the condition, `wr261204-y.6` (no more stops and run-ending changes than one plus the steps onto a new tile) does not hold.

The two exposure points in the comment above (`accepted_at_ms`, the kind of a stop) are not covered by the ruling. They are recorded as accepted exposures in `ARCHITECTURE.md` and stay open here.


### 2026-12-11T15:40:02Z
No, movement intent is not private. That would cause issues and interfere with other features.

For the other issues, use your best judgment.

### 2026-12-11T19:56:16Z
Clarifying my last comment. "Movement intent is not private" means **other players must see movement**. It does not mean the raw input queue has to be published.

- The input queue and its sequence guard can stay on the private `move_intent` row, as built. The tick publishes every step on the public `character` row, and under `Accept` each change of input goes out on the public `move_event` table. That is what I want.
- The fix is to rename the DECISIONS entry "Movement intent is private; the tick publishes it" and reword it, so that it says plainly that movement is public and only the raw input queue is private. Update every citation of the old title in the same change, including wr261204-x3's spec.
- The remaining points stand as built, per "use your best judgment":
  - keep `accepted_at_ms` and the public stop kinds (accepted exposures);
  - keep the condition that a battle or warp publishes a stop only when there is a walk to stop.

