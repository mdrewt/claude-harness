# lpw-23 plan — a world checks a player's account itself

Spec: `specs/monster-realm-v2/M-local-play.spec.md` § lpw-23 (lines 832-863). Design SSOT: the game's
`docs/refactors/account-checks.md` §5.1, §5.3, §5.6. Account-service contract as built (acs-14):
`docs/account-service.md` "World checks" and "Handles". Test host for procedures (lpw-41):
`server-module/src/native_host_tests.rs` (`Fixture::run_procedure`, `HttpQueue`, `HttpAnswer`).
Worktree: `projects/monster-realm/.claude/worktrees/lpw-23`, branch `slice/lpw-23`, base `c8651a08`.

## 1. What is built

A new module `server-module/src/account_checks.rs`. It alone declares and writes three private
tables, declares one view and three procedures:

```rust
#[spacetimedb::table(accessor = world_account)]
pub struct WorldAccount {
    #[primary_key] pub handle: String,
    #[unique]      pub identity: Identity,
    pub entitled: bool,
    pub checked_at_ms: i64,
    pub is_host: bool,          // always false here; lpw-43's set_host_identity writes it
}
#[spacetimedb::table(accessor = world_check_budget)]
pub struct WorldCheckBudget { #[primary_key] pub id: u32 /* always 0 */, pub minute_start_ms: i64, pub redeems: u32 }
#[spacetimedb::table(accessor = recheck_schedule, scheduled(recheck_account))]
pub struct RecheckSchedule {
    #[primary_key] #[auto_inc] pub scheduled_id: u64,
    pub scheduled_at: ScheduleAt,
    #[unique] pub identity: Identity,
}
#[spacetimedb::view(accessor = my_world_account, public)]
fn my_world_account(ctx: &ViewContext) -> Option<WorldAccount>   // the sender's own row

#[spacetimedb::procedure] pub fn check_account(ctx: &mut ProcedureContext, ticket: String) -> Result<bool, String>
#[spacetimedb::procedure] pub fn check_account_for(ctx: &mut ProcedureContext, who: Identity, ticket: String) -> Result<bool, String>
#[spacetimedb::procedure] pub fn recheck_account(ctx: &mut ProcedureContext, row: RecheckSchedule) -> Result<(), String>
```

`Ok(true)` / `Ok(false)` is the stored outcome (entitled or not); `Err(reason)` is a refusal, with
`reason` one of the module's constants. Each procedure is a one-line wrapper over a
profile-parameterised function (the pattern of `accounts::require_entitled(ctx, profile, ..)`), so a
test can run it as another build:

```rust
pub(crate) fn check_account_under(ctx: &mut ProcedureContext, profile: &BuildProfile, ticket: &str) -> Result<bool, String>
pub(crate) fn check_account_for_under(ctx: &mut ProcedureContext, profile: &BuildProfile, who: Identity, ticket: &str) -> Result<bool, String>
pub(crate) fn recheck_account_under(ctx: &mut ProcedureContext, profile: &BuildProfile, row: RecheckSchedule) -> Result<(), String>
```

### 1.1 The build profile names the account service

`accounts::BuildProfile` gains `pub(crate) world_check_url: Option<&'static str>`: the full URL of
`POST /world/check` a world of this build asks, or `None`.

| profile | `world_check_url` |
| --- | --- |
| `official`, `conflict`, `default` | `None` |
| `world` | `Some("https://auth.monster-realm.invalid/world/check")` (the production placeholder, fail closed like `PRODUCTION_LOGIN_ISSUERS`) |
| `test`, `dev-enforcing` | `Some("https://auth.monster-realm.spookyowltech.com/world/check")` (hosted-dev; the host refuses a loopback address, so `local-dev` cannot be asked) |

The `mr_build_profile` wasm section is unchanged (`just release-module` reads it with an exact line
list; the justfile is outside this slice).

### 1.2 Constants (`account_checks.rs`)

