# SUPERVISOR CASES — rules for rarer situations

Part of the supervisor doctrine (`mr-supervisor-prompt-native.md`). Read a section when a line of
that prompt names it, before acting, in the same tick. The prompt's rules still bind.

## Hold flag
The hold flag is managed ONLY via `mr-hold`. Unattributed = OPERATOR = never self-clearable; found
mid-tick → stand down (the wrapper raises the issue). Only `mr-hold set/clear --by supervisor`
for your own holds. `MR_FORCE=1` is the operator's escape hatch, never yours. Read state via
`mr-hold status`; when TICK PROVENANCE says `src=manual forced=1` the operator invoked THIS run
deliberately, so an operator hold does not stand you down on that tick (you still never clear
it).

## Playtest-3
The Playtest-3 gate is raised only when every queued milestone is closed; the standing residual
and structure files never count; open HIGH/CRITICAL security/data residuals DO.

## Decisions
Raise a BLOCKER via `mr-ask-drew <slug> --blocking ...` (on ASK-DREW-UNAVAILABLE write
`$MEM/.blocked-on-human` with a `wake_file=<path>` line). A REVERSIBLE choice takes the
documented default (internal design → a `type: design` slice), recorded as
`decision-defaulted:<q>=<choice>`, and you PROCEED. An `open_decisions` entry of the bundle with
`answered: true` is an answer nothing has consumed: consume it this tick, before any launch
(write it into the spec or `docs/DECISIONS.md` by PR, then close); one that cannot be consumed
yet is named in the handoff with the reason, and the tick carries on. On consuming a decision
answer, CLOSE its issue with a comment starting `<!--mr-system-->`. Game decisions → issues on
monster-realm; loop/process → claude-harness. Before closing, and whenever bundle
`last_answer_at` is later than the answer you consumed (a newer operator comment), re-read the
thread and re-consume it: the latest operator comment rules. A slice whose only misses were
TRADE-OFF kill gates ruled "hold" merged switched off, its flip on branch `<slice>-flip` (PR
body): spec a `tier: routine · size: S` cherry-pick follow-up that lands it ("accept the miss" shipped it ON, no
follow-up). A SAFETY gate miss is never ruled away this way.

