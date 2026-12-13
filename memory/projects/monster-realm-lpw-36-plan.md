# lpw-36 plan — a caller who is not entitled is refused by every reducer, not only at the join

Spec: `specs/monster-realm-v2/M-local-play.spec.md` lines 1240-1255 (lpw-36.1 to lpw-36.3, DoD),
with the lpw-35 build note at lines 1177-1186 (the exempt list). Residual closed:
`R-acs-6-NOPLAYERROWREDUCERS`. Worktree
`projects/monster-realm/.claude/worktrees/lpw-36`, branch `slice/lpw-36`, base `7dc55f56`.

## 1. What is built

Today `accounts::require_entitled` is called by `join_game` alone (`movement.rs:228`). Every other
reducer of the client roster opens with `access::require_admitted(ctx, "<name>")`, which checks
the access rule and nothing else. So on an enforcing build an identity that joined keeps playing
after `world_account.entitled` turns false, and `care`, `train`, `evolve`, `set_nickname` and
`set_party_slot`, which need no `player` row, never ask.

The change: the ownership check moves into the gate every player reducer already opens with.

- `access::require_admitted(ctx, reducer)` becomes the whole gate: the access rule, then, on a
  build that enforces ownership, `accounts::require_entitled`. All 37 gated reducers already open
  with it (two call it second, see 4.2), so none of their files changes.
- The five reducers an account must reach whatever it owns (`delete_account`,
  `cancel_account_deletion`, `request_data_export`, `start_guest_claim`,
  `complete_guest_claim`) call the new `access::require_rule_admits(ctx, reducer)`: the access
  rule alone, which is what they do today.
- `join_game` loses its own `require_entitled` line: the gate above it now makes that check, in
  the same place in the order (after admission, before the deletion gate).
