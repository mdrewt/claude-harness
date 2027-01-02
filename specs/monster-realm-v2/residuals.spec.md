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

### rb-195 — a player cannot erase or export their world binding on a world build (from lpw-15 NOTEF43B6E, deferred 2026-11-22)
`touches: client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/shell/account.ts, client/src/shell/account.test.ts, client/src/shell/commands.ts, client/src/shell/commands.test.ts, client/src/shell/menu.ts, client/src/shell/menu.test.ts, client/src/shell/session.ts, client/src/shell/session.test.ts, client/src/ui/screens/types.ts, client/src/ui/battlePolicy.ts, client/src/ui/battlePolicy.test.ts, client/src/ui/contextStack.test.ts, client/src/main.dispatch.test.ts, client/src/ui/privacyModel.ts, client/src/ui/privacyModel.test.ts, client/src/ui/privacyBanner.ts, client/src/ui/privacyBanner.test.ts, client/src/ui/privacyView.ts, client/src/ui/privacyView.test.ts, client/src/ui/privacyView.i18n.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/main.ts, client/src/main.privacyWiring.test.ts, client/src/main.worldAccount.test.ts, ARCHITECTURE.md, docs/DECISIONS.md, docs/hosting.md`
`after:` — · source: lpw-15 · residual: R-lpw-15-NOTEF43B6E
`category: security-privacy · severity: MED`

type: feature · tier: routine · size: M
closes: R-lpw-15-NOTEF43B6E
Evidence: read at game `2bd75a8a`; lines are at that commit.

**What is at stake.** A single-player world or a friends server that checks accounts keeps a row about each player: a
handle for their account, and whether it owns the game. The module lets a player erase it, and with it their character
(`unbind_world_account`, `server-module/src/world_binding.rs:305`; the operator ruled what it erases on monster-realm#976
and #997). No client code calls it, so a player has no way to ask. The export half of the row is built: the control shows
without an `account` row (`ui/privacyModel.ts`, `exportPermitted` for a dark account) and the module's export carries
`world_account` (`server-module/src/privacy.rs:1317`).

**Design notes**
- Client only. The reducer, its refusals and what it erases do not change; no schema, binding or protocol change.
- `decision-defaulted:world-unlink-home=Profile, Privacy section`, beside the deletion and export controls, with the same
  two-step confirm (Keep has focus first). Copy may be improved by the build; it has to say what .2 lists.
- Whether the world holds a row is read from the own `my_world_account` row (`ownEntitlement`, `net/connection.ts`), on a
  `local` or `private` target only. `not owned` counts: that player may erase the row too.
- The account of the account service is another thing from this link, and deleting it ("Delete my account") is another
  control. The words must not let a player take one for the other.
- After the unbind the identity has neither row. Today a row that leaves raises nothing (`followAccountRow`), and the next
  snapshot repeats `lastRaised` or runs first contact (`decideJoin`), so a dropped link could start the player anew unasked.
  Raise a gate phase of its own, held through `lastRaised`. Its one row is `checkIn()` where the client has a ticket
  source; with none, one status line and no join. The own `player` row goes in the same transaction: a batch that still
  holds it must not lower the gate.
- Only the client whose own call was answered raises the gate. A row that leaves for another reason (a move, the owner's
  drop, another page of the identity) is handled as it is now.
- A page loaded again is a new start: it checks in by itself, as today. The confirm says so.
- The in-flight lock and the notice line of `privacyStep` are the ones to use. A dropped link clears the lock as it does
  for the other three requests; a call whose answer was lost shows the world's state at the next snapshot, never a success.

- **rb-195.1:** WHILE a connection to a `local` or `private` target holds its own `my_world_account` row, THE SYSTEM SHALL
  show in Profile's Privacy section a control that removes the player from this world, and SHALL show none without that row
  or on an `official` or `test` target.

- **rb-195.2:** WHEN the player presses that control, THE SYSTEM SHALL send nothing and ask for a confirmation that says
  that the character, monsters, items, money, quests and rank in this world are erased for good, that the player's account
  and other worlds are not touched, and that coming back starts a new character. Keep, and every way the section closes,
  SHALL disarm it.

- **rb-195.3:** WHEN the player confirms on a live link, THE SYSTEM SHALL call `unbind_world_account` once, and SHALL start
  no other privacy request until it is answered; with no live link it SHALL send nothing, say so, and stay armed.

- **rb-195.4:** IF the world refuses the call, THEN THE SYSTEM SHALL show the refusal in the section's notice, leave the
  player in the world and raise no gate.

- **rb-195.5:** WHEN the world has answered the call without an error, THE SYSTEM SHALL close the player's frames, show a
  gate that says they were removed from this world, and send no join and no account check until the player asks for one,
  also when the link drops and comes back. Asking SHALL run the account check and, when it is accepted, the join, which
  lowers the gate.

- **rb-195.6:** WHILE a player holds a world link and no `account` row, THE SYSTEM SHALL keep the data-export request
  enabled (a pin of what is built).

Documents, in the same PR: `ARCHITECTURE.md` ("The client's half", and "Erasing it" where it says who calls the unbind),
`docs/hosting.md` one line for a host whose friend asks to be removed, and the unbind's entry of `docs/DECISIONS.md` only
where a line becomes false.

Tests: unit tests beside each module, and the whole path through `main.ts` in `main.worldAccount.test.ts` (.1, .3, .4, .5
with a reconnect). Each but .6 fails before the change. No browser test reaches a world that holds an account (the e2e
rigs name no world), so say in the PR that the path was not run against a real host.
Lenses: `reviewer`, `red-team` (a second press, a reconnect between the call and its answer, a stale batch).
