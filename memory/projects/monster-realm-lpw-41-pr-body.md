## lpw-41 — the native test host runs procedures, with the HTTP answer stubbed

Spec: `specs/monster-realm-v2/M-local-play.spec.md` §lpw-41 (harness repo). Residual: R-lpw-35-NOTE894961.

### What changed

A native test can now run a procedure: `Fixture::run_procedure(caller, at, &mut http, |ctx| …)` hands the closure a real `ProcedureContext`, as a sender or as the database, at a chosen time. Nothing in the published module changes: both release artefacts hash the same at the merge base and at this head (below).

- **Vendored crate** (`vendor/spacetimedb/src/lib.rs`, `src/http.rs`, `vendor/native-host.patch`): 11 more whole-line `#[cfg]` flips, each with its `// monster-realm: was …` notice, so that off wasm `ProcedureContext::database_identity()`, `try_with_tx` (which `with_tx` calls) and `HttpClient::send` call the host instead of refusing. The patch now holds 38 flips (27 + 11). `vendor/PRISTINE.sha256` is unchanged. `sleep_until` is left as published and still refuses natively.
- **Test host** (`server-module/src/native_host_tests.rs`):
  - A trampoline procedure, registered beside the reducer one, is run through the shipped `__call_procedure__` entry point. No `procedure` attribute is used.
  - `procedure_start_mut_tx` / `_commit_` / `_abort_`: an aborted transaction puts back every table's rows and the write counts (`writes_to`), so a rolled-back write reads as never sent.
  - `procedure_http_request`: records each request as a `SentRequest {method, url, body, timeout}` in the test's `HttpQueue` and answers it with the queue's next `HttpAnswer` (`status(code, body)` or `error(text)`). `HttpAnswer::while_waiting(closure)` runs test code while the procedure waits. The test binary holds no HTTP client.
  - A request with no answer left gets an `Err` and fails the test once the procedure returns, with `the procedure sent `<METHOD> <url>` with no stubbed HTTP answer left`. A second one in the same run stops the procedure at that request, so a retry loop cannot hang a test.
- **Docs**: `vendor/README.md`, the `docs/DECISIONS.md` entry "Server-module tests run on our own host ABI…" and `docs/refactors/account-checks.md` §2 now describe procedures running natively.

### Acceptance

