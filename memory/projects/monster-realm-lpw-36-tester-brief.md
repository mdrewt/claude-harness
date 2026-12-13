# lpw-36 tester brief — a caller who is not entitled is refused by every reducer

You write the gating tests (TDD red phase). You do NOT implement. You have no shell: the
orchestrator compiles and runs. Work ONLY in the worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-36`
(never the main checkout `projects/monster-realm/`). Edit only the test files your run names,
never a non-test file. Two other testers are editing other test files of this worktree at the
same time: do not open theirs for writing.

Read first:
- the spec `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`
  lines 1240-1255 (lpw-36.1 to lpw-36.3);
- the plan `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-lpw-36-plan.md`,
  sections 1, 2 and 5: section 2 is the contract and wins over this summary;
- `/home/mdrewt/projects/ai-apps/claude-harness/standards/testing-tdd.md`.

A skeleton is committed: the three names below exist and compile, `require_admitted_under`
ignores its profile, and every reducer behaves as on `master`. Your tests must fail on the
skeleton for the behaviour, never for a missing name.

## Contracts

`server-module/src/access.rs` (test module `access_tests` is its child, so `use super::*;` reaches
the private name):

```rust
/// The gate of a client-callable reducer: the access rule, then ownership under this build's
/// profile. == require_admitted_under(ctx, &crate::accounts::BUILD_PROFILE, reducer)
pub(crate) fn require_admitted(ctx: &ReducerContext, reducer: &str) -> Result<(), String>;

/// The gate under `profile`. Private.
fn require_admitted_under(
    ctx: &ReducerContext,
    profile: &crate::accounts::BuildProfile,
    reducer: &str,
) -> Result<(), String>;

/// The access rule alone.
pub(crate) fn require_rule_admits(ctx: &ReducerContext, reducer: &str) -> Result<(), String>;
```

Existing and unchanged: `crate::access::REJECT_NOT_ADMITTED` (`"not admitted"`),
`crate::access::REJECT_NOT_WORLD_OWNER`, `crate::accounts::ERR_OWNERSHIP_REQUIRED`
(`"ownership required"`), `crate::accounts::{entitled, require_entitled, build_profile,
BuildFeatures, BuildProfile, BUILD_PROFILE, DEV_LOGIN_ISSUERS, PRODUCTION_LOGIN_ISSUERS}`,
`crate::account_checks::WorldAccount { handle (primary key), identity (unique), entitled,
checked_at_ms, is_host }`.

Behaviour (plan 2.1 to 2.3):

1. `require_admitted_under(ctx, profile, reducer)`: an identity the access rule does not admit
   gets `Err("not admitted")` and nothing of ownership is read (no token, no `world_account` row
   beyond what the rule reads under `Allowlist`). Otherwise the answer is
   `accounts::require_entitled(ctx, profile, reducer)`'s, under the profile it was given and no
   other: `Ok(())` on a profile that does not enforce, with no read of the token or of any row;
   on an enforcing profile `Ok(())` for an entitled caller, else `Err("ownership required")`. It
   writes nothing. No caller is special: the world's owner is asked like anyone.
2. `require_rule_admits(ctx, reducer)`: step one alone. `Ok(())` for an identity the rule
   admits, whatever it owns, on every build.
3. The 37 gated reducers open with `require_admitted`. The five account reducers
   (`delete_account`, `cancel_account_deletion`, `request_data_export`, `start_guest_claim`,
   `complete_guest_claim`) open with `require_rule_admits`. The eight owner-only reducers
   (`sync_content`, `set_world_access`, `set_world_names`, `set_world_allowlist`,
   `set_host_identity`, `drop_world_binding`, `request_bind_nonce_for`,
   `bind_world_account_for`) and `unbind_world_account` are not touched. `join_game` no longer
   calls `require_entitled` itself; its order of refusals is the same.
4. "Entitled" under an enforcing profile: the connection's token is from one of the profile's
   login issuers, has the audience `"monster-realm"` and an `mr_ent` array naming `"base-game"`;
   or the profile names an account service (`world_check_url.is_some()`: `dev-enforcing` and
   `world` do, `official` and the no-feature profile do not) and the caller's `world_account`
   row says `entitled: true`.

Token payloads the existing tests use (`movement_tests.rs` `mod acs6_enforcing`,
`accounts_tests.rs` `mod acs6_door`): entitling
`{"iss":"<DEV_LOGIN_ISSUERS[0]>","sub":"s","aud":"monster-realm","mr_ent":["base-game"],"iat":1,"exp":2}`;
a trusted issuer without the claim (the same with no `mr_ent`); the host-minted token
`{"iss":"localhost","sub":"host-sub","aud":["spacetimedb"],"iat":1}`; `None` for a connection
with no token. `fx.run_as_conn_at(who, conn, jwt, at, f)` runs over a client connection;
`fx.run_as_at(who, at, f)` has no connection.

## Where a test lives and what it is called

- A test proving lpw-36.N has a name that leads with the behaviour and ends in `_lpw36_N`. The
  acceptance ledger selects on that suffix, so the suffix must be the criterion the test proves.
- `just test` runs the dev-enforcing build only for tests whose path contains `acs6_enforcing`.
  A test that needs the SHIPPED reducers to enforce (it reads `BUILD_PROFILE`) goes in a module
  whose name starts with `acs6_enforcing`, declared
  `#[cfg(all(feature = "dev_issuers", not(feature = "open_join")))]`. A test with that `cfg` in a
  module of any other name never runs in CI.
