# lpw-43 tester brief — the server's own daily check, and an address that changes hands

You write the failing tests (TDD red). You do NOT implement. You have no shell: the orchestrator
compiles and runs. Work ONLY in the worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-43`
(never the main checkout `projects/monster-realm/`). Edit only the test files your run names; never
a non-test file. Other testers are editing other test files of this worktree at the same time.

Read first:
- the spec `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`
  lines 886-905 (lpw-43.1 to lpw-43.6);
- the plan `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-lpw-43-plan.md`,
  section 2 whole (lines 48-217): it is the contract, and it wins over this summary;
- `~/.claude/harness/standards/testing-tdd.md`.

A skeleton is committed: every name below exists and compiles with an inert body (`false`, `None`,
`Ok(())`, the URL unchanged, no write). Your tests must fail on the skeleton for the behaviour, not
for a missing name.

## Contracts

`server-module/src/account_checks.rs` (test modules `account_checks_tests` in
`account_checks_tests.rs` and `account_checks_host_tests` in `account_checks_host_tests.rs`, both
children of `account_checks`, so `use super::*;` reaches the private names):

```rust
pub(crate) const REJECT_NO_HOST_ACCOUNT: &str = "that identity holds no account here";
pub(crate) const HOST_CHECK_INTERVAL_MS: i64 = 3_600_000;   // 1 h
pub(crate) const HOST_CHECK_MIN_AGE_MS: i64 = 82_800_000;   // 23 h
pub(crate) const EGRESS_MAX_AGE_MS: i64 = 90_000_000;       // 25 h
// existing, unchanged: REJECT_BUILD_CHECKS_NOTHING, REJECT_NOT_DATABASE, REJECT_CHECK_UNANSWERED,
// REJECT_TICKET_REFUSED, REJECT_HANDLE_HELD, REJECT_WORLD_UNNAMED, CHECK_TIMEOUT_MS (3 s)

#[spacetimedb::table(accessor = world_egress)]               // PRIVATE
pub struct WorldEgress { #[primary_key] pub family: u8, pub address: String, pub confirmed_at_ms: i64 }

#[spacetimedb::table(accessor = host_check_schedule, scheduled(host_account_check))]  // PRIVATE
pub struct HostCheckSchedule {
    #[primary_key] #[auto_inc] pub scheduled_id: u64,
    pub scheduled_at: ScheduleAt,
    pub last_success_ms: Option<i64>,
}

fn host_check_due(last_success_ms: Option<i64>, now_ms: i64) -> bool
fn ip_name_address(name: &str) -> Option<std::net::IpAddr>
fn check_url(url: &str, family: Option<u8>) -> String
pub(crate) fn mark_host(ctx: &ReducerContext, profile: &BuildProfile, who: Identity) -> Result<(), String>
pub(crate) fn names_changed(ctx: &ReducerContext)
pub(crate) fn host_account_check_under(ctx: &mut ProcedureContext, profile: &BuildProfile, row: HostCheckSchedule) -> Result<(), String>
#[spacetimedb::reducer]   pub fn set_host_identity(ctx: &ReducerContext, who: Identity) -> Result<(), String>
#[spacetimedb::procedure] pub fn host_account_check(ctx: &mut ProcedureContext, row: HostCheckSchedule) -> Result<(), String>
```

The behaviour of each is plan section 2.1 to 2.8. The table access each path makes, which a
fixture must register (a READ of an unregistered table yields no rows; a WRITE or DELETE through
an unregistered index aborts the test as "unmodelled"):

| Table | Access |
| --- | --- |
| `world_egress` | found by `family`; a row that exists is updated by `family`, else inserted |
| `host_check_schedule` | found by `scheduled_id`, scanned, deleted by `scheduled_id`, inserted with `scheduled_id` drawn from a sequence |
| `world_account` | as built (found by `identity` and by `handle`, updated and deleted by `handle`, inserted), and scanned for the marked row |
| `world_name` | scanned (the family a world asks over), found by `name` |
| `world_allowlist` | as a re-check uses it (`replace_on_allowlist`) |
| `config`, `account` | read by the shipped `set_host_identity` (the owner; the deletion gate for `who`) |

The stored `address` text is the address as Rust's `std::net::IpAddr` prints it: dotted IPv4
(`203.0.113.9`), IPv6 in lower case with its longest zero run compressed (`2606:4700:4700::1111`).
`family` is `4` or `6`.

## The native test host

`server-module/src/native_host_tests.rs`: `fixture()`, `Fixture::table / table_keyed`, the `Handle`
builders `.unique() .writable() .scannable() .auto_inc(..)`, `Handle::seed / remove / rows`,
`Fixture::run_as_at`, `run_procedure` (with `Caller::Sender(id)` or `Caller::Database`),
`writes_to`, `reset_writes`, `rows_read`, `HttpQueue`, `HttpAnswer::status / error /
while_waiting`. The model to copy from is `server-module/src/account_checks_tests.rs` lines 1-605:
its vocabulary (`id`, `owner`, `alice`, `at`, `T0`, `NOW`, the names, handles and profiles), its
`W` and `world(fx)`, `owned_world`, the answer builders, `footprint`, `assert_recheck_request`,
`check_as`, `recheck_as`. `mod recheck` (line 1468) and `mod during_the_wait` (line 1257) show a
scheduled procedure run as the database and a change made while a request waits.

## Rules

- Test names end `_lpw43_N` (N = 1..6, the criterion the test serves). One behaviour per test; a
  `/// kills:` line names the wrong implementations it catches.
- Pin spec'd values as literals: `3_600_000`, `82_800_000`, `90_000_000`, the refusal texts, the
  URLs, row contents. Never re-derive them with the code under test or import the constant as the
  expected value (one test may assert each constant equals its literal).
- No test of doc prose, config text or source text. No test of the test apparatus.
- Every test must fail on the skeleton. A test whose claim is "sends nothing" or "writes nothing"
  must also assert something the inert skeleton fails (for instance that the same fixture, made
  due, does send), or be named in your report as a control with the reason it cannot.
- "Changes nothing" = every registered table's rows byte-equal before and after AND
  `fx.writes_to(table) == 0` for each, with the exceptions the plan names.
- Exact boundaries get a test on each side: 23 h and 23 h minus 1 ms; 25 h and 25 h minus 1 ms.
- A fixture literal must not look like a credential: no `secret: "…"`, `password = "…"`,
  `api_key: "…"` followed by a string of 8 or more characters (the repo's scanner reads test files).
- Comments state what the test proves, never history: no "was", "now", "previously", "no longer",
  "used to", "the old", and no slice or criterion id in comment prose (an id is allowed only as
  the trailing token of a test name).
- Existing tests you revise: keep each one's intent where its rule still holds; where the plan
  replaces the rule, rewrite the test to the plan's rule and say so in your report.
- Rust 2021, no new dependency; `serde_json` is available in tests as the existing file uses it.
  Run `rustfmt` in your head: 4-space indent, lines within 100 columns where the file's are.

## Report (at the end, apart from the tests)

- **Defects:** where the contract contradicts the spec or itself.
- **Questions:** anything the contract leaves undefined that a test had to assume; say what you
  assumed.
- Per test file: each test added or revised, the criterion it serves, and the exact count of tests
  per `_lpw43_N` suffix; any control test, with its reason.
