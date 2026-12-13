# DECISION ANSWER — issue 946 (OPEN)

## Question (issue title)
DECISION(wr261204-i): wr261204-i kept the encounter row's shape: one rate column per encounter kind, no per-kind

## Operator response(s)

### 2026-12-05T11:20:37Z
Override DECISIONS 'Schema changes are additive' and make the original desired change. There are no servers in production, only local servers used by engineers for development. The engineers will wipe their databases clean and re-initialize them after the original feature is complete. Also, add 2 other tile types where encounters are possible for now (with the possibility of adding more later).