- Nothing else changes: the eight owner-only reducers keep `require_world_owner` (or
  `sync_content`'s own check), `unbind_world_account` keeps no gate, the connect reducer keeps
  `require_admitted_at_connect` (an identity must connect to check its account in), and the four
  procedures (two a client calls, two scheduled) and every scheduled reducer are untouched.
  `entitled(ctx, profile)` is not edited.

No table, column, view, reducer, type or binding changes. `just gen` output is unchanged.

### The roster (51 generated reducers)

| Kind | Count | Reducers | Opens with |
| --- | --- | --- | --- |
| Gated | 37 | every reducer of the generated bindings not listed below, `join_game`, `request_bind_nonce` and `bind_world_account` among them | `access::require_admitted` |
| Account's own | 5 | `delete_account`, `cancel_account_deletion`, `request_data_export`, `start_guest_claim`, `complete_guest_claim` | `access::require_rule_admits` |
| Owner-only | 8 | `sync_content`, `set_world_access`, `set_world_names`, `set_world_allowlist`, `set_host_identity`, `drop_world_binding`, `request_bind_nonce_for`, `bind_world_account_for` | their owner check, unchanged |
| Ungated | 1 | `unbind_world_account` | nothing, unchanged |

Exempt from the ownership check: 5 + 8 + 1 = 14. Gated: 51 - 14 = 37. Both plan reviews counted
the same from the bindings and the source.

## 2. Contracts

All in `server-module/src/access.rs`. Test module `access_tests` is a child of `access`, so
`use super::*;` reaches the private name.

```rust
/// The gate of a client-callable reducer. The access rule, then ownership under this build's
/// profile.
pub(crate) fn require_admitted(ctx: &ReducerContext, reducer: &str) -> Result<(), String>;
//   == require_admitted_under(ctx, &crate::accounts::BUILD_PROFILE, reducer)

/// The gate under `profile`.
fn require_admitted_under(
    ctx: &ReducerContext,
    profile: &crate::accounts::BuildProfile,
    reducer: &str,
) -> Result<(), String>;

/// The access rule alone: what `require_admitted` was before this slice.
pub(crate) fn require_rule_admits(ctx: &ReducerContext, reducer: &str) -> Result<(), String>;
```

Unchanged and used by the tests: `access::REJECT_NOT_ADMITTED` (`"not admitted"`),
`access::REJECT_NOT_WORLD_OWNER`, `accounts::ERR_OWNERSHIP_REQUIRED` (`"ownership required"`,
acs-6.1's error), `accounts::require_entitled(ctx, profile, reducer)`,
`accounts::entitled(ctx, profile)`, `accounts::build_profile(features)`,
`accounts::BUILD_PROFILE`.

### 2.1 `require_admitted_under(ctx, profile, reducer)`

In this order:

1. `is_admitted(ctx, ctx.sender())` is false: log the refusal, return
   `Err(REJECT_NOT_ADMITTED)`. Nothing of ownership is read: not the token, not `world_account`
   beyond what the rule itself reads under `Allowlist`.
2. `accounts::require_entitled(ctx, profile, reducer)`, with the `profile` it was given and no
   other: on a profile that does not enforce ownership `Ok(())` with no read of the token or of
   any row; on an enforcing profile `Ok(())` for an entitled caller, else the logged
   `Err(ERR_OWNERSHIP_REQUIRED)`.
3. Writes nothing on any path. No caller is special: the world's owner and the database identity
   are asked like anyone.

What "entitled" means is `accounts::entitled`'s, unchanged: the connection's token entitles it
(an issuer of the profile, the audience, the `mr_ent` claim naming `base-game`), or the profile
names an account service and the caller's `world_account` row says `entitled`. The gate reads
what is stored: a row changes when the world's own check of the account lands (at first contact
and at a later connection), and a token is the one the connection opened with.

What the gate reads on an enforcing profile, for the fixtures: `world_access` by `id`; under
`Password` and `Allowlist` `config` by `id`; `world_admission` by `identity` (and under
`Allowlist` `world_account` by `identity`, `world_allowlist` by `account_subject`); then the
connection's token; then, when the token does not entitle and the profile names an account
service, `world_account` by `identity` (index `world_account_identity_idx_btree`).

### 2.2 `require_rule_admits(ctx, reducer)`

Step 1 of 2.1 and nothing else: `Ok(())` for an identity the rule admits, whatever it owns, on
every build.

### 2.3 The reducers

- A gated reducer called by an identity that the rule admits and that is not entitled, on an
  enforcing build: `Err("ownership required")`, no table written, whether or not the identity
  holds a `player` row, a character, monsters, a token from a trusted issuer without the claim,
  or a `world_account` row that says `entitled: false`, and whether or not it is the world's
  owner.
- A gated reducer called by an identity the rule does not admit: `Err("not admitted")` first, as
  today.
- `request_bind_nonce` and `bind_world_account` keep `require_binding_build` as their first
  statement (4.2); on a build that holds an attestation key (the dev-enforcing build does) an
  unentitled caller then gets `Err("ownership required")`.
- The five account reducers, the eight owner-only reducers and `unbind_world_account`, called by
  an identity that is not entitled, on any build: exactly what they answer and write today.
- On a build that does not enforce ownership (`open_join`, `dev_reducers`, `load_test_zones`):
  every reducer answers and writes exactly what it does today for an identity with no token and
  no row.

### 2.4 Test names and where they run

- A test proving lpw-36.N ends in `_lpw36_N` (the ledger selects on the suffix).
- `just test` runs the dev-enforcing build as
  `cargo nextest run --workspace --no-default-features --features monster-realm-module/dev_issuers -E 'package(monster-realm-module) & test(/acs6_enforcing/)'`
  and the justfile is outside `touches:`. So a test that needs the shipped reducers to enforce
  lives in a module whose name starts `acs6_enforcing`, under
  `#[cfg(all(feature = "dev_issuers", not(feature = "open_join")))]`, in every file. A test with
  that `cfg` in a module of any other name compiles and never runs in `just ci`.
- A test that needs the shipped reducers not to enforce is under `#[cfg(feature = "open_join")]`.
- A test under neither `cfg` passes on both builds: it takes its profile as an argument
  (`require_admitted_under`, `build_profile(feats(..))`) and never assumes what `BUILD_PROFILE`
  is. Each criterion has at least one such test, so each suffix selects tests on both builds.

## 3. plan-delta

- The spec's contract says "one shared gate at the head of every client-callable reducer". Built
  as: the gate is the function the 37 gated reducers already open with, and the five account
  reducers open with the access rule alone through a second function. Not built: a list of
  exempt reducer names read inside the gate. Reason: the `reducer` argument is a log label, and a
  name list would make a label decide who is gated. Which function a reducer opens with is
  proved by execution: the roster sweep on the dev-enforcing build fails for a reducer outside
  the pinned five that is not refused.
- The lpw-35 build note says lpw-36's exempt list "loses the four nonce and bind reducers". The
  contract's text already carries that note (it names `set_host_identity` and no binding
  reducer), and it exempts "the owner-only ones". Built as that text reads:
  `request_bind_nonce` and `bind_world_account` are gated; `request_bind_nonce_for` and
  `bind_world_account_for` are owner-only and are not. An attestation binding grants nothing and
  lpw-33 removes all four.
