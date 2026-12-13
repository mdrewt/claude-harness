# lpw-43 plan — the server's own daily check, and an address that changes hands

Spec: `specs/monster-realm-v2/M-local-play.spec.md` lines 886-905 (lpw-43.1 to lpw-43.6).
Design SSOT: `docs/refactors/account-checks.md` §5.1 (3), §5.2 (last bullet), §5.5.
Worktree `projects/monster-realm/.claude/worktrees/lpw-43`, branch `slice/lpw-43`.
Skeleton commit `0775b9d3`: every name in section 2 exists and compiles with an inert body.

## 1. What is built

All in `server-module/src/account_checks.rs` unless a file is named.

1. **Two private tables.** `world_egress {family, address, confirmed_at_ms}`: the address the
   account service last saw this world's requests leave from, one row per family.
   `host_check_schedule {scheduled_id, scheduled_at, last_success_ms}`: one interval row that
   ticks `host_account_check` hourly and holds when that check last succeeded. Both `NotOwned` in
   the lifecycle manifest (no identity column).
2. **`set_host_identity(who)`**, owner-only reducer: marks `who`'s `world_account` row
   (`is_host`), clears every other mark, arms the hourly row.
3. **`host_account_check`**, scheduled procedure, database only: when due, asks about the marked
   handle and stores the answer.
4. **The egress rule.** Every answer the world stores also stores its `address`.
5. **The presentation rule.** A redeem presents an `ip:` name only under lpw-43.5's condition, and
   every request goes to the service's check name for the address family the world's `ip:` names
   use (`ipv4.` or `ipv6.` in front of the profile's host; `docs/runbooks/account-service.md` §2).
6. **The move through an `ip:` name** (lpw-43.6): `name_carries_move`'s `ip_confirmed` argument
   is the egress row agreeing with the name.
7. **`world_binding::set_world_names`** tells `account_checks::names_changed` when the set changed.
8. **Allow-lists and rosters:** `scripts/verify-release-reducers.mjs` (`host_account_check`,
   `host_check_schedule`), the census pins, the manifest pins, `TABLE_DESCRIBERS` (75).
9. **Schema slice:** `PROTOCOL_VERSION` 9, bindings regenerated (`set_host_identity_reducer.ts`),
   wire-contract entry 9, `table-schemas.json` (two tables appended),
   `client-callable-reducers.json` (one reducer).
10. **Docs:** the changed-address part of the DECISIONS entry, and `docs/local-play.md`.

### Why the schedule row is replaced, never updated

Measured in the pinned host's source (`crates/core/src/host/scheduler.rs` and `instance_env.rs` at
tag `v2.16.1`): an `update` of a scheduled table's row sends the scheduler a new queue entry for
the same id at the moment of the call, carrying the hash of the new row, and that entry replaces
the queued one (`insert_scheduled_queue_item`). If the transaction then aborts, the queue holds an
entry whose hash matches no row; the host drops it (`hash_bytes(&row) != row_hash`) with no
reschedule, so an interval row would stop ticking until the host restarts. A delete plus an
insert has no such state: the old row's entry finds no row and is dropped, an insert that is
rolled back leaves the old row's entry in place, and the new row is queued like any armed row.
So every change of `last_success_ms` deletes the row and inserts a fresh one; the tick's phase
moves to the time of the change.

## 2. Contracts

