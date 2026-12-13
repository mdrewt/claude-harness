# DECISION ANSWER — issue 972 (OPEN)

## Question (issue title)
DECISION(ci-fix-20261211T0001): should a remote that stands still 117–133 ms after two back-to-back steps be fixed, or i

## Operator response(s)

### 2026-12-11T02:29:37Z
If the remote player is holding down the directional button, the watcher should be able to predict the remote sprite's intent (the held direction) and allow the sprite to walk smoothly. If the remote player is releasing the directional button on purpose before pressing the direction again on each step, then having short pauses between steps is the correct behavior.

Examine the case that the test is attempting to recreate and ask yourself, "What would a player who is sending these inputs want their sprite to do?" and "Is the watcher seeing the remote player's intended movement pattern?"

Use your own best judgment to make adjustments accordingly.
