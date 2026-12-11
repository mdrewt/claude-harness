---
description: Audit the harness for drift, staleness, and missing controls.
argument-hint: [optional scope]
---
Audit the workspace: standards vs. actual project practice, bar-meeting
decisions unrecorded in `docs/DECISIONS.md` (and entries minted for routine
work), projects missing CI/tests/devcontainer, stale `memory/index.md`,
dependency/security alerts, and skill/command sprawl or conflicts. Output a short prioritized report of suggested improvements. Do NOT
auto-edit project code.

Rules that only accrete are a finding: report the line counts of the auto-memory index
(`MEMORY.md` in this workspace's Claude Code memory directory), the supervisor prompt, its CASES file
and each skill's `## Gotchas`. List memory entries not changed in 60+ days, and entries whose rule came from
a single incident, as **retire-or-renew candidates** for the operator to decide on. Never delete or
rewrite a memory entry yourself.
