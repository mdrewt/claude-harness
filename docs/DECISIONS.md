# Decisions (harness)

Per `standards/decisions.md`: the choices that constrain this workspace today and aren't
re-derivable from the code in minutes. The full pre-2026-09 ADR corpus lives in git history
(`git log -- docs/adr`).

## Generated projects ship guard + format hooks
Every template carries the PreToolUse destructive-command guard and the PostToolUse
auto-format hook, and the harness runs the same pair on itself.
Agents with broad Bash permissions need the dangerous tail (force-push, recursive delete,
history rewrite) cut mechanically, and format-on-edit keeps diffs clean without a human
remembering a pre-commit step.
Rules out: relying on prompt instructions for destructive-command safety, and per-project
bespoke hook forks (the copies are synced from `_base`).

## Supply chain: pinned digests + Renovate
GitHub Actions are pinned to digests by a Renovate preset (`helpers:pinGitHubActionDigests`;
template workflows ship `@vN` tags that Renovate pins on onboarding); lockfiles are pinned;
dependency review runs in CI. A tag is a mutable pointer — pinning by digest is the only shape that makes
a workflow reproducible and un-hijackable, and Renovate keeps pins fresh without manual upkeep.
Rules out: `@vN` tag references in a project's workflows once Renovate has onboarded.

## One shared research library, consulted through the expert agent
Durable, project-agnostic domain research lives in the harness's `docs/research/` (linted for
purity — no project/milestone leakage), and agents consult it via the `expert` subagent rather
than re-researching. Research is expensive and rots quietly; a single linted library with an
index keeps it reusable, and purity keeps it portable across projects.
Rules out: burying research in per-project docs, and re-running deep research for questions the
library already answers.

