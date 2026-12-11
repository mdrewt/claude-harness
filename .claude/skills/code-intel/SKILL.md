---
name: code-intel
description: Route code-intelligence queries between CodeGraph and codebase-memory-mcp. Triggers on: who calls / callers of / blast radius / impact analysis, what does X call, trace the call chain, show dependencies, dead code, complexity hotspots, explore or understand the codebase, graph query syntax (Cypher, search_graph, codegraph explore), read a symbol's source, code intelligence tools.
---

# Code intelligence: CodeGraph (CG) + codebase-memory-mcp (cbm)

Graph tools FIRST for code navigation; Read/Grep are the fallbacks named below.
Ask with symbol names, never natural-language questions (keyword retrieval
returns plausible wrong symbols). This overrides both vendors' "call FIRST for
any question" banners. (Harness `docs/DECISIONS.md`: "Code intelligence goes to
the graphs first, by question type, across BOTH graphs".)

| Repo | CodeGraph | cbm `project` slug (exact: `monster-realm` fails) |
|---|---|---|
| harness | code/scripts, no markdown | `home-mdrewt-projects-ai-apps-claude-harness` (markdown as Sections) |
| monster-realm | `.codegraph/` = canonical master | `home-mdrewt-projects-ai-apps-claude-harness-projects-monster-realm` |
| slice worktree | seed its own (below) | its own, once it has a diff: `$MEM/mr-cg-index --cbm <wt>` (below); shell only |
| other subprojects | not indexed: Read/Grep | not indexed: Read/Grep |

Docs and decisions: the repo's `docs/DECISIONS.md` and `ARCHITECTURE.md` (harness:
`AGENTS.md` → `docs/routing.md`) first; full-text doc search is cbm Sections.

## Slice worktrees

`$MEM` = `~/.claude/harness/memory/projects` (loop builds export it; elsewhere set
it or spell the path).

1. Right after `git worktree add`: `$MEM/mr-cg-index <worktree>` (copies the
   canonical index in and syncs, ~3 s).
2. After each edit batch, and before dispatching a subagent that will query:
   `codegraph sync <worktree>` (~1 s).
3. Query with `-p <worktree>` (CLI) or `projectPath: "<worktree>"` (MCP); a
   subagent uses the worktree path its brief names.

**Seeded** = `<worktree>/.codegraph/codegraph.db` exists (Glob or `test -s`);
the directory alone proves nothing (the harness tracks `.codegraph/.gitignore`).
**Trap:** an unseeded worktree silently answers from the nearest index above it,
the canonical master, so answers about the slice's own code are stale with no
error. Not seeded: seed it; no worktree named, or `mr-cg-index` printed any
`CG-INDEX-*` line but SEEDED/PRESENT: Read/Grep for the slice's code, and a builder names that in
the PR's `not-verified:`.

**cbm in a worktree: the diff decides.** Until the slice has changed code, the
canonical cbm index (refreshed by `mr-wt-clean` in the tick where the main
checkout advances) is the
slice's code. Once it has, and before the review/lens batch of a code slice,
build the worktree's own: `$MEM/mr-cg-index --cbm <worktree>` (~5 s, no tokens;
`CBM-INDEX-OK ... project=<slug>`). Query it from a shell with
`$MEM/mr-cg-index --cbm-query <worktree> <tool> --flag value ...` (it adds
`--project`); re-run `--cbm` after an edit batch, because CLI indexing is not
watched. The index lives in the worktree's gitignored `.codebase-memory/` and is
deleted with the worktree. The session's cbm MCP tools read only the shared
store, so an MCP-only subagent gets the worktree's CodeGraph plus canonical cbm,
and names that limit when a caller list matters. Never point MCP
`index_repository` at a worktree: that writes the shared store, and
`delete_project` is denied to agents. `CBM-QUERY-NO-INDEX` means no index was
built: a builder builds one; a lens subagent uses canonical cbm and says so.
`CBM-INDEX-FAILED`/`REFUSED`: canonical cbm + the worktree's CodeGraph + Grep,
named in `not-verified:` — never a silent fallback, never a retry loop.

## Routing

| Question | Route |
|---|---|
| Read symbol X | shell: `codegraph node X -p <wt>`; no shell: MCP `codegraph_node` (`symbol`, `includeCode: true`, `projectPath`), else `codegraph_explore` with a symbol bag, `maxFiles` 1–3 |
| Who calls X / blast radius | UNION of CG callers (`codegraph callers X -l 50 -p <wt>`, or MCP `codegraph_callers` with `limit: 50`) and cbm Cypher callers, plus Grep when X can be invoked dynamically (TS callbacks, `on*` props, DI closures, e2e `window` hooks, trait objects) |
| What X calls | `codegraph callees X -p <wt>` / MCP `codegraph_callees` |
| File outline | `codegraph node -f <file> --symbols-only -p <wt>` |
| Text search | cbm `search_code` or Grep |
| Words to symbol names | Grep, or cbm `search_graph {query}` (BM25, noisy), then a symbol bag |
| Complexity metrics | cbm `query_graph` on Function props; exclude `pixi.min` and `.claude/worktrees` paths |
| Architecture roles, dead code | neither graph: read `AGENTS.md`/`ARCHITECTURE.md`; compiler/coverage tooling |

