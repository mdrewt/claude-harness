# lpw-41 tester brief

You are the `tester` for slice lpw-41 of the monster-realm game repo. You write the gating tests
from the EARS criteria; you do not implement. You have no shell: the orchestrator compiles and
runs everything and reports back. Rules for what a test may be:
`/home/mdrewt/.claude/harness/standards/testing-tdd.md` (binding; read "What counts as a check").

Worktree (edit ONLY this one file in it):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-41/server-module/src/native_host_tests.rs`

## What the slice does

`native_host_tests.rs` is the module's in-memory SpacetimeDB host for native tests (read its
header, `Fixture`, `Handle`, `Fixture::run_as_on`, and the test
`nh_scannable_writable_table_scans_counts_deletes_and_clears`, which is the pattern to follow).
Today a native test cannot run a procedure: the vendored crate panics in
`ProcedureContext::try_with_tx` and returns an error from `ctx.http.send` off wasm. This slice
makes the host run procedures, with every HTTP answer stubbed by the test.

Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`,
section `### lpw-41` (about line 812). The criteria you test:

- **lpw-41.1:** WHEN a native test runs a procedure that sends an HTTP request, THE TEST HOST SHALL
  give it the next stubbed answer or error, and SHALL record the request's method, URL, body and
  timeout, and SHALL open no socket.
- **lpw-41.2:** WHEN a procedure sends a request with no stubbed answer left, THE TEST HOST SHALL
  fail that test with a message that says so.
- **lpw-41.3:** WHEN a procedure's `with_tx` body returns, THE TEST HOST SHALL keep its writes;
  WHEN `try_with_tx`'s body returns an error, or a body panics, THE TEST HOST SHALL keep none of
  that transaction's writes.
- **lpw-41.4:** WHEN a test changes a row while a procedure waits for its stubbed answer, THE
  PROCEDURE SHALL see the changed row in its next transaction.