```rust
pub(crate) const TICKET_LEN: usize = 43;
pub(crate) const FIRST_CONTACT_BUDGET: u32 = 30;        // ticket redeems sent per minute
pub(crate) const BUDGET_WINDOW_MS: i64 = 60_000;
pub(crate) const CHECK_TIMEOUT_MS: i64 = 3_000;
pub(crate) const RECHECK_MIN_AGE_MS: i64 = 10 * 60 * 1000;
pub(crate) const HANDLE_MAX_BYTES: usize = 1024;        // the service's own bound on a handle

pub(crate) const REJECT_BUILD_CHECKS_NOTHING: &str = "this server checks no account";
pub(crate) const REJECT_TICKET_MALFORMED: &str = "a ticket is 43 base64url characters";
pub(crate) const REJECT_CHECK_BUDGET: &str = "too many account checks this minute; try again shortly";
pub(crate) const REJECT_WORLD_UNNAMED: &str = "this world has no name to check an account under";
pub(crate) const REJECT_TICKET_REFUSED: &str = "the account service refused the ticket";
pub(crate) const REJECT_CHECK_UNANSWERED: &str = "the account service gave no answer";
pub(crate) const REJECT_HANDLE_HELD: &str = "this account already plays here under another identity";
pub(crate) const REJECT_IDENTITY_HOLDS_ANOTHER: &str = "this identity already holds another account here";
pub(crate) const REJECT_NOT_DATABASE: &str = "only the database runs this check";
```

Reused: `access::REJECT_NOT_ADMITTED`, `access::REJECT_NOT_WORLD_OWNER`, the deletion gate's errors
(`guards::require_not_deleting`, `guards::require_subject_not_deleting`),
`world_binding::REJECT_TOO_MANY_ALLOWLIST_ACCOUNTS`.

### 1.3 `check_account` and `check_account_for` (first contact)

Steps, in order. Nothing is sent before step 5, and a refusal before it writes nothing.

1. `profile.world_check_url` is `None` -> `Err(REJECT_BUILD_CHECKS_NOTHING)`. The first statement.
2. `ticket` is not exactly 43 characters of `A-Z a-z 0-9 - _` -> `Err(REJECT_TICKET_MALFORMED)`.
3. Transaction A (`ctx.try_with_tx`), which commits only when every check passes:
   - `check_account`: the caller is admitted (`access::is_admitted`), else `REJECT_NOT_ADMITTED`;
     the caller is not pending deletion, else `guards::REJECT_DELETION_GATED`.
   - `check_account_for`: the caller is the world's owner (`access::is_world_owner`), else
     `REJECT_NOT_WORLD_OWNER`; `who` is not pending deletion, else `guards::REJECT_DELETION_GATED`.
     `who` need not be admitted.
   - The world has at least one `world_name` row, else `REJECT_WORLD_UNNAMED`.
   - The budget: `world_check_budget` row 0 counts the redeems sent in the minute
     `[minute_start_ms, minute_start_ms + 60_000)`, with `minute_start_ms = now - now.rem_euclid(60_000)`.
     `check_account` with a row for the current minute holding `redeems >= 30` ->
     `REJECT_CHECK_BUDGET`. Otherwise the row becomes `redeems + 1` (or `1` for a new minute, or
     is inserted). The owner's relay counts in the same row and is never refused by it: in an
     `Open` world free identities can spend the 30 (account-checks.md §5.1 accepts that newcomers
     wait), and the relay is how the host still checks in anyone it chooses, its own player
     included. The charge is the last step, so a refusal above spends none of it.
4. The request body: `{"ticket": <ticket>, "names": [<every world_name>], "world": <the database
   identity as 64 lower-case hex digits>}`. Every name is presented, `ip:` names included (lpw-43
   narrows that).
5. `POST <world_check_url>`, `Content-Type: application/json`, `http::Timeout` of 3 s.
6. The answer:
   - status `403` -> `Err(REJECT_TICKET_REFUSED)`;
   - a transport error (a timeout is one), any other status but `200`, a body that is not one
     JSON object with string `handle` and `name` and boolean `entitled` (a derived reader behind
     an is-it-an-object check, so an array, a wrong type and a repeated member are all refused),
     or a `handle` that is not 1 to `HANDLE_MAX_BYTES` visible ASCII characters ->
     `Err(REJECT_CHECK_UNANSWERED)`. Other members (`address`) are not read.
   No `world_account` row changes in either case. The budget charge of step 3 stays.