- **lpw-36.1 is met in part on four profiles, by a refusal that is not acs-6.1's.** On a build
  that holds no attestation key (`official`, `world`, `conflict` and the no-feature `default`:
  `PRODUCTION_ATTESTATION_KEYS` is empty) `request_bind_nonce` and `bind_world_account` answer
  `this server takes no world binding` to every caller before the gate, and write nothing. The
  criterion asks for acs-6.1's error; lpw-15.3 asks for that build refusal first with nothing
  read, and `the_build_refusal_comes_before_every_other_check_lpw15_3` pins it. Both cannot hold.
  Built: lpw-15.3's order is kept, so those two reducers refuse and write nothing on those
  profiles, with the other error. On the dev-enforcing build, which holds a key, they answer
  acs-6.1's error. Whoever merges adjudicates; lpw-33 removes the reducers and the conflict.
- The profile is an argument of the gate (`require_admitted_under`), as it is of
  `require_entitled`, `bind_identity` and the `*_under` procedures. It has one caller outside
  tests and is kept on purpose: no line of `just test` compiles the `world`, `official` or
  no-feature profile, so an argument is the only way those are proven, and it is what gives each
  criterion a test on both builds.

## 4. What this slice does not do, and why

1. **The name `require_admitted` stays**, though the function now also checks ownership.
   Renaming it means editing 37 call sites in 14 files outside `touches:`, for no behaviour.
   Its doc comment says what it does and that `require_admitted_at_connect` and `is_admitted`
   are the rule alone.
2. **The two player binding reducers on a build with no attestation key**: plan-delta, third
   line.
3. **The client.** `client/src/net/connection.ts:844` matches `ownership required` from
   `join_game` only; from any other reducer it reaches the generic error path, and the client
   goes on sending input. Client files are outside `touches:` and lpw-24 holds them. Filed as a
   follow-up (section 7).
4. **Nothing ends what an identity started before it stopped being entitled, and it cannot end
   it itself.** Its character stands until the socket closes. Steps it queued still drain on the
   movement tick, a battle it is in runs to its deadlines, and a trade session it confirmed is
   still executed by the other side's confirm. `clear_queue`, `cancel_queue`, `forfeit`,
   `cancel_trade`, `cancel_trade_session`, `cancel_challenge`, `decline_challenge` and
   `dismiss_dialogue` are gated like every other reducer, as the contract's exempt list reads;
   closing the connection is the way out (`on_disconnect` resolves every live interaction), and
   the deadline and reaper schedules end the rest. The module cannot close a connection. Stated
   in the `docs/DECISIONS.md` entry as accepted limits and filed as a spec note, because exempting
   the exits is the operator's call.
