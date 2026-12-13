## lpw-43 — the server's own daily check, and an address that changes hands

Items: none

Spec: `specs/monster-realm-v2/M-local-play.spec.md` §lpw-43 (lpw-43.1 to lpw-43.6). Design: `docs/refactors/account-checks.md` §5.1 (3), §5.2, §5.5; `decision-defaulted:address-changes-hands=accept-narrowed-for-early-access`. Builds on lpw-42's move (#905).

### What changed

- `server-module/src/account_checks.rs`
  - The owner-only reducer `set_host_identity(who)` marks one `world_account` row (`is_host`), clears every other mark and arms one hourly row of the private `host_check_schedule`.
  - The scheduled procedure `host_account_check` (the database only) asks about the marked handle, and no other, once the last success is 23 hours old. It stores the answer and stamps the success by replacing the schedule row. A tick that gets no answer writes nothing, so the next one asks again.
  - Every stored answer also stores the address the service reports, in the private `world_egress`, one row per address family.
  - A redeem presents an `ip:` name only while no address of its family is stored, or the stored one is the name's own and under 25 hours old. A `spki:` or `dns:` name is always presented.
  - A ticket through an `ip:` name carries lpw-42's move only while the stored address confirms the name.
  - All four procedures ask at `ipv4.` or `ipv6.` in front of the profile's host when the world lists an `ip:` name of that family.
- `server-module/src/world_binding.rs`: `set_world_names` tells the host's check when the set of names changed. `is_world_name` is gone; its one caller reads the names together with the stored address.
- `scripts/verify-release-reducers.mjs`: `host_account_check` and `host_check_schedule: 'host_account_check'` allowed, and nothing else added.
- Schema artefacts: `PROTOCOL_VERSION` 9, regenerated bindings (`set_host_identity_reducer.ts`), wire-contract entry 9 (entry 8 plus one reducer), `table-schemas.json` (two tables appended), `client-callable-reducers.json` (one reducer), two `NotOwned` rows in the lifecycle manifest.
- `docs/DECISIONS.md`: "A private world checks an account itself…" states the host's own check and the address rule as built, with the reasons and the limits. "One character per account in a world…" states when an `ip:` name carries a move. The limits of "An attestation names the server…" say what a moved world still accepts. `docs/local-play.md`: the changed-hands row and the paragraph under it.

### Acceptance

Acceptance: 6/6 met, 0 deferred, 0 unmet — lpw-43 seed:77db43c93f0b9b15
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- server-module/src/accounts_tests.rs — red tests on the skeleton that adds the spec's two tables (world_egress, host_check_schedule) to schema::DATA_LIFECYCLE_MANIFEST: accounts_tests.rs pins the manifest at 73 tables and 25 NotOwned and holds the row-type registry every manifest table must be in; 5 tests fail: acct_nh::generated_table_set_equals_the_lifecycle_manifest_bt7_1, data_lifecycle_partition_matches_spec_section3, m22s6_not_owned_identity_exceptions_are_frozen, m22s6_table_row_registry_matches_manifest, tactical_manifest_entries_are_classified_and_only_summary_and_formation_exported_bt7_4
- evals/baselines/client-callable-reducers.json — named pin: evals/client-surface-privacy.eval.mjs check (D) holds the generated *_reducer.ts roster equal to this baseline, argument names and types included; the spec's new client-callable reducer set_host_identity(who) adds set_host_identity_reducer.ts to the bindings, so the eval fails until the baseline lists it

Each gate's CHECK is `cargo nextest run --locked -p monster-realm-module -E 'test(/_lpw43_N$/)'` with the exact passed count pinned: 15, 43, 2, 1, 35, 7 (103 tests). The finish phase added 20 tests, so four pinned counts rose (12→15, 35→43, 28→35, 5→7) and every gate was re-run.

### CI

- `just ci`: exit 0 at `f7618b73`, the PR head.
  - workspace nextest 3896 passed; `dev_reducers` 1605 passed; `load_test_zones` 3567 passed; `dev_issuers` `acs6_enforcing` 23 passed.
  - node:test doors 141, 100 and 47 passed, 0 failed. Evals 15 PASS, 0 FAIL (`bindings-drift`, `battle-schema-snapshot` at 75 tables, `client-surface-privacy`, `spacetime-type-snapshot` among them).
  - account service 2862 passed; client 7007 passed; `check-secrets` clean; observability validate 9 checks, 0 failed.
- In-diff mutation, the recipe remote CI runs (`just mutate-diff origin/master monster-realm-module`), run locally as six shards: 124 mutants, 116 caught, 0 missed, 0 timeouts, 8 unviable. Run at `233c36b2`; the two commits after it re-wrap one doc paragraph and move one constant declaration.
- Not run locally: the e2e job, gitleaks, cargo-audit (remote CI).

### Review lenses

