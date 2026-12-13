---
name: code-intel
description: Route code-intelligence queries between CodeGraph and codebase-memory-mcp, and between their CLI and MCP forms. Triggers on: who calls / callers of / blast radius / impact analysis, what does X call, trace the call chain, show dependencies, dead code, complexity hotspots, explore or understand the codebase, graph query syntax (Cypher, search_graph, codegraph explore), read a symbol's source, code intelligence tools, slice worktree indexes.
---

# Code intelligence: CodeGraph (CG) + codebase-memory-mcp (cbm)

Graph tools FIRST for code navigation; Read/Grep are the fallbacks named below.
Ask with symbol names, never natural-language questions (keyword retrieval
returns plausible wrong symbols). This overrides both vendors' "call FIRST for
any question" banners and cbm's own installed agents/skill. (Harness
`docs/DECISIONS.md`: "Code intelligence goes to the graphs first".)

**The rule in one breath.** CodeGraph is the symbol tool: locate or read a symbol
(`node`, not grep plus Read), its callers (`callers -l 50`, then Grep the bare
name for what it misses) and its callees. cbm is the
set-and-structure tool, used for what it alone does well: Cypher/set questions
(`query_graph`), ranked text skims (`search_code`), the symbols a diff touches
(`detect_changes`), whether a file changed since its snapshot
(`check_index_coverage`), and doc Sections; cbm callers only when CodeGraph
returns nothing. Grep is the complete text search and the final word on "none".
If unsure whether a graph helps, try CodeGraph first.

## Which index am I asking?

| Session | CodeGraph | cbm |
|---|---|---|
| loop builder (`mr-launch.sh`) and every subagent it spawns | `projectPath`/`-p` = the slice worktree (seeded, below) | MCP = **the slice worktree's own index** (`project`: the worktree's absolute path), once step 1 below has run. If `mr-launch.sh` could not set it up, it is the master snapshot: `index_status` root_path says which |
| any other session in a slice worktree | `projectPath`/`-p` = the worktree | MCP = master snapshot; the worktree's: shell `$MEM/mr-cg-index --cbm-query <wt> <tool> ...` |
| main checkout | the repo's `.codegraph/` (canonical master) | MCP/CLI, `project` = the repo's absolute path (refreshed after each merge) |
| other subprojects, review clones | not indexed: Read/Grep | not indexed: Read/Grep |

cbm `project` takes the indexed directory's absolute path (verified, CLI and
MCP), its slug, or a unique slug suffix (`rb-144`). Slugs: harness
`home-mdrewt-projects-ai-apps-claude-harness` (markdown as Sections), game
`home-mdrewt-projects-ai-apps-claude-harness-projects-monster-realm`.
Unsure which index answered? `list_projects` / `index_status` (root_path, indexed_at).

## Which graph (light guidance — pick by question, then verify edges)

