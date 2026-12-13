# lpw-23 tester brief — gating tests for a world's own account checks

You write FAILING tests from the EARS criteria below. You do not implement the feature and you do
not edit non-test code. Worktree (edit files there only, never the main checkout):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-23`
You have no shell: the orchestrator compiles and runs everything and sends errors back. When you
finish, the LAST thing you do is create the empty file `/tmp/lpw-23-tester.done`.

## Spec (source of truth)

`/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md` lines
832-863 (section lpw-23: the Contract bullet, lpw-23.1 to lpw-23.11, the DoD). Read it first.
The build plan with every decided rule: `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-lpw-23-plan.md`
(§1 is the contract you test against; §2 lists the minimum tests per criterion; §4 lists accepted
limits you must NOT write tests against). Design background, only if a rule is unclear:
`docs/refactors/account-checks.md` §5.1-§5.3, §5.6; the account service's side as built:
`docs/account-service.md` lines 161-201.

## What exists now (the skeleton, commit d6901a1e)

- `server-module/src/account_checks.rs`: the three tables, the view, the three procedures, the
  `_under` functions, the reads and every constant, all with their FINAL names and signatures and
  INERT bodies. Read the file: it is 150 lines and it is your compile surface.
- `accounts::BuildProfile.world_check_url` with its final values
  (`accounts::PRODUCTION_WORLD_CHECK_URL`, `accounts::DEV_WORLD_CHECK_URL`).
- `schema::DATA_LIFECYCLE_MANIFEST` holds the three tables; `privacy.rs` holds an inert
  `world_account` exporter.
- The test host (`server-module/src/native_host_tests.rs`): the three tables and the view are
  registered (`VIEW_MY_WORLD_ACCOUNT`), and `Fixture::procedure_commits()` counts committed
  procedure transactions.
- `census::Verdict::Procedure { writes }` is declared in `privacy_enforcement_tests.rs`; the
  engine does not produce it yet.
- NOT built: every behaviour. `accounts::entitled`, `access::is_admitted`, `set_world_access`,
  `set_world_allowlist`, `unbind_world_account`, `drop_world_binding`, the cascade, the claim,
  `on_connect`, the export, the census engine, `findDefinitionViolations` and the wire contract
  all still behave as on master.

## Contracts

Everything in the plan's §1.1 to §1.7 is the contract. The points a test most easily gets wrong:

**Running a procedure.** `Fixture::run_procedure(Caller::Sender(id) | Caller::Database, at, &mut
HttpQueue, |ctx| ...)` hands a real `&mut ProcedureContext` to a closure; call the procedure as a
plain function inside it: `crate::account_checks::check_account(ctx, ticket)`, or
`check_account_under(ctx, &profile, &ticket)` for another build. Profiles come from
`accounts::build_profile(BuildFeatures { .. })`; the test build's own `BUILD_PROFILE` is `test`
(names `DEV_WORLD_CHECK_URL`, does not enforce ownership). `HttpQueue::push(HttpAnswer::status(200,
body) | HttpAnswer::error(text))` stubs answers in order; `.while_waiting(closure)` runs test code
during the wait; `HttpQueue::requests()` gives each `SentRequest { method, url, body, timeout }`.
Read the PROCEDURES banner (`native_host_tests.rs` around line 2235) and the `procedure_tests`
module below it for working examples. Limits you will meet: request headers are not recorded; the
timeout is recorded and never enforced, so "takes more than 3 s" is tested as a stubbed
`HttpAnswer::error` plus the recorded 3 s `timeout`; `ctx.timestamp` and every transaction's time
are the one `at`; `ctx.connection_id()` is `None`; a request with no stubbed answer left fails the
test when the run returns (so "no request is sent" is `http.requests().is_empty()` with an empty
queue); a table must be registered `writable()` / `scannable()` / `unique()` before code under
test writes, scans or relies on its unique key, and a table nobody registered reads as empty and
panics on write. Index names are derived: register with the table accessor and the column
(`world_account` by `handle` and by `identity`; `world_check_budget` by `id`; `recheck_schedule`
by `scheduled_id` (auto-inc) and by `identity`; `world_name` by `name`; `world_allowlist` by
`account_subject`; `config`, `world_access`, `world_admission`, `account` as the existing suites
register them). `world_binding_tests.rs` (helpers `world`, `owned_world`, `rule_row`,
`admission_row`, `deleting_account`, `footprint`, `call`) and `access_tests.rs` show the world
fixtures; reuse their shapes, and build a shared fixture module inside `account_checks_tests.rs`
for the new tables.

**Request shapes** (assert them by parsing `SentRequest.body` with `serde_json`, never by string
equality on the whole body): first contact is `POST` to the profile's URL with
`{"ticket", "names", "world"}`, `names` holding every `world_name` row, `world` the database
identity as 64 lower-case hex digits (`Identity::to_hex()`), timeout exactly 3 s
(`TimeDuration::from_micros(3_000_000)`); the re-check is `POST` to the same URL with exactly
`{"handle", "world"}`.

**Answer shapes** you stub: ticket form `{"handle": "...", "entitled": true|false, "address":
"203.0.113.9", "name": "<one of the world's names>"}`; handle form `{"handle": "...", "entitled":
bool, "address": "..."}` or, for a handle the service does not know, `{"entitled": false,
"address": "..."}`. A realistic handle is `<kid>.<base64url>`, for example
`"k1.AbCdEf0123456789-_"`.

**Refusals** are `Err(<constant>.to_string())` with the constants of `account_checks.rs`, plus
`access::REJECT_NOT_ADMITTED`, `access::REJECT_NOT_WORLD_OWNER`, `guards::REJECT_DELETION_GATED`,
`world_binding::REJECT_TOO_MANY_ALLOWLIST_ACCOUNTS`, `world_binding::REJECT_BUILD_BINDS_NOTHING`,
`world_binding::REJECT_NO_BINDING`, `accounts::ERR_OWNERSHIP_REQUIRED`. Assert the exact constant.
The order of checks is the plan's §1.3 and §1.4; pin the order only where the plan states it
(the build refusal first; a malformed ticket before any read; the budget charged last).

**Numbers the spec states** are written once each as literals in a behaviour test: 43
characters, 30 redeems, one minute (60 000 ms), 3 s, 10 minutes (600 000 ms). Everywhere else use
the constants.

**The carry-over to handles (plan §1.5).** After this slice an attestation binding entitles and
admits nobody; a `world_account` row does. `world_allowlist.account_subject` holds a handle (the
column keeps its name). Withdrawal of the admission row happens exactly when a `world_account`
row is erased by an unbind or a drop, never because an attestation binding went.
`world_binding::{trusted_binding, bound_entitled, bound_accounts, counts_under}` are removed by the
implementation: delete their direct tests (reason: the functions are gone; survivors are your
handle tests of the same rules) and re-point the behaviour tests that reach them through
`is_admitted`, `set_world_access`, `set_world_allowlist`, `unbind_world_account`,
`drop_world_binding`, `delist_account_of`, `entitled` and `require_entitled` to `world_account`
rows. A SECOND ROUND follows the implementation: the orchestrator will send you the list of
existing tests that then fail, with their output, to adjudicate from the spec. In this round,
re-point only the existing tests you can see must change; do not hunt through every file.

**The census (lpw-23.9, Rust half).** `privacy_enforcement_tests.rs`: the `census` module is the
implementation's; the rosters and tests are yours. Engine contract: a fn carrying a `procedure`
attribute is accepted only in the module named `account_checks`; elsewhere `census(..)` returns
`Err(CensusError::UnsupportedShape { module: <that module>, what: "procedure attribute on <name>
outside account_checks" })`. An accepted procedure's verdict is `Verdict::Procedure { writes }`:
every table of the `classified` set you pass that its body reaches, through closures (a `with_tx`
/ `try_with_tx` body) and crate helpers, by the walk a reducer gets. Write: fixture corpora (the
file already builds synthetic sources for the engine; follow those) for a procedure outside
`account_checks`, and for writes reached directly, through a `try_with_tx` closure and through a
helper in another module; and over the real crate (`census::real_sources()`), with EVERY manifest
table name as the classified set, the exact pins of plan §1.6: the procedure names are exactly
`check_account`, `check_account_for`, `recheck_account`; the first two write exactly
`{world_account, world_check_budget, world_allowlist}`, the third exactly `{world_account,
world_allowlist}`. `EXPECTED_MODULES` gains `account_checks` (after `access`, the order of
`lib.rs`). Whatever other roster in that file the new module or the three tables force, update it
from the spec and say which in your report.

**The definition check (lpw-23.9, JS half).** `scripts/verify-release-reducers.test.mjs`, through
`findDefinitionViolations` only (do not import any allow-list constant; write the allowed names
as literals). A `Procedures` entry whose `source_name` is not `check_account`,
`check_account_for` or `recheck_account` yields one violation line that names it; the three pass.
A `Schedules` entry passes only when its `table_name -> function_name` pair is one of the
module's: `guest_claim_reaper_schedule -> guest_claim_reaper`, `account_deletion_reaper_schedule
-> account_deletion_reaper`, `trade_session_reaper_schedule -> trade_session_reaper`,
`playtest_reaper_schedule -> playtest_reaper`, `export_bundle_reaper_schedule ->
export_bundle_reaper`, `battle_summary_reaper_schedule -> battle_summary_reaper`,
`tactical_deadline_sched -> tactical_deadline_fire`, `tactical_advance_sched ->
tactical_advance`, `battle_gc_sched -> battle_gc`, `movement_tick_schedule -> movement_tick`,
`mr_heartbeat_schedule -> mr_heartbeat`, `pvp_deadline_schedule -> pvp_deadline_reaper`,
`battle_challenge_reaper_schedule -> battle_challenge_reaper`, `trade_offer_reaper_schedule ->
trade_offer_reaper`, `recheck_schedule -> recheck_account`. An unknown table, and a known table
pointed at another function, each yield one violation line naming the table and the function.
Both rules hold inside a submodule, with the submodule prefix the existing violations carry. A
definition with no `Procedures` section, or missing one of the allowed entries, is not a
violation. The existing `everyKind` fixture declares `fetch_rates` and `battle_timer ->
tick_battle`: it must now be refused for those two, so move them to allowed names where that test
means "every other kind passes". Title each new test with a trailing ` (lpw-23.9)`.

**The wire contract.** `client/src/net/wireContract.test.ts` (the logic is in `wireContract.ts`,
not yours). New rule, replacing "bindings that declare a procedure are refused":
`WireEntry.clientToServer.procedures?: Record<wireName, { args: Member[]; returns: string }>`.
`readWireEntry` records one per declared procedure (the binding's `name`, its `params` as members
in order, its `returnType` spelled as a member's type is; `Result<bool, string>` style for a
result) and omits the key when the bindings declare none. `checkWireContract`: an older entry is
kept while every procedure it records still exists with the same `args` in order and the same
`returns` (else `entry-broken` with path `clientToServer.procedures.<name>`); a procedure the
current bindings add breaks no older entry; the current entry must equal the bindings
(`current-entry-differs`, same path form). A named type reached only from a procedure's argument
or return is recorded under `clientToServer.types`. `parseWireContract` accepts an entry with or
without `procedures` and refuses a malformed one (not an object; `args` not an array of strings;
`returns` not a string; an unknown member). `serializeWireContract` writes `procedures` with names
in code-unit order only for an entry that holds the key, and the text of an entry without it is
unchanged. Replace the lpw-25.1 refusal test (it pins the rule this slice is told to extend) with
tests of the new rule; tag them `[lpw-23]`.

## Files

- `server-module/src/account_checks_tests.rs` (new; replace the one-line placeholder): lpw-23.1
  to .6, .8, .11, and .10's unbind half if it reads best there.
- `server-module/src/lifecycle_tests.rs`: the `on_connect` arming tests of lpw-23.5 (connect
  through the path the existing `on_connect` tests use).
- `server-module/src/accounts_tests.rs`: lpw-23.7 (`entitled` / `require_entitled` on enforcing
  profiles, and `join_game` where the existing ownership tests drive it); lpw-23.10's deletion
  cascade and guest claim. COMPILE FIX: the two `BuildProfile { .. }` literals at lines 13469 and
  13485 need `world_check_url`.
- `server-module/src/world_binding_tests.rs`: `unbind_world_account`, `drop_world_binding`,
  `set_world_allowlist`, `delist_account_of` on handles; lpw-23.7's "an attestation binding is
  refused". COMPILE FIX: the two `BuildProfile { .. }` literals at lines 2481 and 3625.
- `server-module/src/access_tests.rs`: `is_admitted` and the `Allowlist` seeding on handles.
- `server-module/src/privacy_tests.rs`: lpw-23.10's export (the caller's own `world_account` row
  is in the bundle with its handle, entitlement, time and host flag; a neighbour's is not).
- `server-module/src/privacy_enforcement_tests.rs`, `scripts/verify-release-reducers.test.mjs`,
  `client/src/net/wireContract.test.ts`: as above.

## Doctrine

- `~/.claude/harness/standards/testing-tdd.md` binds. Behaviour through the real functions on the
  native host; no test reads hand-written source text, pins prose or doc wording, or tests another
  test. (The census is the one mandated exception, and only through its engine API.)
- Test names lead with the behaviour and end with the token `_lpw23_<n>` (n = the criterion,
  1 to 11); the acceptance ledger selects on that suffix, so every Rust test of a criterion
  carries it and no other test does. A test that serves two criteria takes the lower number.
  Tests for plan rules with no criterion of their own (the owner's relay and the budget, the
  owner's handle under `Allowlist`) take the nearest criterion's number.
- Comments say what the code does now. No criterion ids in comments, no history words ("no
  longer", "the old", "used to", "was", "previously", "now"). The repo's secret scanner fails any
  line matching `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']`.
- Source-scan traps in this repo's evals, which read every `.rs` under `server-module/src`: never
  write the table attribute spelling contiguously inside a string literal (build it with
  `concat!`), and never put a slash-asterisk pair in a comment or string.
- A fixture default must not make an assertion vacuous: when you assert "row unchanged" or "not
  exported", seed a row that a wrong implementation would change or export, and for every "no
  other's" claim seed a neighbour with a different handle and identity.
- Do not edit: any non-test `.rs`, `wireContract.ts`, `verify-release-reducers.mjs`, the `census`
  engine module, anything under `evals/`, any doc.

## Report

List: each file you changed with its test count per criterion suffix; every existing test you
deleted or re-pointed, with its reason and (for a deletion) the surviving test; every place the
contract was unclear or looked wrong (as QUESTIONS), and anything in the skeleton or the plan you
believe is a DEFECT. Keep it under 500 words. Then create `/tmp/lpw-23-tester.done`.