- A test that needs the shipped reducers NOT to enforce is under `#[cfg(feature = "open_join")]`.
- A test under neither `cfg` must pass on both builds: it takes its profile as an argument and
  never assumes what `BUILD_PROFILE` is.
- Every helper and import used only by a `cfg`-gated module goes inside that module. `just lint`
  runs clippy with `--all-targets --all-features -D warnings` and each build is compiled
  separately, so a helper left outside is dead code on the other build and fails the gate. An
  `assert!` on a bare `const` is also an error there: bind it through `std::hint::black_box`.

## Doctrine

- Behaviour tests in the language's runner. Never read a hand-written source file as text,
  never assert on prose, never count callers in source. The reducer roster comes from the
  generated bindings' file names, as `privacy_enforcement_tests::admission_roster` already
  takes it.
- A fixture registers exactly the tables the path under test touches. On this host a READ
  through an index no fixture registered hands out no row; a WRITE or DELETE through one, and a
  SCAN of a table that is not registered scannable, abort the test. So a refusal test over a
  world that registers nothing writable proves "writes nothing" by not aborting, and you still
  assert the rows and `fx.writes_to(..)` where the tables are registered.
- An existing test is never weakened: no assertion deleted or loosened, no test renamed away,
  `Kind` in `admission_roster` not split, its `checked, 42` sweep unchanged. You may make an
  existing helper `pub(super)` to reuse it.
- Every refusal test asserts the exact error text and that nothing was written. Every
  "runs as today" test first asserts its caller is in fact not entitled on this build
  (`!crate::accounts::entitled(ctx, &crate::accounts::BUILD_PROFILE)`), then the exact `Ok` or
  refusal and the rows written. A test that would pass whatever the caller owns proves nothing.
- Give each refusal a paired control where one fits: the same fixture with the one fact changed
  (an entitled row, an entitling token) is not refused.
- Scanners that read test files: `scripts/check-secrets.mjs` flags
  `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` on any line, a `let` binding included;
  the comment scan flags a criterion id in a comment (ids belong only at the end of a test name)
  and words that tell history ("no longer", "the old", "used to", "previously", "now" as a
  contrast with before). Comments say what the test proves, in the present tense.
- A `kills:` line on a test names the wrong implementations it kills, as the neighbouring tests
  do.

## What to report, apart from the tests

1. Per file: each test you added (full module path and name), the criterion, the build it runs
   on, and whether you expect it RED or GREEN on the skeleton. lpw-36.1's tests are red on the
   skeleton. lpw-36.2's and lpw-36.3's are green on it: the orchestrator watches each fail once
   against a wrong implementation (plan section 5, probes W1a to W1d, W2, W3), so say which
   probe each one is for.