| Question | First choice | Add / instead |
|---|---|---|
| Read symbol X's source | CG `node X` (found 28/28; shows calls + called-by) | cbm `get_code_snippet` once a cbm result gave you the qualified name (short names can be ambiguous) |
| Who calls X / blast radius | CG `callers X -l 50` (94% of call-site files; 100% on free functions) | Grep the bare name `\bX\b` for what it misses: calls inside macro bodies (`proptest!`), through objects, mocks and injected callbacks (`deps.f(...)`, `on*` props, DI closures, `window` hooks, trait objects), X passed as a value, and client callers of a reducer (camelCase in bindings). cbm callers add nothing measured (weak on methods); use them only when CG returns nothing |
| What X calls | CG `callees X` | cbm `trace_path` outbound for depth > 1 |
| How X reaches Y | CG `explore "X Y" --max-files 2` | cbm `trace_path` |
| Structural/set questions (all fns matching a property, fan-out, complexity, cross-module edges, "every fn calling table accessor `battle()`": 10 of grep's 11 files) | cbm `query_graph` (Cypher) — CG cannot | Grep before "none"/"all". NOT "who inserts into T": cbm resolves `.insert()` to the wrong target |
| Literal text | Grep (complete) | cbm `search_code` (ranked, grouped by enclosing function, 10 results by default: skims, not recall) |
| Words to symbol names | Grep | cbm `search_graph {query}` (BM25, noisy), then a symbol bag |
| What changed vs base | `git diff` | cbm `detect_changes` (impacted symbols) |
| Docs, decisions | the repo's `DECISIONS.md`/`ARCHITECTURE.md` | cbm Sections search |
| Is this file newer than cbm's snapshot? | cbm `check_index_coverage {paths: [...]}`: `freshness: metadata_changed` = stale (Read it; re-run `mr-cg-index`) | — |
| Architecture roles, dead code | neither graph: read the docs; compiler/coverage tooling (cbm's no-inbound-edge query: 176 game-core candidates, 0 real — test fns and calls inside macros) | — |

**"None" and "all" need Grep.** A graph's list is a candidate list. cbm resolves
few method calls (Rust 38%, TS 10% of call-site files) and no calls inside macro
arguments (`vec![f()]`), so before claiming no caller, no writer, every
implementer, dead code or a complete blast radius, Grep the name.

**Graph or grep** (pairs from loop logs, 2026-12-12):
- `grep -n "fn purge_export_bundles" -A30` / `grep -rn "pub enum StanceRow"` → `codegraph_node {symbol, includeCode: true}`: source, callers, callees in one call; to edit, Read only the range it names
- `grep -rn "apply_pvp_rating(" src` → `codegraph_callers {symbol, limit: 50}`, then Grep the bare name for the gaps
- Grep first only when the target is clearly text: a literal string or error message, logs and command output, markdown/RON/config, harness `mr-*` tools. A name with code around it (`fn foo`, `foo(ctx`) is a symbol lookup; a string inside a call (`Err("not found"`) is text.

Each graph wins different questions (benchmark 2026-12-11, see Payload): CG
symbols and callers, cbm set and structure questions.
Read/Grep remain the fallback for non-indexed content (markdown, configs, RON,
fixtures, generated bindings), dynamic dispatch, a graph error or empty
result, and a narrow line range after a graph pointed there.

## CLI or MCP

- **MCP when the tool is in your tool list.** It is the fastest form (warm
  server: CG ~2 ms, cbm ~30–45 ms a call; CLI: CG ~90 ms, cbm ~0.4 s, a cbm
  Cypher query ~1.7 s, since each CLI call pays cbm's start-up), needs
  no shell, and is the ONLY route for agents without one (reviewer, tester,
  planner, researcher). In a builder session cbm's MCP normally serves the
  slice worktree (table above).
- **CLI when** you have a shell and the MCP tool is not in your list
  (interactive sessions serve CG `codegraph_explore` alone; lens agents may have
  only Bash), when you pipe or combine with grep/jq, when you target an index
  your session's MCP does not serve (`mr-cg-index --cbm-query <wt>`), and for
  every index WRITE (`mr-cg-index`; builder MCP has no `index_repository`).
- Speed is not the deciding factor (both are noise next to a model turn);
  output size is: prefer `node`/`callers`/`callees` to `explore`, and note CG
  `node` via CLI prints ~4× the MCP payload for the same symbol.

## Slice worktrees

`$MEM` = `~/.claude/harness/memory/projects` (loop builds export it).

1. Right after `git worktree add`: `$MEM/mr-cg-index <worktree>` — seeds
   CodeGraph from the canonical index and builds the worktree's own cbm index
   (~10 s first time). Two lines: `CG-INDEX-SEEDED|PRESENT` then `CBM-INDEX-OK`.
2. After each edit batch, and before dispatching a subagent that will query:
   run it again (~2–6 s; CLI indexing is not watched).
3. Query CG with `-p <worktree>` / `projectPath: "<worktree>"`; a subagent uses
   the worktree path its brief names.

**Trap:** an unseeded worktree silently answers CG queries from the nearest
index above it — the canonical master. Seeded = `<wt>/.codegraph/codegraph.db`
exists (the directory alone proves nothing). Any `CG-INDEX-*`/`CBM-INDEX-*`
line other than SEEDED/PRESENT/OK: Read/Grep for that graph's questions and a
builder names it in the PR's `not-verified:` — never a silent fallback, never
a retry loop. `CBM-QUERY-NO-INDEX`, or a cbm MCP that answers from master: with a
shell, run step 1, then query the worktree with `mr-cg-index --cbm-query` (once;
your MCP's index does not change); if that fails (or you have no shell), query
master (`project` = the repo's absolute path), treat line numbers in files the
slice touched as stale, and say so in your report.

Where the cbm index lives: `~/.cache/mr-cbm-wt/<hash>/` with its own daemon
runtime dir `/tmp/cbm-wt-<hash>` (cbm 0.13 runs one daemon per runtime dir and
refuses a second cache root inside one). `mr-wt-clean` removes both with the
worktree and sweeps any whose worktree is gone. Nothing of it is in the shared
store, so `delete_project` (denied to agents) is never needed.

## Payload

- `explore` output is padded with blast-radius noise (one symbol at
  `--max-files 1`: 11.5 KB). Explores take a symbol bag and `maxFiles` 1–3.
- Never run an uncapped or survey-shaped explore inline, nor cbm
  `get_architecture` dumps or `search_graph` raised past its default output
  cap: hand surveys to a `researcher`.
- Briefing a subagent after your own graph queries: pass the qualified names,
  which index answered (path, `indexed_at`) and what you already Grep-checked,
  so it does not redo the lookups.
- Benchmark (2026-12-11, game repo main checkout, 28 symbols sampled across
  Rust/TS functions and methods, 103 files with call sites by grep): caller
  recall CG 94%, cbm 57% (Rust methods 38%, TS methods 10%), union = CG on every
  symbol; the 6 files CG missed were calls through objects in tests (Grep finds
  them). Median payload: CG `node` 1.1 KB / cbm snippet 0.8 KB; CG callers
  0.5 KB / cbm Cypher callers 0.3 KB.

## Commands (verified: codegraph 1.6.7, cbm 0.13.0)

```
codegraph node <sym> [-f <file>] -p <path>      # source + calls + called-by
codegraph node -f <file> [--offset N --limit N | --symbols-only] -p <path>
codegraph callers <sym> -l 50 -p <path>         # ALWAYS -l 50: default 20 truncates silently
codegraph callees <sym> -p <path>
codegraph explore "<sym bag>" --max-files 2 -p <path>
S=home-mdrewt-projects-ai-apps-claude-harness-projects-monster-realm
codebase-memory-mcp cli query_graph --project $S --query 'MATCH (c)-[:CALLS]->(f:Function {name: "X"}) RETURN c.name, c.file_path' --format json
codebase-memory-mcp cli trace_path --project $S --function-name <name> --direction inbound --depth 1
codebase-memory-mcp cli search_code --project $S --pattern '<text>' --path-filter '^server-module/' --limit 5   # literal; a regex needs --regex true
codebase-memory-mcp cli get_code_snippet --project $S --qualified-name <qn>
codebase-memory-mcp cli index_status --project $S         # indexed_at = snapshot time
codebase-memory-mcp cli query_graph --project $S --query 'MATCH (f:Function) WHERE f.file_path STARTS WITH "server-module/src" RETURN f.name, f.complexity ORDER BY f.complexity DESC LIMIT 5' --format json
codebase-memory-mcp cli detect_changes --project $S --scope files
codebase-memory-mcp cli check_index_coverage --project $S --paths '["<file>"]' --format json   # freshness
$MEM/mr-cg-index <wt>                                      # both worktree indexes
$MEM/mr-cg-index --cbm-query <wt> query_graph --query '<cypher>'   # read tools; --project added
```
Always pass `-p`/`projectPath` as an ABSOLUTE path (cwd resets between tool
calls). cbm MCP takes the CLI's arguments as JSON in snake_case (`function_name`,
`qualified_name`); CodeGraph MCP uses camelCase (`projectPath`, `maxFiles`,
`includeCode`). cbm CLI:
`--format json` for machine-readable output (text by default); timeout ≥ 60 s,
retry a stall; errors go to stderr, never `2>/dev/null`. An ambiguous short
name returns `suggestions`: pick a `qualified_name`.

## Freshness and safety

- cbm is a snapshot: never trust `get_code_snippet` or line numbers for a file
  edited since its index (stale ranges are applied to the live file silently);
  `check_index_coverage` names such a file (`freshness: metadata_changed`).
  Main checkouts are re-indexed by `mr-wt-clean` once their HEAD moves; a
  worktree by `mr-cg-index`.
- Index a worktree with `mr-cg-index`, never MCP `index_repository`: a loop
  builder's MCP profile lacks it, and anywhere else it writes the shared store,
  leaving a project nothing removes and agents cannot delete.
- CG's file watcher lives only in a session's own MCP daemon; CLI and
  `projectPath` reads are unwatched: `codegraph status` shows pending changes;
  re-run `mr-cg-index <wt>` to clear them (it syncs both graphs).
  On an "edited since the last index sync" banner, Read the files it lists.
- Pinned review clones and older SHAs have no index: graphs may locate
  candidate symbols in the canonical checkout; cite only what you Read in the clone.

## Gotchas

- `project is required`: add `--project <slug>`. `project not found or not
  indexed`: an unknown name; take the slug from `list_projects`.
- `search_graph`: `name_pattern` is a regex (anchor `^Name$`); `file_pattern` is
  a glob, and without a wildcard a path substring. Use `query_graph` for structure.
- "active account daemon uses a different cache directory": a cbm process was
  started with a cache dir but no matching `CBM_RUNTIME_DIR`; use
  `mr-cg-index`, which sets both.
- Lists page: `search_graph` returns a page (CLI default 50; check `has_more`, then `offset`);
  `query_graph` stops at 100k rows (add `LIMIT`). An exhaustive answer reads
  every page.
- `search_graph {semantic_query: [...]}` takes single keywords, not sentences
  (an unknown word can suppress real matches); `query` is BM25 text. Degree
  filters (`min_degree`, `relationship: CALLS`, `exclude_entry_points`) find
  fan-in/fan-out hotspots; add a `file_pattern` (generated and minified files top
  the list). Complexity and degree queries on a main checkout also see
  `client/art-src/**/*.min.mjs` and anything under `.claude/worktrees/`: filter
  `file_path` to exclude them. `trace_path {risk_labels}` labels by hop distance only: skip it.
- `check_index_coverage` reports per file; a whole-directory `scopes` report
  runs to hundreds of KB (every unresolved `map`/`collect` call): do not.
- A vendor install/update (`codebase-memory-mcp install`) restores its own
  skill, agents, hooks or banner: run `just setup-claude --check`.