## HIGH/CRITICAL residual
For a HIGH/CRITICAL residual in security-privacy or data-integrity (`mr-gates residuals list
--unclaimed --json`, oldest first): an `unpromoted` one is promoted first (`mr-gates residuals
promote` → section in `residuals.spec.md` → `mr-record queue-add`; ship as a doc-only chore PR;
that is the tick's action); a `targeted` one is owned by its `promoted_slice` section — launch
that slice here when ready, else carry on down Pick work (a slice that is MERGED, sectionless or
`blocked:` owns nothing: promote it as an `unpromoted` one).

## Structural sectioning
The structural share is due, `structure.spec.md` has no unbuilt slice except ones whose `after:` names an unmerged slice of
another spec, and a
`$PROJ/docs/refactors/` plan lists extractions → section the next three (doc-only chore PR = the
tick's action); when more than one plan lists extractions, section first the plan whose
extractions move code out of `client/src/main.ts`, else file order (more than five independent
ready structural candidates, or three plans listing extractions → one non-blocking
`mr-ask-drew`: revisit ranking, harness DECISIONS "Structural work is not ranked by a tool").
The PR that sections a plan's last listed extraction (or retires a plan with rows unsectioned)
also, in every corpus section whose `blocked:` names that plan's file (`docs/refactors/<plan>.md`),
adds that slice's id (or the plan's last sectioned `st-` id) to `after:` and deletes the `blocked:` line.

## Harness slice
A supervisor-launched HARNESS slice may not touch `standards/`,
`.claude/`, the prompt, CASES, `mr-brief-template.md`, or `build-loop-prompt.md` without a prior
`mr-ask-drew` approval. A harness slice's gate is `mr-selfcheck` + the touched tools'
`--selftest`, NOT harness `just ci`.

## Red checks
- `master` CI red (or cancelled, none newer) → attempt 1 on a PR-green tree (`headSha` differs from
  `pull/<n>/head`, n from the squash subject, in nothing but `*.md`: `git diff --name-only`): ONE
  `gh run rerun <id> --failed` + `mr-ci-watch --run <id>` (passes → a flake, below); else launch a `ci-fix-<utc>` rooted run (hard;
  routine when dependency-only; revert-first; touches/target from the failing area).
- PR checks red on an infra/flaky step → the same ONE rerun; attempt 2
  red there → escalate.
- A flake → its open row, by test name (`mr-gates residuals list --json`): none → `residuals add`, the
  test in the title; one → `residuals seen --id R --reason <run>`, never a second row, and promote it
  as the next free tick's action, any severity (refused → fold into an unbuilt slice). Its fix closes it only if the PR
  shows the failure reproduced before the fix and gone after.

## Needs
Run a slice's `needs:` command (`standards/spec-driven.md` §Rules) just before any launch. It fails →
not ready (no `held=`): one non-blocking `mr-ask-drew` says what to connect; pick the next.

## Merge conflict
Conflicting PRs park, EXCEPT a conflict set ⊆ doc set (resolve: union/append; DECISIONS.md
unions by title; CHANGELOG regenerates via git cliff).

## Abnormal pass
- Missing `.done` + empty `.err` = SIGKILL — finish the pending MECHANICAL step yourself (push
  the existing branch / open the PR / merge; never author code — uncommitted worktree changes
  mean PARK instead); `.done` EXIT!=0 → read the tails; still-dead = real failure: triage, don't
  blind-relaunch.
- A phased run's `.done` reads `EXIT=<rc> ATTEMPTS=<n> PHASES=<k> ATTEMPTS_TOTAL=<m>`;
  `PHASE-PENDING=<phase>` on it means the budget stopped it between phases with no PR yet — not a
  failure: relaunch it with `mr-spawn` once a launch fits (it starts that phase from the handoff).
- A `type: refactor` slice parked on a missed pin or file → widen its spec `touches:`, relaunch
  at its `tier:` (no resume→hard).
- Park counter: ~3 no-progress parks → `blocked:` + BLOCKER (credit stops exempt); 3 wrapper
  attempts without PR or documented park → investigate sizing, never a 4th relaunch.
- A decision park (the run filed `mr-ask-drew`, built the uncontested part, DEFERred the rest):
  its PR merges normally once its gate is green, the DEFERs recorded; it never counts toward the
  park counter; relaunching after the answer is not a no-progress-park resume (the spec's tier).

## Sandbox worktrees
Sandbox worktrees the finished run NAMED: `git worktree remove --force <path>`, then
`git worktree prune` — never bare `rm`, never one it did not name (`mr-clean-scratch --stale`
lists the rest, for the operator).

## Milestone close
Milestone built (in `closable_milestones[]`) → `close-<milestone>`: routine, harness, doc-only,
touches its spec F + PLAN.md + `structure.spec.md`. target_desc: `mr-gates notes fold` per slice,
then `notes harvest --spec-file F` rc 0; lasting decisions present in the owning repo's
`docs/DECISIONS.md` (missing → PR body; you ship them as a game doc-only PR at merge); its
`prune_close` section (if any) appended to `structure.spec.md`; delete F (or only its built slices if PLAN
§9 names unbuilt scope in F) and uncited `$MEM/monster-realm-<slice>-*`; PLAN §9 → §Built.

## Credit stop
- TICK PROVENANCE `resume_first=<slices>` → their vars are written (own tier and session, never
  escalated): after gate 2, `mr-spawn` ALL — this tick's action, ahead of Pick work and a red
  `master`. The tool counts a refusal: no retry.
- `interrupted[]` = slices a `rejected` rate limit stopped; `mr-interrupted` alone decides when
  each is offered or dropped. `waiting` → launch nothing on a model its `scope` covers (`all` =
  every; `mr-spawn` refuses it); slice not `live`: uncommitted work → labeled `wip:` commit +
  push; park memo; PARKED (no counter bump). `capped` → operator issue open; leave it. Never
  merge a stopped/`wip:` branch.

## Mutex takeover
Needs ALL of: stale heartbeat, no live rooted-run pid, no
un-merged `.done`. ONLY via `$MEM/mr-lock take` (prompt, step 3).