## Code intelligence goes to the graphs first, by question type
Agents reach for the graph tools before Read/Grep, routed by question type through the
`code-intel` skill (the routing SSOT; vendor "use me first" banners are subordinate): read a symbol
→ `codegraph node`, or `codegraph_explore` with a symbol bag and 1–3 files; callers/blast radius →
CodeGraph `callers -l 50` plus a grep for the bare name, which finds the calls inside macro
bodies, through objects, mocks and injected callbacks that neither graph resolves (and, under
its camelCase name, a reducer's client callers). cbm is used for what it alone does well: Cypher/set
questions (`query_graph`), ranked text skims (`search_code`), the symbols a diff touches
(`detect_changes`), whether a file is newer than its snapshot (`check_index_coverage`) and doc
Sections; its callers only when CodeGraph returns nothing. Grep is the complete text search and is
required before any "none"/"all" claim, since a graph's list holds only the calls it resolved. MCP is used where the tool is in the agent's list (fastest; the only route
without a shell), the CLI for piping, other indexes and every index write. Read/Grep are the fallback: non-indexed
files, dynamic dispatch, a graph error or empty answer, a narrow range the graph pointed to. Each
graph has measured blind spots, and a graph-only caller list has shipped real misses across
marshaling boundaries; hence the grep pass. A user-level PostToolUse hook (`hooks/graph-hint`) adds a
one-line `codegraph_callers` hint after a grep for a function's call sites in an indexed tree,
at most twice per agent; it never blocks. Builders list each changed shared symbol's graph callers
under PR-body `callers:`, and the reviewer and verifier each report a `callers:` line (2026-12-13:
agents ignored definition hints; the graph lists real call sites, where grep's bare-name hits mix
in definitions, comments and same-named methods).
A slice worktree gets its own indexes of BOTH graphs from its first turn: right after
`git worktree add` the builder runs `$MEM/mr-cg-index <worktree>`, which copies the canonical
CodeGraph index in (about 1.5 s for 297 MB plus a 1 s sync) and builds the worktree's own
codebase-memory-mcp index (about 5 s, no tokens), and re-runs it after each edit batch. cbm 0.13
runs one coordination daemon per runtime directory and refuses a second cache root inside it, so a
per-worktree cache alone failed whenever any session's cbm server was alive (rb-144, 2026-12-11);
each worktree therefore gets its own daemon domain — `CBM_RUNTIME_DIR=/tmp/cbm-wt-<hash>` (short:
it holds a unix socket) and `CBM_CACHE_DIR=~/.cache/mr-cbm-wt/<hash>/cache` (outside the worktree:
the builder's cbm MCP server creates its cache at startup, before `git worktree add`, which refuses
a non-empty path). `mr-launch.sh` starts each builder's cbm MCP server with those two variables, so
the builder and every subagent it spawns query the slice's own code by MCP (if it cannot set them,
the builder gets the shared master snapshot and the run log's TOOLCHAIN line says `CBM_MCP=shared`);
other sessions reach a worktree with `mr-cg-index --cbm-query`. The index never enters cbm's shared store, so cbm's
`delete_project`, denied to agents, is never needed; `mr-wt-clean` removes both directories with
the worktree and sweeps any whose worktree is gone. Building the index only once a diff existed
was rejected: builders, not only reviewers, need it. cbm 0.13 has no shared-database-with-overlay
mode (the "shared DB" option offered elsewhere names an environment variable that does not exist),
and its snapshot bootstrap measured no faster than a fresh index (7.4 s against 6.2 s), so the index
is built rather than cloned; CodeGraph's is cloned (1.5 s against a 12.5 s, 2.9 GB full index).
Callers drop the two-graph union: on 28 symbols sampled across Rust and TypeScript functions and
methods (103 files with call sites by grep), CodeGraph 1.6.7 found 94% of the files and
codebase-memory-mcp 57% (38% on Rust methods, 10% on TypeScript methods), and cbm found no file
CodeGraph missed; the files CodeGraph missed were calls through objects in tests, which grep
finds (2026-12-11). The union had been kept for CodeGraph's old Rust qualified-path blind spot,
fixed in 1.6.7. cbm's no-inbound-edge dead-code query returned 176 game-core candidates and no real
dead code (test functions, and calls inside macro arguments it does not resolve), so dead code stays
with the compiler. The
rule this replaces, "query the main checkout, never a slice worktree", kept agents off wrong
indexes: an unseeded worktree silently resolves to the nearest index above it (master's), and
indexing worktrees pollutes codebase-memory-mcp's cache, which agents may not delete from. Since
builders always work in a worktree, it forbade the graphs outright: builders made 0 graph calls in
the audited window, and cross-agent duplicate Reads were about 6.5% of build cost (2026-12-11).
Seeding removes the staleness that rule guarded against (operator, 2026-12-11).
Rules out: a graph's caller list without the grep pass; natural-language queries where symbol
names exist; querying an unseeded worktree; indexing a worktree into codebase-memory-mcp's shared
store (MCP `index_repository` from a session whose cbm serves that store); a per-worktree cbm
cache without its own runtime directory;
uncapped survey explores inline (one symbol at one file still returns 11.5 KB, mostly
blast-radius padding).

## Supervisor cost accounting reconstructs per-invocation cost
Claude CLI logs report cumulative `total_cost_usd`, carried across `--resume`; a run's own spend
is reconstructed by `mr-cost-sum` (the single implementation) from each result event's own usage,
or the session transcript's `cost-state` when that reports more; a launch that resumes an
earlier session subtracts what that session had spent before it (`PRIOR=` on its launch marker).
Each build session gets exactly one ledger cost row, keyed by the launch stamp in its pass log
(`mr-record ledger --from-log`), and the usage ledger is append-only — a wrong figure is
corrected by appending a signed `CORRECTION` row, never by rewriting; spend a session makes after
its row is written goes in the same way, as a `CORRECTION(late spend)` row under its run_id. Budget governance
is only as good as the ledger: summing result events or per-attempt totals double-counts a
resumed run, and judging "already recorded" from the slice name and a time window drops the row
of every relaunch.
Rules out: hand-summing costs at call sites, deciding a session is recorded from its slice name
and a time window, and editing ledger rows in place.

## The loop is judged by genuine progress on the game per credit; no figure is a target
The goal is the most genuine, valuable progress on the game per credit spent (operator,
2026-11-27). Time is not a cost: the same work costs the same credit whenever it runs, so
finishing more sooner and running out beats spreading less over the week; the governor's
thresholds exist only so no run starts that the plan's limit would cut off. Quality is fixed: no
gate, test, lens or Definition-of-Done item is weakened to save credit. Slice counts, cost per
slice, tokens, lines and test counts are diagnostics people read, never targets — a target gets
gamed. Scope leaves a slice only as a recorded DEFER or residual; filing one is honest reporting,
not a cost. Figures come from tools reading ground truth (ledger CLI cost events, PR/CI/git state,
mr-audit's own log), count every run — failed, crashed, parked and unmerged included — and say
when the sample is too small: INCONCLUSIVE is a correct reading. Every safeguard costs credit, so a
check is added only where no mechanism already covers it.
What this adds is reporting, not steps: mr-phase-ab notes the slices its figures leave out, and the
weekly review pastes `mr-weekly-rates` (wontfix share of residuals leaving the backlog; merges over
a detector finding of the slice's own audit, read from mr-audit-log.jsonl). Nothing gates on
either. The matching build-run wording landed in claude-harness#300 (2026-11-28): the brief's BUDGET
line is a ceiling with scope cut only by a recorded DEFER, doc lines a diff made false are fixed in
scope, small findings on a slice's own new code are fixed rather than filed, and milestone `touches:`
name the docs a slice's behaviour lives in, with slice count never a goal.
Rules out: holding a ready slice to make the budget last (waits that protect quality — CI, green
tree, quiet window, human activity — stay); splitting, shrinking or reordering work to move a
number; picking work because it is cheap; reporting an estimate as a measurement; leaving
unmerged or failed runs out of a figure; a per-slice LLM value judge; a progress-per-credit score
in the bundle or state; new per-run verification steps; a supervisor-prompt goal block (its pick
order and holds are already mechanical, and a blunt "never wait" reads against those waits).

## A credit stop is recorded by the tick wrapper and resumed before any other work
When a build session ends on a `rejected` rate-limit event, `mr-interrupted` records the stopped
slices (tier, model, effort, CLI session, launch vars, reset time, and whether the limit covers
one model or all) before any gate of the tick; the first tick after the reset writes their
launch vars back and its one action is to relaunch all of them, at the tier they were stopped
at, on the stopped CLI session when its transcript is still on disk. The tool, not the prompt,
decides each case: a slice leaves the record only when it is launched again or a lookup shows
nothing to resume (PR merged or open, `blocked:`, spec section gone, 14 days old); a slice still
running is skipped and `mr-spawn` refuses a second launch of it; a resume that fails twice is
capped and raised to the operator once, where a failure is a relaunch the vendor refused again
or a launch `mr-spawn` refused for a cause that does not clear by itself, and an offer nothing
acted on is offered again uncounted; a slice waits while any stop that covers its model does;
a one-model limit stops and gates only that model; and
under the operator hold the scan records and does nothing else. Fan-out launches every ready
candidate that passes a named rule (overlap, structural, `after:`, 4 in flight, memory, quiet
window, the governor's thresholds); spending the weekly credit early is not one of them.
A stop is not a failure, so nothing about the slice is re-decided: the work costs the same
credit whenever it runs, an interrupted run's context and uncommitted step are the most
expensive things to rebuild, and a decision session that has to infer what was stopped — or
that never runs because a hold, the budget stand-down or its own refused session ended the tick
first — leaves the work parked until someone notices. A lookup that cannot answer keeps the
slice and launches nothing, because a wrong resume spends a session and a wrong drop loses work.
Rules out: escalating a credit-stop resume to the hard tier, ranking it behind other picks,
holding a ready slice to spread spend over the week, moving the detection, the leaving rules or
the reset arithmetic back into the supervisor prompt, dropping a slice because its wrapper
exited 0, offering a failed resume without bound, counting an offer nothing acted on as a
failure, and touching a stop flag or starting a watcher under an operator hold.

## The budget governor reads the plan's real utilisation; the dollar calibration is its fallback
`mr-situation` grades the governor (NORMAL, SOFT-PAUSE over 90%, HARD-STOP over 97%) from the
utilisation the CLI's `rate_limit_event` rows report per plan window
(`mr-rate-limit-telemetry.jsonl`), and from the ledger's dollars against `mr-budget-config.json`
only for an axis with no reading in force; `budget.source` in the bundle names which decided.
A window covers one model when its name carries the model or `telemetry_window_models` maps it,
every model otherwise (the scope rule of `mr-interrupted`): the windows every model shares set
`budget.state`, a model's own window sets `budget.model_states.<model>`, and `mr-spawn` refuses a
new launch on a model whose own window is paused while other models launch. A reading is its
window's newest sample among rows whose `resetsAt` is ahead, under the `resetsAt` that sample
carries. It is void once that `resetsAt` has passed, acted on as read for `telemetry_fresh_s`
(3 h), and after that a window still over the soft threshold reads SOFT-PAUSE: `telemetry-stale`
on a shared window, and on a model's own window a pause that `mr-spawn` lets one launch per
`telemetry_fresh_s` through to re-measure, with `fable_ok` false meanwhile. HARD-STOP arms its
reset tick for `budget.resets_at_utc`, the plan's own reset.
The dollar figure is this loop's ledger against a hand-set limit, and the plan has refused credit
while it read 40%; the plan's figure is the one that cuts a run off. The thresholds avoid that
waste (a run started just under the cap dies mid-way) and do not pace spend. The plan's figure
also falls inside a window (measured: 0.95 to 0.77, 0.93 to 0 with the same `resetsAt`), so an
old reading is never held to the reset: a stale HARD-STOP would leave no session to see the
fall, where SOFT-PAUSE lets one decision session run, launch nothing new and leave the next
sample. Only sessions on a model report that model's window, so a stale pause there can be
lifted by nothing but a launch on that model: one launch per freshness period is that probe
(claimed by a `.model-window-probe.<window>.<reset>` marker in `$MEM`), which bounds what a
window still at its limit can cut off to one run per period instead of a whole fan-out. The
newest sample names the window's instance because the plan's latest word is the one in force:
ranking instances by `resetsAt` would let one row with a later reset time void every sample
after it.
The dollar scale itself is fitted to those readings (`mr-budget-calibrate`, 2026-11-26): the
median, over the last 9 closed seven_day windows whose utilisation rose at least 0.20, of the
ledger dollars landing between a window's first and last reading divided by that rise. MERGED and
LAUNCH rows add nothing (since 2026-08 a MERGED row's cost repeats its session's FINISHED row; a
LAUNCH row is an estimate), and an open window is left out (its live runs are not in the ledger
yet). The July anchor's $2,783 was 1.6x the fitted $1,713, so every headroom figure overstated
what a launch could spend before the plan cut it off. `fable_allowance_usd` is scaled by the same
ratio. The tick re-checks the fit weekly and asks the operator when it drifts more than 20%; it
never rewrites the tracked config. Because the dollar scale is now the tighter one, dollars alone
never HARD-STOP a window the plan holds an old, low reading for: that reads SOFT-PAUSE
(`calibration_hard_capped`), so one session runs and resamples while nothing fits past the hard
line — a fitted scale must not be able to stop the loop until a weekly reset. Only a `seven_day`
reading lifts it (a `five_hour` one says nothing about the week). Under the cap a live run's
fable→opus fallback and its next phase also go ahead, as they do on SOFT-PAUSE: they finish work
already started.
Rules out: holding a pause on the highest reading of a window, standing the loop down on a
reading older than the freshness bound, an automatic weekly rewrite of the limit (it compounds and
dirties the main checkout), dropping a model's stale over-threshold reading (the
dollar fallback then reads the model as open), pausing every model for one model's window, and moving
the grading or the window rules into the supervisor prompt.

## Noisy Bash output is filtered by rewriting the command, not the result
The quiet hook rewrites recognized noisy commands to a tee-to-log wrapper that withholds pass
walls while keeping failures, diagnostics, and summaries whole; the full log path is printed,
and `NOFILTER=1` bypasses. Post-hoc result truncation loses exactly the failure lines that
matter (measured), while command rewriting keeps the complete output recoverable.
Rules out: `| tail -N` habits on gate commands, and filtering that touches piped/complex
commands (they're left alone by design).

## Loop tool paths under `memory/projects/` are an external interface
The user crontab, the operator's `~/.local/bin/mr-supervisor-*` commands and the Stop hook in
`~/.claude/settings.json` call `memory/projects/mr-native-tick.sh`, `mr-usage-snap` (and its
`.log`), `mr-supervisor-disable` with its sibling `mr-hold`, `mr-situation`, the
`.native-supervisor-disabled` flag and `.claude/hooks/gates-stop.mjs` by absolute path, and
`mr-supervisor-status` reads `mr-native-tick.log`, `pending-events/` and `decisions/`; those keep
their paths.
The callers live outside git: a change that moves or renames one cannot update them, and no
check fails — the loop just stops ticking, or every live session references a missing hook.
Rules out: relocating the `mr-*` tools (to `scripts/`, say) or deleting `gates-stop.mjs` as a
repo-only change. The operator repoints the outside caller first.

## A report-only scan lists history-style comments a diff adds
`memory/projects/mr-comment-scan` reads the lines a slice's commits add and lists comments and
doc lines carrying a work-tracking id or history wording. The slice brief runs it before the PR;
a finding is reworded or answered in the PR body. It never fails a build and is not a merge gate.
The documentation rule in `standards/principles.md` is judged by the reviewer, but an agent under
pressure skips prose rules, and the commonest violations (a slice id, "used to") are mechanical
to spot. Scanning added lines only keeps the existing corpus from flagging every diff.
Rules out: promoting it to a failing gate, scanning whole files, or an inline suppression marker
(a comment written for the tool to parse). This scan and the test census (see the entry below)
are the two sanctioned source-text scans; neither licenses others (`standards/testing-tdd.md`).

## The test census is a report: recorded at milestone close, acted on at elaboration
`memory/projects/mr-prune census` reads the game repo's test files at a commit and prints the
suite's size per package and the tests that are exact twins of an earlier test in the same block.
It is a second report-only source-text scan, beside `mr-comment-scan`; it exits 0 whatever it
finds and no gate reads it. A row is a candidate for someone to read, never a reason to delete:
`standards/testing-tdd.md` (Deleting a check is legitimate) stays the only authority for removal.
Twins: same file, same enclosing block, same declaration form, and a token-identical body
(comments and whitespace between tokens ignored, every literal compared as written) that does not
depend on the test's name. The later test is the candidate, the earlier the survivor. A pair whose
path or names carry a protected token is listed apart and follows the standard's protected path.
`mr-prune twin` re-checks a claimed pair at a commit, and only with the candidate as the later test.
A pair that is identical on purpose is recorded with `mr-prune keep` in the tracked
`memory/projects/mr-prune-keep.json`, keyed by file, test name and body hash, and is not listed
again until the test changes. The look is when a milestone closes, when everything it added
exists; a removal is acted on only when a spec is elaborated, in a slice that already lists the
file, or through the structural queue, never in a session of its own.
`mr-prune close` records that look once per milestone. The milestone's commits are the ones whose
subject names one of its slices as `<type>[(<scope>)]: <slice id> — `, less any a later commit says
it reverts: the rule `structure.spec.md` uses for "built". They are a set, not a first-to-last
range, because other milestones, refactors and CI fixes merge between a milestone's slices. Each
candidate in the files those commits changed gets one route: `slice` when an unbuilt slice of
another spec already lists a file of it, so that spec's elaboration acts on it; `structure`, into
one refactor section per close, capped at 6 rows and 12 files so that one run can read every row
before it removes any; `report` for a protected row and for an orphan wider than 12 files, which
is a design question.
Measured on the suite, almost nothing is provably redundant under a rule strict enough to be safe
(the strict count was zero). Mutation results cannot show a test is redundant (a few tests kill
every mutant of a module whose other tests assert different rules) and TypeScript has no mutation
tool. A dedicated prune session costs tens of dollars per milestone to act on a usually empty list.
Rules out: promoting the census to a failing gate or a ratchet on its counts, an inline keep
marker in test source (a comment written for a tool to parse), using a row, a count or a mutation
result as a deletion reason by itself, a first-to-last commit range as what a milestone added, an
uncapped section or one section per candidate, and a per-milestone prune session with its own PR
type: the tester A/B experiment measured test bloat at about $0.20-0.25 a slice, and the tester's
writing rules now cut it where the tests are written.

## The tester runs on Opus at medium effort and files defects apart from questions
The `tester` agent is Opus at effort medium on every tier. It writes tests for behaviour a
criterion states or directly implies (its boundaries and refusals), and reports each finding once, as a defect (one observable wrong outcome with
evidence) or a question (spec silence, an unsure runtime fact, a test-file or brief slip).
Measured by the tester A/B experiment (2026-11-13/14, 16 slices, five arms, a Fable judge): Opus
medium found all 4 confirmed defects whose fixes merged (10 of 11 once confirmed defects not yet
fixed are counted), the two Sonnet arms found 0 of the 4, and high effort found no more than medium
in either model. Every real finding came from the tester's written claims about the base code and
the spec, none from a failing test; a blind review of four slices' tests scored the arms' test code
nearly the same, with Sonnet medium the leanest. Of 132 judged items, about 70 false positives were
spec silence claimed as a defect or claims about test files and the brief, which the two-channel
report separates without losing any real finding (each real one named a concrete wrong outcome).
The game repo's copy of `tester.md` is generated from the harness file (`scripts/sync-agents.mjs`)
and `mr-selfcheck` reports drift against the game's `origin/master` (a FAIL in the main checkout's daily
run): rooted runs start in the game repo, whose agent of the same name
shadows the harness one, and a stale copy (Sonnet, no effort) silently ran 17 tester calls on
Sonnet and the hard tier's at the parent's xhigh before 2026-11-26. Every agent both rosters carry
must also agree on `model:` and `effort:`; their bodies stay project-owned.
Rules out: a Sonnet tester ($1.86 a run against Opus medium's $5.39, but dearer per slice once a
missed defect is priced above $10.35, the experiment's break-even), raising tester effort, and
tests that pin behaviour no criterion states. Untested and cheaper, if cost ever forces it: Sonnet
medium writing the tests beside an Opus medium pass that only files findings.

## A build session runs as one session; splitting it into phases measured worse
A build runs as one session. The phase split (`mr-phase-ab`: plan+red tests, build, and finish as
three fresh sessions joined by a handoff) was tried on the first hard-tier feature slices after
2026-11-27 and is disabled. The analysis was recorded early, at 2 phased and 2 control slices merged,
because the Fable limit was reached (`phase-ab/analysis-2026-11-28T035922Z.md`). Every slice ran on
fable at xhigh, in the same milestone family. The split did cut the context each main-thread turn
re-reads, by about 40%, but each phase re-oriented from scratch: it read the handoff, plan and PR
draft, loaded the skills again and re-explored the code. Turns rose 76%, cache writes 66% and
output 48%, so cache reads, the targeted cost, came out flat. Ledger cost rose: +20% against
control, +14% on a size-matched pair, and about +$21 a slice against a size model fitted on 20
baseline slices. Quality showed no difference (first-try merges, CI green, residuals no higher).
n is tiny, so this is a direction, not a measurement. The launcher and `mr-phase-ab` stay in tree,
disabled. A slice is never assigned after a build session of it has run, and `exclude` records a
slice whose arm did not describe its build: lpw-32, built unphased, was assigned only on its fix
resume.
Rules out: re-enabling the three-phase split as it stands; four phases (a tests-only session pays a
fresh prefix for one tester call). Untested, and each needing its own trial: a single reset before
the finish phase, where context peaks, and a handoff that carries verified state and loaded skills.
Worth a trial only if main-thread context cost dominates again, for example on much larger slices.

## A decision session is skipped only when its inputs equal those of a budget-held no-op session
After a decision session whose one DECISION line is a stand-down naming no action and holding every
ready candidate on the budget alone (`held=…:budget`; `mr-tick-fingerprint mark-ok`), the tick
re-reads every input a decision depends on — bundle decision fields, both repos' heads and open PRs
with their check states, specs, ledgers, doctrine and configs, state keys, flags, the date — and,
if nothing changed, writes `.noop-tick`. The next cron tick with the same fingerprint, no event, no
pending event and no credit-stop resume stands down free (`STANDDOWN unchanged-since-noop`), only
within 90 minutes of that session's start and while the plan's utilisation was sampled within 90
minutes: on the hourly cron at most one tick in a row is skipped, so the budget reading cannot go
stale behind skips. An unreadable input never matches. 34 of 245 paid sessions in 14 days only
stood down; the operator asked for free stand-downs only where they are accurate, and to pay rather
than risk stopping work, so only the budget hold is ever marked. Its one blind spot is accepted and
bounded: the plan can restore credit mid-window, and while nothing runs only a paid session takes
the reading that shows it, so with no live run a restore is seen at most one tick (an hour) later.
A window's own reset is never hidden — `mr-reset-watch` fires a `src=reset` tick, which never skips
— and a live run's sample changes the fingerprint. Setting `NOOP_MAX_AGE_S=0` in
mr-native-tick.sh turns skipping off.
Rules out: predicting the session's decision in the wrapper, skipping event or manual ticks,
marking a stand-down whose cause clears with time alone (a human at work, a quiet window, a merge
left for the next tick), and writing the marker from the fingerprint alone (a failed attempt also
leaves the inputs unchanged).

## The residual backlog is worked by a periodic review, never capped
Every residual stays recorded until a documented disposition closes it. Every `every_merges` (12)
merged slices the supervisor launches an `rv-<utc>` review (`mr-residual-review-playbook.md`): a
routine, report-only run that checks the rows whose cited files changed since they were filed or since
an earlier verdict (`mr-residual-history sort`), gives each a verdict with evidence (FIXED needs the PR
and the covering test) in a verdict file later reviews read, and proposes at most two ranked fix
clusters, as a `clusters` array in its verdict file. The supervisor re-checks a sample of the
verdicts, applies them, promotes the clusters (re-validated against master; or declines or
supersedes one with a reason, `mr-situation --decline-cluster`) before it launches another review,
and builds them through the residual share in Pick work (2026-12-11: 8 of 10 drafted, review-checked
clusters had never been built, merge ticks saying "next tick"); a cluster's other rows are
dispositioned when its slice merges. Milestone elaboration folds
the open rows on its files into its slices (`mr-residual-history related`) and gives every
multi-slice flow a journey criterion, so fewer gaps become residuals at all. Measured 2026-11-26:
206 open rows (1 HIGH, 46 MED, 159 LOW) and 189 new ids in 14 days against about five fix slices.
A review is not due while an `rv-*` lock or PR is open in either repo (an unreadable harness PR
list counts as open).
Rules out: a ceiling that drops rows, age-based closing, and a review run that writes registry
rows or specs itself.

## Structural work is not ranked by a tool
A proposer/skeptic debate and a judge (2026-11-26) found that ordering structural slices by the
tokens they save decides nothing file order does not: `structure.spec.md`'s open slices are an
`after:` chain plus one ready design slice, and plan extraction lists are fixed-order. Reads are
concentrated (`client/src/main.ts` in 22 of 40 runs at about 73k characters a reading run;
`docs/DECISIONS.md` in 35 of 40 at about 39k: `memory/projects/readshare-2026-11-26.txt`), so st-21
takes that file as an input.
Revisit when a tick finds more than five independent ready structural candidates, or three or more
refactor plans list extractions at once (the supervisor files the question); st-21's plan names the
extraction after which `main.ts` reads are measured again (a drop under 25% is an operator question,
not a ranking tool).
Revisited 2026-12-11 (monster-realm#980), when three plans listed extractions and none still moved
code out of `main.ts`: plans are sectioned in file order. A later plan's independent line is
interleaved ahead of its turn only when the work it would unblock is blocked and the loop has
nothing else to launch (operator). The plans `st-58` to `st-60` write are sectioned after
`test-pins.md` in the order those slices merged, not in file order (claude-harness#486).
Function-shape work enters the same way, by a reader: a spec author's structure pass, the
restructure sectioned with a move, or a build's `structure:` note that the supervisor sections or
declines when the slice merges, after reading the function whole. A list of large or branchy
functions needs a cutoff or a sort key, and that figure then chooses the work. Revisit when the
weekly review has named, in weeks spanning two milestone closes of ten or more slices each, handlers
that gained a feature's body with no note and no answer in the slice's spec section: a run that
names one files, or comments on, one harness `mr-ask-drew` issue, where the operator decides.
Rules out: a function-size or complexity census while that gap is unshown; rows ordered or cut by
a figure; a function-size or complexity threshold in rule text, or a linter rule switched on to
enforce one; a ratchet; a structural residual category.

## A function is reshaped in a restructure slice, never inside a move
A restructure is a refactor kind of its own (`standards/spec-driven.md` §Refactor slices): it
reshapes one named function inside its file, its parts becoming named functions under the dispatch
or order it keeps, and changes nothing a caller can observe. A move that relocates whole a function
holding several features' bodies, or doing several separately nameable jobs, is sectioned together
with the restructure it leaves owed.
A handler that holds every feature's body is re-read whole by each build and review that touches
it, and each new feature's review has to cover the old ones. There was no kind for reshaping one.
Monster-realm's st-36 moved the client's command `dispatch` whole (361 lines, arms of up to 33) and
no section followed; feature slices add bodies to handlers in place (the debug `snapshot` went from
83 to 179 lines in five slices); and st-43, a reshape inside one function, had to be sectioned as
an interface change.
Rules out: reshaping inside a move; a new `type:` token or commit type for it (no tool would read
it: `tier:` already carries its routing, it is scheduled and audited as the other kinds are, and
its section's first sentence names it); a restructure that changes a signature, a call to the
function, an export or a second production file, or replaces an exhaustive match with a registry
or trait; a section or criterion whose reason is a line, branch or complexity count; a PR-body
sentence as the only record of a restructure owed.

## The reviewer judges under-structuring as it judges over-engineering
`standards/principles.md` gains a Tier 2 rule (a function that gains a body per feature is an
extension point not yet named) and two red flags (a body added inline with no landing function,
restructure or record; cosmetic splitting). The `reviewer` reads each function a diff grows whole,
and `/simplify` treats a restructure's named parts as its deliverable. Every rule the review lenses
carried pointed one way (premature abstraction, the third copy, no interface for one
implementation), and a hunk read alone hides growth in place, so the lenses had no reason to flag
accretion and `/simplify` had a reason to inline a restructure back. The game repo's own `reviewer`
(not synced: `scripts/sync-agents.mjs`) carries the same sentence.
Rules out: a separate structure lens agent (the `reviewer` already reads every code slice); a line,
branch or complexity count in any of these rules; a committed corpus of seeded diffs with its own
run (the rules are judged by a reader; a demonstration belongs in the PR that changes them).


## The code-index daemon's writes count as human activity only when no agent was recently at work
The tick's human-activity probe ignores `$PROJ/.codegraph/*` while a build run is live, or when a
build run or a supervisor decision session ended in the last 12 minutes. The daemon reindexes
whatever the agents change, and in the week to 2026-11-27 its files caused 90 of about 100
recent-writes stand-downs and about two hours of merge and launch latency in one day (a finished
slice waits through 7-minute retries). An agent session also starts the daemon, which writes
`daemon.log` when it starts and again when it idles out 5 minutes after its last client, so the
window is the probe's 6 minutes plus that timeout plus a minute; both stand-downs on 2026-11-28
came 8 minutes after a decision session ended. With no agent at work in that window the writes
still count, so they remain the backstop for an edit a human makes inside a worktree (operator,
2026-11-27).
Rules out: dropping `.codegraph` from the probe outright (mr-spawn's list), which loses that backstop.

## The merge audit forces a read on a bindings change without a protocol bump, and on conceded deviations
`mr-audit` adds two POLICY read triggers (`contract`):
- **Bindings without a protocol bump.** The generated client bindings changed while `game-core`'s `PROTOCOL_VERSION` / `MIN_CLIENT_PROTOCOL` did not. In the 80 commits before 2026-11-28 this happened 4 times in 13 bindings changes.
- **Conceded deviations.** An added line concedes a deviation from the spec ("measured deviation", "deviates from the spec", "not met as written" and kin).

A blind review of 20 merged slices (memory/projects/model-compare-2026-11-28.md) found both: an older client unable to decode a new public-table variant, and 4 of 7 MED defects that were a criterion not met as written but documented instead of DEFERred. Both triggers force a read, never a block, because not every bindings change breaks old clients. The supervisor treats a conceded deviation as an unmet criterion, and the build-loop prompt says so.
Rules out:
- matching "accepted cost" alone, which is a normal decision-entry trade-off (6 of 79 recent feature commits use it);
- blocking a merge on either trigger;
- a per-run LLM check for conceded gaps.

## A slice fixes the comments and doc lines its own change made false
A line of `ARCHITECTURE.md` or `docs/DECISIONS.md`, or a comment anywhere in the code, that a slice's own change makes false is corrected in that slice and listed under `touches-delta:`, never filed as a follow-up. This holds for refactor slices too: it is not a widen, and a test's assertions stay as they were (`standards/spec-driven.md` §Refactor slices, `standards/testing-tdd.md` §Behavior-preserving changes). `mr-touches scope` counts a modified code file outside the set whose diff is comment-only, judged per changed line on both sides, as in scope; it lists it as `comment_only`, and `mr-audit` forces no read for it. Not comment-only:
- a tool directive (`eslint-`, `@ts-`, `biome-ignore`, coverage pragmas, `#[...]`);
- a Rust doc line that can be a doctest;
- a JSDoc type tag in a JS file;
- an added or deleted file;
- a prose file;
- any not-grantable file.

On 2026-11-28, 3 of the 10 residuals filed by st-24 to st-27 and lpw-37 were this kind of line. The runs had followed the brief, which allowed only a new DECISIONS entry, and the refactor rule, which allowed test edits only to imports, mocks and pins.
Rules out:
- prose files outside the doc set: a `docs/` plan can steer what the loop builds next, so it keeps the normal widen rule;
- a forced read for each comment-only file: it changes no behaviour.

## The acceptance re-run respects docs-by-reading, sectionless slices and the harness repo
`mr-gates verify` stopped producing three false FLAGGED results (9 of 16 audited merges in the week to 2026-11-28 carried a flag):
- **Docs slices.** A `type: docs` section's criteria are checked by reading. A ledger whose live gates are all MANUAL with resolving citations is no longer `NO-CHECK-EXECUTED`, and is not held to the MANUAL cap. A feature section that goes all-MANUAL keeps both rules.
- **Sectionless slices.** A slice seeded with no section (Spec `(none)`, the zero-criteria Seed) is not `SPEC-SECTION-NOT-FOUND`; examples are a residual review and a milestone close. A slice seeded from a section that is gone keeps the flag.
- **Harness slices.** A harness ledger's CHECKs had run in the game repo. Its `mr-selfcheck` gate (about 2 minutes) also used up the audit's 90-second budget, so every other gate went NOT-REVERIFIED. Now the ledger's `Repo:` picks where its CHECKs run. Full-suite gates (`mr-selfcheck`, `just ci`) run last, with their own timeout, and only when 150 seconds of budget remain. Otherwise verify names the gate and its command for the supervisor to run. It is still NOT-REVERIFIED and still fails closed.
Rules out: trusting a run's own full-suite result, and raising the audit's budget past the supervisor's tool timeout.

## Rarer supervisor rules live in a sections file the prompt points into
The supervisor prompt had grown to 19.2 KB, over mr-selfcheck's 15 KB note, and every tick pays for all of it. Rules for situations most ticks never meet now live in `mr-supervisor-cases.md`, moved verbatim:
- credit stop, abnormal pass outcomes, red checks, merge conflict;
- milestone close, HIGH/CRITICAL promotion, structural sectioning, decisions;
- hold flag, Playtest-3, mutex takeover, sandbox worktrees;
- harness slices (anti-reaccretion and their gate), moved 2026-12-11.

Each sits under a `## <name>` section that a prompt line names with its trigger (`CASES §<name>`), and the tick reads that section before acting. The prompt is now 15.1 KB. mr-selfcheck A5 fails on a named section that does not exist or a section nothing names, and holds both files to the hold-flag rule. The tick fingerprint includes the cases file.
Rules out: moving the rules most ticks use (merge audit, typed-merge, quiet window, fan-out). A tick would then read the file nearly every time, which costs more than keeping them in the prompt.

## A build runs on Fable only when it is large, measurement-gated, contested or a retry
A rooted build is hard tier (Fable at high) only when the spec's `size:` is M or L; it is
netcode/predictor design or measurement-gated (the A0 rig, byte or latency budgets); a decision or
a cross-slice criterion conflict is open; or it resumes a no-progress park or a failed attempt.
Everything else, size-S closed-spec fixes, decision-driven flips and dependency-only ci-fixes
included, is routine (Opus at high) on any surface. Specs state `size:` on every slice and write
`tier:` by this rule, and the launcher uses the spec's `tier:`; the supervisor applies the rule
itself only to a slice without `size:` (which keeps the old surface rule) and to a resume. Design
slices and interface or ownership refactors stay hard whatever their size. The lenses and the merge audit's hard read stay keyed on the
surface the diff touches, and the wrapper still escalates a failing routine run's last attempt to
Fable (operator, 2026-12-11; `docs/routing.md` §Model).
The Fable allowance binds before the plan's total: on 2026-12-11 it stood at 34% against 27%
overall, so it runs out at about 79% of the plan. Only the main thread runs on Fable, at about 1.5×
Opus's price per token. The surface rule had put 24 of 26 typed slices of one spec on Fable,
two-constant flips and size-S privacy fixes among them (wr261211-b and -c: $14.52 and $23.04 of
Fable). Moving such slices frees an estimated 7–10% of the Fable week for the netcode design work
that needs it, and 2–3% of plan credit. Size, open questions and measurement are what call for the
stronger model; the surface decides what must check the result, and that is unchanged. Cost,
attempts and follow-up fix slices are measured per tier for two weeks and the rule reviewed then.
Rules out: routing by surface alone; moving a slice that meets a hard condition to Opus to save
Fable; narrowing the lenses or the hard merge audit along with the tier.

## Builder effort is an A/B experiment with a pre-registered stop rule
Builder main sessions on fresh hard and routine launches run at medium or high effort by arm:
sha256 of the slice id even → medium, odd → high, recorded with the launch. The wrapper applies the
arm (`$MEM/mr-effort-ab`; kill switch `enabled` in `mr-effort-ab.json`); the supervisor passes the
routed effort and never picks one. Excluded: resumes (park, failure, usage limit), `ci-fix-*`, `rv-*`, `close-*`,
slices of unknown type (fail closed), `type: design` and `type: docs`, the content tier (already medium), the wrapper's final-attempt
escalation (always high), and all subagents. Pre-registered metrics per arm per tier: CLI cost per
slice (ledger), attempts, park/kill rate, follow-up fix slices (a ci-fix or a residual reopened
against the slice within 7 days), mr-audit FLAGGED, lens BLOCKER/MAJOR count. Stop at 10 slices per
arm per tier or after 3 weeks: a tier adopts medium if its mean cost is at least 10% lower and no
quality metric is worse, otherwise it returns to high (operator, 2026-12-11). `mr-effort-ab report`
computes cost, attempts, park rate, FLAGGED rate and follow-ups (ci-fix runs and residuals filed or
reopened against the slice); lens BLOCKER/MAJOR counts are not recorded mechanically, so they are
read by hand from the PRs' `Lenses` sections before any ADOPT, and the report marks each metric it
could not measure and holds ADOPT until that reading is done.
The main thread is about half of a hard build's dollars and effort is its dial, but nothing measured
says high buys quality on these slices; for the tester role, high found no more than medium
(2026-11-13). An arm fixed by the slice id keeps selection bias out of the comparison.
**Hard tier: high** (operator, 2026-12-25, claude-harness#443). At 10 slices per arm medium cost 39%
more per slice (mean 42.50 against 30.60 dollars), took 1.4 attempts against 1.0 and parked 2 slices
against none. Both hard arms are full, so the tool assigns the tier no more arms and every hard launch
keeps the routed high. The routine tier is still being measured.
Rules out: medium effort on hard-tier builds; choosing an arm per slice by judgement; reading the result before the stop rule; widening
the arms to resumes or subagents without a new pre-registration.

## Headless runs load only the tools they use
Ticks and builders the loop starts drop the operator's interactive loadout. Ticks run with
`ENABLE_CLAUDEAI_MCP_SERVERS=false`, `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1`, `--strict-mcp-config` with
no servers and `--disable-slash-commands`. Builders run with `ENABLE_CLAUDEAI_MCP_SERVERS=false`,
`--strict-mcp-config --mcp-config $MEM/mr-headless-mcp.json` (CodeGraph, serving
`explore`, `node`, `callers` and `callees` through `CODEGRAPH_MCP_TOOLS` so agents without a shell
can list callers, and codebase-memory-mcp; nothing else) and `--settings` that disables the non-game plugins; they keep skills (3–5 Skill calls a
build) and auto-memory (they read topic files). Agent definitions drop the gitmcp doc tools; the
version-exact SpacetimeDB reference is the pinned crate source under `~/.cargo/registry/src/`.
Every session and subagent had paid for about 99 skill listings, claude.ai connectors, plugins,
three gitmcp doc servers and a user-scope SpacetimeDB docs server (0 calls in 5 builds; both
SpacetimeDB sources served the wrong version, HEAD and 2.6.0, against the pinned =2.16.1), and for a
27 KB memory index that was cut off anyway: about 6% of weekly credit (2026-12-11 audit). Ticks made
no Skill calls.
Rules out: disabling skills or auto-memory for builders; a doc server for a version other than the
pinned one.

## Paid-for loop output reaches a build before more is produced
- **Review clusters** are promoted before another review launches ("The residual backlog is worked
  by a periodic review, never capped").
- **Kill gates.** A spec labels each kill gate SAFETY or TRADE-OFF, and a TRADE-OFF gate carries the
  operator's ruling on a miss, asked before launch: "accept the miss" ships the flip switched on in
  the slice's own PR; "hold" merges it switched off with the flip commit on a `<slice>-flip` branch,
  landed by a routine cherry-pick slice. A SAFETY miss is the kill or park path. wr261204-x2's
  foreseeable watcher trade-off was ruled only after its merge, so the flip became a new hard slice
  ($15–30 an event).
- **Forks.** An "X or Y" criterion that changes what a player sees or touches privacy is asked at
  authoring, and only the uncontested half is specced; a fork a build finds is filed at once, the
  rest deferred, and a builder never flips direction on one lens's word (wr261211-c flipped on a
  reviewer's word; the operator then chose a third option).
Each is credit already spent whose output did not reach a build, or reached it only through another
paid session (operator, 2026-12-11).
Rules out: launching a new review while clusters are pending; ruling a TRADE-OFF disposition after
the build; a builder settling a player-visible fork itself.

## Merged loop worktrees are removed by code after every supervisor session
`mr-wt-clean --apply` runs from the tick wrapper after each supervisor session. It removes a
`<repo>/.claude/worktrees/<slice>` worktree only when the slice has a ledger row, no runner
lock or in-flight entry, no live process inside, nothing modified or untracked, no ignored path
outside a regenerable set (build output, `node_modules`, the index dirs; a `.env` or local notes
keep it, since git's own remove would delete them silently), no assume-unchanged entry, no lock,
and a merged PR whose head contains its HEAD (asked even when the HEAD is pushed: pushed is not merged)
— or, for a slice that never merged, no open or merged PR on its branch and a PR closed unmerged at
least 3 days earlier whose head contains its HEAD, so the work stays reachable on GitHub;
at most 3 a run, by unforced `git worktree remove` and `prune`. A worktree without a ledger row is
operator work and is never touched. When a main checkout's HEAD moved, its CodeGraph index is synced
and its cbm index rebuilt. A worktree's own cbm directories (outside every repo, see "Code
intelligence") go with it, and any whose recorded worktree is gone — abandoned, experimental or
scratch — are swept once 6 hours old; both kinds stay while that worktree's cbm daemon runs (a
listening socket or its held cohort lock). Unregistered directories
left by interrupted removals, and shared-store cbm projects whose root is gone, are listed for a
human, never deleted: git cannot vouch for the first, and
`delete_project` is denied to agents. The merge step had said "remove merged worktrees" in prose,
and 28 game-repo worktrees held 145 GB on 2026-12-11 (two 12 GB unregistered leftovers among them);
each worktree now also carries its own indexes (operator, 2026-12-11).
Rules out: worktree removal as a prompt step; forced removal; deleting from cbm's shared store or
recursive deletes inside a repo checkout from an automated step.
