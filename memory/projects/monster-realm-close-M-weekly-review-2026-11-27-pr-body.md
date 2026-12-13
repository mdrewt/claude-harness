Closes **M-weekly-review-2026-11-27**, a game milestone. All four slices are merged: `wr261127-a` monster-realm#897 (`c8651a08`), `wr261127-b` monster-realm#893 (`192b8b3d`), `wr261127-c` monster-realm#898 (`e3b77675`) and `wr261127-d` harness #309 (`3227fab`). Game master CI is green at `71c0bce7` (run 46114651985). PLAN §9 names no unbuilt scope of the spec, so the spec is deleted.

## What changed
- **Notes folded, then harvested.** The 10 pending Build notes were folded into this branch's copy of the spec, one `wip` commit per slice: `wr261127-a` ×4, `wr261127-b` ×2, `wr261127-c` ×4. `wr261127-d` had none. `mr-gates notes harvest` then passed on the folded spec (rc 0) before it was deleted: `NOTES-HARVESTED M-weekly-review-2026-11-27.spec.md (10 note(s), 6 follow-up row(s))` (gate X2). The open rows that carry the follow-ups:
  - `R-wr261127-a-NOTE281BD7` (LOW): guest world rows from claims made before the claim erase are never swept.
  - `R-wr261127-a-NOTEE3225A` (LOW): an account stays allowlisted when its binding is erased before the account is deleted.
  - `R-wr261127-a-NOTE5623D1` (LOW): the official-build binding tests run in no CI recipe.
  - `R-wr261127-c-NOTE309F3A` (LOW): ID tokens issued before a dev password reset stay valid until their TTL.
  - `R-wr261127-c-NOTE1DB542` (LOW): the account-service doc said a reset leaves existing sign-ins alive. **This row looks fixed already.** Game `docs/account-service.md` on `origin/master` now says "A reset ends the account's existing sign-ins: a code or refresh token from a sign-in in an earlier second is refused and its chain revoked". acs-10 (monster-realm#901, `01314e05`) wrote that line, so the supervisor can close the row as `fixed` with #901.
  - `R-wr261127-c-NOTEE3FD30` (LOW): dev account record writes race across admin processes.

  Four notes have no row, by design. `wr261127-a` n4 is a clarification of a.1. `wr261127-b` n1 is a stale count in a test comment (`catalogParity.test.ts` PARITY-02 says 28 files, the roster has 36), left for the next slice that touches that file. `wr261127-b` n2 is past-cap retreat-badge display, which no spec names. `wr261127-c` n2 says the reset decision shipped keyed on `authTime`, not `iat`. The spec text it asked to correct is now deleted, and the code comment (`provider.ts`, `postdatesReset`) already says `authTime`.
- **`specs/monster-realm-v2/M-weekly-review-2026-11-27.spec.md` deleted.**
- **PLAN.md**:
  - The milestone's item is removed from §9 and the items after it move up one. There are now 12 items, and M-local-play is the head.
  - §Built's "Follow-up rounds" line now names `M-weekly-review-<date>` milestones as a review follow-up form. It adds **M-weekly-review-2026-11-27** (`wr261127-*`), with what it built and the game's `docs/DECISIONS.md` entry that holds its rule. The summary states each slice's limits: a deletion delists the account only while its own world row stands (`R-wr261127-a-NOTEE3225A`), and a reset leaves an issued ID token valid until its TTL (`R-wr261127-c-NOTE309F3A`).
- **structure.spec.md: unchanged.** The close census `memory/projects/prune/close/M-weekly-review-2026-11-27.json` was taken at `71c0bce7` and has `"section": null`. No `.section.md` exists for it, so there is no `prune_close` section to append and no `st-27` (gate X6).
- **$MEM records deleted.** `monster-realm-wr261127-a-{plan,pr-body,tester-brief}.md` were cited by nothing but each other (gate X4). They were untracked, so they were deleted from `$MEM` and are not in this diff. There were no `wr261127-b/c/d` records. The run did no git operation in the main checkout.

### Census rows reported, not sectioned
The close record holds two `orphan-protected` rows with route `report`. Their tokens (i18n, privacy) protect them from automatic removal:
- `client/src/ui/i18n/plural.ts` :: "cldr" (token `i18n`)
- `client/src/ui/privacyBanner.ts` :: "PRIVACY_PSEUDONYMIZATION_DISCLOSURE" (token `priv`)

These are the same two rows the spec's own census named, and the M-gamepad close reported too. Neither came from a `wr261127-*` slice.

### Citations of the deleted spec
No live harness file other than PLAN.md (edited here) cites `M-weekly-review-2026-11-27.spec.md` or a `wr261127` record. No game file on `origin/master` cites the spec file. Game tests carry criterion ids such as `wr261127a_7` and `[wr261127-c.4]` in their names. Those are traceability tags, not file citations, and they stay.

**The renumbering makes one line false, and it is outside this slice's `touches:`.** `mr-touches widen` REFUSED it (a gate or loop-control file, never self-granted). The supervisor should ship this one-line repoint with the merge:
- `specs/monster-realm-v2/game-design.md` line 334: "PLAN §9 item 9" now points at M-steam-features. Replace `(PLAN §9 item 9)` with `(PLAN §9's Closed beta item)`. Gate X10 records this as a DEFER, so it becomes a residual row rather than staying prose.

Two other ordinal references to §9 were already wrong before this change, and they are listed for the same pass:
- `specs/monster-realm-v2/M-local-play.spec.md` line 67: "M25 (PLAN §9 item 3". After the renumbering, M25 really is item 3 (it was item 4 before). Name it instead of numbering it, so the next close does not break it again.
- `specs/monster-realm-v2/M-postgate-client-coverage.spec.md` line 4: "PLAN §9 item 1" for M-postgate-console-controls, which is built (§Built).

## The spec's named deferrals (gate X7)
- `R-wr261127-c-NOTE309F3A` (backlog): an open residual row.
- `R-np-b-SLOWLINK` (its own hand-scheduled slot, monster-realm#786): an open residual row.
- `R-lpw-15-NOTEF43B6E` (left to the supervisor's disposition): an open residual row. The spec says its erase half was fixed by lpw-22 and its export half duplicates `R-lpw-15-NOTEF21B2C`, which is also open. The disposition is still the supervisor's.
- `R-lpw-23-NOTEB3940F` (target lpw-23): **recorded, and already closed by its target.** lpw-23 merged as monster-realm#900, and the residual ledger closed the row with that PR. On `origin/master`, `complete_guest_claim` calls `account_checks::erase_world_account(ctx, guest)`. The game's DECISIONS entry says `drop_world_binding` erases a `world_account` row, along with its admission.

Every deferral is recorded, so none is missing.

## Post-integration verification (the spec's)
- **Full CI on `71c0bce7`**: run 46114651985, success. These jobs are green (gate X8):
  - `rust`: `just test`, which includes the native-host tests.
  - `client`: `just client-test`, which includes `wireContract.test.ts`.
  - `eval`: `just eval` runs `node evals/run.mjs`, which runs every `evals/*.eval.mjs`. `bindings-drift.eval.mjs` is one of them.
  - `account-service`, `e2e`, and all five e2e shards.
- **The wire contract at the raised protocol.** wr261127-a raised the protocol from 4 to 5. Later slices raised it to 9. `drop_world_binding` is in every entry the contract keeps (7, 8, 9).
- **The combined behaviour end to end: covered in two halves, not as one chained scenario.** On `71c0bce7`, `accounts_tests.rs` `after_the_claim_the_switch_to_allowlist_does_not_list_the_guests_subject_wr261127a_2` covers a claim followed by a switch to Allowlist. `access_tests.rs` `dropping_one_of_257_bound_accounts_lets_the_switch_seed_the_other_256_wr261127a_7` covers a drop followed by the switch under the cap. No single test runs claim, switch, drop and switch in one world. That chain is DEFERred as X9 → backlog [data-integrity/LOW].
- **wr261127-d's rule** is in harness `standards/testing-tdd.md` (#309) and governs tester runs from there on.

## Decision check (gate X5)
The spec defaulted three decisions:
- **`allowlist-erasure`** (monster-realm#886) meets the bar. It is in the game's `docs/DECISIONS.md` at `origin/master`, in the entry "A world that is not open refuses an unadmitted identity at connect and in every reducer; the owner relays the door". The entry gives the default, its link to #886, the alternative not taken (host-owned retention), and its reversibility. The same entry also records the owner's `drop_world_binding` and its limit (change to `Password` before dropping under `Open`). st-20 (#913) restructured that entry after wr261127-a wrote it, and both points survived.
- **`drop-unknown-refused`** is below the bar. It applies the standing reject-don't-clamp pattern. The reason is in the reducer's doc comment in `server-module/src/world_binding.rs` (the refusal order, ending with `REJECT_NO_BINDING`).
- **`reset-revocation-mechanism`** is below the bar. The spec calls it internal design. Its behaviour and the reason for keying on `authTime` are in `account-service/src/provider.ts` (the `findAccount` comment and `postdatesReset`'s doc) and in `interactions/devPassword.ts` (the `passwordChangedAt` field). The code does not say why the CLI does not revoke grants itself: it runs in a different process from the provider. That is an internal design fact, so no entry is needed.

No slice PR wrote any other decision. **Nothing is missing, so there is nothing for the supervisor to ship as a game doc PR.**

## Gate
- `memory/projects/mr-selfcheck`: **SELFCHECK-OK**. This is the gate, since no `mr-*` tool was touched or added.
- Harness `just ci`: rc 0. It is not the gate, because it lints only `scripts/`.
- The acceptance gates are checked by `$MEM/gates/close-M-weekly-review-2026-11-27.probe.mjs`, run from `mr-gates check`. That probe reads git refs, `gh` and `$MEM`.

```
Acceptance: 8/10 met, 2 deferred, 0 unmet — close-M-weekly-review-2026-11-27 seed:e3b0c44298fc1c14
Deferred: X10 -> backlog — specs/monster-realm-v2/game-design.md:334 "(PLAN §9 item 9)" now points at M-steam-features after the closed item 1 left §9; replace with "(PLAN §9's Closed beta item)"; mr-touches widen REFUSED the file for this slice
Deferred: X9 -> backlog — the combined claim→Allowlist→drop→Allowlist scenario is covered only in two halves (accounts_tests.rs wr261127a_2, access_tests.rs wr261127a_7, both green on master 71c0bce7); one chained native-host test is game work outside this harness doc-only close
```

comment-scan: CLEAN

**Build notes and the squash merge.** The folded notes sit only in this branch's `wip` commits, and the spec is deleted in the same branch, so a squash merge keeps no copy of them on `main`. They stay in `$MEM/gates/wr261127-{a,b,c}.notes.jsonl` and in the residual rows above. This is the same shape as the M-gamepad close (#283).

touches-delta: none. The only files in the diff are the spec (deleted) and `PLAN.md`. The deleted `$MEM` records were untracked.

boyscout-delta: `specs/monster-realm-v2/PLAN.md` §Built "Follow-up rounds" line: "each name a review follow-up to the numbered work" now reads "each name a review follow-up". A weekly review follows the week's work, not a numbered milestone.

Items: none

🤖 Generated with [Claude Code](https://claude.com/claude-code)