```rust
// account_checks.rs
pub(crate) const REJECT_NO_HOST_ACCOUNT: &str = "that identity holds no account here";
pub(crate) const HOST_CHECK_INTERVAL_MS: i64 = 3_600_000;   // 1 h
pub(crate) const HOST_CHECK_MIN_AGE_MS: i64 = 82_800_000;   // 23 h
pub(crate) const EGRESS_MAX_AGE_MS: i64 = 90_000_000;       // 25 h

#[spacetimedb::table(accessor = world_egress)]               // PRIVATE
pub struct WorldEgress { #[primary_key] pub family: u8, pub address: String, pub confirmed_at_ms: i64 }

#[spacetimedb::table(accessor = host_check_schedule, scheduled(host_account_check))]  // PRIVATE
pub struct HostCheckSchedule {
    #[primary_key] #[auto_inc] pub scheduled_id: u64,
    pub scheduled_at: ScheduleAt,
    pub last_success_ms: Option<i64>,
}

fn host_check_due(last_success_ms: Option<i64>, now_ms: i64) -> bool      // private: `super::`
fn ip_name_address(name: &str) -> Option<std::net::IpAddr>               // private
fn check_url(url: &str, family: Option<u8>) -> String                    // private
pub(crate) fn mark_host(ctx: &ReducerContext, profile: &BuildProfile, who: Identity) -> Result<(), String>
pub(crate) fn names_changed(ctx: &ReducerContext)
pub(crate) fn host_account_check_under(ctx: &mut ProcedureContext, profile: &BuildProfile, row: HostCheckSchedule) -> Result<(), String>
#[spacetimedb::reducer]   pub fn set_host_identity(ctx: &ReducerContext, who: Identity) -> Result<(), String>
#[spacetimedb::procedure] pub fn host_account_check(ctx: &mut ProcedureContext, row: HostCheckSchedule) -> Result<(), String>
```

"now" is the reducer's or procedure's own timestamp in ms; a procedure's transactions all carry
the time its run started, also the one opened after the HTTP wait. The armed interval is
`ScheduleAt::Interval(TimeDuration::from_micros(3_600_000_000))`. An address is compared as an
address, never as text, and an IPv4-mapped IPv6 address (`::ffff:a.b.c.d`) counts as the IPv4
address it carries, in a name and in an answer (the account service folds it the same way).

### 2.1 Pure rules

- `host_check_due(None, _)` is `true`; `host_check_due(Some(t), now)` is `true` when
  `now - t >= 82_800_000` or `now < t` (a clock that stepped back asks again), else `false`.
- `ip_name_address(name)`: `name` starts with `ip:` (case-sensitive). When the rest starts with
  `[`, the text up to the first `]` must parse as an IPv6 address. Otherwise the text up to the
  first `:` or `/`, or the end, must parse as an IPv4 address. Anything else is `None`. What
  follows the address is not read. `ip:203.0.113.9:3000` and `ip:203.0.113.9:3000/world-1` carry
  203.0.113.9; `ip:[2606:4700:4700::1111]:8443/world-1` carries 2606:4700:4700::1111;
  `ip:203.0.113.9` carries 203.0.113.9. `None`: `spki:…`, `dns:…`, `IP:203.0.113.9:1`,
  `ip:[203.0.113.9]:1`, `ip:2606:4700::1111:1` (no brackets), `ip:example.com:1`, `ip:`, `ip:[::1`.
  `ip:[::ffff:203.0.113.9]:1` carries the IPv4 address 203.0.113.9.
- `check_url(url, Some(4))` puts `ipv4.` directly after the first `://`; `Some(6)` puts `ipv6.`;
  `None`, any other number, or a `url` with no `://` gives `url` unchanged.
  `https://auth.monster-realm.spookyowltech.com/world/check` over family 4 is
  `https://ipv4.auth.monster-realm.spookyowltech.com/world/check`.
