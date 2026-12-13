## What changed

On a build that enforces ownership, the ownership check is made by the gate every player reducer
opens with, not by `join_game` alone. An identity that is not entitled gets `ownership required`
from each of the 37 gated reducers and nothing is written, whether or not it has joined. The
account's own five reducers (deletion and its cancel, the data export, both halves of a guest
claim), the eight owner-only reducers and `unbind_world_account` run as before. A build that does
not enforce is unchanged. No table, reducer, type or binding changes. Closes
`R-acs-6-NOPLAYERROWREDUCERS`.

The code, outside tests (71 lines added, 30 removed, most of it comment):

- `server-module/src/access.rs`: `require_admitted_under` is `require_rule_admits(ctx, reducer)?`
  then `accounts::require_entitled(ctx, profile, reducer)`; `require_admitted` hands it
  `BUILD_PROFILE`. The module comment says which reducers call which function.
- `server-module/src/accounts.rs` (four reducers) and `server-module/src/privacy.rs` (one): the
  first statement is `access::require_rule_admits`, the access rule alone.
- `server-module/src/movement.rs`: `join_game` loses its own `require_entitled` line; the gate
  above it makes that check, in the same place in the order.
- Comments that named `join_game` as the one reducer that asks: `accounts.rs`
  (`enforces_ownership`, `require_entitled`), `world_binding.rs` (the unbind makes no ownership
  check either).

`docs/DECISIONS.md`, four entries rewritten in place:

- "Ownership is enforced unless a dev feature switches it off": the gate; the roster of 51 as
  37 gated, 5 the account's own, 8 owner-only and 1 with neither check; what the gate reads and
  when a connected identity is refused; the accepted limits; why the rule is made in the one gate
  and why the exempt reducers are not asked; what that rules out.
- "Every player must own the game on Steam, for now": every reducer a player plays through asks,
  not `join_game`; the refund limit as it stands (a world asks again at a later connection; an
  official connection keeps its token).
- "A world that is not open refuses an unadmitted identity at connect and in every reducer; the
  owner relays the door": which function makes the admission check for which reducers;
  `set_host_identity` is on the owner-only list.
- "A private world checks an account itself: a one-use ticket at first contact, then the account's
  handle": the "Not built" sentence about this gate is gone.

## Tests

49 new tests in seven files, all written by the tester (opus, five runs); one existing fixture
helper re-pointed (`world_binding_tests::passes`, to the access rule alone; no assertion changed).
No test file was edited by the implementer. Proof that each fails for the right reason:
`memory/projects/monster-realm-lpw-36-red-run.txt` for the first 47, and the two cheat tables
below for the two added at review.

At the final head `36518e47`:

- Test build: `cargo nextest run --workspace` 3911 of 3911; the module alone 1602 of 1602.
- Dev-enforcing build (`--no-default-features --features monster-realm-module/dev_issuers`):
  the slice's selection 70 of 70; the line `just test` runs (`test(/acs6_enforcing/)`) 57 of 57.
- `dev_reducers` line 1620 of 1620; `load_test_zones` line 3582 of 3582.
- `just ci`: green, exit 0 (log head names `36518e47`): account suite 2862 of 2862, 15 evals pass,
  client 7285 of 7285, `check-secrets` clean, `module-definition` clean, observability 9 of 9.

`just ci` was run seven times in this phase. Runs 1 to 3 (at `03d3e223`) each failed one
different test of `account-service/src/deployment.test.ts` with `discovery did not answer 200
within 60 s: connect ECONNREFUSED 127.0.0.1:<port>` and nothing else; every other recipe ran green
in one invocation between them; run 4 was green. Run 5, at the final head, was green on the first
try. This slice changes no file of `account-service/`.

## Acceptance ledger

Acceptance: 5/5 met, 0 deferred, 0 unmet — lpw-36 seed:2e4348df4be81429
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- server-module/src/content_tests.rs — lpw-36.2 for sync_content, the owner-only reducer of lib.rs (declared): the one fixture that registers every table the shipped reducer writes past its owner check is private to content_tests.rs (mod at line 1872, 'Every table init / sync_content touch'); in any world the declared test files can build, the body scans and writes unregistered tables and aborts the native host. One dev-enforcing test is added there; no assertion of that file changes.

Every CHECK was re-run at `36518e47` (boxes and evidence reset first): `_lpw36_1` 27 and `_lpw36_2`
15 on the dev-enforcing build, `_lpw36_3` 5 on the test build, `X1` 8 on the test build, `X2` 3 on
the dev-enforcing build. The two tests added at review carry no criterion suffix, so the counts
are the plan's.

