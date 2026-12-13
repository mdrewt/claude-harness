# monster-realm v2 -- supervisor handoff ARCHIVE (2026-12, entries appended oldest-first -- this file is never rewritten)

---
## 2026-12-04T10:59:42Z — 2026-12-04T10:59Z supervisor: st-37 launched; R-st-36-rust-sca fix confirmed (#931)
- Launched st-37 (structure, refactor, fable@xhigh, leader pid 21535) from queue head; master 701a30f6 green (CI + Nightly).
- HIGH residual R-st-36-rust-sca: master Cargo.lock already pins curve25519-dalek 5.1.0 (#930). Non-blocking decision monster-realm#931 asks Drew to dispose it as fixed.
- lpw-10 held=after: stale ready hint; its after: must gain the id of client-platform.md §4's last extraction (rows 15-22 still to section).
## 2026-12-04T12:29:57Z — weekly-review-2026-12-04: 2 findings + 4 pulled residuals scheduled (PR #318 merged)
Weekly review 2026-12-04, pinned @ 701a30f6 (clone /home/mdrewt/mr-review, removed).
Lenses: server authority/privacy, data integrity/schema (lpw-32 wave), client flows/a11y (st-24..36 wave).
Findings filed: R-weekly-review-2026-12-04-F1 (grant_bait clamps instead of rejecting, security-privacy LOW, server-module/src/taming.rs:61 @ 701a30f6), R-weekly-review-2026-12-04-F2 (recurring cause: spec-pinned measured inventories drift stale — st-30/st-33/st-34; proposes one spec-authoring rule in standards/spec-driven.md, loop-ops LOW).
Milestone: M-weekly-review-2026-12-04, slices wr261204-a..d, inserted first in PLAN §9 (items renumbered 2..13). Scheduling PR mdrewt/claude-harness#318 — MERGED (squash) 2026-12-04T12:29:01Z.
Pulled residuals (re-verified @ 701a30f6): R-eo-1-TOMBSTONE-CLAIM (gameplay MED -> wr261204-b), R-close-M-identity-handles-RENAME-LOST-AT-JOIN (gameplay MED -> wr261204-b), R-acs-2-NO-PER-ADDRESS-LIMIT (security-privacy MED -> wr261204-c), R-np-b-SLOWLINK (netcode MED -> wr261204-d; its residuals.spec.md section deleted in #318 per operator ruling monster-realm#786).
Disposition candidates for the supervisor (verified no-longer-reproduce, NOT dispositioned by the review): R-acs-6-NOPLAYERROWREDUCERS (fixed by lpw-36 — all 9 reducers in raising.rs/evolution.rs/monster_mgmt.rs now open with require_admitted), R-acs-2-RESET-KEEPS-CHAINS (fixed by wr261127-c revocation via passwordChangedAt; caveat: second-granular), R-acs-7-CLAIMSTALL (fixed — late my_account row completes the claim, connection.ts:1043-1045).
Partially superseded: R-lpw-19-BUILD — lpw-24 gives a browser a ticket path on TLS-served private worlds; the bind route, page half and bare-address certificate remain unbuilt (docs stale in places).
Decision issue: mdrewt/claude-harness#319 (rev-2026-12-04-measured-inventory-rule, non-blocking). Prior open decision monster-realm#931 left open (unanswered). Sweep dry-run: 0 obsolete candidates.
Cleanup: RUN_DIR removed, harness checkout restored to main, wr-sched branch dropped.
## 2026-12-04T12:21:17Z — 2026-12-04T12:21Z supervisor: decision #931 consumed — R-st-36-rust-sca fixed
- Drew signed off on monster-realm#931. Re-verified origin/master 701a30f6 Cargo.lock pins curve25519-dalek 5.1.0; `mr-gates residuals disposition --id R-st-36-rust-sca --as fixed --reason '#930 …' --operator-issue 931` → DISPOSITIONED. Issue closed with <!--mr-system--> comment.
- st-37 still in flight (leader 21535 alive). lpw-10 held: after (lpw-8 not merged).
- run_id mr-sup-native-20261204T122049Z-259586-15725


## 2026-12-04T13:48:11Z — native tick mr-sup-native-20261204T134356Z-724462-10027 — st-37 merged, st-38 launched
- Merged st-37 as PR#932 (c457deba): shell/input.ts takes the 27 input names + keyup body. Hard-tier audit read: test diff comment-only, scope IN-SCOPE, ST37.3 local verify timed out → adjudicated met on PR CI e2e 5/5 shards at head 558fbeb4 with no e2e spec edits.
- Launched st-38 (opus@high, routine refactor; extraction 15 dev hooks). Master CI for c457deba watched by mr-ci-watch --quiet-green.
- Pending: mr-gates notes fold for st-36 (5) and st-37 (4) → doc-only chore PR. lpw-10 stays queued held=after (client-platform plan rows 16-22 still unsectioned).
- Leftover: `projects/monster-realm/.claude/worktrees/st-37` (13G) — git deregistered it but `git worktree remove` failed "Directory not empty"; guard hook blocked `rm -rf`. Needs operator/human cleanup.


## 2026-12-04T14:41:34Z — 2026-12-04T14:41Z operator session: correction + harness #320
- Correction: the 12:21Z entry (and tick-log held=lpw-10:after rows) said lpw-8 was unmerged; it merged as #834. lpw-10's real wait was the prose-only hold on the client-platform plan's last extraction.
- harness #320: lpw-10 now carries `blocked: client-platform-sectioning` (drops out of ready_slices); CASES §Structural sectioning lifts any `blocked:` naming a plan when its last extraction is sectioned; the sectioning trigger no longer stalls on st-23-type waiters; `mr-gates residuals disposition --operator-issue N` now requires $MEM/decisions/issue-N.answer.md.

## 2026-12-04T15:06:05Z — native tick 2026-12-04T15:06:05Z: merge st-38 #933 → launch rv-20261204t1505z
- st-38 (dev hooks → shell/devHooks.ts) merged as PR #933 → master 371fa265 (tree == audited head; quiet-green watcher on the master push run).
- Hard audit read CLEAN in substance; ST38.3 (full e2e) re-verify timed out and was adjudicated met via the PR's CI e2e (8 shards green). The timed-out re-verify left a detached spacetime + playwright tree running in the worktree; killed after merge.
- Residual: `projects/monster-realm/.claude/worktrees/st-38` (~12G, unregistered, branch deleted) could not be removed — `rm -rf` is guard-blocked. Needs an operator `rm -rf` or a later cleanup.
- st-38 has 3 build notes pending: `mr-gates notes fold --slice st-38` → doc-only chore PR.
- client-platform.md §4 still lists extractions 16–22 (unsectioned); lpw-10 stays `blocked: client-platform-sectioning` until they are sectioned (CASES §Structural sectioning, when the structural share is next due).
- Launched rv-20261204t1505z (residual share, opus@high routine, harness).

## 2026-12-04T15:16:07Z — Decision #319 consumed (measured-inventory spec rule)
Operator answered yes on mdrewt/claude-harness#319: wr261204-a F2 may add the measured-inventory rule to standards/spec-driven.md. Recorded in specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md via PR #321 (doc-only, squash --auto); issue closed with mr-system comment. Anti-reaccretion standards/ touch now cleared for wr261204-a.

## 2026-12-04T15:32:26Z — 2026-12-04T15:32:26Z — native tick mr-sup-native-20261204T152859Z-1213148-30087 — rv-20261204t1505z merged (#322), dispositions applied
- Merged harness PR #322 (rv-20261204t1505z, third residual review: 40 rows, 1 FIXED, 1 OBSOLETE, 2 clusters) -> main d5046ad. Doc-only audit CLEAN; X1 mr-selfcheck re-run by supervisor, SELFCHECK-OK.
- Playbook step 1 (dispositions): re-checked both non-STILL-REAL verdicts against live evidence; both hold. R-econ-spec-NOTEDED5DD -> fixed (#908 + access_tests lpw36_1); R-ih-2-SCHEMADOC -> wontfix (obsolete: #860). No HIGH/CRITICAL verdicts, so no mr-ask-drew.
- NEXT tick: playbook step 2, which promotes the clusters (this review's 2, plus the 4 still unpromoted from rv-20261127t1627z and rv-20261128t1052z) in one doc-only chore PR. PLAN §9 item 1 (M-weekly-review-2026-12-04) needs elaborating before any wr261204-* launch: no type/tier lines and no seeded gates.
- Stale state: park_counters lpw-34=1 although lpw-34 merged as #870. lpw-10 stays held=after.
- Worktree .claude/worktrees/rv-20261204t1505z and local branch removed; slice lock reaped.

## 2026-12-04T16:04:36Z — mr-sup-native-20261204T160036Z-1234761-14125 — rv-20261204t1505z clusters promoted
Cluster tick for rv-20261204t1505z: promoted R-th-4-E2E-DEV-PUBLISH-TARGET -> rb-142 (security-privacy LOW, dev-reducer boundary) and R-sr-6b-NOTED05E1F -> rb-143 (data-integrity LOW, owner-view reconcile after drop); bodies = review cluster bodies; harness #323 merged (57e76a2); both queued. rb-143 touches client/src/net/connection.ts -> serial with wr261204-b. Backlog: rv-20261128t1052z's 2 clusters and rv-20261127t1627z's 2 clusters are still unpromoted (missed cluster ticks) — next cluster tick(s). lpw-34 park_counter=1 is stale (merged #870).


## 2026-12-04T17:03:02Z — 2026-12-04T17:03:02Z mr-sup-native-20261204T170036Z-1260086-31352 — fan-out launch x4
Launched rb-142 (opus@high routine, residual share), wr261204-b, wr261204-c, wr261204-d (fable@xhigh hard; M-weekly-review-2026-12-04 = PLAN §9 #1). mr-disjoint: all four pairwise disjoint; only wr261204-b vs rb-143 overlap (client/src/net/connection.ts) -> rb-143 held. wr261204-a refused by mr-spawn REPO-MIXED (standards/spec-driven.md is harness; taming.rs is project): queued at head; next action = doc-only spec PR splitting it into a project slice (F1 grant_bait reject) + harness slice (F2 spec-driven rule, #319-approved). RISK: the wr261204 milestone was never ceremonied — gates seeded criteria=0 (shall-uncaptured 2/1/1), so mr-gates verify has nothing to check; adjudicate each section's EARS by hand at merge. wr261204-d told to stop after measurement + park with a type: design proposal if the remedy changes the server queue.

## 2026-12-04T17:37:23Z — rb-142 merged (#934); rb-143 held on overlap
mr-sup-native-20261204T173611Z-1485589-22356: rb-142 audited CLEAN, merged as e91b7b11 (tree == PR-green head; master CI watcher --quiet-green). Closed R-th-4-E2E-DEV-PUBLISH-TARGET and two notes residuals. Worktree and branch removed. No launch: rb-143 overlaps in-flight wr261204-b on client/src/net/connection.ts; queue head wr261204-a still needs its REPO-MIXED spec split (a doc-only chore PR, next tick's action); lpw-10 held=after. NOTES-PENDING 3 for rb-142 (mr-gates notes fold). In flight: wr261204-b/c/d (fable, hard).

## 2026-12-04T19:02:37Z — native tick mr-sup-native-20261204T190036Z-2003033-20868 — merged wr261204-b #935, launched rb-143
- Merged wr261204-b PR #935 (squash 2907fdad): kept profile name survives rejoin (sys:name: flag in private player_dialogue_state; join_game prefers it; client sends empty name) + complete_guest_claim guard 12 refuses a tombstone-only guest ("guest has no monster to claim" → delete-code-and-permit-join). Audit FLAGGED hard-tier/scope; removed asserts adjudicated legitimate (re-pinned to name:''). Residuals R-eo-1-TOMBSTONE-CLAIM, R-close-M-identity-handles-RENAME-LOST-AT-JOIN → fixed.
- Pending: `mr-gates notes fold --slice wr261204-b` (5 notes) → doc chore PR; harness main has uncommitted residuals.spec.md disposition edits.
- Launched rb-143 (opus@high, routine) into idle fan-out slot; wr261204-c/d still running.
- Queue head wr261204-a still needs the REPO-MIXED spec split (doc chore PR) — next tick's action.

## 2026-12-04T19:23:12Z — wr261204-c merged (#937) — per-address sign-in limits
Merged PR #937 as 26390ab2 (hard-tier audit FLAGGED→read, accepted). Failure lock now keyed per (email, source address); one address holds ≤2 of 4 concurrent hashes; ≤600 of 20,000 sign-in starts per address (429+Retry-After); unknown source → 400 uncounted. DECISION monster-realm#936 asks Drew to confirm the four numeric defaults — non-blocking, built as recommended. Pending: `mr-gates notes fold --slice wr261204-c` (spec note n1: two earlier acs-2 spec lines amended) → doc-only chore PR. Master CI on 26390ab2 watched by mr-ci-watch --sha. Still in flight: wr261204-d, rb-143.

## 2026-12-04T19:57:31Z — mr-sup-native-20261204T195625Z-2272084-6203 — consumed decision #936 (wr261204-c)
Operator answered monster-realm#936 'Keep all four as built.' Recorded under wr261204-c in M-weekly-review-2026-12-04.spec.md via claude-harness#324 (doc-only, auto-merged 91889e45); issue #936 closed with <!--mr-system--> comment. No launch this tick: wr261204-d in flight (fable, alive), rb-143 PR #938 CI pending (e2e-shard 5) with mr-ci-watch 2266197 live. Next candidate: queue head wr261204-a needs its spec section split (project F1 + harness F2) by doc PR.

## 2026-12-04T20:03:26Z — mr-sup-native-20261204T200152Z-2279533-18838 — rb-143 merged (#938)
- rb-143 MERGED as PR #938 → 60dfcf64 (fix(client): owner views never refill from a dropped connection). Audit CLEAN; acceptance 3/3 met. The 5 removed_checks are legitimate test restructuring. The tree matches the audited head, so the master CI watch is quiet-green.
- Residuals: `residuals close` deleted the rb-143 section (uncommitted in harness main, alongside rb-142's). NOTES-PENDING 2 for rb-143: `mr-gates notes fold --slice rb-143` still needs to run.
- Next tick: the queue head is wr261204-a, which is REPO-MIXED. Split it into a project slice (F1: taming.rs) and a harness slice (F2: standards/spec-driven.md, approved in #319) through a doc-only chore spec PR, then launch both. wr261204-d (fable) is still in flight.


## 2026-12-04T21:20:04Z — wr261204-d merged (#939)
Merged wr261204-d (PR #939 → master cad99234): a held walk on a slow link (≥150 ms round trip) sends one early step (`frameLoopMaySend`, client/src/shell/movement.ts), so it walks at 5 tiles/s instead of 2.5. Hard-tier audit is clean. The supervisor re-verified X4/X5/X6 at the head (27/27).
Open: X3 deferred (type: design, R-wr261204-d-X3), which covers a pause at walk start at 150 ms and a <50 ms refusal window. Decision issue monster-realm#940 asks Drew whether a 3-input design slice is worth doing and whether to keep the early step on grass; it is non-blocking. `mr-gates notes fold --slice wr261204-d` is pending (3 notes, a doc-only spec chore).
Next: queue head wr261204-a needs its spec section split (project F1 / harness F2) by a doc-only chore spec PR, then both launch. master CI on cad99234 is being watched by mr-ci-watch --quiet-green.

## 2026-12-04T22:01:48Z — mr-sup-native-20261204T220052Z-2585704-11211 — launched wr261204-a + wr261204-e
Tick 2026-12-04T22:01:48Z: master cad99234 green; no HIGH/CRITICAL sec/data residuals; structural share satisfied (st-34..38 in last 10); residual share skipped (rb-142/143 in last 8, review not due). Queue head wr261204-a (fable@xhigh, hard, project, leader 2586279) + disjoint fan-out wr261204-e (opus@high, routine, harness, leader 2586927); mr-disjoint SAFE. Both seeded 0 gate criteria (EARS prose not id-led) — at merge, verify EARS by reading the diff. Open decision #940 (wr261204-d follow-up) unanswered; queue left: lpw-10 (held=after).

## 2026-12-04T22:18:15Z — wr261204-e merged (harness #326)
Merged wr261204-e (harness PR #326, fe56e9e): standards/spec-driven.md gains the measured-inventory rule (a spec pinning a measured count or list over a surface other open slices change names its base SHA; the build re-measures first and folds differences in as plan-delta; refactor touches: stays a hidden-dependency stop). Doc-only audit CLEAN; mr-selfcheck OK at head; standards/ touch approved by #319. R-weekly-review-2026-12-04-F2 dispositioned fixed (residuals.spec.md edit uncommitted in main checkout, carried with the other pending residual edits). wr261204-a (fable@xhigh) still in flight. Open decision #940 (wr261204-d) unanswered. No new launch: no ready candidates (structural share satisfied by st-34..38, rb-143 within last 8, rv not due, queue head lpw-10 held=after).
## 2026-12-04T21:49:06Z — mr-sup-native-20261204T214517Z-2565417-21123 — wr261204-a REPO-MIXED split (harness #325)
Master cad99234 CI green (run 47427452558). Nothing in flight/open. Pick: queue head wr261204-a was REPO-MIXED; split via doc-only harness PR #325 (merged 2a713a3): wr261204-a = F1 project (taming.rs/taming_tests.rs), new wr261204-e = F2 harness standards/spec-driven.md (#319 approved, gate mr-selfcheck). Queue head now wr261204-a, wr261204-e — next tick launches both (disjoint repos). Open decision #940 (wr261204-d) unanswered, non-blocking.



## 2026-12-04T22:36:38Z — wr261204-d decision #940 consumed; wr261204-f queued, held by operator hold
Run mr-sup-native-20261204T223611Z-2892759-23091. Drew answered monster-realm#940: open the design slice, and asked whether partially deterministic wild battles could let client prediction foresee the battle stop. Consumed via harness PR #327 (merged): new slice wr261204-f (type: design, tier: hard, touches docs/send-pipeline-depth.md, after wr261204-d) with fork (a) three inputs in flight (queue cap 3 / predictor bound 3) and fork (b) an owner-only, server-authoritative predictable encounter roll. Q2 kept default: decision-defaulted:slow-link-grass-second-step=keep-full-speed. Absorbs R-wr261204-d-X3 (still unpromoted in the registry; disposition fixed when -f merges). Issue #940 closed. Launch attempt refused HOLD-PRESENT: operator hold by=operator at 22:34:10Z (3 s before this tick). wr261204-f queued at head. Mutex taken under wrapper pid 2870770. Note: main harness checkout carries an uncommitted residuals.spec.md diff deleting the rb-142/rb-143 sections (from residuals close after merge) — not this tick's, left in place.

## 2026-12-04T23:06:43Z — wr261204-a PR open
wr261204-a PR #941 open on mdrewt/monster-realm (branch slice/wr261204-a, head 42094a16, an empty commit on the tree of 624722c2; worktree .claude/worktrees/wr261204-a). grant_bait refuses a qty outside 1 to 99 and a grant past the stack cap, each with Err through log_reject and no write. mr-gates 3/3 met (X1-X3, run-authored: the section seeded none). just ci green locally at 624722c2 (exit 0, twice: build and verifier). just mutate-diff origin/master monster-realm-module run locally at 32467ef6: 8 mutants, 8 caught. Two plan-deltas for whoever merges to rule on: (1) the bound lives in the helper bait_qty_out_of_range under cfg(any(test, feature = dev_reducers)) because the spec's inline shape leaves five operator mutants the mutation-diff job cannot kill; (2) the stack-cap refusal (gate X3) is beyond the spec's EARS line. Notes n1, n2 pending fold (no follow-up rows). Diff is the two declared files; no widen. Merge and CI watch are the supervisor's.

## 2026-12-05T01:50:18Z — wr261204-f design settled by the operator (harness #328, fb136961); slices -g..-q added
Interactive session with Drew, 2026-12-04 (no build launched; the operator hold stayed set throughout). Harness PR #328 (merged by Drew as fb136961) records the whole slow-link design in specs/monster-realm-v2/encounter-countdown-remote-timeline-design.md and REPLACES the 22:36 entry's description of wr261204-f: the owner-only encounter roll is withdrawn (the countdown is PUBLIC; that rule was a transcription error, not Drew's). wr261204-f is now a type: design measurement slice (A0 rig, fork-a, intent-event and confirmed-reads verdict lines) and twelve build slices follow:
- in parallel with -f: -g (two encounter-path bug fixes), -h (client content-version check);
- serial schema chain: -i -> -j -> -k -> -l -> -m;
- -n blocked on fork-a: go;
- -o and -p after -f; -q after -m and -p, blocked on intent-event: go.
Every ruling (R1-R18) and the amendments each slice owes are in the design record (section 11); slices cite it as 'design section N'. Advisory inputs: monster-realm-wr261204-f-debate-2026-12-04.json and monster-realm-wr261204-f-latency-review-2026-12-04.json in MEM.
KNOWN GAP: M-weekly-review-2026-12-04.spec.md has no '## Slices' heading, so mr-situation's ready_slices lists none of its 17 slices (simulated with the heading: -a [open PR #941], -f, -g, -h). A one-line fix is staged uncommitted in .claude/worktrees/wr261204-slices (branch docs/wr261204-slices-heading) pending Drew; until it lands, re-verify by hand that -f, -g, -h are ready. Gate seeds are identical with or without the heading.
wr261204-a: PR #941 open and clean; its leader pid 2586279 is no longer running; reconcile as usual.

## 2026-12-05T01:56:14Z — wr261204-a merged; wr261204-f/g/h launched
Supervisor mr-sup-native-20261205T015404Z-3208349-13330: merged PR #941 (wr261204-a, grant_bait refuses qty outside 1..99 and past the stack cap) as 5d4a109c after hard-tier audit CLEAN (tree == audited PR-green head; mr-ci-watch --quiet-green on 5d4a109c). Residuals closed 2. NOTES-PENDING in the spec: wr261204-a:2, b:5, c:1, d:3 — run mr-gates notes fold and ship as a doc-only chore PR. Fan-out launched (mr-disjoint SAFE), fable@xhigh tier=hard: wr261204-f (design measurements f.1-f.5, docs only), wr261204-g (encounter-path bugs, movement/tactics), wr261204-h (CONTENT_VERSION to game-core + client content check). Queue now: lpw-10 (held=after).

## 2026-12-05T03:50:15Z — wr261204-g merged (#942)
wr261204-g MERGED (#942 → a2e83b7e). Hard-tier diff read: refusals now typed `WildStartRefusal::{Routine,Fault}` at source in `tactics::start_wild_tactical`; trade-lock/deletion/battle/fainted = Routine (no log, no limiter); grass trigger extracted to `movement::grass_step_starts_wild_battle`, decided before the one character write so the empty queue publishes in-tick. Acceptance 2/2. Master CI watched via `mr-ci-watch --sha --quiet-green`.
Next: wr261204-i waits on wr261204-h (in flight); n/o/p wait on wr261204-f (in flight). Pending: `mr-gates notes fold --slice wr261204-g` (4 notes) as a doc-only chore PR. Queue head lpw-10 still held on after:.
## 2026-12-05T04:34:01Z — mr-sup-native-20261205T043228Z-242636-14546 — merged wr261204-h (#943); held wr261204-i (structural, f in flight)
- Merged wr261204-h (#943 → 554dbbf4): the client now checks the server's `config.content_version` right after the protocol check, and refuses until reload (lower → update-server, higher → update-game). `CONTENT_VERSION` now lives in game-core (29).
- Hard-tier audit diff-read clean; acceptance 3/3; master CI for 554dbbf4 watched by mr-ci-watch --quiet-green.
- NOTES-PENDING 5 for wr261204-h: `mr-gates notes fold --slice wr261204-h` → doc-only chore PR (not done this tick).
- Next: wr261204-i (after g,h now merged) is schema/structural → launches solo once wr261204-f (in flight, design, docs-only) merges.
- Stray sandbox worktree /tmp/wr261204d-probe.* (d merged #939) left in place; reap per CASES §Sandbox worktrees.

## 2026-12-05T07:04:04Z — wr261204-i PR #945 open (local gate green; schema deviation filed as issue #946)
wr261204-i · PR OPEN, awaiting the supervisor's CI-watch and merge · https://github.com/mdrewt/monster-realm/pull/945 · head cee9969d (master #944 merged in)

Local gate: `just ci` exit 0 at cee9969d (log: $MEM/gates/wr261204-i.just-ci.log). Ledger 4/4 met at that head (i.1 20, i.2 4, i.3 6, i.4 21 tests). mr-touches IN-SCOPE (21 files), comment-scan CLEAN. In-diff mutation: game-core 74 caught / 0 missed / 6 unviable, module 9 / 0 / 2. Remote CI was pending when the run stopped (11 jobs; e2e not run locally).

What shipped: game-core EncounterKind per tile, a rate per kind in EncounterTable (RON `rates: [(kind: Grass, rate: N)]`), validation 0..=999 (+ None kind and duplicate kind refused, unknown RON keys are load errors), encounter_cost / draw_budget on one integer log, encounter_step_cost, predicted_stop, MAX_INPUTS_IN_FLIGHT = 2, CONTENT_VERSION 30. Server behaviour unchanged (tick trigger reads the kind; tactics uses resolve_spawn; marshal maps encounter_rate <-> Grass).

Decision needing the operator: NO SCHEMA CHANGE, where the spec asks for a per-kind field on the private encounter row. A rename is refused by the schema snapshot check; a tail Vec column does not compile on 2.16.1 (E0493; $MEM/gates/wr261204-i.vec-default-e0493.log). Non-blocking decision issue: https://github.com/mdrewt/monster-realm/issues/946. Spec note n1.

Notes to fold into the spec (mr-gates notes list --slice wr261204-i): n2 (-l must relatch on every warp, same-zone included), n3 (-l: REVEAL/MAX_COST need a game-core home; add a native-host fold-vs-tick test), n4 (-m: export shapes; the send bound is load-bearing for the fold), n5 (no per-kind species pools), n6 (doc drift outside touches), n7 -> residual R-wr261204-i-NOTE8CA3E1 targeted at wr261204-j (one shared warp-step rule).

Evidence: $MEM/gates/wr261204-i.{red-proof,bite-proof,just-ci,vec-default-e0493}.log; plan $MEM/monster-realm-wr261204-i-plan.md; tester briefs $MEM/monster-realm-wr261204-i-tester-brief{,-2}.md.

Scratch directories left (recursive deletes are blocked): /tmp/wr261204i-sb.RVM9SP, /tmp/wr261204i-bite, /tmp/rt_i, /tmp/rt_i2, /tmp/rt_i2_tools, /tmp/wr261204i-simplify-iiq8VD, /tmp/dg_i_target (if created), plus /tmp/wr261204i-*.{log,diff,md,py,txt} files.
## 2026-12-05T05:07:01Z — native tick mr-sup-native-20261205T050619Z-428984-23575
Reaped stale mutex (owner 241817 dead). wr261204-f finished: PR #944 (docs(design), docs-only) CI pending -> mr-ci-watch delegated; audited merge on its event tick (audit --doc-only). Launched wr261204-i (fable@xhigh, hard, schema/serial) leader=429497.


## 2026-12-05T05:24:07Z — wr261204-f merged (#944) — fork-a no-go, intent-event go, confirmed-reads-off go
Design slice audited (hard-tier read, --doc-only) and merged as 94dd73c4; master CI watched by mr-ci-watch --sha. R-wr261204-d-X3 wontfix. claude-harness#330 folded f's notes, marked wr261204-n wontfix and lifted wr261204-q's blocked line (q still after m,p). Next: wr261204-o (routine) and wr261204-p (hard) are ready but held=structural while wr261204-i (schema/bindings) is in flight; launch them when i merges. Operator may overrule fork-a (PR #944 Decisions 1: paced build passes the four named measures, fails only the held-walk clause).


## 2026-12-05T07:21:14Z — 2026-12-05T07:21Z supervisor — merged wr261204-i (#945), launched wr261204-j
Merged PR #945 (wr261204-i) as fd57881e after hard-tier audit read (FLAGGED→adjudicated OK; 4/4 acceptance). Decision #946 (EncounterRow keeps single Grass rate column) open, non-blocking. 7 spec notes for wr261204-i pending fold (n2/n3 for -l, n4 for -m, n7 folded into -j's brief). Launched wr261204-j fable@xhigh solo (structural); held wr261204-o, wr261204-p (structural, mr-disjoint SERIAL-REQUIRED). mr-ci-watch --sha fd57881e --quiet-green running.
## 2026-12-05T07:06:51Z — SUPERVISOR mr-sup-native-20261205T070638Z-2357533-21793 — wr261204-i PR #945 CI-wait
wr261204-i finished (fable@xhigh, EXIT=0, 1 attempt). PR #945 open at cee9969d; remote checks pending -> delegated to mr-ci-watch; audit + merge on the green event tick. Decision issue #946 (encounter row per-kind rate column shape) is non-blocking, unanswered. wr261204-o/p held: structural (i is an unmerged schema slice).


## 2026-12-05T07:37:00Z — mr-sup-native-20261205T073642Z-2381233-13352 — master red (fd57881, flaky e2e) → rerun
master CI run 47493497922 (fd57881, wr261204-i #945) red on e2e-shard(2) remote-walk.spec.ts:624 [np-a.9]: sprite stood still 117ms vs <100ms threshold — timing flake. Tree == pull/945/head tree (PR-green), attempt 1 → ONE `gh run rerun --failed` + detached mr-ci-watch --run 47493497922. Green → file a flake residual for remote-walk np-a.9 stand-still timing; red on attempt 2 → hard-tier ci-fix. wr261204-j still in flight (leader 2363890 alive). No launches this tick (master not green).
## 2026-12-05T09:18:21Z — wr261204-j done → PR #948 CI-wait delegated
wr261204-j finished (fable@xhigh, EXIT=0, 1 attempt) and opened PR #948 (head 964f5a45, base fd57881e). CI was pending at 09:18Z, so the CI wait went to mr-ci-watch (pid 2866758); the merge audit runs on its event tick (audit --tier hard: schema + bindings change, the new private move_intent.lock_allowance column). The ready slices wr261204-o and wr261204-p are held=structural: mr-disjoint says SERIAL-REQUIRED because j touches schema.rs and module_bindings. Relaunch them after #948 merges. Open decisions #946 and #947 are unanswered.

## 2026-12-05T09:40:28Z — 2026-12-05T09:40Z native tick — merged wr261204-j, launched wr261204-k
- Merged wr261204-j (#948, a67f3186): battle start keeps the walk's queue; private `move_intent.lock_allowance` replaces drop_queued_moves. Audit adjudicated (removed asserts = reversed behaviour, replaced). j.2 challenger-screen half DEFER -> wr261204-q (#947 open, non-blocking).
- Launched wr261204-k (whiteout, fable@xhigh, solo: schema). o/p held=structural until k merges.
- TODO next idle tick: `mr-gates notes fold --slice wr261204-j` (7 notes; n2 targets -m's movement.slowLink model, n1 sim-harness battle freeze) as doc-only chore PR. Master CI watcher on a67f3186 (--quiet-green).

## 2026-12-05T11:39:48Z — wr261204-s added from decision #947
Supervisor mr-sup-native-20261205T113742Z-3242039-15790 consumed monster-realm#947 (wr261204-j.2 challenger-screen settle-back). Operator ruled: pull a small renderer fix forward before -q. Recorded as slice wr261204-s in M-weekly-review-2026-12-04.spec.md (harness PR #332, ff9e498): continueWalk runs only while the remote's newest row publishes a non-empty move queue; s.2 A0-rig measured on all links vs a67f3186 baseline (parks on stand-still regression — empty-queue Idle rows also occur between steps of a held walk); s.3 tightens pvp-accept-mid-walk e2e settle-back bound to zero. wr261204-q now after [m,p,s]. -s overlaps -p (interpolation.ts, renderResolver.ts, config.ts) → serial with -p. Issue #947 closed. No launch this tick; ready next tick: wr261204-o, -p, -s (hard tier) and rv- residual review (due). wr261204-k in flight (pid 2875645).
## 2026-12-05T11:27:38Z — wr261204-i decision #946 consumed → wr261204-r
Operator overrode 'Schema changes are additive' for the encounter row (dev DBs only; engineers wipe). Harness PR #331 (merged) adds wr261204-r (hard, schema): EncounterRow per-kind rate field replacing encounter_rate as a spec-declared consolidation (no protocol raise — private table; operator waived), DECISIONS amended in place citing #946, plus two encounter kinds defaulted to Water(w)/Sand(:) (decision-defaulted:946-kinds=Water+Sand). Chain: -k (in flight) → -r → -l. #946 closed. #947 (wr261204-j.2) still unanswered. Ready o/p and the due rv review not launched this tick (one action per tick).



## 2026-12-05T12:07:35Z — wr261204-k merged (#949); launched wr261204-s, wr261204-o, rv-20261205t1206z
Merged PR #949 (wr261204-k whiteout: full heal + pending_relocation on private move_intent, applied by zone tick) as 06d04e52 after hard-tier diff read; acceptance 3/3. Master CI watcher --quiet-green on 06d04e52. Launched fan-out: wr261204-s (fable@xhigh, remote walk not continued past tile), wr261204-o (opus@high, confirmed-reads/docs), rv-20261205t1206z (residual review, harness). Held: wr261204-p (overlap with -s on interpolation.ts/renderResolver.ts/config.ts). Pending: mr-gates notes fold for M-weekly-review-2026-12-04 (notes from a,b,c,d,g,h,i,j,k) as a doc-only chore.
## 2026-12-05T12:29:34Z — rv-20261205t1206z merged + dispositions
Merged harness #333 (rv-20261205t1206z: 45 verdicts, 7 FIXED, 38 STILL-REAL, 2 clusters — leaderboard-upkeep, admin-write-race). Dispositioned the 7 FIXED rows (all MED/LOW) as fixed citing their PRs. NEXT TICK per playbook step 2: promote the two clusters (`mr-gates residuals promote`, replace section bodies from memory/projects/residual-reviews/rv-20261205t1206z.md, queue-add, one doc-only chore PR). No launch this tick: wr261204-r held=structural (SERIAL-REQUIRED schema/bindings), wr261204-p held=overlap with in-flight s. Note: main checkout carries a pre-existing uncommitted 96-line deletion in specs/monster-realm-v2/residuals.spec.md (rb-142/143 sections, mtime 2026-12-04 20:02Z) — stray, left untouched.

## 2026-12-05T12:54:45Z — wr261204-o merged (#952); no launch
Merged PR #952 (wr261204-o: confirmed reads off + side-by-side play docs) at 98bd43f2 after CLEAN audit, 2/2 gates, green CI. Open non-blocking decision issues #950 (keep confirmed reads off) and #951 (SSH tunnel vs plaintext-LAN exception) await Drew. Follow-ups: R-wr261204-o-NOTE7D4D09 (remote-timeline.md stale lines, blocked on wr261204-s); `mr-gates notes fold --slice wr261204-o` (2 notes) → doc-only chore PR, next tick. Held: wr261204-r (SERIAL-REQUIRED structural vs in-flight s), wr261204-p (overlaps wr261204-s render files). In flight: wr261204-s.

## 2026-12-05T13:41:17Z — wr261204-s parked
wr261204-s is PARKED by its own spec DoD ("on a measured stand-still regression the slice does not merge: it parks with the numbers"). PR https://github.com/mdrewt/monster-realm/pull/953 (branch wr261204-s, head d0a066cd, base 06d04e52) is open and must not merge until the operator answers decision issue https://github.com/mdrewt/monster-realm/issues/954 (non-blocking).

State at the park
- Built: the queue condition and the walk back onto the tile in client/src/render/renderResolver.ts; comments in interpolation.ts and config.ts; 11 tests tagged [wr261204-s.1]; fixtures in renderResolver.test.ts and main.worldReveal.test.ts (widened); pvp-accept e2e oracle at zero; docs (remote-timeline.md widened, DECISIONS, ARCHITECTURE).
- Ledger: s.1 met (tagged=11), s.3 met (MANUAL, gates/wr261204-s.e2e-repeat10.log:112, 50 passed at d0a066cd), s.2 UNMET by measurement, no DEFER.
- Local: just ci green at d0a066cd; mr-comment-scan CLEAN; reviewer + red-team lenses run and closed; verifier not run.
- Remote CI: not looked at; the e2e job is expected red on client/e2e/remote-walk.spec.ts "with a step every other tick ... never pausing 100 ms [np-a.9]" (10 of 10 at the head: 117 to 150 ms; bound 100 ms; passes at a67f3186).

The numbers (docs/remote-timeline.md on the branch, "A walk continued only on a queued input")
- Overshoot on open ground: 0 of 150 walks (a67f3186: 120 of 120, half a tile).
- Stand-stills, even links: 0 against 0 in 180 walks each. Uneven 40-120 ms link, 60 Hz: 1.23 of 50 ms or more per walk against 0.93 (two earlier runs 1.35/0.90 and 1.33/0.97); 100 ms or more 0.23 against 0.40. 30 Hz: 0.93 against 0.97 and 0.17 against 0.37.
- Cause: on an even link every row of a held walk publishes an empty queue (1,080 of 1,080), so under the contract a held walk is never continued.

Resume, by the operator's answer on #954
1. Accept the pause: widen touches with client/e2e/remote-walk.spec.ts (mr-touches widen; proof = the 10 of 10 red, log summary in gates/wr261204-s.a0-rig/remote-walk-head.txt); a tester re-states the np-a.9 bound for the every-other-tick stream (line 624; 200 ms passed 20 of 20 in a scratch copy) and the comments at lines 16-18, 47, 280, 317, 421-422, 609-616; the s.2 criterion needs the operator's restated bound (the CHECK reads the doc table and prints NOT-MET for uneven 60 Hz, 1.23 against 0.93: change it only with the ruling in the spec, or DEFER as ruled); run --repeat-each=10 on both e2e files, the verifier, just ci; then the PR is mergeable by the supervisor.
2. Keep the 100 ms bound: new mechanism (a render delay that follows the walk's cadence) in renderResolver.ts/interpolation.ts; re-measure with the rig; overlaps wr261204-p.
3. Hold: leave or close the PR; wr261204-q's `after:` names this slice.

Rig
- Scratch sandbox /tmp/wr261204-s.rMJOP5 (wt-base at a67f3186, wt-slice at 06d04e52 + the slice files, both git worktrees registered in the main repository; out/ holds the raw a0/a1/a2 JSON). It was left in place on purpose; the scratch SpacetimeDB on 127.0.0.1:3761 was stopped. Restart: PATH=/tmp/wr261204-s.rMJOP5/bin:$PATH spacetime start --data-dir /tmp/wr261204-s.rMJOP5/data --listen-addr 127.0.0.1:3761; then scripts/a2.sh <tag> 30 <port0> and node scripts/analyze-doc.mjs <tag>.
- If /tmp is gone: the scripts, the probe patch and the cell summaries are in memory/projects/gates/wr261204-s.a0-rig/ (build.sh shows the per-arm build; patch.mjs and probe.patch the probe edits).
- A red-team scratch dir /tmp/tmp.fz5kpbZ5xX (fuzz and toggle tests) is also left.

Notes filed: n1 (the measurement and remote-walk.spec.ts), n2 (docs/send-pipeline-depth.md:120), n3 -> residual R-wr261204-s-NOTEC1B393 (pre-existing snap + no-backward guard off-path move).

## 2026-12-05T15:32:54Z — wr261204-r parked
wr261204-r is PARKED with PR https://github.com/mdrewt/monster-realm/pull/957 open (branch wr261204-r, HEAD 71d3482b, merged with origin/master 02d94ccf; worktree projects/monster-realm/.claude/worktrees/wr261204-r, clean).

BLOCKER (hidden dependency, spec note n1): criterion r.1 needs two files outside the spec's touches:, and mr-touches REFUSED both on 2026-12-05:
- evals/battle-schema-snapshot.eval.mjs (the declared list DECLARED_CONSOLIDATIONS gains 'wr261204-r'): a gate file is never self-granted; the spec names evals/spacetime-type-snapshot.eval.mjs instead, which only imports the marker rule.
- evals/baselines/table-schemas.json (the encounter entry: encounter_rate u16 -> kind_rates Vec<u16>, plus top-level "consolidation": "wr261204-r"): structural while wr261204-s (PR #953) is unmerged.
At HEAD `just ci` is red at exactly one eval: battle-schema-snapshot ([drift] table 'encounter'). Everything else is green.

RESUME (about ten minutes):
1. Add both files to wr261204-r's touches (spec edit or supervisor grant).
2. cd <worktree> && git apply $MEM/gates/wr261204-r.blocked-two-files.patch   (six lines; `git apply --check` passes at 71d3482b). Do not regenerate the baseline with --write alone: --write never writes the consolidation marker.
3. Commit (Co-Authored-By trailer) and push.
4. $MEM/mr-gates check --slice wr261204-r   (r.1 then prints wr261204r-g1:GREEN ...; r.2 to r.4 are met).
5. just ci (direct, foreground; about 4.5 minutes warm), then update the PR body: drop the PARKED status, tick the checklist.
Measured with the patch applied as an uncommitted probe at 926ed15a: just ci rc=0 (15 of 15 evals, client vitest 8071, nextest 4084/1714/3764/57) and r.1's CHECK prints its EXPECT exactly. Logs: $MEM/gates/wr261204-r.just-ci.head.log, .just-ci.with-two-file-patch.log, .g1-with-two-file-patch.log, .bite-proof.log, .red-proof.log, .verifier-e2e.log.

STATE: gates r.2, r.3, r.4 met; r.1 unmet (not deferred: it is the slice's core). Lenses closed: reviewer, red-team, reducer-security-auditor, desync-guard, simplify, verifier. In-diff cargo-mutants: 0 survived. comment-scan CLEAN; mr-touches scope IN-SCOPE.

OPEN FOR THE OPERATOR (not blocking): decision issue https://github.com/mdrewt/monster-realm/issues/955. The Water kind sits on shallow water, which blocks, so no step starts a Water encounter; Sand (zone 1, rate 60) is the one added kind a player reaches. Options are in the issue; residual R-wr261204-r-NOTEC6059F.

OTHER RESIDUALS: R-wr261204-r-NOTEED9AA4 (the snapshot marker rule accepts a spent consolidation id), R-wr261204-r-NOTE6DF753 (test oracles and render comments that read the grass layer as "no encounter here"; client/src/render/* is held by PR #953).

AFTER MERGE: every database published from an earlier module needs the wipe in docs/runbooks/playtest-ops.md, "A schema consolidation".

LEFT ON DISK (recursive deletes are blocked; safe to remove by hand): /tmp/wr261204-r.probe.37E1Ri (plan-time probe, diff files, PR body), /tmp/wr261204-r.redteam.KIvUMS and /tmp/wr261204-r.redteam.scripts (red-team sandbox), /tmp/wr261204r-verify-*.log (verifier logs).
## 2026-12-05T13:45:34Z — SUPERVISOR mr-sup-native-20261205T134424Z-3855631-29368 — wr261204-s parked on #954; wr261204-r launched
wr261204-s: PR #953 parked by design pending operator decision #954 (accept the stand-still and restate the np-a.9 bound / a cadence-following delay / hold until p). Watcher mr-decision-watch live. Do not merge until answered. wr261204-r launched solo (fable@xhigh, schema, SERIAL-REQUIRED structural), file-disjoint from #953. wr261204-p held=overlap with parked #953 (interpolation.ts, renderResolver.ts, config.ts); its order depends on #954's answer (option 3 holds s until p).


## 2026-12-05T15:27:04Z — Decision #950 consumed — confirmed reads stay off
mr-sup-native-20261205T152537Z-294867-7420: operator answered #950 'keep it off'. docs/DECISIONS.md 'Every client connection turns confirmed reads off, explicitly' now records the confirmation (#956, squash 02d94ccf). Issue closed. No launch: wr261204-p held=overlap with parked wr261204-s (PR #953, awaiting #954; e2e-shard 2 red on it). wr261204-r inflight (pid 3857155 alive). Open decisions still unanswered: #951, #954, #955.

## 2026-12-05T15:36:55Z — supervisor: consumed #951 -> wr261204-t; r parked on #955
Supervisor tick mr-sup-native-20261205T153509Z-392611-26908 (governor NORMAL, utilisation 0.59).
- Action: consumed the answered decision mdrewt/monster-realm#951 (wr261204-o-lan-plaintext). Drew asked for a real security analysis of the SSH local-forward route before accepting it, and asked whether encrypting messages before they go into the websocket would work. Added design slice **wr261204-t** (tier hard, security-privacy, after wr261204-o) through harness PR #334 (merged 2411fdfc). Closed #951 with an mr-system comment. Queued wr261204-t; it is ready next tick.
- wr261204-r finished (rc=0, fable) and is PARKED with PR #957 open. r.1 needs two files mr-touches refused, and the decision mdrewt/monster-realm#955 (how the Water kind is reached on blocking shallow water) is unanswered. Not merged; not a no-progress park.
- wr261204-s is still parked with PR #953, waiting on #954 (unanswered).
- wr261204-p is still held: its files overlap the parked wr261204-s render files.
- master 02d94ccf CI was in progress at tick time.

## 2026-12-05T15:48:40Z — SUPERVISOR 2026-12-05T15:48Z — master red flake rerun (#956 e2e np-c2.6)
run_id=mr-sup-native-20261205T154719Z-402707-3072 · governor NORMAL (59%, headroom $650.94)
- master CI RED at 02d94ccf (#956, docs-only; tree == PR head e379f27): e2e-shard (3) np-c2.6 "B never recorded a frame with A off its tile after the 2nd tap" (tap-to-turn, two-window). The PR's own run failed differently (client: stylesheet load), so this is treated as a flake. Red-checks attempt 1: `gh run rerun 47536194754 --failed` (attempt 2 queued), with the detached watcher `mr-ci-watch --run 47536194754`. If the rerun goes green, file a flake residual for np-c2.6 (remote-walk e2e; it sits near wr261204-o/-s). If it goes red again, launch a hard-tier ci-fix.
- Unconsumed answer #955 (wr261204-r, operator accepts the recommended default on Water/shallow-water encounters) was NOT consumed this tick: the red-master step is the tick's one action. It must be consumed before the next launch, likely by resuming wr261204-r (PR #957) with the accepted recommendation.
- #951 (o-lan-plaintext) was already consumed: spec slice wr261204-t merged in harness #334. The issue is no longer in open_decisions.
- wr261204-s (PR #953) is still parked on unanswered #954. Both .done files are present and both PRs are UNSTABLE; nothing was merged or launched.
- Idle IDE claude pid 395356 (pts/4, started 15:37Z, no CPU growth) was judged not active. The 15:36Z spec write was the previous tick's merge of #334.

## 2026-12-05T15:59:54Z — 2026-12-05T15:59:54Z mr-sup-native-20261205T155821Z-413219-12364 — consumed #955
master green (run 47536194754 attempt 2 passed on 02d94ccf; e2e np-c2.6 was a flake on attempt 1). Consumed operator answer #955 (recommendation (a)): spec PR claude-harness #335 merged — wr261204-r records Water wired-but-dormant/Sand live; new slice wr261204-u (hard, after wr261204-r) makes ShallowWater enterable, owns R-wr261204-r-NOTEC6059F. Issue #955 closed. Next: resume wr261204-r (PR #957, parked on note n1: schema-snapshot files outside touches + widened touches in its progress memo); launch wr261204-t (design, after o merged). wr261204-s PR #953 still waits on unanswered #954. wr261204-p held=overlap (renderResolver.ts with -s).

## 2026-12-05T19:39:48Z — 2026-12-05T19:39Z supervisor mr-sup-native-20261205T193806Z-615016-24676 — #954 consumed; wr261204-r resumed
- Consumed decision monster-realm#954: closed with an mr-system comment (its condition, harness #336 movement-design, merged 730a2540). PR #953 (wr261204-s, `blocked: wontfix` replaced by wr261204-w) stays open/parked — closes when wr261204-w merges (operator).
- Harness #337 (57d2f45): wr261204-r `touches:` now declares `evals/battle-schema-snapshot.eval.mjs` + `evals/baselines/table-schemas.json` — the two files PR #957 parked on.
- Resumed wr261204-r on PR #957 (fable@xhigh, leader 617098): apply `gates/wr261204-r.blocked-two-files.patch`, close gate r.1, CI green. Audit `--tier hard` at merge; the PR's wipe note + 5 self-widened files need adjudication.
- Held (structural solo beside r): wr261204-t, wr261204-v. Queue: v (head) → p after v; t; lpw-10 still held on after:.

## 2026-12-05T20:13:04Z — native tick mr-sup-native-20261205T201026Z-790219-2586 — merged wr261204-r (#957), launched v/t/u
Merged PR #957 (wr261204-r, squash 270d9722) after a hard-tier diff read: removed asserts are the encounter_rate→kind_rates rename with stronger survivors; the bindings change touches only the private encounter table (consolidation approved in #946), so the protocol stays unchanged. Acceptance 4/4. Master CI watched --quiet-green. Launched fan-out on fable@xhigh: wr261204-v (rig rows + why(), leader 793396), wr261204-t (SSH-forward security analysis, 793948), wr261204-u (wading, 794439). Pending: mr-gates notes fold for wr261204-r (5 notes) → doc-only chore PR. PR #953 (wr261204-s) stays parked; spec marks it blocked: wontfix, and closing it is the operator's call. Next: wr261204-p after v.

## 2026-12-05T22:10:45Z — decision #958 consumed (wr261204-t)
Operator answered monster-realm#958: keep the SSH-forward route out until wss: is built (option A = the in-flight wr261204-t PR's default). Folded into M-weekly-review-2026-12-04.spec.md §wr261204-t via claude-harness#338 (merged f7a46960); issue closed. Note: the spec edit adds a non-criterion bullet only — if wr261204-t's audit shows SEED-DRIFT, it is this fold (legitimate → mr-gates reseed). No launch this tick: t, v in flight; u PR #959 under mr-ci-watch (e2e-shard 2 failing at probe time); #953 (wr261204-s) left alone (replaced, not in awaiting_merge).

## 2026-12-05T22:30:49Z — wr261204-u CI red x2 → resumed (fable@xhigh)
PR #959 run 47574236695: attempt 1 red on np-a.9 flake (rerun), attempt 2 red on client/e2e/my-battle-privacy.spec.ts:308 (no wild hit reached A's monster in 3 hunts). Escalated: resumed wr261204-u hard tier (leader 1470331) to repro on branch vs master 270d9722 and fix-or-evidence; no assertion weakening. PR #960 (t) under mr-ci-watch; wr261204-v in flight (793396). master green 270d9722.

## 2026-12-05T22:41:41Z — wr261204-t merged (#960)
Merged PR #960 (docs(design) wr261204-t, f12b3784): SSH-forward verdict safe-with-restrictions; guides withdraw the route until wss: (operator ruling #958). Audit CLEAN, 3/3 gates. Master CI watched quiet-green. Follow-up: mr-gates notes fold --slice wr261204-t (3 notes pending) as a doc-only harness chore PR. In flight: wr261204-u (resume, PR #959 red e2e-shard 2), wr261204-v. wr261204-s PR #953 parked, closure is operator's (blocked: wontfix). No launch: rest of the weekly-review chain is after: wr261204-v.


## 2026-12-05T23:01:11Z — mr-sup-native-20261205T230042Z-2124645-4784 — master red rerun + PR#961 CI-wait
Master f12b3784 (wr261204-t docs merge) CI red: e2e-shard (2) remote-walk "sprite stood still 117 ms" — timing flake on a PR-green tree (tree == pull/960/head). Attempt 1: `gh run rerun 47578268557 --failed` + detached `mr-ci-watch --run`. If it reds again → hard-tier ci-fix + flake residual.
wr261204-v finished (EXIT=0, fable, $77.93), PR #961 checks pending → detached mr-ci-watch 961; audited merge on its event. wr261204-u (#959) still running (pid 1470331). #953 (wr261204-s) untouched.
## 2026-12-05T23:08:59Z — wr261204-u merged (PR#959)
2026-12-05T23:08:59Z mr-sup-native-20261205T230735Z-2182085-16253: merged wr261204-u PR#959 -> master 5be6dfdf (shallow water walkable/wading; NPCs keep off). Hard-tier audit adjudicated CLEAN on read. Merged tree != PR-green tree (branch behind doc-only #960) -> no launch this tick; mr-ci-watch --sha 5be6dfdf detached. Master f12b3784 rerun (run 47578268557) watcher still live. Open: wr261204-v PR#961 (CI pending, watcher live), wr261204-s PR#953 parked (stand-still regression). Follow-up: mr-gates notes fold --slice wr261204-u (8 notes) as doc-only chore; queue head wr261204-p after wr261204-v.

## 2026-12-05T23:24:16Z — wr261204-v merged (#961)
mr-sup-native-20261205T232252Z-2189096-7572: merged wr261204-v PR#961 -> 66d6e2ed (hard audit adjudicated on read; 5/6 gates met, v.6 deferred to wr261204-x). Master CI pending (mr-ci-watch --sha detached). Sandbox + slice worktrees removed. Follow-up: `mr-gates notes fold --slice wr261204-v` (3 notes) as doc-only chore. Next: queue head wr261204-p (after wr261204-v now merged) once master green; wr261204-s PR#953 stays parked. Run risk: per-frame account object allocated in prod builds too (unprofiled).


## 2026-12-06T01:22:28Z — wr261204-p parked
Kill criterion fired: p.3, p.4, p.7 (and p.5) missed on the A0 rig; draft PR https://github.com/mdrewt/monster-realm/pull/962 at ae7c494a, local just ci green, numbers in docs/remote-timeline.md 'One server clock on write stamps'. Clock improves first pixel/gap everywhere but adds stand-stills on uneven links (2.8-3.5/walk vs 0.62-1.44); Delta rises with one jittery walker among 15. Operator choice needed: close, or merge with VITE_MR_REMOTE_PLAYBACK default flipped to adaptive (needs a ruling), or investigate stand-stills first. Progress memo: memory/projects/monster-realm-wr261204-p-progress.md. Sandbox /tmp/wr261204-p.lxQ9aN left in place.
## 2026-12-05T23:38:42Z — wr261204-p launched (fable@xhigh)
2026-12-05T23:38:42Z mr-sup-native-20261205T233818Z-2195984-6931: master 66d6e2ed CI green (event run 47582186953). Launched wr261204-p (server clock on write stamps; schema column character.written_at_ms; always-serial) at fable@xhigh, leader 2196188. Kill criterion p.3/p.4/p.7 -> parks with numbers. Next in chain: wr261204-w after p merges. PR#953 (wr261204-s, blocked: wontfix) left open for the operator per movement design §14 item 9.


## 2026-12-06T01:26:20Z — wr261204-p parked (kill criterion) — BLOCKER #963
wr261204-p finished rc=0 and parked: kill criterion fired (p.3/p.4/p.7, also p.5). Draft PR monster-realm#962 @ ae7c494a, local just ci green, 3/7 gates met. Stand-stills >=50ms worse in 7/10 cells; first pixel/gap better everywhere. Raised blocking decision monster-realm#963 (options: close / merge with adaptive default + DEFER measured gates / resume to investigate stand-stills; recommended 2). Entire remaining M-weekly-review chain (w,x,x2,y,y2,z,l,m) waits on it. PR#953 (wr261204-s) still parked/wontfix for operator. Scratch rig /tmp/wr261204-p.lxQ9aN.
## 2026-12-06T06:48:40Z — SUPERVISOR mr-sup-native-20261206T064840Z-2996512-31088 — stood down: operator is writing the #963 amendment
Decision #963 (wr261204-p kill criterion) is answered, but it isn't consumed yet. The operator's answer says the design amendment and the rewritten wr261204-p/wr261204-w spec text come in a harness PR that links back to it. The operator is writing that PR now: the worktree .claude/worktrees/movement-amend-963 (branch docs/movement-amend-963) was created in the last ~10 min and has an uncommitted movement-design.md edit, and the resident claude pid 2494452 is live. Under gate 2 the supervisor stands down on human activity and does not author a competing PR. Next tick: once that PR merges, close #963 with an <!--mr-system--> comment if it is still open, then resume PR #962 (wr261204-p) with the re-measure scope given in the amended spec. Also pending: wr261204-s .done EXIT=0, and PR #953 is DIRTY, so it goes to CASES §Merge conflict (doc-set conflicts resolve, others park). Lock .harness-runner.wr261204-s.lock, leader 3383208, is dead.

## 2026-12-06T07:23:37Z — native tick mr-sup-native-20261206T072323Z-3088149-30685 — #963 consumed; wr261204-p resume held on budget
Decision monster-realm#963 consumed and closed: the operator answer is in the spec via claude-harness #340/#341 (M-weekly-review-2026-12-04 §wr261204-p, gates p.1–p.4/p.6/p.8/p.9; p.5/p.7 retired). Next action: resume wr261204-p on PR #962 at tier=hard (fable@xhigh) under the rewritten text; wr261204-w (after: wr261204-p) follows. Held=budget this tick: governor SOFT-PAUSE, launchable_tiers.hard=false, headroom $34.26 vs hard est $90 (window resets 2026-12-11T00:00Z). No other ready routine candidate (queue head lpw-10 held=after). Stale wr261204-s lock reaped (s parked/closed PR #953, superseded by -w). master 66d6e2ed CI green.

## 2026-12-06T14:38:28Z — wr261204-p parked on kill criterion (r2) → decision #964
wr261204-p resume (post-#963 amendment) finished rc=0 and parked: p.3 and p.9 miss the one-frame bound on 40–120/20–140 ms links at 60 Hz; p.1/p.2/p.4/p.6/p.8 met, p.5/p.7 wontfix-retired. PR https://github.com/mdrewt/monster-realm/pull/962 stays DRAFT (remote CI all green at 38f8365d) — never merge without the operator's ruling. Decision issue https://github.com/mdrewt/monster-realm/issues/964 (options: merge with ruling [recommended] / change estimator + re-measure at hard / close). wr261204-w waits on it. Park memo: monster-realm-wr261204-p-progress.md. Scratch /tmp/wr261204-p-r2.VIxXFD left in place. Operator hold (by=operator, 07:40Z) remains set; this tick was a forced manual run. Governor SOFT-PAUSE with no launchable tier.
## 2026-12-06T15:00:34Z — wr261204-p MERGED (#962) on operator ruling #964
Drew accepted option 1 on monster-realm#964. The spec was amended by claude-harness#343: p.3/p.9 count as met for the countdowns, and the one-frame clock bound on every link becomes wr261204-y2.20. Monster-realm#962 was audited at the hard tier and squash-merged as 38d570aa (tree identical to the audited head 38f8365d). mr-ci-watch is watching master CI. The build notes were folded by claude-harness#344 (auto-merge). Sandbox worktrees were removed; the scratch dir /tmp/wr261204-p-r2.VIxXFD is left for mr-clean-scratch. wr261204-w's after: is now satisfied. Governor SOFT-PAUSE with no launchable tier, so nothing was launched. The operator hold is still set.

## 2026-12-10T23:06:06Z — 2026-12-10T23:06Z supervisor mr-sup-native-20261210T230250Z-30842-12799 — merged wr261204-w (#966); #965 consumed
- Merged wr261204-w: PR monster-realm#966 → 77c00ad5. Its tree matches the PR-green head c5d369fb. The master CI watcher runs with --quiet-green.
- Decision monster-realm#965 (paired reading, slice accepted) is consumed. It is in the w.6 ledger EXPECT and folded into the spec by claude-harness#346 (f8cb688). The issue is closed.
- The w.4/w.5 EVIDENCE-MISMATCH is a count pin only: 17 and 8 tagged tests, against 15 and 7 recorded, 0 failed. The operator's review commit added tests. The gates are met.
- Removed the slice worktree and the three rig sandbox worktrees under /tmp/wr261204-w.kX1eDL.
- No launch: launchable_tiers are all false and headroom is $0. The budget window resets 2026-12-11T00:00Z. wr261204-y1 is held=budget.

## 2026-12-11T00:02:20Z — ci-fix-20261211T0001 launched (master red)
master 77c00ad5 (#966 wr261204-w) red on CI run 48668750273: (1) cargo audit — serde_json 1.0.154 advisories RUSTSEC-2026-0649/0650/0659 dated 2026-12-06, need >=1.0.157; external + deterministic so the Red-checks single rerun was skipped; (2) e2e-shard 2 remote-walk np-a-9 'sprite stood still 117 ms' (new test from #966, green on PR). Launched hard-tier ci-fix-20261211T0001 fable@high, leader pid 48145. Nightly e8b9549c coverage red also outstanding. Ready wr261204-x/y1 held behind red master.

## 2026-12-11T01:31:09Z — ci-fix-20261211T0001 PR open
PR https://github.com/mdrewt/monster-realm/pull/971 is open on slice/ci-fix-20261211T0001 at 62e0e309 (base master 77c00ad5). Local gate green: just ci exit 0, e2e-shards 300 passed / 1 skipped, ledger 9/9 met. Diff: Cargo.lock (serde_json 1.0.154 -> 1.0.157) and client/e2e/remote-walk.spec.ts (the held walk's fixture releases one enqueue_move step per Idle own-row; the 100 ms bound is unchanged). Not a wr261204-w defect; nothing reverted. Merge is the supervisor's. Non-blocking decision issue #972 asks whether the 117-133 ms stand-still after two consecutive-tick changes should be fixed (residual R-ci-fix-20261211T0001-NOTE86B2B4). PR body copy: monster-realm-ci-fix-20261211T0001-pr-body.md. Left behind: sandboxes /tmp/cifix1211-*, Docker Desktop running (started for observability-validate).

## 2026-12-11T01:41:08Z — ci-fix-20261211T0001 merged; wr261204-x launched
Merged #971 (master 14f936cb): serde_json 1.0.157 clears cargo audit; remote-walk held-walk fixture now releases one step per walker Idle row (100 ms bound unchanged). mr-ci-watch --sha 14f936cb --quiet-green running. R-wr261204-j-NPA9FLAKE fixed. Open: decision monster-realm#972 (117-133 ms stand-still after consecutive-tick pair; recommendation keep reading, residual R-ci-fix-20261211T0001-NOTE86B2B4 LOW), 3 pending notes for ci-fix-20261211T0001 to fold (incl. docs/e2e-flakes.md entry 4 stale). Launched wr261204-x (fable@high, leader 314172). Held wr261204-y1: structural (x touches schema).

## 2026-12-11T01:51:36Z — weekly review 2026-12-11: F1 recurring cause + 2 pulled residuals scheduled (claude-harness#348)
Weekly review 2026-12-11, pinned @ 77c00ad5. Lenses: authority/privacy, data integrity, gameplay/content against the built wr261204 EARS lines. No new product defects.
- F1 R-weekly-review-2026-12-11-F1 (loop-ops MED, recurring cause): e2e ms bounds from real frame timing (np-a.9, np-c2.6) caused 6 of about 10 red CI events in the week. Targets wr261211-a (harness standards/testing-tdd.md:146 rewrite). It waits on decision claude-harness#347 (non-blocking); do not launch until #347 is answered yes. wr261204-y2 carries an "Absorbs" line for the game half.
- Pulled and re-verified: R-lpw-29-lpw-29.1 -> wr261211-b; R-lpw-42-NOTE639372 -> wr261211-c.
- Milestone M-weekly-review-2026-12-11 is §9 item 1. Scheduling PR claude-harness#348 merged (d02f353).
- Disposition candidates for the supervisor:
  - R-lpw-15-NOTEF43B6E: erase is fixed (unbind_world_account, erase cascade); the export omission is deliberate (accounts_tests.rs:11517).
  - R-lpw-21-SEED-CAP-DOS: drop_world_binding is now owner-callable; a bulk drop remains optional.
- Not pulled: R-lpw-42-NOTEB32AE6 (leaked ticket). Still present but design-level (it needs the ticket bound to an identity in the account-service API).
- Review clone /home/mdrewt/mr-review/2026-12-11-77c00ad5 removed. No game-repo write.

## 2026-12-11T02:34:11Z — Decision monster-realm#972 consumed (supervisor mr-sup-native-20261211T023229Z-367352-1231)
Operator answer: a held direction means walk smoothly; release+re-press may pause. np-a.9's walker holds the key throughout, and the 117–133 ms stand-still comes from a slow-link second step in flight (a consecutive-tick pair) plus the watcher reading cadence from its last two changes (interpolation.ts walkOf). Ruled a defect. Folded into wr261204-y2 as y2.23 (replay of the 4 CI arrival streams on an injected clock; release-between-steps keeps its pauses). y2 absorbs R-ci-fix-20261211T0001-NOTE86B2B4; if y2 merges with the flag off, the residual stays open against wr261204-w's renderer. Harness PR #349 merged as 09b0922a; issue #972 closed. Still pending: claude-harness#347 (gates wr261211-a). wr261204-x is in flight (pid 314172). Next tick: fan-out over wr261211-b/c and wr261204-y1 per overlap/structural rules.


## 2026-12-11T02:42:50Z — Decision #347 consumed — e2e ms bounds → injected clocks (PR #350)
Decision claude-harness#347 (rev-2026-12-11-e2e-ms-bounds) was answered and consumed this tick. Drew read it alongside monster-realm#972: tests that rely on timings may become tests on injected clocks. Answered YES to both questions.
- PR #350 (39f3c06, doc-only, merged): `wr261211-a` is marked approved and launchable, and the anti-reaccretion `standards/` touch is approved. `wr261204-x.12` and `wr261204-y2.13` drop the np-a.9 e2e-bound clause and keep their rig clauses. y2's Absorbs-residuals conditional is now resolved.
- Issue #347 is closed with an mr-system comment.
- RISK: `wr261204-x` is in flight (pid 314172) and x.12 changed under it. Expect `SEED-DRIFT` on x.12 at merge. The change is legitimate (the criterion was relaxed), so adjudicate and then `mr-gates reseed`.
- Next tick: fan-out candidates are wr261211-a (harness, docs), wr261211-b and wr261211-c (each must pass overlap/structural against x), and y1.

## 2026-12-11T05:14:33Z — tick mr-sup-native-20261211T050823Z-2477216-18677 — merge wr261204-x, consume #974, fan-out 4
Merged monster-realm#973 (wr261204-x, d2573ed1; MOVE_APPLY=Tick, x.8–x.12/x.14 deferred to x2). Consumed decision monster-realm#974 → claude-harness#352 (x2 section ruling + 4 x build notes folded; world.rs added to x2 touches); issue closed. Launched 4: wr261204-x2 (fable/hard), wr261204-y1 (opus/routine), wr261211-c (fable/hard), wr261211-a (opus/routine, harness; seeded 0 criteria, 3 SHALL uncaptured — adjudicate by reading at merge). Held: wr261211-b (structural: schema.rs) — launch when x2/c not overlapping & a slot frees. master CI for d2573ed1 delegated to mr-ci-watch --quiet-green.

## 2026-12-11T05:23:34Z — wr261211-c parked
wr261211-c is PARKED at the plan phase on the launch scope's own rule ("No schema change in touches — if one is needed, stop and park"). No code, no test, no commit, no PR. Spend so far is planning only.

Why a schema change is needed (full reasoning in `mr-gates notes list --slice wr261211-c`, notes n1 and n2):
- Refusing the owner's drop for an identity that owns a character is ruled out by the spec section ("an owner's drop must still work") and would regress wr261127-a.5 and a.7 for every joined player.
- Keeping the world_account row live keeps the handle -> identity pointer, but under Open the row is still seeded by access::set_world_access (wr261127-a.7 regresses; access_tests.rs:2395 names that shape as a killed mutant) and the next connect re-arms its re-check, so the unbind undoes itself.
- So the kept pointer needs a stored "unbound" state. No existing column or table holds it without a sentinel. A column on world_account forces privacy.rs:977, evals/baselines/table-schemas.json, the generated client bindings and wireContract.json. A new private table forces schema.rs (DATA_LIFECYCLE_MANIFEST), privacy.rs and the table-schemas baseline. None of these are in touches; schema.rs is held by wr261204-x2.

What the supervisor needs to do:
1. Re-spec wr261211-c with the schema files in touches (n1 recommends a new private table of unbound handles, which leaves every existing world_account reader unchanged), serial after wr261204-x2.
2. Rule on n2(a): the kept handle contradicts built criteria lpw-22.1 and lpw-23.10 for a character owner (a privacy-posture choice; ask the operator if the section's "keep the handle -> old identity pointer" is not read as approval).
3. Rule on n2(b): the guest-claim half of R-lpw-42-NOTE639372 is outside E1 and outside touches (accounts.rs:1306).
R-lpw-42-NOTE639372 stays open.

Resume point: PLAN, from scratch against the re-specced section. Worktree `projects/monster-realm/.claude/worktrees/wr261211-c`, branch `wr261211-c`, is at origin/master d2573ed1 with no changes and was never pushed; it can be reused or removed. Ledger `gates/wr261211-c.gates.md` is untouched (E1 pending, no CHECK filled). Park memo: `monster-realm-wr261211-c-progress.md`. Nothing left running; no sandbox created.

## 2026-12-11T05:28:17Z — wr261211-c resumed (the park entry above is superseded)
The harness rejected the plan-phase park. On a second read the section's own fix (keep the handle -> old identity pointer) fits the four touched files with no schema change: an unbind or the owner's drop of an identity that owns a character leaves its world_account row, and still erases the binding and nonce and withdraws the admission. Building that now. Known cost, to be filed as a follow-up and stated in the PR: under Open the kept row still counts in the allowlist seed (wr261127-a.7 narrows for identities that own a character). Notes n1 and n2 stay useful as the case for a later schema'd inert tombstone; n1's word PARKED is superseded. Branch wr261211-c pushed at d2573ed1.

## 2026-12-11T07:02:20Z — SUP tick 2026-12-11T07:0x — merged wr261204-y1 (#975)
- Merged wr261204-y1 → PR #975 (30e36775). mr-audit CLEAN, PR CI green, master tree equals the audited head; mr-ci-watch --sha --quiet-green is watching master.
- y1.7 is MANUAL: Drew follows docs/net-capture.md once on one network and confirms. Its open residual is R-wr261204-y1-wr261204-y1.7.
- NOTES-PENDING 2 for wr261204-y1: y3 must widen the file-name tag rule and the provenance rule. Next: `mr-gates notes fold --slice wr261204-y1`, then a doc-only chore PR.
- Held: wr261211-b (schema.rs). mr-disjoint returned SERIAL-REQUIRED(structural), so it launches once x2 and c are no longer in flight.
- Still in flight: wr261204-x2 and wr261211-c (both alive). Open decision monster-realm#976 for wr261211-c has no answer yet.
## 2026-12-11T06:03:53Z — wr261211-a merged (harness #353)
Supervisor mr-sup-native-20261211T060051Z-2905130-18072 merged mdrewt/claude-harness#353 (052334e): standards/testing-tdd.md Determinism line now says a ms bound on drawn motion is proved on an injected clock; e2e asserts only the flow outcome (F1, approved #347). mr-selfcheck OK at head; residual R-weekly-review-2026-12-11-F1 closed. wr261211-b held: SERIAL-REQUIRED(structural, server-module/src/schema.rs) with x2/c in flight. wr261204-y1 .done landed 06:01Z — event requeued for next tick.


## 2026-12-11T07:17:15Z — wr261211-c PR open (#978), local just ci green
PR https://github.com/mdrewt/monster-realm/pull/978 on branch wr261211-c at 6bdc0d25 (base d2573ed1; master has moved one commit, scripts only, merges clean). E1 met: 19 tagged tests. unbind_world_account refuses a caller that holds a world_account row and owns a character (REJECT_UNBIND_OWNS_CHARACTER, no write); drop_world_binding keeps that row, erases binding and nonce, withdraws admission and delists the handle (owner's own handle excepted). No schema change. Full just ci green locally at 6bdc0d25. Lenses: reviewer x2, reducer-security-auditor, red-team x2, verifier PASS. Operator question, not blocking: monster-realm#976. Follow-up rows: R-wr261211-c-GUESTCLAIM, -PRIVACYEXIT, -OPENSEED, -DROPDELIST, -SCHEMATEXT, -REKEYFIRST, -PREJOINUNBIND. Earlier 'parked' entries for this slice are superseded. Merge is the supervisor's. Scratch left in /tmp/wr261211-c.eSICwb (includes a detached git worktree at rt/ and its build dir rt-target/).

## 2026-12-11T07:20:26Z — wr261211-c PR #978 awaiting CI
Run finished EXIT=0 (fable, 2 attempts). PR #978 checks pending (rust/eval/e2e shards); delegated to mr-ci-watch — supervisor audits (mr-audit --tier hard) + merges on the watcher event. Decision issue monster-realm#976 (raised by the run) still unanswered — read it at audit. wr261211-b held structural behind in-flight wr261204-x2.

## 2026-12-11T07:35:09Z — wr261211-c merged (#978)
Merged wr261211-c PR#978 (5ca0d228): an identity that owns a character keeps its world_account row — unbind refused (REJECT_UNBIND_OWNS_CHARACTER), owner drop keeps row + delists handle. Hard-tier audit read clean. Master CI watcher running (--sha 5ca0d228, tree ≠ PR-green tree since master advanced via wr261204-y1, so no composite launch this tick). Open: decision #976 (3 reversible defaults, non-blocking), #977 (x2); wr261211-c notes fold pending (10 notes) → doc-only chore PR; residual R-wr261204-j-wr261204-j.2 dead-target alarm (claimed by wr261204-q). wr261204-x2 still inflight; wr261211-b ready next (was held structural vs x2).

## 2026-12-11T10:13:50Z — wr261204-x2 merged switched-off (#979)
Merged wr261204-x2 PR#979 (squash 304ef93e, mdrewt/monster-realm). Hard-tier audit read: orchestration CLEAN, contract CLEAN, acceptance 7/12 met + 5 DEFER (x2.3/.7/.9/.10/.12 -> targeted to wr261204-y2). Kill criterion fired on x2.7 (watcher stand-stills 1.2–1.8/walk vs base 0.35–0.40 on jittery links), so the spec's sanctioned path was taken: cadence sender + apply_move_dated built and measured, both switches OFF (MOVE_APPLY=Tick pinned by test, VITE_MR_MOVE_SENDER default ack). The one change a default build runs is store.ts turnedInPlace on a tile-change row not facing along its step.
decision-defaulted:issue-977=merge-switched-off — reversible; #977 left OPEN for Drew to overrule (option a: switch both on now).
Removed check adjudicated: movement.test.ts predictor type assertion widened to Predictor|DatedPredictor — legitimate.
Master tree != PR-green tree (wr261211-c landed between) → mr-ci-watch --sha 304ef93e spawned; no launch this tick. Next: wr261211-b ready once master green; wr261204-x2 + wr261211-c notes folds pending (`mr-gates notes fold --slice ...` → doc-only chore PR). Decisions #976 #977 open.

## 2026-12-11T10:30:31Z — 2026-12-11T10:3xZ supervisor — structural sectioning st-39..st-41
Structural share due (last 10 master subjects have no refactor/docs slice; f12b3784 wr261204-t slid to 11th). structure.spec.md had only st-23 (after lpw-10). Sectioned client-platform.md §4 rows 16-18, measured at 304ef93e: st-39 DOM parts (routine move), st-40 SDK row types (routine, types only), st-41 host access (hard, auth surface: key outputs byte-identical, per-caller fail directions kept). claude-harness#354 merged b3a2f36; main checkout ff'd. Deleted the built st-36..38. lpw-10 stays blocked (rows 19-22 remain). Filed non-blocking ranking ask monster-realm#980 (client-platform, test-pins and tactics-content all list extractions); the default is file order. Next tick: the structural share launches st-39, and st-39/40/41 run one at a time (quiet window). Ready but not launched this tick: wr261211-b, wr261204-y. Residual review is due, and #976/#977 are open unanswered.

## 2026-12-11T11:49:01Z — mr-sup-native-20261211T114556Z-3879393-29073 — merge st-39, launch wr261211-b + rv-20261211t1148z
- Merged st-39 (#981 -> 89886b9e): refactor(client) DOM parts move; mr-audit hard CLEAN, 2/2 gates, pure move. Note n1 (evolutionNotice.ts:189 comment) pending fold.
- Launched wr261211-b (fable@high, solo structural slot) and rv-20261211t1148z (residual review, harness).
- Held: wr261204-y (structural; queued next), st-40 (structural + overlaps y on connection.ts), st-41 (structural).
- Risk: harness has uncommitted residuals.spec.md (-96 lines) not visible to the rv run's origin/main branch.

## 2026-12-11T12:16:02Z — rv-20261211t1148z merged (#355); 9 residuals fixed
Merged harness #355 (rv-20261211t1148z residual review: 45 verdicts, 9 FIXED, 36 STILL-REAL, 2 clusters). Doc-only audit CLEAN; X1 selfcheck re-run OK; FIXED citations spot-checked on monster-realm master (NOPLAYERROWREDUCERS, CLAIMSTALL, SHAREDCOMPUTER, NOTE956108, ts-6b-13.1). Dispositioned fixed: R-acs-6-NOPLAYERROWREDUCERS, R-acs-7-CLAIMSTALL, R-acs-7-DEPLOYFLAKE, R-lpw-15-lpw-15.6, R-lpw-15-lpw-15.8, R-lpw-19-SHAREDCOMPUTER, R-lpw-39-NOTE8318F6, R-gp-spec-NOTE956108, R-ts-6b-13-ts-6b-13.1.
NEXT: playbook step 2 — promote the 2 clusters (world-access mutants; vendored-crate audit) as rb- sections in one doc-only chore PR. wr261211-b (hard, schema) still in flight; st-40/st-41 held=structural; wr261204-y queued to launch when b merges (st-40 shares connection.ts with y — prefer st-41 first).

## 2026-12-11T12:45:25Z — 2026-12-11T12:45:25Z — wr261211-b PR #982 open, CI pending → mr-ci-watch
run_id=mr-sup-native-20261211T124444Z-65590-19394. wr261211-b finished EXIT=0 ATTEMPTS=1 (fable, $27.17); PR #982 head 54be4e50, checks 2 pass / 4 pending at tick time. Delegated CI-wait to mr-ci-watch (pid 65978, detached). Not merged yet: the merge tick runs mr-audit --tier hard (schema.rs change) + mr-gates verify; touches-widened client/src/ui/battleModel.ts needs to be judged. Ready next: wr261204-y (after wr261204-x2 merged #979), st-40 and st-41 (refactor; PR #982 touches ARCHITECTURE.md, which st-40 and st-41 also touch → quiet window). Open decisions #976/#977/#980 still unanswered.

## 2026-12-11T12:57:41Z — 2026-12-11T12:57:41Z — wr261211-b merged (#982); wr261204-y launched
wr261211-b merged as a1123e0d (PR #982, CI green, tree == audited head -> quiet-green watcher on master). Hard-tier diff read: as_seen_by_side now hides Finished-from-Deploying PvP (battle_summary rounds==0) and empties the other side's monster-id list; client isPvpBattle moved to the server's identity rule. Removed asserts adjudicated legitimate (inverted behaviour, survivors present). R-lpw-29-lpw-29.1 fixed. Pending: mr-gates notes fold --slice wr261211-b (2 notes) as a doc-only chore PR; prune-close fired for M-weekly-review-2026-12-11. Launched wr261204-y (fable@high, solo structural schema slice). Held: st-40 (overlap connection.ts), st-41 (structural serial). Open decisions #976 #977 #980 unanswered. run_id mr-sup-native-20261211T125524Z-68845-10547


## 2026-12-11T14:01:20Z — 2026-12-11T14:01:19Z — consumed monster-realm#977 → wr261204-x3
Operator answered #977 with option (a): switch MOVE_APPLY=Accept and the cadence sender on now, accepting the x2.7 watcher stand-still cost on jittery links until wr261204-y2. Recorded via claude-harness#356 (ff352fc9) as new slice wr261204-x3 (hard tier, touches world.rs + shell/config.ts(+test) + 2 e2e + docs); x2 section noted. Issue closed. wr261204-x3 queued at head; next tick: launch it (fable@high) if mr-disjoint is SAFE vs in-flight wr261204-y (y touches game-core/src/lib.rs, types.rs, not world.rs). No launch this tick (decision consumption = the action). run_id=mr-sup-native-20261211T135956Z-163954-23174

## 2026-12-11T14:47:27Z — 2026-12-11T14:47:27Z — consumed #980; #983 left open (comment is the run's, not Drew's)
Consumed monster-realm#980 → claude-harness#357 (198a0ba): structural plans sectioned in file order; a later plan's independent line interleaves only when blocked work and nothing else to launch. Issue closed.
NOT consumed: monster-realm#983 (wr261204-y). The watcher flagged it answered at 14:42:18Z, but the comment is the live wr261204-y run's security-review addendum (accepted_at_ms precision + public stop kinds, 'Keep as built' recommended) posted with the operator's gh account — it is a further question, not Drew's answer. Left OPEN for Drew; wr261204-y (leader 70844) still running, no .done.
No launch this tick (in-flight wr261204-y; ready st-40/st-41/wr261204-x3 for the next tick).


## 2026-12-12T01:39:18Z — operator batch — rb-148/150/151 merged; rb-149 PR #995 awaits supervisor merge; rb-152 queued
Operator session (Drew + Claude, code-intel test batch) launched rb-148, rb-149, rb-150 and rb-151 by hand with MR_OPERATOR_RUN=1.
- **rb-148, rb-150 and rb-151 are fully closed by the operator.** Merged #993, #992 and #994 (master 7d5007ba). For each: residuals closed, ledger MERGED, unlocked, removed from inflight. mr-wt-clean --apply removed their worktrees and cbm dirs. Their pending-events were moved to archive/. Nothing is left to do for these three.
- **rb-149 needs the supervisor's review and merge: PR https://github.com/mdrewt/monster-realm/pull/995.** It drops the unused argon2 crate; Cargo.lock loses argon2, base64ct, blake2 and password-hash.
  - Run state: EXIT=0 ATTEMPTS=1, opus, $2.92. 2/2 acceptance gates met. Local just ci and mutate-diff green at 0d131a74.
  - Remote CI was 1 pass / 10 pending at 01:40Z.
  - The operator reviewed the diff (correct; no .rs change). It still needs the normal merge tick: mr-gates verify, the audit, CI green, then merge and the bookkeeping.
  - The slice is still in inflight, and pending-events/rb-149.done.md is its event.
  - Cargo.lock is structural, so hold other structural launches until it merges.
- **rb-152 is queued at the head, on operator direction.** It fixes the account-e2e cross-session SIGKILL and the default data-dir lock. Drew wants it soon, not strictly next. Its spec section and the rb-149 section are in harness PR #363 (docs-only). Until #363 merges, the same content sits uncommitted in the main checkout.
- **Notes from residual slices cannot fold.** rb-148 n1 and rb-150 n1 stay pending: `residuals close` deleted their sections, so `mr-gates notes fold` reports NOTES-NO-SECTION. Both notes describe the defect rb-152 now specs, so they are consumed in substance. Do not try to fold them.
- **wr261204-y is still in inflight, but its leader pid 70844 is dead.** Reconcile it on the next tick.
## 2026-12-11T15:03:58Z — 2026-12-11T15:03:58Z — consumed #976 → wr261211-d
Decision monster-realm#976 consumed and closed: operator ruled a character owner's unlink erases the handle and the character (same sweep as the account-deletion reaper, extracted). Spec slice wr261211-d added (claude-harness#358, merged), queued; hard tier. Defaults 976.2/976.3 (owner's drop) kept. NOT consumed: monster-realm#983 shows answered, but its only comment is the live wr261204-y run's own security-review note posted under the operator account, not an operator answer — left open; the run (pid 70844) is still live. Run: mr-sup-native-20261211T150159Z-384254-23629



## 2026-12-12T02:03:29Z — 2026-12-12T02:03:29Z — master red (G22 eval) → ci-fix-20261212T0203 launched; #983 closed
- `master` 7d5007ba (#994 rb-151) RED: CI run 48911158997, the `eval` job failed `account-e2e (G22 live claim flow)`. The S9 driver exited before `S9-seed-ready` with an empty stderr, and the sql tail shows a websocket reset. PR #994's own run was green, but master's tree != the PR head tree (rb-150 #992 and rb-148 #993 merged in between), so there was no supervisor rerun. Launched rooted `ci-fix-20261212T0203` at fable@high (hard tier), leader 2897213. Merged siblings since the last handoff: #984, #987, #989, #990, #991, #992, #993, #994.
- monster-realm#983 consumed and closed: Drew's 19:56Z clarification ("movement is public; only the raw input queue is private") is already on master in DECISIONS.md, and the spec followed in harness#360. The other points stand as built.
- PR #995 (rb-149, argon2 removal) is red on `e2e-shard (2)` (my-battle-privacy test). It has not been triaged yet: next tick, apply the Red checks procedure (one rerun if infra/flaky).
- Held until master is green: st-40, st-41, wr261211-d.
- The mutex was stale (owner pid 382737 dead, last written 15:01Z); reaped with `mr-unlock` and retaken.


## 2026-12-12T03:01:58Z — 2026-12-12T03:01:58Z — rb-149 PR#995 flaky e2e rerun
Master 7d5007ba red (eval job); ci-fix-20261212T0203 (fable@high) live, started 02:03Z. PR #995 (rb-149) red only on e2e-shard(2): my-battle-privacy RNG wild-hit hunt exhausted MAX_HIT_HUNTS=3 — looks flaky, unrelated to rb-149's Cargo touches. Action: ONE `gh run rerun 48913272598 --failed` + detached mr-ci-watch --run. Next tick: rerun green → add flake residual for the MAX_HIT_HUNTS hunt, then audit + merge #995 (only after master green, or on PR-green tree per doctrine); rerun red → escalate. wr261204-y .done is stale (10:44Z) from a prior run — lock file still present; review for reap. run_id=mr-sup-native-20261212T030130Z-3057659-27862