5. **Reading is not gated.** A connection that is not entitled still subscribes to what any
   admitted connection reads. Stated in the entry.
6. **A token's `exp` is still not read** (`R-acs-6-TOKENEXPIRY` stands), and a world re-checks an
   account only when a connection opens (lpw-35.6: no joining player is re-checked within a
   connection). So the gate bites mid-session when a re-check armed at connect lands, when the
   owner drops the row, when the player unbinds, or when the character moves to another identity.
7. **The refusal log has no limiter.** A refused call logs one line, as `join_game`'s ownership
   refusal and every reducer's own refusal do today. A client that is no longer entitled and
   keeps sending input logs a line per input until the follow-up of item 3 stops it sending.
8. **`request_data_export` stays open to an account that is not entitled**, as the contract
   asks; its cooldown and its three-tier cap are unchanged.
9. **Stale text in files outside `touches:`**, filed as a note (section 7): `ARCHITECTURE.md:235`,
   `:249`, `:798`; `docs/local-play.md:555`, `:945`, `:953-954`, `:971-973`.

## 5. Tests (tester, opus; three runs on disjoint files)

A skeleton is committed (`ac4d493f`): the three names of section 2 exist,
`require_admitted_under` ignores its profile, and every reducer behaves as on `master`.
lpw-36.1's tests fail on it for the behaviour. lpw-36.2 and lpw-36.3 are "as it does today"
criteria: their tests pass on the skeleton, and each is watched failing once against a wrong
implementation that is never committed, one break at a time:

| Probe | The wrong implementation | Must turn red |
| --- | --- | --- |
| W1a | the ownership check inside `require_rule_admits` | each account-reducer test of lpw-36.2 |
| W1b | the ownership check inside `require_world_owner` | each owner-only test of lpw-36.2 but `sync_content`'s |
| W1c | the ownership check at the head of `unbind_world_account` | the unbind test of lpw-36.2 |
| W1d | the ownership check at the head of `sync_content` | the `sync_content` test of lpw-36.2 |
| W2 | the gate enforcing whatever the profile says | the gate-level tests of lpw-36.3 |
| W3 | `require_admitted` handing the gate a fixed enforcing profile | the shipped-wiring test of lpw-36.3 |

The plan's own implementation is then applied as a probe to prove every new test can pass, and
reverted: the build phase writes the real one.

| Run | Files | What |
| --- | --- | --- |
| A | `privacy_enforcement_tests.rs`, `access_tests.rs` | **Roster**, from the generated bindings: each reducer in exactly one of the four kinds; the five and the gated 37 pinned by name; the existing `Kind` and its `checked, 42` sweep left as they are. **On the dev-enforcing build** (`mod acs6_enforcing_*`): every gated reducer refuses with `ownership required` and writes nothing, for (a) an admitted caller with no token and no row, (b) one that has joined: a `player` row, a `world_account` row that says not entitled and a trusted-issuer token without the claim, (c) the world's owner, not entitled, on a `Password` world; the admission refusal still comes first for an unadmitted caller, for all 42; the shipped `require_admitted` passes a caller entitled by its row alone and one entitled by its token alone; `set_world_access`, called by the owner who is not entitled, answers and writes what it does today. **On every build** (`require_admitted_under` over constructed profiles): under `dev-enforcing`, `world`, `official` and the no-feature profile an admitted, unentitled caller is refused and an unadmitted one gets the admission refusal with no ownership read; an entitled caller passes (by row where the profile names an account service, by token where it names an issuer); under each profile that does not enforce, a caller with no token and no row passes with no read of the token or of `world_account`; `require_rule_admits` passes a caller that an enforcing profile's `entitled` refuses. **On the test build** (`#[cfg(feature = "open_join")]`): the shipped `require_admitted` passes a caller with no token and no row and asks for no `world_account` index. |
| B | `world_binding_tests.rs`, `movement_tests.rs` | Re-point the `passes` fixture helper to the access rule alone (five existing dev-enforcing tests assert through it that the rule admits a caller who is deliberately not entitled). On the dev-enforcing build: `request_bind_nonce` and `bind_world_account` refuse an unentitled caller with no write, and run for an entitled one; `unbind_world_account` erases the row of a caller that is not entitled; the five owner-only reducers of `world_binding.rs` and `set_host_identity`, called by the owner who is not entitled, each answer and write exactly what they do today; a joined identity whose row says not entitled is refused `enqueue_move`, `set_move` and `clear_queue` with its character and intent untouched, and the same identity with an entitled row is not. |
| C | `accounts_tests.rs`, `privacy_tests.rs`, `content_tests.rs` (widened: it holds the one fixture that runs `sync_content` whole) | On the dev-enforcing build, `sync_content` run by an owner that is not entitled succeeds as it does today. On the dev-enforcing build, for a caller that is not entitled (a dev-issuer token without the claim, so it holds an `account` row; or no token for the guest side): `delete_account`, `cancel_account_deletion`, `start_guest_claim`, `complete_guest_claim` and `request_data_export` each succeed and write what they write today. |

