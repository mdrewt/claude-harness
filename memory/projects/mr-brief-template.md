Build exactly ONE mergeable Monster Realm v2 slice — `<SLICE>` (<TARGET_DESC>) — then stop. Follow `specs/monster-realm-v2/build-loop-prompt.md`, the project `AGENTS.md`, and `~/.claude/harness/standards/` (`testing-tdd.md` is the verification SSOT). Right-size: if planning shows it's large, ship the smallest coherent increment and DEFER the rest.

**Scope:** your diff ⊆ `touches:` — <TOUCHES> — plus sibling tests of declared code files, lines your diff made false in `ARCHITECTURE.md`/`docs/DECISIONS.md` or any code comment (comment-only; fix, never file), a new DECISIONS entry ONLY at `standards/decisions.md`'s bar (mandatory if `touches:` names it). List extras under PR-body `touches-delta:`. Need another file (proved by probe, red test, compile error, named pin, or a line your diff made false; never insurance)? Unless your spec forbids widening: `$MEM/mr-touches widen --slice <SLICE> --why "<proof>" <path>…`; REFUSED = hidden dependency: stop + handoff note.
**Boy Scout (within `touches:` only):** bounded in-file cleanups (file-local names, dead code, comment accuracy), ≤ ~40 lines / 3 hunks, attributed under `boyscout-delta:` (`file:lines — why`); excess is a follow-up flag, never a blocker; no cleanup in gating tests or interface-freeze slices.
**`type: refactor` slice:** `standards/spec-driven.md` §Refactor slices binds (PR title `refactor(<scope>): <SLICE> — …`; `moved-tests:` rows; whole or parked, no DEFER, no `mr-touches`); the Boy Scout cap never limits the declared work.
**Only a `ci-fix-*` slice fixes/reverts a red `master`** (over scope and Boy Scout); others keep building.

**Facts:** `$MEM` = `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects`; the spec corpus: `$MEM/../../specs/monster-realm-v2/`. Decisions live in `docs/DECISIONS.md` only; an `ADR-NNNN` in a comment names nothing. `mr-*` flags: each tool's header comment (no `--help`). Scratch: plain `mktemp -d`, removed by `$MEM/mr-clean-scratch --apply <dir>` as its own command (refused: report it); `rm -r` is blocked.

**Worktree:** <WORKTREE_MODE> From the main checkout (left on its branch), `git worktree add <WT_ROOT>/<SLICE>` from the latest `origin/<BASE_BRANCH>`, then `$MEM/mr-cg-index <WT_ROOT>/<SLICE>` (re-run it after each edit batch and before a querying subagent; a FAILED/REFUSED line: Read/Grep, in `not-verified:`); read symbols via `codegraph_node`, not grep+Read; unsure? CodeGraph first. NEVER run mutating git (`stash`, `checkout`, `commit`, `reset`, …) on the main checkout. Cwd resets between tool calls: run repo commands and `mr-gates check` as `cd <WT_ROOT>/<SLICE> && …`.

<RESUME_BLOCK>

<TIER_BLOCK><REPO_BLOCK>

**Checkpoint + stop flags:** commit + `git push` a `wip:` checkpoint at every phase boundary (plan, tests, each green increment; before long waits). Between phases and while waiting, if `/tmp/mr_stop_<SLICE>` or `/tmp/mr_stop_all` exists: finish the atomic step, commit + push `wip(<SLICE>): checkpoint — rate-limit stop`, record the exact resume point via `$MEM/mr-record handoff --title "<SLICE> parked" --body "..."` (never edit the handoff file), and exit.

**Test-first, gated:** a `tester` (never the implementer) writes the gating tests from the EARS criteria; no implementation edit before it returns; the implementer never edits them; `design`/`docs` slices: none.<SKILLS_BLOCK>

**Acceptance ledger** `$MEM/gates/<SLICE>.gates.md` (supervisor-seeded from the spec; never choose or delete criteria): in PLAN give each gate a `CHECK:` (a real test-runner invocation of named in-repo tests, or an `mr-*` tool) and an `EXPECT:` matching only success; run `$MEM/mr-gates check --slice <SLICE>` after each green increment (never hand-flip a box: the supervisor re-runs each CHECK).
`DEFER: <gate-id> -> <slice id | backlog | wontfix> [category/SEVERITY] — <reason>` is the only other legal exit; deferring more than half is a sizing failure.
Put `mr-gates render --slice <SLICE> --format pr` output in the PR body.

**Definition of done:** this slice's gate (REPO above) green, honestly, per `testing-tdd.md` · review lenses closed (small findings on new code: fix) · comments/docs you add or touch state current behaviour, never history (once committed, `$MEM/mr-comment-scan --repo <WT_ROOT>/<SLICE>`: CLEAN or each finding answered under PR-body `comment-scan:`) · spec gaps/follow-ups: `$MEM/mr-gates notes add`, never a main-checkout edit. **Never trade a lens for cost.**

**Merge is supervisor-owned:** gate green locally, open the PR on `<PR_REPO>`, STOP; `gh pr merge` is FORBIDDEN to you. After ~4–5 red→fix cycles without local green, PARK (commit + push, PR left open, blocker documented).

**Valid stopping points (exhaustive):** (1) PR open + local gate green + every acceptance gate met with evidence or DEFERred; (2) a stop-flag park; (3) the fix-cycle PARK above (blocker in the handoff); (4) a decision park (`mr-ask-drew` issue filed, never `--blocking`; uncontested part built, rest DEFERred). On any park, write `$MEM/mr-gates render --slice <SLICE> --format park` to `$MEM/monster-realm-<SLICE>-progress.md`. A progress summary is not a stop — keep working.

End with: slice · merged|parked|blocked|stopped · PR URL · CI · what changed · decisions · risks.

**Foreground only:** run every subagent, build and test in the foreground; never end a turn with work in flight (long waits: poll in-turn, or checkpoint and stop at a valid stopping point). SendMessage-resume only a tester, red-team or verifier, within ~4 min of its last turn (else a fresh one: brief path + what changed); it runs in the background: `rm -f /tmp/<SLICE>-<role>.done` first, have it create that file last, poll it (≤10 min); never poll mtimes.

The PR body MUST include `Items: <feedback-ledger ids, or none>`.

**BUDGET: $<CAP_USD> for this slice — a ceiling, not a goal; cut scope only by a recorded DEFER.** Before each spawn or new top-level task: `/tmp/mr_warn_<SLICE>` = converge on finishing, no new scope or fan-outs; `/tmp/mr_stop_<SLICE>` = spawn nothing, park per Checkpoint. Blowing the cap parks the slice (sizing failure).