| Lens | Result | Disposition |
| --- | --- | --- |
| reducer-security-auditor | PASS, nothing Critical, High or Medium | Low: the tick kept asking about a marked account that entered deletion: fixed. Info: the reducer skill says "no `std::net`" while `IpAddr` is used as a pure value type: filed (R-lpw-43-NOTE741038). Info: an owner who keeps renaming the world pushes the tick back: owner-only, accepted. |
| red-team (PoCs run in a scratch clone) | three Low, all proven; nothing higher | (1) A names change during the wait of a tick with no success yet was swallowed by the stamp: fixed, the success is stamped only when the world still asks over the family the request went over. (2) A name spelled `IP:` is always presented: by contract; the account service writes the lower-case form, so no ticket names it. (3) An answer reporting the other family's address leaves the asked family's row vouching: needs a check name that resolves to both families; recorded as a limit. |
| reviewer | merge after fixes | Major: the first-contact bullet of the DECISIONS entry still said every name is presented: rewritten. Major: the deletion state: fixed. Minor doc errors (a stale "three procedures", two sentences that left out the no-address case, a paragraph that contradicted its table row): fixed. Minor: a row stamped after "now" could refuse an honest ticket if a procedure's transactions carried its start time: they do not on the pinned host (below). Minor: `family_asked` beside `asked_family`: renamed `family_world_asks`. Nits: fixed, except one helper for parse-and-store (a redeem opens its transaction only for a usable address, so the parse stays outside it). |
| verifier (80 wrong implementations) | REJECT: 7 survived | Closed. A tester added 15 gap tests; all 7, and 6 more written for the new tests, were applied again in a scratch clone and each is killed by the test written for it. |
| simplify | one change | The two status constants stay together. No layer worth collapsing: the pure rules have several callers or are the functional core of a transaction read. |

The must-close survivor: with the owner gate widened to "the caller is `who`, or is the owner", the whole suite stayed green, because every non-owner test had one identity naming another. `a_non_owner_naming_itself_is_refused_and_nothing_is_written_lpw43_1` now kills it.

Tester runs of this phase (two, opus), verbatim: "Defects: None found" and "Defects: none". Their questions:

- "Does deletion during the wait leave the address stored? … I took that to include the deletion case and pinned the stored address." Built so.
- "Does the deletion check also block the stamp when the answer names no handle? I assumed 'nothing is stamped' covers every answer shape, but I only tested the same-handle and newer-handle answers." Built so, by one filter on the row before the stamp is judged; the no-handle shape is in not-verified.
- "The contract does not say whether replacing a row is one write or two, so case 5 checks the row's content only, not the count." Accepted.

### plan-delta

- The spec names no home for "the last success". It is `host_check_schedule.last_success_ms`, and the row is replaced (delete and insert), never updated. In the pinned host's source (tag v2.16.1, `crates/core/src/host/scheduler.rs`, `instance_env.rs`) an update of a scheduled row re-queues it at the call under the new row's hash, so a transaction that then aborts leaves a queue entry that matches no row, which the host drops with no reschedule. An interval row would stop ticking until the host restarts.
- The success is stamped only while the row that fired still holds the stamp the tick read, the row asked about is still the marked row as it stood, and the world still asks over the address family the request went over. Otherwise the next tick asks again.
- The host's check sends nothing while the marked account is pending deletion, and stores no status for one that entered deletion during the wait (its address is still stored). The spec is silent; a connection arms no re-check for such an account either.
- `set_host_identity` refuses, after the owner check, an identity whose account is pending deletion, a build that names no account service, and an identity with no `world_account` row (`that identity holds no account here`). The spec is silent on all three.
- Design §5.2's "the world asks the one whose family its `ip:` names use" is built here. A world whose `ip:` names are of both families asks over IPv4 and presents no IPv6 `ip:` name; lpw-43.5's "only while" allows the narrower rule.
- An answered name must be one the world presents when the answer lands, counted against the address that answer reports. So the answer that shows an address to be another's is refused (`the account service refused the ticket`), not stored, and a world whose requests leave from another address than its `ip:` name checks nobody in through that name.
- A redeem stores the answer's address in a transaction of its own, before the one that stores the account. Design §5.1 has one transaction for both, but a refusal aborts it and lpw-43.5 stores the address of every answer. No transaction is opened for an answer with no usable address.
- An address stamped after "now" vouches for nothing, and a last success after "now" is due: a clock that steps back fails closed. On the pinned host each transaction of a procedure carries the time it opened (`wasm_instance_env.rs`, `procedure_start_mut_tx`: `Timestamp::now()` after the lock is taken), so no order of honest transactions produces such a row. The plan's sentence that a procedure's transactions all carry its start time is true of the native test host only.
- An IPv4-mapped IPv6 address counts as the IPv4 address it carries, in a name and in an answer, as the account service folds it.
- `world_egress` is `NotOwned`: the world's own address, keyed by no identity.
- The marked row erased (unbind, drop, deletion, claim) leaves the schedule row ticking; a tick with no marked row sends nothing.
- The gating tests of lpw-43.1 to lpw-43.4 are a second test module, `server-module/src/account_checks_host_tests.rs`.
- The native test host aborts on a scan of an unregistered table, so the shared fixture of `world_binding_tests.rs` registers `host_check_schedule`, scannable and read-only. No assertion changed.
- A `set_world_names` call that stores the set the world already holds still deletes and re-inserts every `world_name` row, as before this slice; only the reset of the host's check depends on the set having changed.
- The write-isolation census refuses a function in an `impl` block that takes a reducer context, and a function passed by name to an iterator adapter. So the read of the names' standing is a free function (`name_standing`) and `asked_family` is a loop.
- `recheck_account` and `host_account_check` send and parse their handle check through one helper (`ask_about`); `store_recheck` is split into the row an answer lands on (`row_asked_about`) and the write (`store_status`), so the host's check judges its stamp on the rows as first read.