2. Every existing line you changed, and why.
3. Findings: each DEFECT you found in the code or the plan (a behaviour that contradicts the
   spec or the contract), and each QUESTION (a place where the contract let you choose and what
   you chose). Do not fold a finding into a test silently.

---

## Run A — `privacy_enforcement_tests.rs` and `access_tests.rs`

`server-module/src/privacy_enforcement_tests.rs`. The existing `mod admission_roster`
(lines 2612-3185) holds the probe table: one row per generated reducer, calling the shipped fn
with well-typed dummies, and `generated_reducers()` reading the bindings' file names. Reuse both.

- **The ownership roster** (no `cfg`, lpw-36.1): from `generated_reducers()` and the probe table,
  every reducer is in exactly one of four kinds; the account's-own five and the owner-only eight
  are pinned by name, the ungated one is `unbind_world_account`, and the gated set is the rest,
  37. A reducer added to the bindings later lands in the gated set unless a pin names it.
- **`mod acs6_enforcing_…`** (the dev-enforcing build; the shipped reducers), lpw-36.1:
  - every gated reducer, called by a caller the rule admits and that is not entitled, answers
    `Err("ownership required")`, in roster order, reported per reducer by name; the registered
    tables are as they were and took no write; the host's index-request log holds nothing beyond
    the entry point's own names, the admission check's and `world_account_identity_idx_btree`.
    Three callers, each its own test or leg: (a) no token and no row, and the host-minted token;
    (b) one that has joined: a `player` row, a `world_account` row that says
    `entitled: false`, and a trusted-issuer token without the claim; (c) the world's owner, not
    entitled, on a `Password` world (it holds no admission row and needs none).
  - the existing admission sweep run on this build: every player reducer still answers
    `Err("not admitted")` first to an unadmitted caller on a `Password` world, with no index
    asked for beyond the admission check's (so no ownership read happens before it).
  - the shipped `require_admitted` answers `Ok(())` for a caller entitled by its row alone
    (no token) and for one entitled by its token alone (no row), and the refusal for the same
    callers with the row saying `entitled: false` and the token lacking the claim.
- The comment block above `mod admission_roster` describes who makes which check; bring it in
  line with what your tests prove.

`server-module/src/access_tests.rs` (child of `access`).

