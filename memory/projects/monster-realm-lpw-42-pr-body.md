## lpw-42 — one character per account in a world, whatever the client

When `check_account` (or the owner's `check_account_for`) is answered with a handle that another identity of the world holds, the two identities are one account at two clients. The transaction that stores the answer now moves the character to the identity the ticket was redeemed for, points the handle's row at it, and records the identity the character left in the new private table `world_move {identity, moved_at_ms}`, which that identity reads through `my_world_move`. Checking in again with the same account moves the character back.

- **The move** (`accounts::move_character`) is its own primitive, not `rekey_all`: it composes the owning modules' helpers so the source keeps nothing `owns_character` counts (no dialogue marker, no zeroed wallet, no tombstoned profile), and adds `ranking::move_profile` and `movement::move_position`.
- **Refused, each with no write:** a ticket whose name is not `spki:` or `dns:` (no `ip:` name is confirmed before lpw-43); a caller that holds another account; a caller that owns a character; either identity in a battle or a trade, or a source pending deletion (one reason for all three).
- **After a move** the source is refused `join_game` and `complete_guest_claim` until it checks in again, and the move admits nobody: an admission row the access rule was not honouring is withdrawn.
- **Deletion and export:** the cascade and the guest claim erase `world_move`; the export carries the caller's own row.
- **Schema slice:** `PROTOCOL_VERSION` 8, bindings regenerated, wire-contract entry 8, both baselines, the e2e rig's manifest transcription (63 entries) with one seeded `world_move` row.
- **Cost** (DoD), recorded in `docs/local-play.md`: 2 write calls per monster, 1 per item stack, 1 per quest row and about 30 more; 237 for a 100-monster collection, pinned by a test.

Items: none

### Acceptance

Acceptance: 6/6 met, 0 deferred, 0 unmet — lpw-42 seed:9ef0d1b9155ad91d

| Gate | Tests (`_lpw42_N`) |
| --- | --- |
| lpw-42.1 | 20 passed |
| lpw-42.2 | 5 passed |
| lpw-42.3 | 13 passed |
| lpw-42.4 | 5 passed |
| lpw-42.5 | 3 passed |
| lpw-42.6 | 7 passed |

touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- `server-module/src/ranking.rs`, `server-module/src/ranking_tests.rs` — `ranking::rekey_profile` tombstones the source's profile row in place and carries no name, and no helper removed a `profile` row; `account_has_game_data` counts that row, so a source left with it owns a character and lpw-42.2's move back is refused. `profile` is written only by `ranking.rs`, so the whole-row move is a helper there.

### CI

Local gate at the head `f97eef94`: **every recipe of `just ci` is green**, across two invocations. `just ci` in one invocation went green (exit 0) at the head's parent `0034a4e5`; the head adds three doc-comment edits. At the head, three single-invocation attempts each stopped at `account-test`, on a different test of `account-service/src/deployment.test.ts` each time ("discovery did not answer 200 within 60 s: ECONNREFUSED"): the Docker port-forward flake tracked as R-lpw-39-NOTE8318F6. This slice changes nothing under `account-service/` or `ops/`. So at the head:

- `lint`, `typecheck`, `account-typecheck`: green in each attempt, before `account-test`.
- `account-test`: green on its own run (21 files, 2862 tests).
- `test` (4 feature variants), `module-definition`, `eval` (15 of 15, the live account e2e included), `security`, `wasm`, `client-typecheck`, `client-test` (258 files, 7007 tests), `client-verify-build`, `observability-validate`: green in one invocation.

Six full attempts in all: 1 green, 5 red on that one flake (two before the green run, three after).

### Tests

53 new native-host tests and 15 revised pins, written by the `tester` (opus) in three parallel runs plus one lens round, never edited by the implementer.

- Red proof, round 1: on the inert skeleton 45 of 46 new tests failed on their assertions (the 46th is the disconnect control, green by design) and 4 revised pins failed; no harness abort.
- Red proof, lens round: 5 tests red before the lens fixes (admission, the erase split x2, the claim guard, the procedure roster).
- Wrong implementations: the red-team ran 23 mutants against the suite; 21 were killed, 2 survived (a swallowed move error; the owner's list step skipped on a move) and each got a test that now kills it. Three more were run after the lens fixes (swallow the error; withdraw the admission always; never withdraw it): all killed.
- Revised to the new rule: `a_handle_another_identity_holds_is_refused_lpw23_1` and `a_handle_taken_during_the_wait_is_refused_lpw23_4` (renamed; lpw-42 replaces "a held handle is refused"); 12 roster pins brought to 73 tables, 21 views, 21 exportable tables and the 30-table procedure write roster.

### plan-delta

- Presence is not re-keyed. A source in the game has its position saved as the destination's `last_position` and its `player`, `character` and `move_intent` rows deleted; the destination's own `join_game` makes a new character. Measured: `guards::authorize_move` refuses an input sequence at or below the character's last one; a relay's `who` is not connected; lpw-24.1 calls `join_game` after the check. The design's "the `player` row included" is met as "no `player` row stays behind".
- lpw-42.1's "nothing but its `world_move` row; finished battles stay": also left under the source are `playtest_event` (7-day telemetry of its battles; erasing it is a full-table scan per move), `player_session`, `world_admission` (unless the rule was refusing the source), `world_admission_attempt`, `world_binding`, `world_bind_nonce`, `account`. Spec note n1.
- A source pending deletion is refused (not in the EARS): the cascade keyed on that identity must still find the character.
- `join_game` and `complete_guest_claim` refuse an identity that holds a `world_move` row (plan red-team CRITICAL-1: where a token or an open build entitles the source it was otherwise granted a second starter).
- `erase_world_account` is unchanged; a separate `erase_world_move` serves the cascade and the claim only (red-team: an unbind that cleared the row would open the second-starter path again).
- A move withdraws the source's admission row when the rule was refusing the source (red-team, proved by a run: under `Allowlist` a delisted source came back admitted).
- Under `Allowlist` a source with no admission row is refused at connect after a move and returns only through the owner's relay.
- The cost is recorded as datastore write calls on the native test host; no wall-clock figure (see not-verified).
- Docs were written by the orchestrator and read by the reviewer lens; no `doc-keeper` run.

### touches-delta

- `server-module/src/ranking.rs`, `server-module/src/ranking_tests.rs` (widened, above).

### boyscout-delta

- `server-module/src/movement.rs:226-227` — the `join_game` comment said the entitlement reads "the caller's world binding"; it reads the checked account.
- `server-module/src/privacy.rs:1990` — the admission-ceiling comment's arithmetic said `16 * 20 = 320`; a minimum bundle is 21 chunks.

### Lenses

| Lens | Result |
| --- | --- |
| Plan: reviewer | 1 HIGH (the profile row is deleted and re-inserted against a documented rule: decision entry written, docs reworded), 3 MED, 8 LOW; all planned in or answered in the plan's section 6 |
| Plan: red-team | 1 CRITICAL (second starter after a move: the join refusal), 3 HIGH (two answered: the relay moves by design, the freed handle is outside `touches:` and filed; one is lpw-42.3's own text), 4 MED, 2 LOW; closed or filed |
| `/simplify` (twice) | first pass: nothing to cut; lens-fix pass: a one-line wrapper collapsed into `erase_world_move` |
| reviewer | 0 HIGH, 3 MED (admission after a move: fixed; the unbind claim in the docs: fixed by the erase split), 6 LOW (docs and comments: fixed; stale lines outside `touches:`: note n2) |
| red-team (artifact, with runs) | 0 CRITICAL/HIGH; MED: stale admission (fixed), two surviving mutants (tests added); LOW: unbind clears the record (fixed), claim lockout (fixed), history under the source (decided) |
| reducer-security-auditor | PASS on all 9 items; M1 docs (fixed), M2 bearer ticket (filed), L1 claim lockout (fixed) |
| desync-guard | PASS on all 6 items; no rule outside game-core, no parity case owed |
| verifier | PASS: three test functions removed, all three adjudicated renames; no assertion weakened; scope inside `touches:` plus the widen |

Answered, not built: the owner's relay moves a character to the `who` it names. An identity the access rule has not admitted reaches the world only through the relay, so a relay that could not move would lock a returning browser player out of every `Password` or `Allowlist` world, and the owner already holds the database.

### Tester findings

- Defect (T1, T2): the contract leaves more under the source than lpw-42.1's text allows. Answered: plan-delta 2 and spec note n1.
- Defect (T2): the brief said 22 exportable tables; the count is 21. The tester's figure is right and the pins use it.
- Defect (T3): `on_disconnect` always issues a delete on `player_conversation`, and the test host counts it; the test asserts the rows instead of a zero count.
- Questions answered in the tests' own comments: the export renders `moved_at_ms` quoted, as the other `i64` columns; the join refusal is covered on the default and the dev-enforcing builds.

### Follow-ups filed

- R-lpw-42-NOTE639372 (data-integrity/MED): an unbind, the owner's drop and a guest claim free a handle while its identity keeps the character, so one account can start a second character.
- R-lpw-42-NOTEB32AE6 (security-privacy/MED): a ticket names no redeeming identity, so a leaked ticket moves the character to whoever redeems it first.
- R-lpw-42-NOTE26914B (loop-ops/LOW): no cooldown on moves; `world_move` rows of identities that never return are never swept; a deletion requested at a moved-away identity erases only its leftovers.
- Spec notes n1 (as built) and n2 (stale text outside this slice's files: `lib.rs` module comment, "called only from" doc lines in eight helper modules, `ARCHITECTURE.md`'s module table and privacy list, `docs/refactors/account-checks.md` 5.4 and 5.9).

### comment-scan

FLAGGED 11, all in the tester's files and all state descriptions, not history:
- "was moved" (`accounts_tests.rs:859, 8161`, `lifecycle_tests.rs:1090, 1305`, `movement_tests.rs:4982, 5070`): the standing condition of an identity that holds a `world_move` row.
- "retired guest" (`accounts_tests.rs:8160, 8162, 8951, 8954`): the codebase's term for the guest identity a claim retires (`accounts.rs`).
- "no longer its own" (`account_checks_tests.rs:3991`): the row's state after the step the test takes.

### not-verified:

- The wall-clock time of a move on a published module: the host refuses a procedure's request to a loopback or private address, so the move runs end to end locally only inside the network-namespace rig of `docs/refactors/account-checks.md`, and that run was not made. The cost is recorded as write calls on the native test host.
- The remote-only jobs (gitleaks, cargo-audit, the e2e job).
- `just mutate` / cargo-mutants over the diff: not run; wrong implementations were written by hand and by the red-team (26 in all).
- The client's reading of `my_world_move` (lpw-24) and the confirmed `ip:` name (lpw-43) are other slices.

Scratch left in place (recursive deletes are blocked): `/tmp/lpw-42-review.XvWJ1a` (diff files) and `/tmp/lpw-42-rt.jL4ext` (the red-team's copy; its `wt/` is a registered detached worktree of this repo and its `target/` holds a build).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