### touches-delta

- `server-module/src/account_checks_host_tests.rs` — new sibling test file of the declared `account_checks.rs`.
- Widened by `mr-touches`: `server-module/src/accounts_tests.rs`, `evals/baselines/client-callable-reducers.json` (reasons in Acceptance).

### boyscout-delta

- `server-module/src/account_checks.rs` (`recheck_account`'s doc comment, 3 lines) — it said any caller but the database gets `REJECT_NOT_DATABASE`; a build that names no account service answers first.

### decisions

No new entry. Three entries of `docs/DECISIONS.md` are rewritten in place to the built state (the spec's DoD): "A private world checks an account itself: a one-use ticket at first contact, then the account's handle" (the host's own check, the world's address, why the schedule row is replaced, the defaults the operator may overrule), "One character per account in a world…" (when an `ip:` name carries a move) and the limits of "An attestation names the server as the player's own software authenticated it". One count in the observability entry is corrected (four procedures).

### follow-ups filed

- R-lpw-43-NOTEED17D6 (gameplay/MED): once its stored address is stale or differs, a world withholds its `ip:` name, and a ticket under that name is refused, spent and refreshes nothing; with no marked host and no returning player the world stays closed to first contact through that name. Widened this phase: it also holds for a world that lists a `spki:` or `dns:` name beside the `ip:` one. The fix changes lpw-43.5's rule.
- R-lpw-43-NOTE4D9A1A (security-privacy/LOW): the client-surface privacy check's hidden-type roster lacks `WorldEgress` and `HostCheckSchedule`; its script is outside this slice's files. The Rust census proves both tables private with no view over either.
- R-lpw-43-NOTE741038 (loop-ops/LOW): `ARCHITECTURE.md`'s module table, `docs/refactors/account-checks.md` §5.1 and §5.5 and the reducer skill's "no `std::net`" do not state the built module; all three are outside this slice's files.
- Note n3: the as-built points where the spec text is silent or narrower, for the spec's Build notes.

### comment-scan

FLAGGED 1 at `f7618b73`, answered: `docs/local-play.md:1127` carries `R-lpw-19-CHANGEDHANDS`. The line is one row of a table and this slice rewrote two of its cells; the id stood in the row before, the row above it carries the same one, and it names the residual that tracks the cases the row still lists as open.

### not-verified

- Whether the pinned host re-queues an updated scheduled row as its source reads: taken from the source at tag v2.16.1, not measured on a running host. The slice avoids the case by never updating the row.
- That each transaction of a procedure carries the time it opened: read in the same source, not measured.
- The hourly tick on a published module: the native test host runs the procedure as the scheduler would call it and runs no scheduler.
- A request to `ipv4.<host>` or `ipv6.<host>` from a published module: the native host stubs HTTP.
- An answer that names no handle, landing for an account that entered deletion during the wait: the tests cover the same-handle and newer-handle answers.

### risks

- A world behind NAT, a proxy or a VPN never confirms its `ip:` name and checks nobody in through it, the first redeem included. Design §5.5 names the limit; `spki:` and `dns:` names are unaffected.
- After a success the host's check asks at 23 and 24 hours; two failed asks let the stored address lapse at 25 hours, and the world then withholds its `ip:` name until an answer lands.
- A deployment whose `ipv6.` check name has no record: a world whose `ip:` names are IPv6 only can check nobody. A check name that resolves to both families can report the other family's address, which leaves the asked family's row vouching for up to 25 hours. The runbook has the operator verify both.
- The first-contact budget (30 redeems a minute, as before this slice) bounds what strangers make a world send; if the account service's limit for the world's address is lower, a flood could fail the host's check until the `ip:` name lapses (red-team, not testable here).
- The host mark moves with the handle when a character moves to another identity of the same account, and nothing clears it but naming another identity or erasing the row.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