- **No `cfg`, constructed profiles through `require_admitted_under`**:
  - lpw-36.1: under each enforcing profile (`dev_issuers` alone → `dev-enforcing`; `world`;
    `official`; no feature → `default`) a caller the rule admits and that is not entitled is
    refused with `Err("ownership required")` and nothing is written; an unadmitted caller on a
    `Password` world gets `Err("not admitted")` and `world_account` hands out no row
    (`fx.rows_read("world_account") == 0` with the table registered and holding the caller's
    row); an entitled caller passes: by its row under `dev-enforcing` and `world`, by its token
    under `dev-enforcing` and `official` (use the profile's own `login_issuers` for the token);
    a row that says entitled does NOT pass under `official` or the no-feature profile, which
    name no account service; the world's owner, not entitled, is refused like anyone.
  - lpw-36.3: under each profile that does not enforce (`open_join`, `dev_reducers`,
    `load_test_zones`) a caller with no token and no row passes, one whose payload is not JSON
    at all passes (reading it would panic), and `world_account` hands out no row even when it
    holds the caller's row saying `entitled: false`.
  - lpw-36.2: `require_rule_admits` answers `Ok(())` for a caller that
    `entitled(ctx, &dev_enforcing_profile)` refuses, and `Err("not admitted")` for an unadmitted
    one.
- **`#[cfg(feature = "open_join")]`**, lpw-36.3, the shipped wiring: the shipped
  `require_admitted` passes a caller with no token and no row over a client connection, and one
  with an unreadable payload, and asks the host for no `world_account` index
  (`fx.requested_indexes()`).
- **`mod acs6_enforcing_…`**, lpw-36.2: `set_world_access`, called by the world's owner who is
  not entitled (assert that first), answers `Ok(())` and stores the rule, as it does today.
- The existing helper `passes` (line 211) calls `require_admitted(ctx, "join_game")` to ask
  "does the rule admit". On the test build that is the same answer. Leave it, or re-point it to
  `require_rule_admits`; if you re-point it, no assertion changes.

## Run B — `world_binding_tests.rs` and `movement_tests.rs`

`server-module/src/world_binding_tests.rs` (child of `world_binding`).

- **Re-point `passes`** (lines 740-744) to `crate::access::require_rule_admits`. Five existing
  tests of `mod acs6_enforcing_bound` assert through it that the rule admits a caller who is
  deliberately not entitled; with the gate built they fail at that fixture line
  (`left: Err("ownership required")`), which the orchestrator measured. This is the one existing
  line that changes; no assertion changes.
- **`mod acs6_enforcing_…`**, lpw-36.1: `request_bind_nonce` and `bind_world_account`, called by
  a caller the rule admits and that is not entitled, answer `Err("ownership required")` with no
  nonce and no binding written, under `Open`, `Password` and `Allowlist`; the same caller with an
  entitled `world_account` row gets a nonce (`Ok(())`), and its bind answers the binding path's
  own result, not the ownership error.
- **`mod acs6_enforcing_…`**, lpw-36.2, each for a caller that is not entitled (assert that
  first) and with the exact answer and rows:
  - `unbind_world_account` erases the caller's `world_account` row that says
    `entitled: false`, as it does today;
  - the world's owner, not entitled, calls `set_world_names`, `set_world_allowlist`,
    `drop_world_binding`, `request_bind_nonce_for`, `bind_world_account_for` and
    `set_host_identity` (`crate::account_checks::set_host_identity`): each answers exactly what
    it answers today and writes what it writes today. Prefer a success path where the fixture
    allows it; where the cheapest exact outcome is a refusal that comes after the owner check
    (for example `REJECT_NO_BINDING`, `REJECT_NO_HOST_ACCOUNT`), assert that exact refusal.

`server-module/src/movement_tests.rs`. The existing `mod acs6_enforcing` (line 4574) holds the
join fixture (`sr11_world`) and the token helpers.

- **`mod acs6_enforcing_…`**, lpw-36.1: an identity that has joined (its `player`, `character`
  and `move_intent` rows exist) and whose `world_account` row says `entitled: false` is refused
  `enqueue_move`, `set_move` and `clear_queue` with `Err("ownership required")`; its character,
  its intent and its queue are byte-for-byte as they were and no table took a write. The paired
  control: the same identity with the row saying `entitled: true` is not refused (each reducer
  answers what it answers for a joined player).
- Leave the existing `acs6_enforcing` tests as they are: they keep proving `join_game`'s order.

## Run C — `accounts_tests.rs`, `privacy_tests.rs` and `content_tests.rs`

All lpw-36.2, all in `mod acs6_enforcing_…` modules (the dev-enforcing build), each for a caller
that is not entitled (assert that first), each asserting the reducer's success and what it wrote:

`server-module/src/accounts_tests.rs` (`mod acct_nh`, from line 5208, holds the native-host
fixtures of the account reducers; put the new module where it can reach them):
- `delete_account` by an account holder whose dev-issuer token lacks the claim: the account
  turns `PendingDeletion` and the deletion reaper is armed;
- `cancel_account_deletion` by the same: back to `Active`;
- `start_guest_claim` by a guest with no token that holds a `player` row: the claim row is
  written and its reaper armed;
- `complete_guest_claim` by an account holder whose token lacks the claim, over a guest's valid
  claim: the claim completes as it does today (reuse the fixture of an existing
  completed-claim test).

`server-module/src/privacy_tests.rs`: `request_data_export` by a subject that is not entitled:
the bundle is written as it is today (reuse the fixture of an existing full-export test, for
example around lines 8644 or 9531).

`server-module/src/content_tests.rs` (the module at line 1872 registers every table `init` and
`sync_content` touch): `crate::sync_content` run by the world's owner, with no token and no
`world_account` row, answers `Ok(())` as it does today (reuse an existing shipped-`sync_content`
test, for example around line 2338). Put the test in a `mod acs6_enforcing_…` child of the
module that owns the fixture.
