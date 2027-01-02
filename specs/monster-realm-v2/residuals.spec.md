# Residuals — open follow-ups only

Open residuals only — a closed item's section is deleted; git history is the record;
categories/severity per standards/testing-tdd.md protected categories. When this file and the
append-only registry (mr-residuals.jsonl) disagree on category/severity, THIS file is the triage
record and wins.

New sections are written by `mr-gates residuals promote` from a DEFER that carried a
`[category/SEVERITY]` tag, and removed by `mr-gates residuals close` (or `residuals sweep
--apply`). Sections whose status says "carried by triage" descend from rb-* slices, so `promote`
refuses them by design (no follow-up chains): schedule them by HAND — fold into a milestone spec
or add a roadmap slice — and delete the section in that same doc-only PR. Every section carries
`EARS:` and `touches:` lines so a scheduled slice seeds a real acceptance ledger. Findings about
the checking apparatus are never tracked here.

<!-- PROMOTED SECTIONS APPEND BELOW THIS LINE -->

### rb-189 — one account keeps one character after the service changes its handle key
`touches: account-service/src/worldHandle.ts, account-service/src/worldHandle.test.ts, account-service/src/worldTicket.ts, account-service/src/worldTicket.test.ts, server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs, server-module/src/world_binding.rs, server-module/src/schema.rs, docs/account-service.md, docs/refactors/account-checks.md, docs/runbooks/account-service.md, ARCHITECTURE.md`
`after:` — · source: wr261211-c · residual: R-wr261211-c-REKEYFIRST
`category: data-integrity · severity: MED`

type: feature · tier: hard · size: M
closes: R-wr261211-c-REKEYFIRST
Evidence: `memory/projects/residual-reviews/rv-20270102t0432z.md`, cluster 1; lines are at game `5f69d9f2`.

**What is at stake.** A world knows an account by a handle the account service seals with a key. The runbook has the
operator change that key, with no wait and no warning about worlds (`docs/runbooks/account-service.md:189-195`). A player
who then opens a friends server from a second client, before the world has re-checked the first, is taken for
somebody new. They start again with no character. The two rows then stay apart: the later re-check of the first finds the
newer handle taken and leaves the row under the old one (`server-module/src/account_checks.rs:804-828`).

**What was measured.** Two throwaway tests on a scratch copy of `5f69d9f2`, both on the `open_join` test build:

- The first identity holds the row and a character. A second identity checks in with the same account under a newer key's
  handle. The check was accepted, two rows were stored, and the character stayed with the first identity.
- An identity that checks in again itself under the newer handle, before its re-check, is refused with "this identity
  already holds another account here".

Under the same key, the same move carries the character over, as lpw-42 built it.

**Design notes**
- The world cannot tell that two handles are one account. Only the service can: it keeps every key
  (`account-service/src/worldHandle.ts:41-45`).
- One way: the answer to a ticket also lists the account's handles in that world under the other keys. The
  module's reader ignores members it does not know (`server-module/src/account_checks.rs:260-268`), so an old world works with a
  new service; with a default, a new world works with an old service.
- The module then treats a row under any listed handle as the account's row: it replaces the handle, on the host's list
  too (`replace_on_allowlist`, `server-module/src/world_binding.rs:219`), and goes on as it does today.
- All the refusals of a move stay: the ticket's name must be able to carry one, and neither side may be in a battle or a
  trade. A refusal writes nothing.
- A listed handle needs the same checks as the answered one (`HANDLE_MAX_BYTES`, `server-module/src/account_checks.rs:91`). An
  answer that lists one that fails them is an answer that cannot be read.
- Accounts already split are out of scope: when more than one row exists for the account's handles, keep today's answer.
- For the owner, `add_to_allowlist` runs before anything is replaced (`server-module/src/account_checks.rs:742-746`), so a full
  list that holds the older handle would refuse its own owner.
- Under `Allowlist` a player with no account row and no admission row is refused before a ticket is sent
  (`server-module/src/access.rs:122-127`). That stays. Such a player gets in through the owner's relay.
- No table changes. In `schema.rs` and `world_binding.rs` only text does: it says a re-check alone puts a newer handle in an
  older one's place (`server-module/src/schema.rs:2174-2182`, `server-module/src/world_binding.rs:18-19`), as do
  `ARCHITECTURE.md:795-798` and `ARCHITECTURE.md:1058-1059`. A test holds part of the manifest's wording.
- `docs/account-service.md:956-961` says a new key "changes no account's standing". That is false today and true after this.

- **rb-189.1:** (R-wr261211-c-REKEYFIRST) WHEN an identity redeems a ticket, no row holds the answered handle, and one row of
  another identity holds one of the account's older handles, THE SYSTEM SHALL move the character and the row to the
  redeeming identity as it does under one key, store the newer handle, and leave one row for the account.

- **rb-189.2:** (R-wr261211-c-REKEYFIRST) WHEN the identity whose own row holds the older handle redeems the ticket itself, and
  no row holds the answered handle, THE SYSTEM SHALL accept it and put the newer handle on that row.

- **rb-189.3:** (R-wr261211-c-REKEYFIRST) WHEN a redeem is accepted and the host's list holds the account's older handle, THE
  SYSTEM SHALL put the newer handle in its place, whether or not the account had a row, also on a full list of 256, and
  the list SHALL not grow.

- **rb-189.4:** (R-wr261211-c-REKEYFIRST) WHEN a move from a row under an older handle is refused, THE SYSTEM SHALL give the
  reason the same move gets under one key and write no account row, list entry or character row. WHEN the answer lists no
  older handle, THE SYSTEM SHALL answer and write exactly what it does today.

- **rb-189.5:** (R-wr261211-c-REKEYFIRST) WHEN the service answers a ticket, THE SYSTEM SHALL list handles of that account in
  that world alone, one for each other key in the file. WHEN the file holds one key, the answer SHALL not have the member.

Tests: rb-189.1 to rb-189.4 by unit tests in `account_checks_tests.rs`, rb-189.1 to rb-189.3 seen red first; rb-189.5 in
`worldTicket.test.ts` with one key and with two. The tests that compare the whole answer use one key, so they stay as
they are. Lenses: `reviewer`, `red-team`, `reducer-security-auditor`.
