## lpw-23 — a world checks a player's account itself

A single-player or friends world now asks our account service itself whether a player's account owns the game: at first contact by a one-use ticket, and again at each later connection by the account's handle. The answer lives in a new private table, `world_account`, and that row (not an attestation binding) is what entitles and, under `Allowlist`, admits.

Spec: `specs/monster-realm-v2/M-local-play.spec.md` § lpw-23 (harness). Base: `c8651a08`.

### What changed

- **`server-module/src/account_checks.rs` (new).** Tables `world_account`, `world_check_budget`, `recheck_schedule` (all private), the view `my_world_account`, and three procedures:
  - `check_account(ticket)`: refuses a ticket that is not 43 base64url characters, and the 31st redeem in a minute, without sending anything; otherwise posts the ticket, the world's names and its database identity to `/world/check` under a 3 s timeout and stores the answered handle and entitlement in one transaction that reads again every row it decides on. Returns `Result<bool, String>`.
  - `check_account_for(who, ticket)`: the same, relayed by the world's owner for an identity the rule has not admitted.
  - `recheck_account(row)`: scheduled, database only. Presents the stored handle and stores the answer; a newer handle replaces the old one in `world_account` and `world_allowlist` in the same transaction.
- **Connect.** `on_connect` arms one re-check for an identity whose row was last checked 10 minutes ago or more, and stamps the row as it arms.
- **What reads the row.** `accounts::entitled` reads `world_account`; `access::is_admitted`, the `Allowlist` seeding and `set_world_allowlist` use handles. `unbind_world_account` and the owner's `drop_world_binding` erase the row (and withdraw the admission row when one went); the deletion cascade and the guest claim erase it; the data export includes the caller's own row.
- **Build profile.** `BuildProfile::world_check_url`: none for `official`, `conflict` and `default` (every procedure refuses as its first statement); the production placeholder for `world`; `hosted-dev` for `test` and `dev-enforcing`.
- **Guards on the surface.** `findDefinitionViolations` refuses any procedure but the three and any schedule but the module's 15. The reducer census accepts a `procedure` attribute only in `account_checks.rs` and reports each procedure's writes, which the tests pin exactly.
- **Wire.** `PROTOCOL_VERSION` 5 → 6, bindings regenerated (two procedures, one view), `wireContract.json` entry 6 appended (pure addition). The wire contract gained a rule for procedures.
- **Evals.** `client-surface-privacy` pins the procedure surface and hides the handle outside `my_world_account`; `table-schemas.json` and `client-visible-tables.json` regenerated or extended; `account-e2e` seeds one `world_account` row and follows it through the export and the cascade on a real host.
- **Removed (dead once nothing reads a binding):** `world_binding::{trusted_binding, bound_entitled, bound_accounts, counts_under}`. lpw-15's tables, views and reducers stay for lpw-33.

### Acceptance

Acceptance: 11/11 met, 0 deferred, 0 unmet — lpw-23 seed:c3ce7acd91644af3
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- client/src/net/wireContract.ts — named pin: client/src/net/wireContract.ts readWireEntry throws 'the bindings declare procedures … which it has no rule for' (lines 187-190) and wireContract.test.ts 'refuses bindings that declare a procedure [lpw-25.1]' pins it; lpw-23 declares check_account and check_account_for, so the live wire-contract test cannot pass until the contract gains a procedure rule (lpw-25 build note 4: the slice that adds one extends it)
- client/src/net/wireContract.test.ts — named pin: client/src/net/wireContract.ts readWireEntry throws 'the bindings declare procedures … which it has no rule for' (lines 187-190) and wireContract.test.ts 'refuses bindings that declare a procedure [lpw-25.1]' pins it; lpw-23 declares check_account and check_account_for, so the live wire-contract test cannot pass until the contract gains a procedure rule (lpw-25 build note 4: the slice that adds one extends it)
- ops/observability/README.md — named reference: ops/observability/README.md:8 repeats the docs/DECISIONS.md entry title 'Observability: the module never times itself or calls out', which lpw-23's DoD has me rewrite (the module now calls the account service), so the pointer must follow the new title

`just ci`: green on head `4bba6623` (exit 0, 15 of 15 evals pass, bindings-drift clean). Two earlier runs on the same head stopped at `account-test` on the known `deployment.test.ts` Docker port-forward refusal (`ECONNREFUSED` on OIDC discovery; a different test each time); this slice changes nothing under `account-service/` or `ops/auth/`. A full run on the previous commit (`1d26c271`, code identical, docs differ) was also green.

Tests: 1,430 server-module tests (69 new for the criteria), 99 wire-contract tests, 16 definition-check tests. Red proof: 61 of the first 64 new tests failed on an inert skeleton; the 3 negative guards, and every later addition, were proven with hand-written mutants: 26 of 27 killed. The survivor charges the budget before the gates inside one transaction, which is equivalent: a refusal aborts the transaction, so no charge can remain.

Items: none

### touches-delta