## Review lenses

- `reducer-security-auditor` (pinned at `bf77080e`): pass on all six questions, no finding. It
  re-derived the roster from the source (37 / 5 / 8 / 1, 13 scheduled reducers each guarded, four
  procedures, three dev-only reducers that no enforcing feature set compiles).
- `red-team` on the artifact (its own clone and target): no bypass. 31 wrong implementations run
  against both builds, 29 killed. The two survivors were the refusal's log line: a reducer handing
  the gate another reducer's name, and the ownership refusal not logged. Closed by two tests from
  the tester:
  - `access_tests::ownership_gate::the_gates_ownership_refusal_is_logged_once_under_the_reducer_it_was_called_for`
    (both builds). Red under six wrong implementations, one per assertion: the refusal returned
    without the log, a fixed label, the refusal logged twice, the admission refusal not logged, a
    reject line on an enforcing profile's pass path, one on a non-enforcing profile's.
  - `privacy_enforcement_tests::admission_roster::acs6_enforcing_gate::every_gated_reducer_logs_its_ownership_refusal_once_under_its_own_name`
    (dev-enforcing build; the 37 shipped reducers, two callers). Red under four: `train` handing
    the gate `"care"`, `set_nickname` handing it `"set_party_slot"`, the refusal not logged, the
    refusal logged twice.
  The tester's first draft of the first test deadlocked (two native-host fixtures alive at once
  under the host's process-wide lock); it went back to the tester and was fixed there.
- `reviewer` (pinned at `bf77080e`): no blocker, no high. Fixed: the refund reason in the Steam
  entry holds where a stored answer changes, and the official-server limit is named (M1); the
  entry says why the five account reducers are not asked and rules the check out there (M2); the
  five and the eight are each named in one entry and the proof list is shorter (M3, in part: see
  not-verified); "makes neither check" for the unbind (L1); an identity becomes entitled by
  checking in only where a world checks accounts (L2); three test comments made true, by the
  tester (L3, L5); a connection held open is not asked again (L4); "an ownership call copied into
  each reducer" is under Rules out (L6); `on_disconnect` also deletes the conversation and `player`
  rows. Answered: the cost on the movement path is unmeasured (L7: not-verified, note n6); the
  redundant `assert_eq!(gated.len(), 37)` and the test name ending `as_it_does_today` stand (the
  tester's file; the name repeats the criterion's words).
- `verifier` (clean clone at `03d3e223`, then again at `36518e47`): tests intact since the red
  commit, ledger honest and re-executed, both builds, scope and the CI logs pass. Its first verdict
  failed on doc truth: "the five that need no `player` row" (other gated reducers need none either)
  and three smaller wordings; all four are fixed. Its one mutation idea, a reducer repeating
  `require_entitled` after the gate, has no behaviour to pin: the gate's refusal returns first
  (note n6), and the verifier withdrew it on its second pass. Second verdict, at `36518e47`: PASS
  on doc truth, the new sweep test, both builds, the five ledger CHECKs and the final CI log.
- `/simplify` ran on the build diff (one finding applied in `991926d7`); the non-test code changed
  since only in comments. `desync-guard` has no subject: no `game-core` or client change.

## plan-delta:

- Spec: "one shared gate at the head of every client-callable reducer". Built: the gate is
  `access::require_admitted`, which the 37 gated reducers already open with; the five account
  reducers open with the access rule alone through `access::require_rule_admits`. Not built: a
  list of exempt reducer names read inside the gate, because the `reducer` argument is a log
  label and a list would make a label decide who is gated. Which function a reducer opens with is
  proved by execution (the roster sweep on the dev-enforcing build).
- Spec build note (lpw-35): the exempt list "loses the four nonce and bind reducers". Built as the
  contract's text reads, which already carries that note: `request_bind_nonce` and
  `bind_world_account` are gated; `request_bind_nonce_for` and `bind_world_account_for` are
  owner-only, and the contract exempts the owner-only ones.
- **lpw-36.1 is met in part on four profiles, for whoever merges to adjudicate.** On a build that
  holds no attestation key (`official`, `world`, `conflict`, the no-feature `default`)
  `request_bind_nonce` and `bind_world_account` answer `this server takes no world binding` to
  every caller before the gate and write nothing, not acs-6.1's error. lpw-15.3 asks for that
  build refusal first with nothing read (`the_build_refusal_comes_before_every_other_check_lpw15_3`),
  and both orders cannot hold. On the dev-enforcing build both answer acs-6.1's error. lpw-33
  removes both reducers.