Acceptance: 5/5 met, 0 deferred, 0 unmet — lpw-41 seed:cd26f3a78e987e9e
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- docs/DECISIONS.md — named statement: docs/DECISIONS.md:1538 ('Procedures still refuse natively, so a native test of one adds more such attributes') is false once this slice lands; the entry is rewritten to the built state
- docs/refactors/account-checks.md — named statement: docs/refactors/account-checks.md:154-159 ('The vendored crate's native branches refuse a ProcedureContext ... A native test of a procedure therefore needs a cfg edit') is false once this slice lands

| Gate | Check | Evidence at 927081e2 |
|---|---|---|
| lpw-41.1 | `cargo nextest run --locked -p monster-realm-module -E 'test(/_lpw41_1$/)'` | `6 tests run: 6 passed` |
| lpw-41.2 | the same with `_lpw41_2` | `5 tests run: 5 passed` |
| lpw-41.3 | the same with `_lpw41_3` | `4 tests run: 4 passed` |
| lpw-41.4 | the same with `_lpw41_4` | `2 tests run: 2 passed` |
| lpw-41.5 | builds `just release-module official` and `world` in the slice tree and in a detached worktree of the merge base, compares the sha256s | `SAME-WASM` |

**lpw-41.5, the two artefacts' hashes** (merge base 26e1e085, head 927081e2):

| Profile | sha256 at the merge base | sha256 at the head |
|---|---|---|
| `official` | `52fcebcb39f1cf0a4fb8226778b231bdb146d97ad3051be343943c6eed53af6f` | `52fcebcb39f1cf0a4fb8226778b231bdb146d97ad3051be343943c6eed53af6f` |
| `world` | `26d1b7dd51864751ebbf06f4b0bb3a95a033a65a372278dd78bb47f71bc8e9d0` | `26d1b7dd51864751ebbf06f4b0bb3a95a033a65a372278dd78bb47f71bc8e9d0` |

The check was watched failing once: a scratch commit that changes one reducer's error text gave `official f6f0accf…` and `world ba5225dd…` and the verdict `DIFFERENT-OR-DIRTY-WASM` (never pushed).

### Verification

- **`just ci`**: green at 927081e2, clean tree, run directly (`CI-EXIT=0`, 6.5 min). Rust: 3675 / 1377 / 3346 / 21 tests passed across the four nextest runs; account service 885 of 885; client 6952 of 6952; 15 of 15 evals; `check-secrets` clean; observability 9 of 9.
- **Module suite**: 1359 of 1359 (1337 on master plus the 22 new tests). Clippy (`--all-targets --all-features -D warnings`) and rustfmt clean.
- **Red, twice.** (A) The tester's tests alone did not compile: 67 errors, each an unresolved `Caller` / `HttpQueue` / `HttpAnswer` / `SentRequest` / `Fixture::run_procedure`. (B) With the host code in place and the 11 flips absent, 14 of 14 failed on the vendored crate's refusal (`ProcedureContext::try_with_tx() is only available in wasm…` or `procedure HTTP is only available in wasm…`). The later tests were each watched failing: the `while_waiting` panic test on the unpatched crate, the round-3 tests on the mutants below.
- **Mutation run** (red-team, 39 wrong implementations of the host): 25 killed by the first 15 tests, 9 real survivors. The tester added 7 tests and extended one; all 9, and the 5 mutants whose code changed since, are now killed (14 re-run at this head: 14 killed). Still surviving, each judged not worth a test: an empty body sent as a non-INVALID empty source and the remaining-length cursor (a procedure cannot tell either apart), a clock that moves with table contents (the time tests run on empty tables), and the out-of-range status assert.
- **Vendor provenance**: the runbook's "Check vendor/ against crates.io" was run: both `.crate` files at 2.16.1 match the index `cksum` and `PRISTINE.sha256`, and the packages plus the patch are `diff -r`-identical to `vendor/`. The guard test `nh_vendored_crates_are_the_crates_io_release_plus_the_patch` passes; reverting any one of the 11 flips fails the build.
- **No socket**: `a_request_to_a_listening_local_port_gets_the_stub_and_opens_no_socket_lpw41_1` binds a local listener, sends the request to it, and asserts both that the stubbed answer arrived and that nothing connected. A mutant host that connects first is killed by it.

### Lenses

- **Plan** (reviewer, red-team): three flips dropped as redundant with `unstable` on (11, not 14); aborted transactions also restore the write counts; `SentRequest` named so it does not sit beside `spacetimedb::http::Request`; the hash check hardened against a shared target dir and a dirty tree. The reviewer's "500 ms HTTP ceiling" blocker does not hold at 2.16.1 (row P5 of `docs/refactors/account-checks.md`).
- **Code** (reviewer): no blocker. Fixed: one false sentence in the DECISIONS entry ("the same attributes" → "more such attributes"), the retry-loop guard redesigned without a process abort, a redundant `Option` and a check of a constant return removed, two comments corrected.
- **Red-team**: no wrong behaviour in the shipped code; the test gaps above, now closed. No flip found that the guard accepts and that changes the wasm.
- **reducer-security-auditor**: PASS. Nothing test-only reaches the wasm; all 11 flips agree with the original on wasm32 under every feature set; the module declares no procedure and makes no outbound call.
- **desync-guard**: PASS. No `game-core`, `client-wasm`, client or non-test server file changed; `client-wasm` does not pull the `spacetimedb` crate.
- **verifier**: PASS. Re-ran the suite, the five ledger checks, red B on four criteria and two mutants by hand; confirmed no implementer commit edits inside the tests' module.

### Tester findings

- **Defects**: none reported.
- **Questions**, answered: rows come back from a rollback in their original order (the host restores the stored vector, and the tests assert order); `datastore_clear` is not counted by `writes_to` (so on master; noted for lpw-23, not changed here); "a transaction left open" was dropped from the contract (the crate's API cannot leave one open).

### For the supervisor

- **Gate lpw-41.5 needs `/tmp/mr-lpw-41-base`** (a detached worktree of the merge base, with warm release builds; the check recreates it if missing, about 40 s cold). After the merge the check compares the merge commit with its parent.
- **Spec note n1** (`mr-gates notes list --slice lpw-41`): the Fixture's API and its limits for lpw-23, lpw-42 and lpw-43.
- **A false green caught and corrected during the build**: a probe worktree had built into the slice's `target/`, so the first red-B run read 14 of 14 passing on the probe's patched crate. After `cargo clean -p` of the three packages it read 0 of 14. Every scratch tree since built into its own `target/`.
- **Scratch left in `/tmp`** (recursive deletes are blocked): worktrees `/tmp/lpw41-sb.h99MSA/probe`, `/tmp/lpw41-sb.h99MSA/review` and `/tmp/mr-lpw-41-base` (remove with `git worktree remove`; keep the last until this merges); plain directories `/tmp/lpw41-sb.h99MSA`, `/tmp/lpw41-regen.NOReHU`, `/tmp/lpw41-regen.qrRxp6`, `/tmp/lpw41-crates.pZh2yh`, `/tmp/lpw41-rt2.7AI1ta`, `/tmp/lpw41-vf`, `/tmp/tmp.pqOgKvj3tO`.

plan-delta:
- 11 flips over two files of `spacetimedb`, not the 14 over three first planned.
- An aborted transaction restores the write counts as well as the rows.
- `HttpRequest` became `SentRequest`; `HttpQueue` has `new()` only; the run's state is one thread-local.
- Not built, as unreachable through the crate's API: a check for a transaction left open, and the host's refusal of a request or a second start while one is open.
- The retry-loop guard is a second unanswered request stopping the procedure, not a 64-request limit that aborted the process.
- Three tester deliveries (14, then 1, then 7 and one extended): 22 tests.

touches-delta: `docs/DECISIONS.md` and `docs/refactors/account-checks.md` (both widened, reasons above). No new decision entry: the decision is unchanged, and this slice does what its last sentence allowed.

boyscout-delta:
- `server-module/src/native_host_tests.rs:1135, 1636` and `:1175-1180` — `run_as_on` and `call_view` built the four identity words with the same two lines `run_procedure` needs; one `identity_words` helper serves all three.
- `server-module/src/native_host_tests.rs:811-813, 822-823` — the reducer banner said `__call_reducer__` is the only code that builds a `ReducerContext`, and its clock bullet named two of three entry points.
- `server-module/src/native_host_tests.rs:1924` — the sink doc said two sinks, both discarded; there are four, two of them kept.

comment-scan: CLEAN.

Items: none

not-verified:
- Remote CI's gitleaks, cargo-audit and e2e jobs (not run locally). No client, reducer or schema file changed.
- The vendored crate's native build with its `test-utils` feature on (an optional dependency is not available offline). The workspace does not enable it.
- Two host behaviours rest on the crate's own code rather than on a real host run: the empty body answered as the INVALID source (`vendor/spacetimedb/src/http.rs:555`), and a transaction's timestamp being the procedure's `at` (a real host answers the time the transaction starts).
- Under plain `cargo test` (one process), three tests outside this slice fail by design (they say they need nextest); the 22 new tests pass there too.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