- **The family a world asks over:** 4 when any world name is an `ip:` name carrying an IPv4
  address; otherwise 6 when any carries an IPv6 address; otherwise none (the profile's own URL).
  All four procedures (`check_account`, `check_account_for`, `recheck_account`,
  `host_account_check`) send every request to `check_url(profile URL, that family)`.

### 2.2 The egress rule (lpw-43.5, first half)

The answer types gain `address: Option<String>`. Absent or `null`: nothing is stored for it. A
string that `std::net::IpAddr` parses (no zone, no brackets): `world_egress` gets
`{family: 4 | 6, address: <the parsed address as std prints it>, confirmed_at_ms: now}`, inserted
or replacing that family's row; the other family's row is untouched. A string that is no address:
nothing is stored for it and the rest of the answer is handled as usual. A member of another JSON
type (number, boolean, array, object) makes the body not the answer's shape
(`REJECT_CHECK_UNANSWERED`), as a wrong-typed `handle` does.

Where: a redeem stores it in a transaction of its own, opened as soon as the body is the ticket
answer's shape and before the transaction that stores the account row, so a redeem that is then
refused has still stored the address (lpw-43.5 has no condition). A re-check and the host's check
store it in the transaction that stores their answer, also when the account row is left alone
because it changed during the wait. A body that is not the answer's shape stores nothing.

### 2.3 The presentation rule (lpw-43.5, second half)

A world name is presented in a redeem's `names` exactly when one of these holds:

- it does not start with `ip:`;
- it is an `ip:` name carrying an address of the family the world asks over, AND (that family has
  no `world_egress` row, OR the row holds the same address and is fresh).

A row is fresh when `0 <= now - confirmed_at_ms < 90_000_000` (25 h old exactly is stale; a row
stamped after `now` is stale). An `ip:` name that carries no address, or one of the other family,
is never presented. When no name is presented the redeem is refused with
`REJECT_WORLD_UNNAMED` before the budget is charged, and nothing is sent.

In the transaction that stores a redeem's account row (the answer's address is already stored):
the answered `name` must be a world name that is presented by this rule with the rows as they now
are, else `REJECT_TICKET_REFUSED` and no write in that transaction. This check stands where the
world-name check stands in the order of refusals.

### 2.4 The move (lpw-43.6)

For a handle another identity holds, `name_carries_move(answer.name, ip_confirmed)` decides as
built, with `ip_confirmed` true exactly when the name is an `ip:` name carrying an address and
its family's `world_egress` row holds the same address and is fresh (2.3), read after this
answer's address is stored. So an answer that reports the name's own address
confirms it; an answer with no address, on a world with no stored address, presents the name but
does not confirm it (`REJECT_HANDLE_HELD`); an answer that reports another address is refused by
2.3 (`REJECT_TICKET_REFUSED`).

### 2.5 `set_host_identity(who)` (lpw-43.1)

The shipped reducer, in order: `access::require_world_owner` (`access::REJECT_NOT_WORLD_OWNER`);
`guards::require_subject_not_deleting(who)` (`guards::REJECT_DELETION_GATED`); then
`mark_host(ctx, &BUILD_PROFILE, who)`:

1. a profile that names no account service: `Err(REJECT_BUILD_CHECKS_NOTHING)`, nothing read.
2. `who` holds no `world_account` row: `Err(REJECT_NO_HOST_ACCOUNT)`, nothing written.
3. every other row with `is_host` gets `is_host: false`; `who`'s row gets `is_host: true`. A row
   whose mark does not change is not written; no other column changes.
4. when `who`'s row was already marked and `host_check_schedule` holds exactly one row: no write
   to it. Otherwise every row of it is deleted and one is inserted:
   `{scheduled_at: Interval(1 h), last_success_ms: None}`.

The owner check comes first on every build, so the admission roster's owner-only probe holds on a
build that names no service; the build's refusal is told to the owner alone.

Table access the fixture must model: `world_account` scanned, found by `identity`, updated by
`handle`; `host_check_schedule` scanned, deleted by `scheduled_id`, inserted with `scheduled_id`
drawn from a sequence.

### 2.6 `host_account_check` (lpw-43.2, lpw-43.3, lpw-43.4)

`host_account_check_under(ctx, profile, row)`:

1. profile names no service: `Err(REJECT_BUILD_CHECKS_NOTHING)`, nothing read, no request.
2. caller is not the database: `Err(REJECT_NOT_DATABASE)`, nothing read, no request.
3. one transaction reads. `Ok(())` with no request and no write when any holds:
   `host_check_schedule` has no row with `row.scheduled_id`; that row is not due
   (`host_check_due(its last_success_ms, now)` is false); no `world_account` row is marked.
4. one request: `POST` to the family URL (2.1), 3 s timeout, body exactly
   `{"handle": <the marked row's handle>, "world": <the database identity, 64 hex>}`.