7. Transaction B re-reads every row it decides on, and refuses with no write when any fails:
   - the gates of step 3 again (admission or ownership, deletion), read now;
   - the answered `name` is a `world_name` row now, else `REJECT_TICKET_REFUSED`;
   - another identity holds the answered handle -> `REJECT_HANDLE_HELD` (lpw-42 turns this into
     the character move);
   - the subject holds a row under another handle -> `REJECT_IDENTITY_HOLDS_ANOTHER` (the player
     unbinds first; a newer-key spelling of the same account arrives through the re-check, 1.4);
   - when the subject is the world's owner and the rule in force is `Allowlist`, the handle is
     added to the host's list (`world_binding::add_to_allowlist`; a full list that lacks it
     refuses with `REJECT_TOO_MANY_ALLOWLIST_ACCOUNTS`). This is `bind_identity`'s owner rule,
     carried over to handles.
   Then it writes the subject's row: inserted as `{handle, identity, entitled, checked_at_ms:
   the transaction's time, is_host: false}`, or, when the subject already holds that handle,
   updated in `entitled` and `checked_at_ms` only. A negative answer is stored too.
8. Returns `Ok(entitled)`.

A transaction body returns its refusal as a static reason and logs nothing (it may run twice);
the procedure logs each refusal once, outside any transaction, with
`guards::log_reject(<procedure>, sender, reason)`. No log line, table or return value holds the
ticket, and no log line or return value holds the handle. Both request bodies are built with
`serde_json`, never by formatting text.

### 1.4 `recheck_account` (each later connection)

`lib.rs::on_connect` calls `account_checks::arm_recheck_at_connect(ctx, &BUILD_PROFILE)` right after
`open_player_session(ctx)`, before the JWT early return. Infallible. It inserts one
`recheck_schedule` row `{scheduled_at: ScheduleAt::Time(ctx.timestamp), identity: sender}` when all
hold: the profile names a service; the sender holds a `world_account` row; `now - checked_at_ms >=
RECHECK_MIN_AGE_MS`; the sender holds no `recheck_schedule` row. The host spends a one-shot row
after its one run, whatever the run did (measured, account-checks.md P8), so the procedure never
writes `recheck_schedule` and a failed run is not run again until the next connection arms one.

`recheck_account_under(ctx, profile, row)`:

1. `profile.world_check_url` is `None` -> `Err(REJECT_BUILD_CHECKS_NOTHING)`. The first statement.
2. `ctx.sender() != ctx.database_identity()` -> `Err(REJECT_NOT_DATABASE)`. No request.
3. Transaction A reads `row.identity`'s `world_account` row and keeps its handle and
   `checked_at_ms`. None -> `Ok(())`, no request.
4. `POST <world_check_url>` with `{"handle": <stored handle>, "world": <database identity hex>}`,
   3 s timeout. No budget is charged.
5. A transport error, a status other than `200`, or a body that does not parse (one JSON object,
   boolean `entitled`, optional string `handle` under the same bound) -> `Err(REJECT_CHECK_UNANSWERED)`,
   nothing written.