- `client/src/net/wireContract.ts`, `client/src/net/wireContract.test.ts` (widened): the wire contract refused any bindings that declare a procedure, and lpw-25 left the rule to the slice that adds one.
- `ops/observability/README.md` (widened): its rule heading repeated a decision title that is now false.
- Sibling tests of declared files only otherwise.

### boyscout-delta

- `server-module/src/lib.rs:1-14` — the header named crate 2.8.1 and omitted `on_connect` from the lifecycle list.

### plan-delta

- The plan was written by the orchestrator, then reviewed by `reviewer` and `red-team`; no `planner` run.
- Under the budget warning the artifact lens batch was `reducer-security-auditor` + `reviewer`. The reviewer also adjudicated every test deletion in place of a `verifier` run; the gates were run by the orchestrator and recorded by `mr-gates check`. The artifact red-team was replaced by the 27 mutants above. `desync-guard` does not apply (the only `game-core` change is the protocol number). `/simplify` ran inline.
- lpw-23.2 as built: `check_account` refuses at 30 redeems a minute; the owner's relay counts in the same row and is never refused by it (plan red-team: free identities in an `Open` world could otherwise starve the host's own relay). Filed as a spec note.
- lpw-23.5 as built: arming stamps `checked_at_ms`, so an identity is asked about at most once in 10 minutes whatever the run does (security lens, MED: the host spends the one-shot row before the run ends and a failed run stores nothing, so a reconnect loop sent one request per connection). `checked_at_ms` therefore means "last asked". An identity pending deletion arms nothing.
- Spec note n1 is built here: a guest claim erases the retired guest's `world_account` row, and `drop_world_binding` erases a named identity's row.

### decisions (`docs/DECISIONS.md`)

- Rewritten whole: "A private world checks an account itself: a one-use ticket at first contact, then the account's handle" (was "A private world verifies an account by a per-world attestation…").
- Amended to the built state: "The attestation is signed with Ed25519…", "The official build holds no attestation key…", "A world that is not open refuses an unadmitted identity…", "Ownership is enforced unless a dev feature switches it off", "Every player must own the game on Steam, for now", "The crate's `unstable` feature is on…", and "Observability: the module never times itself or sends a signal out" (retitled).
- No entry in st-16's range ("Bounded client prediction" to "Integer pixel scaling") is touched; `ARCHITECTURE.md` changes are two table rows.

### Lens findings

| Lens | Finding | Disposition |
| --- | --- | --- |
| plan red-team | budget starvation reaches the owner | relay exempt from the refusal |
| plan red-team | stale re-check overwrites a newer answer | re-check skips a row whose handle or check time changed |
| plan red-team / reviewer | allowlist replace collides on an already-listed handle | insert only when absent |
| plan red-team | newer handle held by another identity discards the answer | standing stored on the old row |
| security (MED) | reconnect loop sends unlimited re-checks | arming stamps the row |
| security (LOW) | re-check armed for an identity pending deletion | arms nothing |
| reviewer | return types filed as client-sent in the wire contract | a return's types are server-sent (strict) |
| reviewer | `keeps_no_account` untested on the `world` profile; one vacuous legacy test | tests added / fixed by the tester |
| reviewer (docs blocker) | three decision entries still described the attestation era | rewritten |
| reviewer | drop the sort in `admitted_handles`; merge the unbind/drop refusal block | not taken: marginal, and the sort keeps the output deterministic |

Test deletions (17, all in files this slice declares) were adjudicated by the reviewer: each lost its subject (a handle belongs to one identity; a binding grants nothing) and names a surviving test. Flagged as weaker but acceptable: the renamed `lpw22_6` unbind tests no longer drive "checks in again, then joins" in one test (covered by `lpw23_1` + `lpw23_7` together).

### comment-scan

3 findings, all the word "retired" in `server-module/src/accounts_tests.rs` (8190, 8192, 13450): "the retired guest" is the domain term for the guest identity a claim retires, used throughout the module and its docs; it describes current behaviour, not history.

### Risks

- Until lpw-42, a second identity presenting the same account is refused, so a browser player (new identity each session) is refused at its second session unless the owner drops the first row. The spec ships lpw-42 before anything is deployed.
- In an `Open` world free identities can spend the 30-a-minute budget and delay newcomers (accepted by the design record); the owner's relay still works.
- The `test` and `dev-enforcing` builds name `hosted-dev`, so a dev server's `check_account` sends real requests there (at most 30 a minute, plus one re-check per known identity per 10 minutes).
- Follow-up filed (R-lpw-23-NOTE103079, security-privacy/MED): the owner has no call that withdraws a bare admission row, so closing a flooded `Open` world does not put the flooders out. This predates the slice.

### not-verified

- The procedures against a real host and a real account service: every criterion is proven on the native test host with the service's answers stubbed (lpw-41). The host refuses a request to loopback, so a local end-to-end needs the network-namespace rig or `hosted-dev`. The 3 s timeout is asserted as sent, never as enforced.
- `just release-module official|world` artefacts were not built in this run; the `world` and `official` feature sets were compiled and linted, and `just module-definition` passed on the default build.
- Remote CI (gitleaks, cargo-audit, the e2e job).

🤖 Generated with [Claude Code](https://claude.com/claude-code)
