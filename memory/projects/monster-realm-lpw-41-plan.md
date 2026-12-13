# lpw-41 plan — the native test host runs procedures, with the HTTP answer stubbed

Slice `lpw-41` (type: feature · tier: hard). Spec: `specs/monster-realm-v2/M-local-play.spec.md` §lpw-41.
Worktree `.claude/worktrees/lpw-41`, branch `slice/lpw-41`, base `origin/master` 26e1e085.
`touches:` vendor/spacetimedb/**, vendor/native-host.patch, vendor/PRISTINE.sha256, vendor/README.md,
server-module/src/native_host_tests.rs; widened by `mr-touches` (a statement each holds turns false):
docs/DECISIONS.md, docs/refactors/account-checks.md.

## Measured before planning (2026-11-26, on 26e1e085)

- `cargo nextest run --locked -p monster-realm-module`: 1337 tests run, 1337 passed.
- Probe (scratch worktree `/tmp/lpw41-sb.h99MSA/probe`, never committed): 14 attribute flips (the 11
  below and three the plan then dropped, see plan-delta) plus a draft of the host code: 1338 of 1338 pass (the 1337 plus one probe test), the guard
  test `nh_vendored_crates_are_the_crates_io_release_plus_the_patch` included, with
  `vendor/native-host.patch` regenerated.
- `just release-module official` / `world` at the merge base (scratch worktree
  `/tmp/mr-lpw-41-base`): `52fcebcb39f1cf0a…` / `26d1b7dd51864751…`. The same two hashes come from
  the unchanged slice worktree (another absolute path, so the artefact does not depend on where the
  tree sits) and from the probe tree with every flip applied. A cold build takes about 20 s, a
  warm one under 1 s.

## What the vendored crate refuses natively at 2.16.1, and the flips

`ProcedureContext::new` is private; the one code path that builds a context is the exported
`__call_procedure__` (`vendor/spacetimedb/src/rt.rs:1395`), which is compiled natively already and
reads the procedure list `__describe_module__` publishes. The existing reducer trampoline
(`Fixture::run_as`) uses the same route for `__call_reducer__`. So no code is added to the copies:
the patch stays `#[cfg]` attributes only, in the form the guard test accepts (a whole-line
`#[cfg(A)]` becomes `#[cfg(B)] // monster-realm: was #[cfg(A)]`, with A and B equal on wasm32
under every feature assignment).

| # | File:line (2.16.1) | Original predicate | Patched | What it turns on natively |
|---|---|---|---|---|
| 1 | `spacetimedb/src/lib.rs:1599` | `target_arch = "wasm32"` | `not(all(feature = "test-utils", not(target_arch = "wasm32")))` | `ProcedureContext::database_identity()` reads the `identity` host function |
| 2 | `lib.rs:1612` | `all(not(feature = "test-utils"), not(target_arch = "wasm32"))` | `any()` | removes its panic branch |
| 3 | `lib.rs:1803` | `target_arch = "wasm32"` | `all()` | `ProcedureContext::try_with_tx` (and `with_tx`, which calls it) starts, commits and aborts through the host |
| 4 | `lib.rs:1862` | `not(target_arch = "wasm32")` | `any()` | removes its panic branch |
| 5-7 | `spacetimedb/src/http.rs:8, 10, 20` | `target_arch = "wasm32"` | `all()` | the imports `HttpClient::send`'s host branch uses (`read_bytes_source_as`/`_into`, `IterBuf`, `bsatn`) |
| 8 | `http.rs:543` | `target_arch = "wasm32"` | `all()` | `HttpClient::send` calls `procedure_http_request` |
| 9 | `http.rs:573` | `not(target_arch = "wasm32")` | `any()` | removes the branch that returns the "only available in wasm" error |
| 10-11 | `http.rs:621, 666` | `target_arch = "wasm32"` | `all()` | `convert_request`, `convert_response` |

Three items that path uses are gated `any(target_arch = "wasm32", feature = "unstable")`
(`http.rs:24` the wire-types import, `rt.rs:13` and `rt.rs:1742` `read_bytes_source_as`). They are
compiled natively already, because the workspace pins the crate with `unstable` on (the guard test
checks that line), so they are left as published and `vendor/README.md` says the native HTTP path
rests on that feature.

Sites 1-2 take the form the patch already uses for `ReducerContext::database_identity()` (its three
blocks would be two tail expressions under `all()`). `ProcedureContext::sleep_until`
(`lib.rs:1651, 1658`) is left as published: no criterion needs it, so it still panics natively and
the host defines no `procedure_sleep_until`. `spacetimedb-bindings-sys` is unchanged (its
`procedure` wrappers carry no gate). `vendor/PRISTINE.sha256` is unchanged (it records the
published files). No line number moves: each notice trails its own line.

`vendor/native-host.patch` is regenerated as the runbook's step 4 does (`diff -u --label a/<f>
--label b/<f>` per file, files in `LC_ALL=C` order: `spacetimedb-bindings-sys/src/lib.rs`,
`spacetimedb/src/http.rs`, `spacetimedb/src/lib.rs`, `spacetimedb/src/table.rs`; 38 notices, the 27
it has plus 11). The published files come from undoing the committed patch on a copy
and checking every file against the manifest; the runbook's "Check vendor/ against crates.io"
(download both `.crate` files, re-vendor in scratch, `diff -r`) is run once before the PR.

## The host (`server-module/src/native_host_tests.rs`)

Functional core / imperative shell: the store stays the one `Host` behind its mutex; the new state
is one snapshot (the rows and the write counts as a transaction found them), a map of byte
sources, and one per-run record held in a thread-local for the length of one `__call_procedure__`.

1. **A procedure trampoline**, registered beside the reducer one in `ensure_run_as_registered`
   through the public `rt::register_procedure::<(), (), ProcedureTrampoline>` (a hand-written
   `FnInfo`, as `RunAsTrampoline` is; no `procedure` attribute, which the reducer census refuses).
   It is procedure 0 of the fixture's definition. `Fixture::run_procedure` calls the shipped
   `__call_procedure__` with the caller's identity words, no connection (so `connection_id()` is
   `None`), the time, the INVALID args source and a result sink `bytes_sink_write` accepts. The
   body's panic is caught in the trampoline and re-raised in the test's frame, as `run_as` does.
2. **Transactions.** `procedure_start_mut_tx` keeps a copy of every table's rows and of the write
   counts and answers the run's time; `procedure_commit_mut_tx` drops the copy;
   `procedure_abort_mut_tx` puts both back (a subscriber is told nothing of an aborted
   transaction, so `writes_to` reads what it read before it). A start while one is open answers
   `WOULD_BLOCK_TRANSACTION`; a commit or abort with none open answers `TRANSACTION_NOT_ANONYMOUS`
   (the ABI's own codes). The crate's `try_with_tx` aborts on an `Err` and, through its drop
   guard, on a panic, so both reach the host's abort. An `#[auto_inc]` sequence is not rewound (a
   real one is not either) and `rows_read` keeps counting. A procedure that returns with a
   transaction still open (only raw `sys::procedure` calls can do that) has it aborted, and the
   run panics saying so.
3. **HTTP.** `procedure_http_request` decodes the BSATN `spacetimedb_lib::http::Request`, records
   `{method, url, body, timeout}` in the queue the run was given, and pops the next answer. A
   `while_waiting` closure on that answer runs first, outside the host lock, so it may seed or
   remove rows (or run a reducer); then the answer goes back as two byte sources (the BSATN
   `Response {headers: none, version: HTTP/1.1, code}` and the body, the INVALID source for an
   empty body, as the real host answers) or, for a stubbed error, as one source holding the BSATN
   `String` with the code `HTTP_ERROR`. It never touches the network: there is no client in the
   test binary to do it with. A request while a transaction is open answers
   `WOULD_BLOCK_TRANSACTION`.
4. **No answer left.** The function runs inside an `extern "C"` frame, where a panic aborts the
   process and no test could observe it. So it records the request, answers `HTTP_ERROR` to the
   procedure, and `run_procedure` panics in the test's frame once `__call_procedure__` returns,
   before it looks at the body's own result: `native_host_tests: the procedure sent `<METHOD>
   <url>` with no stubbed HTTP answer left` (the first such request). A panic inside a
   `while_waiting` closure is caught the same way and re-raised first. A run that sends 64
   requests with no answer left is a retry loop that would never return: the host aborts the
   process with a message, as it does for any call it does not model.
5. **Byte sources.** `bytes_source_read` and `bytes_source_remaining_length` serve the answer
   sources from a map (id -> bytes and cursor, removed once read to the end) beside the one JWT
   source; the copy-and-advance step is one helper both use.

### Contracts (the tester writes against these)

```rust
// all in server-module/src/native_host_tests.rs, pub(crate)

/// Who a procedure runs as. Either way `ctx.connection_id()` is `None`.
#[derive(Clone, Copy, Debug)]
pub(crate) enum Caller {
    /// A client: `ctx.sender()` is this identity.
    Sender(Identity),
    /// The database itself, as a scheduled procedure runs: `ctx.sender()` equals
    /// `ctx.database_identity()` (the fixture's module identity when the run starts).
    Database,
}

/// One HTTP request a procedure sent, as the host received it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub(crate) struct SentRequest {
    pub(crate) method: String,                 // "GET", "POST", ...: the HTTP method's own spelling
    pub(crate) url: String,                    // the request URI as sent
    pub(crate) body: Vec<u8>,                  // empty for a body-less request
    pub(crate) timeout: Option<TimeDuration>,  // the `http::Timeout` extension as sent; None when
                                               // unset. Recorded, never enforced: an answer is
                                               // immediate whatever it says.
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
    /// `at` (at or after the Unix epoch). Each transaction it opens reads `at` as its timestamp:
    /// the clock does not move while a request waits.
    /// Returns what `f` returns. Once the procedure has returned, the first of these that
    /// happened is raised here, in the caller's frame, as an ordinary panic:
    ///   1. a panic inside a `while_waiting` closure (its own payload);
    ///   2. a request that found no answer left: the message holds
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

A test-only procedure is a plain `fn(ctx: &mut ProcedureContext, ..) -> ..` (the shape a
`#[spacetimedb::procedure]` body has) called from the `f` closure. It reaches rows the way
`nh_scannable_writable_table_scans_counts_deletes_and_clears` does: a scratch table registered with
`fx.table_keyed::<u64, u64>("<name>", "id", |r| *r).writable().scannable()` and the
`spacetimedb::sys` wrappers (`table_id_from_name`, `datastore_insert_bsatn`,
`datastore_table_scan_bsatn`), so the file still names no schema accessor or row type.

Tests live in an inline `mod procedure_tests` at the end of `native_host_tests.rs` (the tester's
region; the host code goes above the "THE VENDORED CRATES" banner). Each test name leads with the
behaviour and ends in its criterion token (`_lpw41_1` … `_lpw41_4`), which the ledger CHECKs select.

## Red, then green

1. Tester writes `mod procedure_tests` from lpw-41.1 to .4 against the contracts.
2. Red A (compile): the tests alone do not build (the API is absent).
3. Red B (the real defect): with the host code in place and the 14 flips NOT applied, every test
   fails on the vendor's refusal (`ProcedureContext::try_with_tx() is only available in wasm …`,
   `procedure HTTP is only available in wasm …`). Recorded per test.
4. Green: apply the flips, regenerate the patch; the whole module suite passes, guard test included.
5. lpw-41.5: `just release-module official|world` at the merge base and at the head give the same
   two sha256s; watched differing once on a scratch edit that changes what wasm compiles.

## Acceptance ledger

- lpw-41.1 to .4: `cargo nextest run --locked -p monster-realm-module -E 'test(/_lpw41_N$/)'`, EXPECT
  the summary line with every selected test passed and none skipped, plus a `PASS` line per named
  test (names fixed once the tester delivers).
- lpw-41.5: one `node -e` launcher that builds both profiles with `just release-module` in the
  slice tree and in a detached worktree of the merge base (`/tmp/mr-lpw-41-base`), and prints one
  verdict line with the four hashes.

## Docs

- `vendor/README.md`: "Why the copies exist" and "What the patch changes" brought to the built
  state (the `http.rs`, `rt.rs` and procedure rows; `sleep_until` still refuses).
- `docs/DECISIONS.md`, entry "Server-module tests run on our own host ABI…": its last sentence says
  procedures still refuse natively. It is rewritten to the built state (touches-delta, by
  `mr-touches widen`). No new entry: the decision is unchanged, this slice does what it allowed.
- `docs/refactors/account-checks.md` §2 "Native tests" says the same; rewritten likewise if the
  widen is granted, else filed as a note.
- Comments in `native_host_tests.rs` that the change makes false: the EOF banner ("no transaction
  rollback is modelled"), the JWT banner ("this host serves ONE source"), the sink doc, the vendored
  crates banner.

## Not in this slice

- `sleep_until` natively; response headers on a stubbed answer; request headers in the record; a
  connection id or JWT on a procedure's context. lpw-23 holds `native_host_tests.rs` in its
  `touches:` and adds what its tests need.

## plan-delta

- Plan review (reviewer, red-team; 2026-11-26). Three flips dropped (`http.rs:24`, `rt.rs:13`,
  `rt.rs:1742`): with `unstable` on they select what they already select, so the patch is 11
  flips over two files of `spacetimedb`, not 14 over three.
- An aborted transaction restores the write counts as well as the rows (a subscriber is sent
  nothing of it).
- `HttpRequest` is named `SentRequest` (it sat beside `spacetimedb::http::Request` in a test's
  imports); `HttpQueue` has `new()` and no `Default`; the run's state is one thread-local.
- A procedure that returns with a transaction open, and a run of 64 unanswered requests, each
  fail loudly instead of confusing the next run or hanging.
- The lpw-41.5 launcher clears `CARGO_TARGET_DIR`, refuses a dirty tree on either side, and reads
  each hash from a path under the tree that built it.
- Not taken: the reviewer's "500 ms ceiling" (the host has none at 2.16.1, measured as row P5 of
  `docs/refactors/account-checks.md`); recording request headers, answering response headers, a
  clock that moves during a wait, a connection id, the host's loopback refusal, a drained-queue
  assertion. Each is a note for lpw-23, which holds this file in its `touches:`.
- Build (lens batch, 2026-11-26). A procedure that returns with a transaction open is not checked
  for, and a request or a second start while one is open is not refused: the crate's API cannot
  make any of the three (a transaction's body holds the context's only borrow), so each would be
  code no test reaches. The 64-request limit is gone: a second request with no answer left in one
  run is answered with a code the bindings panic on, in the procedure's own frame, so a retry
  loop ends there with an ordinary test failure.
- The tester delivered three times: 14 tests; one more for a panic inside `while_waiting`; then 7
  more and one extended, from a mutation run that found 9 wrong hosts the first 15 let through
  (identity word order, a body cut at 64 bytes, a one-table snapshot, panic precedence, three
  method spellings, two recording details). 22 tests in all.
- Red B: a rollback test proves its body ran (it reads its own write inside the transaction and
  panics with its own payload), because without the flips `try_with_tx` panics before the body
  and "keeps none" would hold for the wrong reason.