(lpw-41.5, the release wasm's hash, is checked by a build, not by you.)

## Contracts (the API you call; it does not exist yet, the implementer adds it after you)

All `pub(crate)` items of `native_host_tests.rs`, reachable in your module through `use super::*;`.

```rust
/// Who a procedure runs as. Either way `ctx.connection_id()` is `None`.
#[derive(Clone, Copy, Debug)]
pub(crate) enum Caller {
    /// A client: `ctx.sender()` is this identity.
    Sender(Identity),
    /// The database itself, as a scheduled procedure runs: `ctx.sender()` equals
    /// `ctx.database_identity()` (the fixture's module identity when the run starts:
    /// `DEFAULT_DATABASE_IDENTITY`, or what `Fixture::set_database_identity` set).
    Database,
}

/// One HTTP request a procedure sent, as the host received it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct SentRequest {
    pub(crate) method: String,                 // "GET", "POST", ...: the HTTP method's own spelling
    pub(crate) url: String,                    // the request URI as sent
    pub(crate) body: Vec<u8>,                  // empty for a body-less request
    pub(crate) timeout: Option<TimeDuration>,  // the `http::Timeout` extension as sent; None when unset
}

/// One stubbed answer.
pub(crate) struct HttpAnswer<'q> { /* private */ }
impl<'q> HttpAnswer<'q> {
    /// The response `code` (100..=999, else it panics here) with `body`.
    pub(crate) fn status(code: u16, body: impl Into<Vec<u8>>) -> Self;
    /// A request that got no response at all: `ctx.http.send` returns `Err` whose text is `message`.
    pub(crate) fn error(message: impl Into<String>) -> Self;
    /// Runs `change` while the procedure waits for this answer, before the answer is given.
    pub(crate) fn while_waiting(self, change: impl FnOnce() + 'q) -> Self;
}

/// The stubbed answers a procedure's requests get, in order, and every request it sent.
pub(crate) struct HttpQueue<'q> { /* private */ }
impl<'q> HttpQueue<'q> {
    pub(crate) fn new() -> Self;               // no answers, no requests
    pub(crate) fn push(&mut self, answer: HttpAnswer<'q>) -> &mut Self;
    /// Every request sent through this queue so far, oldest first, across every run it was
    /// given to, a request that found no answer included.
    pub(crate) fn requests(&self) -> &[SentRequest];
}

impl Fixture {
    /// Runs `f` with a real `ProcedureContext` whose sender is `caller` and whose `timestamp` is
    /// `at` (at or after the Unix epoch). Each transaction it opens reads `at` as its timestamp.
    /// Returns what `f` returns. Once the procedure has returned, the first of these that
    /// happened is raised here, in the caller's frame, as an ordinary panic:
    ///   1. a panic inside a `while_waiting` closure (its own payload);
    ///   2. a request that found no answer left: a `String` payload that holds
    ///      "the procedure sent `<METHOD> <url>` with no stubbed HTTP answer left"
    ///      (the first such request; the procedure itself got an `Err` for it whose text holds
    ///      "no stubbed HTTP answer left");
    ///   3. a transaction the procedure left open (it is rolled back);
    ///   4. a panic in `f` (its own payload).
    pub(crate) fn run_procedure<T>(
        &self,
        caller: Caller,
        at: Timestamp,
        http: &mut HttpQueue<'_>,
        f: impl FnOnce(&mut ProcedureContext) -> T,
    ) -> T;
}
```

Host behaviour the contract fixes beyond the signatures:

- A committed transaction's writes stay in the store (`Handle::rows()` shows them, and so does the
  procedure's next transaction and the next `run_procedure`).
- An aborted transaction (`try_with_tx` body returned `Err`, or a body panicked) leaves the rows
  exactly as they were when it started, whatever kinds of write it made, and leaves
  `Fixture::writes_to(table)` at what it read when the transaction started. Writes committed by an
  earlier transaction of the same procedure stay.
- `HttpAnswer::status(code, body)`: the procedure's `Response` has that status and exactly those
  body bytes (an empty body included). `HttpAnswer::error(m)`: `ctx.http.send` returns `Err(e)`
  with `e.to_string() == m`.
- The host records each request before answering it, and never enforces the recorded timeout.
- The host has no network client: nothing leaves the process.

## Where the tests go

Append ONE inline module at the very END of the file (after the closing brace of `fn check`, the
last item today):

```rust
/// <one doc line: what these tests protect>
mod procedure_tests {
    use super::*;
    // your imports, helpers, test-only procedures and #[test] fns
}
```

Touch nothing else in the file: the implementer adds the host code higher up (above the
"THE VENDORED CRATES" banner) and must never edit your module.

## What a test-only procedure looks like

A plain function with the shape a `#[spacetimedb::procedure]` body has, called from the closure:

```rust
fn fetch_and_store(ctx: &mut ProcedureContext, n: u64) -> Result<u16, String> { ... }
let out = fx.run_procedure(Caller::Sender(me), at, &mut http, |ctx| fetch_and_store(ctx, 7));
```

Do NOT write the `#[spacetimedb::procedure]` attribute (a census test refuses it anywhere in the
crate), and do not name any schema accessor or schema row type (`ctx.db.<table>()`, `Player`, …):
source scanners read `_tests.rs` files. Rows live in scratch tables of bare `u64`, exactly as the
existing `nh_scannable_…` test does:

```rust
let rows = fx.table_keyed::<u64, u64>("nh_proc_rows", "id", |r| *r).writable().scannable();
```

and the procedure reaches them through the `spacetimedb::sys` wrappers, INSIDE a transaction
(`ctx.with_tx(|_tx| …)` / `ctx.try_with_tx(|_tx| …)`): `sys::table_id_from_name(name)`,
`sys::datastore_insert_bsatn(table, &mut bsatn_bytes)`, `sys::datastore_table_scan_bsatn(table)`
(then `while !iter.is_exhausted() { iter.read(&mut buf) }`; a `u64` row is its 8 little-endian
bytes, so `buf.chunks_exact(8)` decodes a scan), `sys::datastore_delete_all_by_eq_bsatn(table,
&bsatn::to_vec(&vec![n])…)`, `sys::datastore_clear(table)`, `sys::datastore_table_row_count`.
Use a table name of your own per test file region (the store is reset by every `fixture()`).

Facts measured on a compiling probe (crate 2.16.1), so you need not guess:

- `ctx.with_tx(body)` and `ctx.try_with_tx(body)` take `impl Fn(&TxContext) -> …` (`Fn`, not
  `FnMut`): a body cannot assign to a captured `mut` local. Return what you need from the body (or
  use a `std::cell::Cell`). `tx.timestamp` and `ctx.timestamp` are `spacetimedb::Timestamp`.
  `ctx.sender()`, `ctx.database_identity()`, `ctx.connection_id()` exist on `ProcedureContext`.
- HTTP: `use spacetimedb::http::{Request, Timeout};`
  `Request::builder().method("POST").uri("https://x.invalid/p?q=1").extension(Timeout::from(TimeDuration::from_micros(3_000_000))).body("hello".to_string()).unwrap()`,
  then `ctx.http.send(request)` gives `Result<Response, spacetimedb::http::Error>`;
  `ctx.http.get("https://x.invalid/")` is the body-less GET with no timeout.
  `let (parts, body) = response.into_parts();` `parts.status.as_u16()`,
  `body.into_bytes().to_vec()`, `body.into_string_lossy()`; an error's text is `e.to_string()`.
  `TimeDuration` is `spacetimedb::TimeDuration` (`from_micros(i64)`, `PartialEq`, `Debug`).
- `Identity::from_byte_array([7u8; 32])`; `Timestamp::from_micros_since_unix_epoch(1_700_000_000_000_000)`.
- A panic's payload: `catch_unwind(AssertUnwindSafe(|| …)).unwrap_err()` then
  `.downcast_ref::<String>()` / `.downcast_ref::<&'static str>()` (`panic!("literal")` is a `&str`,
  `panic!("{x}")` a `String`). `catch_unwind`, `AssertUnwindSafe`, `Identity`, `Timestamp`, `bsatn`
  are already imported at file level; import `spacetimedb::{ProcedureContext, TimeDuration}` and
  `spacetimedb::sys` yourself inside your module.
- A `Handle` borrows the fixture, and a `while_waiting` closure may capture `&handle` and call
  `handle.seed(&row)` / `handle.remove(key)`.

## What each criterion needs, and what makes a test of it worthless

Derive the tests from the criteria; these are the properties the orchestrator will hold them to.
The red run is done twice: once before the API exists (your module does not compile), and once
with the host code in place but the vendored crate still refusing natively, where
`try_with_tx`/`with_tx` panic BEFORE their body runs
("ProcedureContext::try_with_tx() is only available in wasm or native test-utils contexts") and
`ctx.http.send` returns `Err("procedure HTTP is only available in wasm or native test-utils
contexts")`. Every test must fail in that second run too, so:

- **lpw-41.1.** The procedure gets each stubbed answer in order (status and exact body; more than
  one request in one run), and a stubbed error as an `Err` with that text. The record equals what
  was sent: method, URL, body, timeout, for a request with a timeout and one without (and a
  body-less GET). "Opens no socket": bind a `std::net::TcpListener` on `127.0.0.1:0`, make it
  non-blocking, send the request to `http://127.0.0.1:<port>/…`, and after the run assert both
  that the stubbed answer arrived and that `listener.accept()` is `WouldBlock`. Without the
  "answer arrived" half it passes on a host that does nothing.
- **lpw-41.2.** With no answer left, `run_procedure` panics with a message holding
  "no stubbed HTTP answer left" and the request (`POST https://…`), both when the procedure
  propagates the error and when it swallows it and returns normally; and when a queue with one
  answer gets a second request. The unanswered request is in `requests()`.
- **lpw-41.3.** Commit: after `with_tx` returns, the write is in the store. Abort by `Err`: the
  `Err` value comes back to the procedure, none of that transaction's writes are in the store, a
  write committed by an EARLIER transaction of the same run is still there, and `writes_to` is
  back at its pre-transaction count. Abort by panic: the same, and the panic that reaches the test
  is the body's own. A rollback test must prove its body ran: have the body read back its own
  write inside the transaction (a scan sees it) and carry that into the `Err` value or the panic
  payload, and assert it. Otherwise "keeps none" also holds when the body never ran. Cover more
  than insert in at least one abort (a delete or clear of a row that existed before must come
  back).
- **lpw-41.4.** A procedure reads a row in one transaction, sends a request, and reads again in a
  second transaction; the test changes the row in the answer's `while_waiting`; the procedure's
  second read is the changed row and its first the original. Include the control: with no change
  during the wait, the second read equals the first.
- **The contract's "as a sender or as the database, at a time"** (spec, Contract paragraph): one or
  two tests that `Caller::Sender(id)` lands `id` as `ctx.sender()` and is not the database
  identity, that `Caller::Database` makes `ctx.sender() == ctx.database_identity()` (also after
  `fx.set_database_identity(other)`), and that `ctx.timestamp` and a transaction's `tx.timestamp`
  are `at`.

## Names, style, scanners

- A test name leads with the behaviour it proves and, for a test of a criterion, ends in that
  criterion's token: `…_lpw41_1`, `…_lpw41_2`, `…_lpw41_3`, `…_lpw41_4` (the acceptance ledger
  selects tests by that suffix). A contract test that no criterion states carries no token.
- No test reads a source file, the patch, a doc or a config; no test of a test; no pinned counts.
- Comments state what the code does now. No slice or criterion ids in comments (`mr-comment-scan`
  flags `lpw-41`, `lpw-41.3` and history words such as "no longer", "used to", "was" in a comment);
  ids are fine in test names only.
- `scripts/check-secrets.mjs` flags `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` on any
  line: do not write such a fixture.
- `cargo clippy --workspace --all-targets --all-features -- -D warnings` and `cargo fmt` apply
  (the orchestrator runs `cargo fmt`; a clippy error comes back to you). Known traps: an `assert!`
  on a bare `const` (`assertions_on_constants`); `doc_lazy_continuation` in doc comments; a doc
  line that starts with `>`.
- Keep helpers small and local to your module. No new dependency.

## Report

Reply with: (1) the list of tests, grouped by criterion, one line each saying what it proves;
(2) for each, the failure you predict in the second red run; (3) **Defects**: anything in the
contract or the spec you believe is wrong; (4) **Questions**: anything ambiguous you had to
decide, and what you chose. Keep (3) and (4) apart from (1).