MCP `codegraph_node`/`callers`/`callees` are served only where the server runs
with `CODEGRAPH_MCP_TOOLS` (headless builds: `$MEM/mr-headless-mcp.json`);
interactive sessions serve `codegraph_explore` alone. There, no-shell callers =
explore's call path and blast radius UNION cbm Cypher callers (+ Grep): explore's
blast-radius list is not exhaustive.

Read/Grep are the fallback for: non-indexed content (markdown, configs, RON,
fixtures, generated bindings), dynamic dispatch, a graph error or empty result,
and a narrow line range after a graph pointed there.

Why the union: the two graphs' extractors disagree at the edges. CodeGraph
1.6.7 now finds Rust qualified-path callers (`game_core::f(...)`: re-measured
2026-12-11 on `is_deletion_due`, `pvp_forfeit_outcome`), which was the original
reason; keep the union until a ground-truth re-run shows one graph alone is
complete.

## Payload

- `explore` output is padded with blast-radius noise (one symbol at
  `--max-files 1`: 11.5 KB). Prefer `node`/`callers`/`callees`, CLI or MCP
  (0.2–4 KB); explores take a symbol bag and `maxFiles` 1–3.
- Never run an uncapped or survey-shaped explore inline, nor cbm
  `get_architecture` dumps or `search_graph` raised past its default output
  cap: hand surveys to a `researcher`.

## Commands (verified: codegraph 1.6.7, cbm 0.13.0)

```
codegraph node <sym> [-f <file>] -p <path>      # source + calls + called-by
codegraph node -f <file> [--offset N --limit N | --symbols-only] -p <path>
codegraph callers <sym> -l 50 -p <path>         # ALWAYS -l 50: default 20 truncates silently
codegraph callees <sym> -p <path>
codegraph explore "<sym bag>" --max-files 2 -p <path>
codegraph status <path> | codegraph sync <path>
S=home-mdrewt-projects-ai-apps-claude-harness-projects-monster-realm
codebase-memory-mcp cli query_graph --project $S --query 'MATCH (c)-[:CALLS]->(f:Function {name: "X"}) RETURN c.name, c.file_path'
codebase-memory-mcp cli search_code --project $S --pattern '<text>' --path-filter '^server-module/' --limit 5   # literal; a regex needs --regex true
codebase-memory-mcp cli get_code_snippet --project $S --qualified-name <qn>
codebase-memory-mcp cli trace_path --project $S --function-name <name> --direction inbound --depth 3
codebase-memory-mcp cli index_status --project $S         # indexed_at = snapshot time
codebase-memory-mcp cli detect_changes --project $S --scope files   # checkout vs its base branch
$MEM/mr-cg-index --cbm <wt>                                # the worktree's own cbm index (~5 s)
$MEM/mr-cg-index --cbm-query <wt> query_graph --query '<cypher>'   # read tools only, --project added
```
MCP tools take the same arguments as JSON (snake_case). cbm CLI: a call can
stall: timeout ≥ 60 s, retry a stall. Errors go to stderr; never `2>/dev/null`.
An ambiguous short name returns `suggestions`: pick a `qualified_name`.

## Freshness and safety

- cbm is a snapshot: never trust `get_code_snippet` or line numbers for a file
  edited since its index (stale ranges are applied to the live file silently).
  The canonical checkouts are re-indexed by `mr-wt-clean` once their HEAD moves; a
  worktree only via `mr-cg-index --cbm`. `delete_project` is denied to agents,
  so never `index_repository` a worktree, scratch or `/tmp` path into the shared
  store.
- CG's file watcher lives only in a session's own MCP daemon; CLI and
  `projectPath` reads are unwatched: `codegraph status` shows pending changes,
  `codegraph sync` clears them. On an "edited since the last index sync" banner,
  Read the files it lists.
- Pinned review clones and older SHAs have no index: graphs may locate
  candidate symbols in the canonical checkout; cite only what you Read in the clone.

## Gotchas

- `project not found`: wrong slug; use the table's (`list_projects`).
- `search_graph`: `name_pattern` is a regex (anchor `^Name$`); `file_pattern` is
  a glob, and without a wildcard a path substring; a text `query` honours
  `label`/`file_pattern` (0.13.0). Use `query_graph` for structure.
- cbm's vendor hooks are retired; if one injects symbols (it resolves the
  project from cwd), that is vendor drift: run `just setup-claude --check`.
- A vendor install/update resurrects its banner or skill: run
  `just setup-claude --check`.