- The gate takes its profile as an argument (`require_admitted_under`, private, one caller
  outside tests): no line of `just test` compiles the `world`, `official` or no-feature profile,
  so an argument is the only way those are proven.
- Ledger: two run-authored gates, `X1` and `X2`, carry the DoD's second build for lpw-36.1 and
  lpw-36.3. lpw-36.2 has none for the test build: no identity is "not entitled" on a build that
  does not enforce, so the criterion has no subject there.
- Tester question, answered: a sweep of all 37 as an entitled caller is not written (past the
  gate each reducer writes tables the minimal world does not register, which aborts the native
  host); the gate-level controls and the paired movement and binding controls stand in.
- Added at review, outside the plan: the two log tests above.

## touches-delta:

- `server-module/src/content_tests.rs` (test file, widened by `mr-touches`): the one fixture that
  runs the shipped `sync_content` whole is private to it; one dev-enforcing test added, no
  existing line changed.

## boyscout-delta:

- `server-module/src/lib.rs:4` — the module comment said "the three account-check procedures";
  `account_checks.rs` declares four. One word.
- `docs/DECISIONS.md:2858` — "each of the three account-check procedures answers `this server
  checks no account`": all four do. One word.
- `docs/DECISIONS.md:2537` — the sentence this slice had to rewrite also said "Not built: the
  client's half"; the entry's own bullet describes that half as built, so the clause went with it.

## decisions

- The name `require_admitted` stays although the function also checks ownership: its doc comment
  says what it does, and the other three admission functions say they are the rule alone.
- An identity that stops being entitled while connected is refused by the exits too
  (`clear_queue`, `cancel_queue`, `forfeit`, `cancel_trade`, `cancel_trade_session`,
  `cancel_challenge`, `decline_challenge`, `dismiss_dialogue`), since the contract's exempt list
  names none of them. Closing the connection resolves every live interaction; the deadline and
  reaper schedules end the rest. Whether those belong on the exempt list is the operator's to say
  (spec note n3).
- The gate reads stored state: the connection's token as it opened and the `world_account` row.
  It adds no re-check and reads no `exp` (`R-acs-6-TOKENEXPIRY` stands).
- No new `docs/DECISIONS.md` entry: the four edits rewrite existing entries in place.

## Follow-ups and notes filed

- `R-lpw-36-NOTE8B3F8A` [ux-a11y/LOW], notes n1 and n5: the client matches `ownership required`
  from `join_game` only (`client/src/net/connection.ts:957` since lpw-24 merged); from any other
  reducer it reaches the generic error path and the client goes on sending input.
- Note n2: lpw-36.1 on the four profiles that hold no attestation key (plan-delta, third line).
- Note n3: the section as planned where the spec is silent (the exempt reading, stored state, the
  exits, reading, the refusal log).
- Note n4: stale text outside `touches:` (`ARCHITECTURE.md:235`, `:249`, `:798`;
  `docs/local-play.md:555`, `:945`, `:953-954`, `:971-973`).
- Note n6: the gate's cost on the movement path is unmeasured; "never a call copied into each" is
  held by reading; the log tests run under nextest only.

## comment-scan:

CLEAN at `36518e47`.

Items: none

## not-verified:

- The remote CI's gitleaks, cargo-audit and e2e jobs are not run locally.
  `client/e2e/signin-gate.spec.ts` publishes a dev-enforcing build; read, not run: the client's
  first reducer call is `join_game`, so the stranger's refusal there is the one it got before.
- The cost of the gate on an enforcing build's hot reducers (`set_move`, `enqueue_move`: a token
  read per call, and on a world build a `world_account` read by identity) is reasoned, not
  measured. The nightly load smoke publishes the default build, which does not enforce.
- `docs/DECISIONS.md` "Ownership is enforced unless a dev feature switches it off" is 143 lines
  (100 on `master`); the standard asks for 10 to 25. The reviewer's M3 is closed in part: names are
  no longer repeated across entries and the proof list is shorter, but the entry was not split.
- `cargo clippy` on the dev-enforcing feature set alone reports one `assertions_on_constants`
  error at `accounts_tests.rs:15027`, in a test that predates this slice (`just lint` runs
  `--all-features`, which compiles that module out, and is clean).
- The two log tests were read by the verifier alone (the reviewer and the red-team ran before
  they existed); their proof is the ten red runs above.
- Scratch left on disk (recursive deletes are blocked): `/tmp/lpw-36-finish.SvwOAa` (two review
  clones with their own `target/`, diffs, CI logs, probe scripts) and `/tmp/lpw-36-probe`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
