# DECISION ANSWER — issue 947 (OPEN)

## Question (issue title)
DECISION(wr261204-j): wr261204-j.2: the challenger's screen still shows the half-tile settle-back; deferred to w

## Operator response(s)

### 2026-12-05T11:26:24Z
Pull a small renderer fix forward into its own slice before -q: do not continue a remote walk past its tile when the published queue is empty; that changes every remote stop, not only this one.
