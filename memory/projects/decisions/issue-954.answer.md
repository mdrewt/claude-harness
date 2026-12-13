# DECISION ANSWER — issue 954 (OPEN)

## Question (issue title)
DECISION(wr261204-s): wr261204-s parked: the overshoot is gone, and a remote now pauses on a tile where ruling p

## Operator response(s)

### 2026-12-05T19:08:19Z
**Update, 2026-12-05: the three options above are superseded by a proposed redesign.**

The operator ruled that clean behaviour in both cases matters more than shipping quickly, that a release message is sent, and that a watcher continues a held walk by at most one tile. A design ceremony produced a proposal on those rulings: mdrewt/claude-harness#336 (`specs/monster-realm-v2/movement-design.md`).

- The server applies and dates each step when it accepts it; only input changes are published at once.
- A watcher continues a held walk one tile and stops on the release, so "late" and "stopped" are told apart.
- `wr261204-s` is marked replaced by `wr261204-w` in that PR. PR #953 stays parked; closing it is the operator's call (the record's open item 9).

This issue stays open until the operator has reviewed that PR.