6. Transaction B re-reads the identity's row. Gone, or its handle or its `checked_at_ms` is no
   longer what transaction A read (an unbind, a newer check or another re-check landed during the
   wait) -> `Ok(())`, nothing written: an older answer never overwrites a newer one. Otherwise:
   - no `handle` in the answer (the service does not know the handle): the row's `entitled`
     becomes `false` whatever the answer's `entitled` says, `checked_at_ms` now, handle kept;
   - the same handle: `entitled` and `checked_at_ms` updated;
   - another handle (the service's newer key) that no other identity holds: the row is replaced
     by one under the new handle (delete by old primary key, insert), `entitled` and
     `checked_at_ms` updated, `is_host` kept; and when the old handle is on `world_allowlist`, that
     entry is deleted and the new handle is inserted unless the list already holds it, in the same
     transaction (`world_binding::replace_on_allowlist`);
   - another handle that another identity holds: `entitled` and `checked_at_ms` are stored on the
     row under the handle it has, and the list is not written (the account's current standing
     still lands, and the row stops being asked about at every connection; lpw-42's move settles
     which identity keeps the account).
   Every arm answers `Ok(())`.

The connection is admitted and entitled by the stored row the whole time.

### 1.5 What reads `world_account` instead of `world_binding`

`account_checks.rs` exports the reads and the erasure:

```rust
pub(crate) fn account_of(ctx: &ReducerContext, identity: Identity) -> Option<WorldAccount>
pub(crate) fn account_entitled(ctx: &ReducerContext, profile: &BuildProfile, identity: Identity) -> bool
    // false without reading when the profile names no service; the one read that takes a profile
pub(crate) fn admitted_handles(ctx: &ReducerContext, admits: impl Fn(Identity) -> bool) -> Vec<String>
    // every world_account handle whose identity `admits` accepts, ascending byte order
pub(crate) fn erase_world_account(ctx: &ReducerContext, identity: Identity) -> bool
    // deletes the identity's world_account row and its armed recheck_schedule row; true when a
    // world_account row went
```

- `accounts::entitled(ctx, profile)`: `!enforces || token_entitles || account_entitled(ctx,
  profile, sender)`. An attestation binding entitles nobody.
- `access::is_admitted`, `Allowlist` arm: owner, or `match account_of(identity) { Some(a) =>
  on_allowlist(&a.handle), None => holds_admission(identity) }`.
- `access::set_world_access`, change to `Allowlist`: the seed is `admitted_handles(ctx, |i|
  is_admitted(ctx, i))`.
- `world_binding::set_world_allowlist`: entries are handles (1 to `HANDLE_MAX_BYTES` visible
  ASCII; at most 256); under `Allowlist` the owner identity's own handle (`account_of(sender)`) is
  kept whether or not the call names it. `REJECT_ALLOWLIST_ACCOUNT`'s text names the handle bound.
- `world_binding::bind_identity` no longer adds anything to `world_allowlist` (the list holds
  handles).
- `world_binding::delist_account_of(ctx, identity)`: takes the identity's `world_account` handle
  off the list (one handle is one identity, so there is no "another binding carries it" case).
- `world_binding::unbind_world_account` and `drop_world_binding`: refuse first with
  `REJECT_BUILD_BINDS_NOTHING` only on a build that neither binds nor checks (`official`,
  `conflict`, `default`). They erase, for the caller (unbind) or the named identity (drop): the
  `world_account` row with its armed re-check (`erase_world_account`), and the `world_binding`
  and nonce rows as now. The admission row is withdrawn exactly when a `world_account` row went:
  while an identity holds one, `Allowlist` governs it by its handle alone, so erasing the row
  must not leave a stale admission row to let it back in. Erasing an attestation binding
  withdraws nothing (it no longer governs admission). Neither row -> unbind answers `Ok(())` with
  no write, drop `REJECT_NO_BINDING`. The deletion gate stays where it is (after the
  nothing-to-erase return in unbind).
- The deletion cascade (`accounts::account_deletion_reaper`): `delist_account_of`, then
  `erase_world_binding`, then `erase_world_account`. The guest claim erases the retired guest's
  `world_account` row beside its binding (spec note n1).
- `privacy.rs`: `world_account` is exported (`rows_world_account`, the owner's row alone).
- Dead after this and removed: `world_binding::{trusted_binding, bound_entitled, bound_accounts,
  counts_under}` (functions on lpw-33's list; the spec keeps lpw-15's tables, views and reducers,
  and clippy refuses dead code). The PR names them so lpw-33's list shrinks.

`schema::DATA_LIFECYCLE_MANIFEST`: `world_account` Erase, exportable; `recheck_schedule` Erase,
not exportable (it names an identity for the moments before its run); `world_check_budget`
NotOwned.

### 1.6 The definition check and the census (lpw-23.9)

`scripts/verify-release-reducers.mjs`, `findDefinitionViolations`:
- `export const ALLOWED_PROCEDURES = ['check_account', 'check_account_for', 'recheck_account']`.
  Any other `source_name` in a `Procedures` section -> one line `procedure \`<name>\``.
- `export const ALLOWED_SCHEDULES`: an object `table_name -> function_name` holding the module's
  14 schedules today plus `recheck_schedule -> recheck_account`. A `Schedules` entry whose table
  is not a key, or whose function is not that key's value -> `schedule \`<table>\` to \`<fn>\``.
- Both apply inside submodules with the existing prefix. HTTP handlers, routes and row filters
  are refused as now. A missing allowed procedure or schedule is not a violation.

The census engine (`mod census` in `privacy_enforcement_tests.rs`, the implementation half):
- a fn carrying a `procedure` attribute is accepted only in the module `account_checks`; anywhere
  else `CensusError::UnsupportedShape { what: "procedure attribute on <name> outside
  account_checks" }`;
- each accepted procedure gets `Verdict::Procedure { writes }`: every table of the `classified`
  set passed to the census that the procedure's body reaches, closures (`with_tx` bodies) and
  crate helpers included, by the same walk a reducer gets;
- the gating tests (tester's half) run the census over the real crate with every manifest table
  as the classified set and pin, exactly: the procedures are the three; `check_account` and
  `check_account_for` write `{world_account, world_check_budget, world_allowlist}`;
  `recheck_account` writes `{world_account, world_allowlist}`.

### 1.7 The wire, the bindings and the evals

- `game_core::PROTOCOL_VERSION` 5 -> 6; `just gen`; `wireContract.json` gains entry 6.
- The wire contract refuses bindings that declare a procedure (`client/src/net/wireContract.ts`,
  `readWireEntry`), and lpw-25's build note leaves the rule to "the slice that adds one". Needs
  `mr-touches widen` for `client/src/net/wireContract.ts` and `client/src/net/wireContract.test.ts`.
  Rule: `clientToServer.procedures: { <wire name>: { args: Member[], returns: string } }`, written
  only by entries whose bindings declare one (entries 4 and 5 keep their text). An entry is kept
  while every procedure it records still exists with the same arguments in order and the same
  return type; a new procedure breaks nothing. Named types reached only from a procedure's
  arguments or return go to `clientToServer.types`.
- `evals/client-surface-privacy.eval.mjs`: `my_world_account` joins the allowlist baseline; a
  procedure surface section pins the generated `*_procedure.ts` roster and arguments to an inline
  baseline (`check_account(ticket)`, `check_account_for(who, ticket)`), with self-teeth beside the
  reducer ones.
- `evals/baselines/table-schemas.json` regenerated (`--write`);
  `evals/baselines/client-visible-tables.json` gains `my_world_account`;
  `evals/account-e2e.eval.mjs`'s copy of the lifecycle manifest gains the three tables.
- `server-module/src/native_host_tests.rs`: the three table describers and the view describer
  join the registries; `VIEW_MY_WORLD_ACCOUNT`; `Fixture::procedure_commits()` counts a run's
  committed transactions, so a test can show that a re-check's two writes share one.

### 1.8 Docs (close)

`docs/DECISIONS.md`: the private-world account entries and "Observability: the module never times
itself or calls out" rewritten to the built state; "The crate's `unstable` feature is on; the
generated definition is checked instead" amended (the module now uses procedures and the HTTP
client). `docs/account-service.md`, `docs/local-play.md`, `ARCHITECTURE.md`: current behaviour.
None of st-16's entries ("Bounded client prediction" to "Integer pixel scaling") is touched.

## 2. Per-criterion tests (the tester owns them; names end `_lpw23_<n>`)

All native-host tests in `server-module/src/account_checks_tests.rs` unless a file is named.

- **23.1** accepted ticket, unknown identity: one request (POST, the profile's URL, 3 s timeout,
  body `{ticket, names, world}` with every world name and the database identity hex); the row
  stored with the answered handle, the entitlement and the transaction's time; `Ok(true)`; the
  negative answer stores `entitled: false` and returns `Ok(false)`; one `world_account` write.
- **23.2** each malformed ticket shape (42, 44, a `+`, a `/`, `=`, a space, non-ASCII, empty) is
  refused with no request and no write; the 31st redeem in one minute is refused with no request
  while the 30th is sent (the literal 30 and 60 000 ms); a new minute sends again; a refusal
  before the charge spends no budget; `check_account_for` shares the budget.
- **23.3** `403`, `500`, `429`, a transport error, a body that is not JSON, an array, a missing
  member, a wrong type, an over-long handle, an over-long body: refused with the right constant,
  `world_account` unwritten (for an unknown identity and for one already holding a row); the
  request carries the 3 s timeout (the literal).
- **23.4** rows changed during the wait (`HttpAnswer::while_waiting`): another identity takes the
  handle; the caller loses admission; the owner changes (relay); the answered name is removed;
  the re-check's row is unbound or replaced. Each decides from the row as it is.
- **23.5** connect arms one row when the row is 10 minutes old or more (the literal) and none is
  armed; not at 9 min 59 s; not twice; not for an identity with no row; not on a build that names
  no service; `join_game` admits by the stored status with the re-check armed and unanswered; the
  run stores the answer (both ways); a failed run changes nothing and writes no schedule row.
  `lifecycle_tests.rs` holds the `on_connect` ones.
- **23.6** a re-check answer under a newer handle replaces the row and the allowlist entry, and
  the run commits exactly two transactions (the read and the one write); an unlisted old handle
  adds no entry; a new handle already on the list is not inserted twice; a new handle another
  identity holds stores the standing on the old row and writes no list entry.
- **23.7** on an enforcing profile `require_entitled` admits a row that says entitled whatever
  its age, and refuses with `ERR_OWNERSHIP_REQUIRED`: no row, a row that says not entitled, an
  identity holding only an entitled attestation binding, and any row on a profile that names no
  service; `join_game` is driven where the existing acs-6 tests drive it. (`accounts_tests.rs` /
  `world_binding_tests.rs`.)
- **23.8** on a profile that names a service, a non-owner's `check_account_for` answers
  `REJECT_NOT_WORLD_OWNER` and a client's `recheck_account` `REJECT_NOT_DATABASE`, each with no
  request and no write; on `official`, `conflict` and `default` profiles all three refuse with
  `REJECT_BUILD_CHECKS_NOTHING` before anything else (a malformed ticket still answers the build
  refusal), with no request and no read.
- **23.9** `scripts/verify-release-reducers.test.mjs`: an extra procedure, an extra schedule and
  a re-pointed schedule each fail, at the top level and in a submodule; the allowed set passes.
  `privacy_enforcement_tests.rs`: fixture corpora for a procedure outside `account_checks`, and
  for writes reached directly, through a `with_tx` closure and through a helper in another module;
  the real crate's procedure roster and write sets.
- **23.10** deletion cascade, guest claim, export, `unbind_world_account` and the owner's drop:
  the identity's own row (and armed re-check) goes or is exported; a neighbour's row stays and is
  not exported. (`accounts_tests.rs`, `privacy_tests.rs`, `world_binding_tests.rs`.)
- **23.11** `my_world_account` through `Fixture::call_view`: the sender's row alone; none for a
  stranger; none after an unbind.

Existing tests that pin the attestation as the thing that entitles or admits (in
`world_binding_tests.rs`, `access_tests.rs`, `accounts_tests.rs`) are re-pointed to handles or
deleted by the tester, each deletion naming its reason and survivor.

## 3. Order of work

1. Skeleton: `account_checks.rs` declarations with inert bodies (every procedure answers an
   `Err` that is none of the module's constants; reads answer nothing), the profile field,
   manifest entries, the test-host registries. The census engine and the definition check are
   NOT touched yet, so their tests go red on the real defect. Everything compiles.
2. Tester writes the tests; the orchestrator proves each red on the skeleton.
3. Implementation to green, module by module (`ci-fast server-module`).
4. `PROTOCOL_VERSION`, `just gen`, wire contract, evals, the definition check.
5. Lenses (reviewer, simplify, red-team, reducer-security-auditor, desync-guard), then verifier.
6. `just ci`, `mr-gates check`, docs, PR.

## 4. Risks the plan knows

- Until lpw-42, a handle another identity holds is refused (the spec's contract): a browser
  player, whose identity is new at every session, is refused at its second session until the
  owner drops the first identity's row. The spec ships lpw-42 before anything is deployed.
- A handle-key rotation between two first contacts of one account under two identities leaves
  the older row under its old handle; its re-check still stores the account's standing (1.4).
- The owner's drop of an identity during that identity's in-flight check is undone when the
  check lands; the owner drops again.
- Review findings not taken, with reasons: a cap on the total size of the world's names (the
  owner sets them and a real name holds no character JSON escapes); a limiter on refusal log
  lines (the existing reducers have none); the owner withdrawing a bare admission row
  (`set_world_access`'s carry-over predates this slice; filed as a follow-up).
- The `test` build names hosted-dev, so a dev server's `check_account` sends real requests (at
  most 30 a minute).
- The census run over every manifest table may meet a code shape it refuses for a table the
  deletion census never classified; the fallback is to classify the procedure roster's walk only.