Not written again, because existing tests carry them: `join_game`'s order of refusals on the
dev-enforcing build (`movement_tests::acs6_enforcing`: admission, then ownership, then the
deletion gate; `world_binding_tests::acs6_enforcing_bound` and `acs6_enforcing_unbind`), and
lpw-36.3 for each reducer's own behaviour (the 1587 module tests of the test build call the
reducers with no token and no row).

Not written, with the reason: a sweep of all 37 as an entitled caller (past the gate each reducer
reads and writes tables the minimal world does not register, which aborts the native host; the
gate-level controls and the paired movement and binding controls stand in); a count of the
callers of `require_rule_admits` in the source (a source-text scan; the dev-enforcing sweep
proves the same by execution); a test of the counterparty's confirm executing a swap (it pins an
accepted limit in a file outside `touches:`).

Ledger: each seeded gate's CHECK selects its suffix on the build the criterion is about, with
`2>&1`, and expects the exact `N tests run: N passed` line: lpw-36.1 and lpw-36.2 on the
dev-enforcing build (`--no-default-features --features monster-realm-module/dev_issuers`),
lpw-36.3 on the test build (default features). Two run-authored gates carry the DoD's other
build: `X1`, lpw-36.1's constructed-profile tests on the test build; `X2`, lpw-36.3's
constructed-profile tests on the dev-enforcing build. lpw-36.2 has no gate on the test build: no
identity is "not entitled" on a build that does not enforce, so the criterion has no subject
there, and the exempt reducers' own suites run in `just ci`.

## 6. Docs the change makes false, inside `touches:` (build and finish phases)

- `server-module/src/access.rs`: the module comment (lines 15-19: who makes which check), the
  doc comments of the three functions, the write-isolation paragraph (it now asks
  `crate::accounts` whether the caller is entitled).
- `server-module/src/accounts.rs:120` (`enforces_ownership`: "`join_game` refuses") and the doc
  of `require_entitled`.
- `server-module/src/movement.rs:226-228`: the comment goes with the line.
- `server-module/src/world_binding.rs:23-24`, `:600-603`: "the one client-callable reducer the
  access rule does not gate" stays true; say it makes no ownership check either.
- `server-module/src/lib.rs:4`: "the three account-check procedures" is four (Boy Scout, comment
  accuracy).
- `server-module/src/privacy_enforcement_tests.rs:2601-2609` and the tester's own comments.
- `docs/DECISIONS.md`: "Ownership is enforced unless a dev feature switches it off" (3112-3127
  rewritten: the gate, the roster, the limits of 4.4 to 4.7; 3115 "or hold a binding as below" and
  3152-3157 "refused by `join_game`"); "Every player must own the game on Steam, for now" (3055,
  3065-3066, 3078-3079); "A world that is not open refuses an unadmitted identity at connect and
  in every reducer" (2909-2912: which reducers open with which function, and the owner-only list
  lacks `set_host_identity`; 2959: the count of procedures).