5. no usable answer (transport error, a status other than 200, a body that is not the handle
   answer's shape): `Err(REJECT_CHECK_UNANSWERED)`, no table written, so the next tick is due.
6. an answer, in one transaction: its address is stored (2.2); the status is stored exactly as
   `recheck_account` stores it, on the row asked about (entitled and `checked_at_ms = now`; an
   answer under a newer handle replaces the row's handle and its allowlist entry; an answer with no
   handle stores not entitled; a row that is gone, re-pointed or checked again during the wait is
   left alone). The success is stamped exactly when both hold, each judged on the rows as this
   transaction first reads them, before it writes: (a) the row asked about is the one the status
   is stored on (same identity, handle and `checked_at_ms` as when the request was sent) and is
   still marked; (b) `host_check_schedule` still holds the row with `row.scheduled_id`, with the
   `last_success_ms` step 3 read. To stamp is to delete that one row and insert
   `{scheduled_at: Interval(1 h), last_success_ms: Some(now)}`. Otherwise `host_check_schedule` is
   not written and the next tick asks again. `Ok(())`.

It never reads or writes `recheck_schedule` or `world_check_budget`, and never names a handle
other than the marked row's.

### 2.7 `names_changed` and `set_world_names`

`names_changed(ctx)`: no row in `host_check_schedule`, no write; exactly one row and its
`last_success_ms` is `None`, no write; otherwise every row is deleted and one
`{Interval(1 h), None}` inserted, so the table holds one row in total. `set_world_names` calls it
exactly when the set of names stored before the call differs from the set the call stores (the
same names in another order are no change).

### 2.8 Rosters and allow-lists

- `ALLOWED_PROCEDURES` holds exactly `check_account`, `check_account_for`, `recheck_account`,
  `host_account_check`; `ALLOWED_SCHEDULES` gains `host_check_schedule: 'host_account_check'`.
- Census, every manifest table classified: procedures are exactly those four. `check_account` and
  `check_account_for` write what they write today plus `world_egress`; `recheck_account` writes
  `world_account`, `world_allowlist`, `world_egress`; `host_account_check` writes `world_account`,
  `world_allowlist`, `world_egress`, `host_check_schedule`.
- `set_host_identity` is a client-callable reducer of `account_checks`: gated (its first write
  follows `require_subject_not_deleting`), owner-only in the admission roster, 70 reducers.
  `set_world_names` still reaches no classified write (`host_check_schedule` is `NotOwned`).
- Manifest: 75 tables, 27 `NotOwned`; generated definition: 75 tables, 21 views; `world_egress`
  and `host_check_schedule` are private and no view returns their row types.

## 3. plan-delta

- The spec names no home for "the last success"; lpw-23's note n2 says `checked_at_ms` cannot be
  it. It is a column of `host_check_schedule`, and the row is replaced, never updated (section 1).
- `set_host_identity` refuses an identity with no `world_account` row and a build that names no
  account service; the spec is silent on both.
- Design §5.2's "the world asks the one whose family its `ip:` names use" is built here
  (`check_url`): without it a dual-stack host's requests may leave over IPv6 and an IPv4 `ip:` name
  is never confirmed, never withdrawn. A world whose `ip:` names are of both families asks over
  IPv4 and presents no IPv6 `ip:` name.
- An answered name must be presented when the answer lands, with the answer's own address counted
  (2.3): the answer that shows an address is stale is refused, not stored.
- A redeem stores the answer's address in a transaction of its own, before the one that stores
  the account: design §5.1 has one transaction for both, but a refusal aborts that one and
  lpw-43.5 stores the address of every answer.
- A stored address vouches for nothing when it is stamped after "now", and the host's check asks
  again when its last success is after "now": a clock that steps back fails closed.
- The marked row erased (unbind, drop, deletion, claim) leaves the schedule row ticking; a tick
  with no marked row sends nothing. The owner marks again after the account checks in again.
- `world_egress` is `NotOwned`: it holds the world's own address, written about the world and
  keyed by no identity; the world's database is the host's, who erases it by deleting the world
  (tester question, run T3a).
- A redeem opens the address transaction only for an answer that carries a usable address; no
  test pins the case without one (tester question, run T2).
- The gating tests of lpw-43.1 to lpw-43.4 are in a second test module,
  `server-module/src/account_checks_host_tests.rs`, a sibling test of `account_checks.rs`.
- touches widened: `server-module/src/accounts_tests.rs` (manifest pins),
  `evals/baselines/client-callable-reducers.json` (reducer-surface pin).

## 4. What this slice does not do

- No change to `evals/client-surface-privacy.eval.mjs`: its `HIDDEN_TYPES` roster does not gain
  `WorldEgress` or `HostCheckSchedule` (`evals/` scripts are not grantable). The generated-definition
  test in `privacy_enforcement_tests.rs` proves both tables private. Filed as a follow-up note.
- No `ARCHITECTURE.md` edit (outside `touches:`); filed as a stale-text note.
- No second request per tick for a world that names both families.
- No way to clear the host mark but marking another identity or erasing the row.
- lpw-43.6 is built on the stored row, as written: an answer that reports no address can carry a
  move on a row confirmed in the last 25 hours. The service always reports one.

## 5. Tests (tester, opus; red on the skeleton)

- `account_checks_tests.rs`: lpw-43.1 to lpw-43.6 on the native host with stubbed HTTP; the
  existing lpw-23 and lpw-42 tests revised where 2.1 to 2.4 replace their rule (the URL of a world
  that names an IPv4 `ip:` name; `an_ip_name_moves_nothing_lpw42_5`; the fixture's tables).
- `world_binding_tests.rs`: `set_world_names` and `names_changed`.
- `privacy_enforcement_tests.rs`, `accounts_tests.rs`: the rosters of 2.8.
- `scripts/verify-release-reducers.test.mjs`: the two allow-lists.
- Ledger CHECKs: `cargo nextest run --locked -p monster-realm-module -E 'test(/_lpw43_N$/)'`, one
  per criterion, EXPECT the exact count passed.

## 6. Risks

- A deployment whose `ipv6.` check name has no record: a world whose `ip:` names are IPv6 only can
  check nobody. The runbook says to leave the name unset on a host without IPv6.
- A world behind NAT never confirms its `ip:` name; with 2.3 it also cannot bind through it at
  first contact. Design §5.5 names the limit.
- The tick's phase moves on each success and each names change, so a check falls due up to one
  hour after 23 h; 25 h leaves one hour of margin for one failed tick.
- A world whose egress row is stale or holds another address presents no `ip:` name until an
  answer refreshes the row: the hourly check when a host is marked, or the re-check of any known
  identity that connects. With no marked host and no returning player a world reached only by an
  `ip:` name stays closed to first contact (red-team MED-1). lpw-43.5 states the presentation
  rule, so this is filed as a follow-up for a spec ruling, not changed here.

## 7. Plan review (reviewer + red-team), closed here

| Finding | Disposition |
| --- | --- |
| Reviewer BLOCKER, red-team MED-2: the stamp could leave two interval rows and overwrite a names-change reset | 2.6 step 6 (b): stamp only while the fired row still exists with the stamp step 3 read; 2.7 and 2.5 leave one row in total |
| Reviewer MAJOR: a refused redeem dropped the answer's address | 2.2: the address is stored in its own transaction first |
| Reviewer MAJOR: "unchanged" was not said to be judged before the write | 2.6 step 6: judged on the rows as first read |
| Reviewer MINOR x6: wording of 2.3 and 2.7, four procedures, the order of the build refusal, mapped addresses, two stale comments in `account_checks.rs` | 2.1, 2.3, 2.5, 2.7 reworded; mapped addresses fold to IPv4; the `WorldAccount` doc and the WRITE-ISOLATION paragraph are in the build's comment list |
| Red-team MED-1: a world reached only by `ip:` can stay closed to first contact | section 6 and a follow-up note; the fix changes lpw-43.5's rule |
| Red-team LOW-MED-3: a clock step back counted as fresh and as not due | 2.1 and 2.3: both fail closed |
| Red-team LOW-4: an answer with no address confirming a move from a stored row | section 4: the spec's rule, and unreachable against the service |
| Red-team LOW-5: IPv4-mapped addresses | folded (2 intro) |
| Red-team LOW-6: which timestamp | 2 intro |
| Red-team LOW-7: the mark stays on the handle through a move; no unmark | section 4 |
| Red-team, held: the replace discipline never leaves zero rows ticking; no client controls the egress address; no client path starts a host check; one marked row at most | no change |
