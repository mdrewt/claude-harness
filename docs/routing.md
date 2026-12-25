# Model, effort & orchestration routing

Two independent dials — *which model* and *how much effort/orchestration*.

## Model
| Tier   | Use for |
|--------|---------|
| Sonnet | high-volume subagent work: adversarial probing, research |
| Opus   | routine-tier implementation, review, verification verdicts, loop decisions, planning, judging, audits; the tester (effort medium) on every tier |
| Fable  | hard-tier implementation (effort high) |

A rooted build is **hard** (Fable) only when ANY of these holds: the spec's `size:` is M or L; it is
netcode/predictor design, or its criteria are measurement-gated (the A0 rig, byte or latency
budgets); a decision or a cross-slice criterion conflict is open; it resumes a no-progress park or
a failed attempt. Everything else is **routine** (Opus at high), on any surface: size-S fixes with a
closed spec, decision-driven flag flips, dependency-only ci-fixes. A slice with no `size:` keeps the
surface rule (schema, reducer, netcode or security surface = hard). The surface still decides the
lenses (`reducer-security-auditor`, `desync-guard`), the merge audit's `--tier hard` read, and the
builder's mandatory plan review and lens-fix re-read; the wrapper still escalates a failing routine
run's final attempt to Fable. Fixed by type, whatever the size: a `type: design` slice and an
interface or ownership refactor are hard, a `type: docs` slice routine; a move or restructure refactor
follows its size (`standards/spec-driven.md` §Refactor slices).

Spec authors state `size:` (S/M/L) on every slice and write `tier:` by this rule; the spec's
`tier:` is what the launcher uses. The supervisor applies the rule itself only to a slice with no
`size:` and to a resume after a no-progress park or a failed attempt. Measured per tier for two
weeks from 2026-12-11 (cost, attempts, follow-up fix slices) by the method below, split by the
effort arm (`EFFORT_ARM` on each ATTEMPT line), since the effort A/B started the same day.

Rule: raise a role's tier when its billed cost is small and its output gates what merges or what
gets built next (reviewer, verifier, the supervisor tick). Keep the cheaper tier where volume is
high and another role checks the output (red-team). Each agent's tier is
its `model:` line in `.claude/agents/`; the supervisor tick's is `SUP_MODEL` in
`mr-native-tick.sh`; a slice's tier block in `mr-spawn` can override per slice. Human-in-the-loop
work can drop a tier. Switch mid-session with `/model`.

Re-measure before changing a tier. Price each assistant message in the `/tmp/mr_pass_*.log`
stream by its own `usage` and `model`, attribute it to a role through `parent_tool_use_id`, and
read the supervisor's share from the usage ledger. The CLI's `modelUsage.costUSD` gives the real
price ratio between tiers; the fable price in `mr-budget-config.json` is an estimate.

## Effort (`/effort`)
- Persistent levels: low / medium / high / max. Session-only: `ultracode`.
- Since the 4.6 generation, thinking is **adaptive** — `ultrathink` is legacy;
  prefer `/effort`.
- Policy (interactive sessions): default low/medium; **high** for features/reviews, security,
  gnarly debugging; **max / ultracode** for architecture, interface and ownership changes; loop builders: the routed effort and the effort A/B arm
  (`mr-effort-ab`). A `type: refactor` slice runs at the tier its spec states.
- Builder main sessions: the launch passes the routed effort; only the wrapper applies the effort
  A/B arm, on fresh launches (`$MEM/mr-effort-ab`; DECISIONS "Builder effort is an A/B experiment
  with a pre-registered stop rule"). The hard tier has concluded: high. Only routine is still measured.

## Orchestration
- **`ultracode`** — max effort + dynamic multi-step workflow with auto subagents.
  Complex tasks only; token-heavy.
- **`ultraplan`** — offloads planning to a cloud session; keeps local context lean.
- **`/deep-research`** — custom command delegating to the `researcher` subagent
  in isolation; returns a summary only.

### Intra-task parallelism (within one slice)
Fan out the **independent, read-only** analyses concurrently (up to N = 2–3,
depth = 1): the plan/test/impl **review lenses** (`reviewer` + `red-team`), the
**domain auditors**, and `researcher` lookups. Keep the **ordered gates serial** —
tests precede implementation, merges are sequential and verifier-gated, and no two
specialists touch the same files. Triage complexity first, then route: solo/light for a simple slice, full multi-agent
+ `ultracode` for a gnarly one.

## Token-efficiency
Escalation buys quality by spending more tokens — be selective. Efficiency comes
from: effort routing, subagent isolation, model routing, cloud offload, and
compaction. Caveat: availability of `ultracode`/`ultraplan` is version-gated —
confirm in your Claude Code build.

## Code discovery (cost-aware)
Two graph indexes (CodeGraph + codebase-memory-mcp) cover the harness root and
`projects/monster-realm`. **Route by question type — the `code-intel` skill is
the SSOT** (routing table, verified syntax, freshness rules, gotchas).
Cost rule: compact graph calls (query_graph, node, callers) run inline —
cheaper than spawning; survey-shaped exploration → `researcher` subagent
(it has the graph tools).

## Documentation lookups (cost-aware)
Library docs are a major token + quota cost. Discipline:
- **Prefer no-quota sources first** — a repo's `llms.txt`, official vendor skills,
  or a repo-serving doc MCP. Reserve **metered** services (e.g. Context7's limited
  free tier, ~1k req/month) for libraries that are BOTH version-sensitive AND lack
  usable `llms.txt`/repo docs.
- **Route by ownership** — one source per library; never double-query the same
  lookup (it burns quota *and* doubles the payload).
- **Load doc MCP tools lazily** (Tool Search), not at session start — a connected
  server costs context every session just by existing.
- **Fetch narrowly** — ask for the specific symbol/topic ("scheduled reducer
  syntax"), never "the whole docs for X". Payload size dominates the cost.
- **Verify version-sensitive identifiers** against current docs rather than
  trusting recalled tokens; prefer official vendor **skills** over model memory
  for fast-moving APIs.