## 7. Follow-ups and notes filed at plan review

Filed with `mr-gates notes add --slice lpw-36`; ids are in the PR body draft.

1. Follow-up: the client treats `ownership required` from `join_game` only as the sign-in
   refusal (4.3, 4.7).
2. Note: lpw-36.1 on the four profiles that hold no attestation key (plan-delta, third line).
3. Note: what an identity that stops being entitled mid-session can and cannot do (4.4 to 4.6).
4. Note: stale text outside `touches:` (4.9).

## 8. Plan review (reviewer and red-team, both read-only), closed

Reviewer: no blocker. Folded in: H1 (the owner-only tests of lpw-36.2 call as the unentitled
owner and assert the exact answer and write; W1 split in four, `sync_content` its own probe);
H2 (the binding reducers on four profiles recorded as a partial deferral in the plan-delta, for
the merger to adjudicate); M1 (an `X` gate for the second build of lpw-36.1 and of lpw-36.3; lpw-36.2 has no subject on a build that does not enforce, section 5); M2 (a
shipped-wiring test of lpw-36.3 and probe W3); M3 and M4 (sections 6 and 4.9 completed); L1 to
L7 (four procedures; "the test build (default features)"; the choice of function is proved by
execution, not by the compiler; the module-name rule per file; `Kind` not split; success paths
in run C; one break per probe). Confirmed right: the roster, the exempt set, the order, the
three-function shape.

Red-team: no critical or high. Folded in: 1 (the gate reads stored state: 2.1 and 4.6); 2 (4.4,
and a spec note for the operator); 5 (4.7 replaces a wrong "as today" claim); 6 (plan-delta
wording); 8 (four procedures); 9 (4.5); W-A (each profile direction on each build: 2.4 and run
A); W-B (the owner, not entitled, in the sweep); W-C (gate-level and paired positive controls;
the full entitled sweep is not written, section 5). Answered without a change: 3 (a claimer that
is not entitled holds the guest's data and cannot play until its account checks in, which is
the rule this slice builds; run C pins that the claim itself runs); 4 (the export's flood bound
is the cooldown and the three-tier cap, unchanged; the account service gives an account that is
not entitled no token); 6's source census (a forbidden test shape); 7 (already the plan-delta's
second line). Held against, per the red-team: no reducer calls the gate after a read or write;
no scheduled reducer, procedure or internal caller passes through `require_admitted`; a build
that does not enforce reads and logs nothing new; the owner cannot write `entitled`.

## 9. Red run (plan phase, closed)

47 tests in seven files, commit `1dd087af` on the skeleton `ac4d493f`; per test in
`monster-realm-lpw-36-red-run.txt`.

- On the skeleton: the dev-enforcing selection runs 68 and fails 18; the test build runs 1601 and
  fails 6. Every failure is an lpw-36.1 test, and each fails on the behaviour: the gate answered
  `Ok(())`, or the reducer's own later refusal, where `Err("ownership required")` is due. Every
  test that existed before passes on both builds.
- The plan's implementation applied as a probe and reverted: 68 of 68 and 1601 of 1601.
- The tests that pass on the skeleton, each watched red once under a wrong implementation (plan
  section 5, plus four the red-team named): W1a, W1b, W1c, W1d, W2, W3; W-A (the profile argument
  ignored), W-B (the owner exempt), W-C (an enforcing profile refuses everyone), W5 (ownership
  before admission). W4 (one gated reducer, `care`, opening with the access rule alone) fails
  every ownership sweep by that reducer's name. The roster test fails when a reducer is added to
  the generated bindings.
- Counts the ledger expects: `_lpw36_1` 27 on the dev-enforcing build and 8 on the test build;
  `_lpw36_2` 15 on the dev-enforcing build; `_lpw36_3` 5 on the test build and 3 on the
  dev-enforcing build.
