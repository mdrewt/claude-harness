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
  `ARCHITECTURE.md:795-798` and `ARCHITECTURE.md:1053-1054`. A test holds part of the manifest's wording.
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

### rb-190 — a friend whom the world stops letting play is told so
`touches: client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/shell/menu.ts, client/src/shell/menu.test.ts, client/src/shell/frames.ts, client/src/shell/frames.test.ts, client/src/ui/contextStack.ts, client/src/ui/contextStack.test.ts, client/src/main.signInGate.test.ts, client/src/main.worldAccount.test.ts, ARCHITECTURE.md`
`after:` — · source: lpw-36 · residual: R-lpw-36-NOTE8B3F8A
`category: ux-a11y · severity: LOW`

type: feature · tier: routine · size: M
closes: R-lpw-36-NOTE8B3F8A, R-lpw-24-NOTE4F1CBB, R-acs-18-NOTE296A14
Evidence: `memory/projects/residual-reviews/rv-20270102t0432z.md`, cluster 2; lines are at game `5f69d9f2`.

**What is at stake.** A world asks the account service about a returning player again just after they connect, when its
last answer is ten minutes old or more (`server-module/src/account_checks.rs:568-580`). If the answer is that they do not own
the game, every reducer a player plays through refuses them from then on (`server-module/src/access.rs:136-153`). By then the
player is in the world. Their character stops answering, and nothing on screen says why. The screen that should say it
is the world's gate: the menu's frame, held in front of play, with one sentence. When a gate does open, a screen
reader is likely to say the frame's name and not that sentence. An earlier review held these rows back because no friend
could sign in from a browser; acs-16 to acs-18 have built that.

**Scope.** A `local` or `private` world, in a client that can ask for a ticket. A client that cannot shows a refused join
through the official server's sign-in gate instead, and that stays as it is.

**Design notes**
- The player's own row in `my_world_account` is enough. A world build reads nothing else to decide whether someone may
  play (`server-module/src/accounts.rs:1079-1090`), so following the row covers a refusal from every reducer at once, before one
  is sent. The client need not match `ownership required` outside the join. The official server decides from the
  connection's token, which cannot change while it is connected.
- A row that leaves with no move row is not "not owned": it goes when the character is erased with it, or when there was
  none (`server-module/src/world_binding.rs:318-324`). Raise nothing for it.
- A development build can let in a player whose row says not owned (`open_join`, or a login token;
  `server-module/src/accounts.rs:1079-1090`). The gate would then stand before a player nobody refuses. That is accepted there,
  unless a test that runs such a build shows it matters.
- **The next batch would take the gate down.** `lowerGateOnJoin` runs on every batch and reports `joined` while the
  player's own row is in the store (`client/src/shell/menu.ts:369-373`), and `joined` lowers every phase but `moved`
  (`client/src/net/worldTicket.ts:376-377`). A gate raised during play has to survive that. `worldTicket.test.ts` holds today's rule
  and changes with it.
- The view has no primary key, so a change arrives as a delete and an insert in either order
  (`client/src/net/connection.ts:948-953`). Judge from the cache once the batch is in, never inside one callback.
- When a character moves to another client, its account row leaves in the same transaction that adds the move row. The
  move's sentence has to win, as `worldEntryFor` already decides (`client/src/net/worldTicket.ts:323-326`).
- `entitled` lowers the gate from every phase (`client/src/net/worldTicket.ts:372-375`). Report it on a change to owned, never
  on every batch.
- **A battle or a conversation would take the gate away too.** The gate's frame stops moves and clears what is held only
  while it is on the stack. `reconcile` drops it when a battle starts or ends and during a conversation
  (`client/src/ui/contextStack.ts:263-270`), and nothing shows it again, because its phase has not changed
  (`client/src/shell/menu.ts:353-356`). A gate that is up has to be exempt.
- `showSignInGate` says its line with `announceNow` (`client/src/shell/menu.ts:322`). `queueNotice` is how a line is said clear
  of a frame's label. It holds one line (`client/src/ui/statusModel.ts:220-224`), so a toast queued just after still replaces
  it; that stays. Tests that count the direct call change: `saidCount` in `menu.test.ts` and in `main.signInGate.test.ts`, and the
  acs-18.5 tests of `menu.test.ts` that fix the order.
- `ARCHITECTURE.md:889-894` and `ARCHITECTURE.md:2026-2030` say the client reads its own rows at each applied snapshot. They
  change with this. acs-19 (#1195) changes lines beside the second: merge `origin/master` before the PR is opened,
  and keep both changes.
- Out of scope: R-acs-18-NOTEC39833 (once let in, the page does not ask the world's door again; the door remembers whom it
  let in, and that has to be settled first) and R-acs-17-NOTEEA86F9 (a ticket that was not spent is dropped; the repair is in
  `bindTicket.ts`, which acs-19 is changing).

- **rb-190.1:** (R-lpw-24-NOTE4F1CBB, R-lpw-36-NOTE8B3F8A) WHEN the own `my_world_account` row says not owned, because it turned
  while the player is connected or already did at a snapshot, THE SYSTEM SHALL raise the not-owned gate that a refused join
  raises, once, and SHALL keep it on screen through later batches while the row says not owned, a battle or a conversation
  that starts, goes on or ends included.

- **rb-190.2:** (R-lpw-24-NOTE4F1CBB) WHEN that row turns back to owned, THE SYSTEM SHALL lower the gate, and SHALL join when the
  identity has no player row.

- **rb-190.3:** (R-lpw-24-NOTE4F1CBB) WHEN the own account row leaves and a move row arrives in one batch, in either order,
  THE SYSTEM SHALL show the moved gate and no other. WHEN that move row leaves and the account row is back and owned,
  because another page of the same identity checked in, THE SYSTEM SHALL lower it.

- **rb-190.4:** (R-lpw-36-NOTE8B3F8A) WHILE that gate is up, THE SYSTEM SHALL send no `enqueue_move`, a direction held as it came
  up and a press after a battle ended under it included. The one `release_move` owed for the held direction may still go.

- **rb-190.5:** (R-acs-18-NOTE296A14) WHEN a gate opens its frame, THE SYSTEM SHALL have the live region say the gate's line
  once, after the frame's own label, and a repaint that does not change the line SHALL say nothing.

Tests: unit tests in the files above, each seen red first; rb-190.1 and rb-190.4 with a batch after the gate is up, with a gate
raised over a battle that then ends, with one raised in a conversation, and with a snapshot that holds both a not-owned
row and the own player row; rb-190.3 with the two rows in both orders; rb-190.5 through the frame pump, not the direct call.
Lenses: `reviewer`, `red-team`.
