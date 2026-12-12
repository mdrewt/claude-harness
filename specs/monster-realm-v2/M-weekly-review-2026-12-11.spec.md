# M-weekly-review-2026-12-11 — weekly defect hunt follow-ups

Status: authored by the weekly review, pinned @ 77c00ad5357270c9b37b0a3ab2d76b41f3086502
(2026-12-11); elaborate via `milestone-loop-prompt.md` when reached if gates ceremony is
still needed.
Depends on: nothing queued. `wr261211-b` and `wr261211-c` touch `server-module/src/schema.rs`
or the binding module beside the always-serial `wr261204-*` schema chain; the supervisor's
overlap rule serializes them, no `after:` is needed. `wr261211-a` is harness-only; its approval
landed 2026-12-11 (below).

Problem/intent: the 2026-12-11 review's three lenses (server authority and privacy, data
integrity, gameplay and content against the built `wr261204-g..u` EARS lines) found no new
product defect at 77c00ad5. It names the week's recurring cause: a millisecond stand-still
bound measured from browser frame timing on shared CI runners turned CI red five times (`F1`).
It also re-verified two backlog residuals worth building now, a PvP roster leak and one account
with two characters, and pulled them. The three slices' `touches:` are pairwise disjoint.

## Slices

### wr261211-a — e2e tests assert the flow, not a millisecond bound (harness)
category: loop-ops · severity: MED · size: S
Repo: harness (`mdrewt/claude-harness`, branch `main`) · type: docs
Residuals: R-weekly-review-2026-12-11-F1
touches: standards/testing-tdd.md
Gate: `mr-selfcheck` (SELFCHECK-OK) plus a reviewer read of the rewritten line against the
EARS line; no project `just ci`. **Waits on operator approval** (the anti-reaccretion
`standards/` touch; decision issue `DECISION(rev-2026-12-11-e2e-ms-bounds)`, claude-harness#347).
**Approved 2026-12-11** (claude-harness#347, read with monster-realm#972): the operator permits
turning e2e cases that rely on timings into simpler tests on injected clocks, with reasonable
changes. Launchable.

**F1 (loop-ops, MED — the week's recurring cause).** EARS: WHEN a criterion bounds drawn motion
or a frame gap in milliseconds, THE TESTER SHALL prove the bound where the clock is injected
(the project's deterministic rig, recorded link traces, or a unit test on the renderer with a
fake clock), AND the browser e2e for that flow SHALL assert only the flow's observable outcome
(the remote walks, keeps walking while held, ends on the right tile), never a millisecond
threshold read from real frame timing.
Evidence: `client/e2e/remote-walk.spec.ts:466 @ 77c00ad5` (`).toBeLessThan(stepMs);`) and
`:626` (`).toBeLessThan(stepMs / 2);`, the np-a.9 "sprite stood still N ms" bound), and
`client/e2e/tap-to-turn.spec.ts:535` (np-c2.6). Red CI from these bounds 2026-12-04..11
(independently verified against `gh run` and the supervisor handoff): PR #959 attempt 1,
master f12b3784, fd57881e, 38d570aa and 77c00ad5 (np-a.9, five), plus master 02d94ccf (np-c2.6).
That is six of about ten red events this week. 77c00ad5 needed hard-tier ci-fix #971, which
rewrote the fixture; that ci-fix opened decision monster-realm#972 on a 117–133 ms stand-still
the bound then reads as a product question. The doctrine line already says it:
`standards/testing-tdd.md:146`, "injected clocks; no wall-clock or unseeded randomness in
tests". The e2e bound breaks it, and two open criteria require the bound unrelaxed:
`wr261204-x.12` and `wr261204-y2.13` (`np-a.9 … SHALL pass with its bound unrelaxed`).
Fix: REWRITE that one doctrine line (no line added) so it names the case: a millisecond bound
on drawn motion is proved on an injected clock, and an e2e asserts the flow. The game-side
consequence (np-a.9 and np-c2.6 asserting the flow, their ms bounds carried by the A0 rig and
`wr261204-y1`'s traces) lands in `wr261204-y2`, which already `touches:` both spec files and
replaces the renderer they measure. Its "Absorbs residuals" line records this; per
claude-harness#347, x.12 and y2.13 drop their e2e clause and keep their rig clauses. Existing related rows (not
re-filed): `R-np-c2-tap-turn-flake`, `R-wr261204-u-HITHUNTFLAKE`.

### wr261211-b — a PvP roster stays hidden when the battle closes during Deploying (pulled)
category: security-privacy · severity: MED · size: S
Absorbs residuals: R-lpw-29-lpw-29.1 (pulled; re-verified at 77c00ad5)
touches: server-module/src/schema.rs, server-module/src/tactics.rs, server-module/src/accounts_tests.rs, server-module/src/tactics_tests.rs

EARS: WHEN a PvP battle is Deploying, or finished while still Deploying, THE SYSTEM SHALL return
each participant's `my_battle` row with the other side's team AND its monster-id list emptied.
Evidence (fresh): `server-module/src/schema.rs:614 @ 77c00ad5` maps
`Some((BattleKind::Pvp, Phase::Active | Phase::Finished))` to "not hidden", so a Finished anchor
goes out whole. `schema.rs:625` (`SideRow::A => row.state.side_b = empty,`) empties only the
side state; `party_monster_ids` / `opponent_monster_ids` (`schema.rs:559-560`) stay on the
hidden copy all through Deploying. Finished-from-Deploying is reachable:
`tactics.rs:2743/2795/2855/3107` call `close_without_hp(…, Close::Deploying)`, and `finish`
(`tactics.rs:954-959`) writes the full rosters with `Phase::Finished`.
Impact: an opponent who forfeits or times out during Deploying shows the other player their
whole roster (species, level, stats, skills), which the Deploying rule exists to hide, and the
id lists leak during every Deploying phase.
Fix: in `as_seen_by_side`, also hide when the battle closed in Deploying. Either empty the hidden
side's team at the `Close::Deploying` write, or record that it closed in Deploying; a new column
goes at the end with `#[default]`. Also clear the other side's id vec in the hidden copy.

Build note (wr261211-b): Found by the wr261211-b plan red-team, present before the slice and outside
E1 (which is about the my_battle row): battle_challenge is a public table and carries
challenger_party_ids (server-module/src/schema.rs:1314, written at server-module/src/pvp.rs:629), so
the accepter and every other client can read the challenger's monster ids before the battle exists.
wr261211-b empties the other side's id list on the my_battle row; the challenger's ids still reach
the accepter through the challenge row until it is deleted at accept. The ids carry no species,
level, stat or skill. Closing it means a private challenge table behind two participant views, or
dropping the id list from the public row (the party is re-validated at accept).

Build note (wr261211-b): Built with no schema, bindings or stored-row change. The record of 'closed
while Deploying' already exists: tactics_settle::finalize writes battle_summary.rounds = 0 for a
battle that never left Deploying and the round reached otherwise, so my_battle hides a Finished PvP
row unless its summary records a round (a missing summary hides), and hides an anchor whose tactical
row is gone (the deletion cascade and the guest claim delete it and keep the anchor) when its
summary says Pvp with zero rounds. The hidden copy also empties the other side's monster-id list.
This supersedes two sentences of lpw-29 in M-local-play.spec.md: the contract's 'every Active or
Finished battle are returned as stored' and, for a battle finished while Deploying, lpw-29.2's
delivery 'as it does today'; lpw-29.3 (the stored row and the settlement are unchanged) still holds.
The client's isPvpBattle now classifies by identity (differs and not the all-zero wild identity),
because the challenger's Deploying row arrives with an empty opponent id list; five client files
were widened for it.

### wr261211-c — an unbound handle cannot start a second character (pulled)
category: data-integrity · severity: MED · size: S
Absorbs residuals: R-lpw-42-NOTE639372 (pulled; re-verified at 77c00ad5)
touches: server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs

EARS: WHEN an identity that owns a character is unbound or its binding is dropped, THE SYSTEM
SHALL keep its handle tied to that identity, or refuse the unbind, so one handle never owns two
characters.
Evidence (fresh): `server-module/src/world_binding.rs:431-440 @ 77c00ad5` (`forget_account`)
deletes the `world_account`, binding and nonce rows and leaves the character on the old
identity. It is reached from `unbind_world_account` (`world_binding.rs:610`) and
`drop_world_binding` (`:637`). The same account then redeems a ticket from a fresh identity:
`held` is `None`, so `account_checks.rs:776` (`(None, None) =>`) inserts a new `world_account`
and the new identity makes its own character. `move_gates` never runs.
Impact: one account holds two characters on a world, and the abandoned one keeps its items and
monsters.
Fix: tombstone the handle on unbind or drop (keep the `handle → old identity` pointer) so the
next redeem takes the existing move path, or refuse the unbind while the identity owns a
character. Prefer the tombstone, because an owner's drop must still work. A new table or column
follows live-data safety.
- Built 2026-12-11 (#978) with the refusal: an identity that owns a character keeps its
  `world_account` row, its own unbind is refused, and the owner's drop keeps the row. Its three
  defaults were asked on monster-realm#976; the answer adds `wr261211-d` (below).

### wr261211-d — a player's unlink from a private world deletes their character there

type: fix · tier: hard
category: data-integrity · severity: MED · size: S
after: [wr261211-c]
touches: server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, docs/DECISIONS.md, ARCHITECTURE.md

- Added 2026-12-11 from decision issue monster-realm#976. The operator ruled on default (1): a
  player unlinks their account from a world to have their account and character removed from it
  (a new handle is the rename's job, and leaving needs no call), so "let the unlink erase the
  handle and delete the character too". Defaults (2) and (3), the owner's drop of a character
  owner, were not overruled and stand as built (`decision-defaulted:976.2=keep`,
  `decision-defaulted:976.3=keep`); the owner's drop deletes no character.
- Contract: the unbind of an identity that owns a character no longer answers
  `REJECT_UNBIND_OWNS_CHARACTER`. It runs, in its own transaction, the same erase sweep the
  account-deletion reaper runs (`accounts.rs`, `account_deletion_reaper`, from
  `resolve_all_live_interactions` through `battle::anonymize_battles`): extract that sweep into
  one function both callers use, so the two lists cannot drift; the reaper keeps its terminal
  `account` stamp and its log line, which the unbind does not write. No new table, column or
  reducer; no `PROTOCOL_VERSION` change unless a reject string the client matches is removed. The
  unbind keeps every refusal it has before the ownership test (a build that binds nothing, an
  account pending deletion), and is refused with no write while the caller is in an ongoing battle
  or trade, as the move is. Amend DECISIONS "One character per account in a world" (the
  unbind is no longer refused; drop (2) and (3) from the open defaults, citing #976) and
  ARCHITECTURE's Private worlds lines.

- **wr261211-d.1:** WHEN an identity that owns a character in a world calls
  `unbind_world_account`, THE SYSTEM SHALL erase, in that transaction, its character and every row
  the account-deletion cascade erases for an identity (monsters, inventory, wallet, its
  `world_account`, binding, nonce, admission and `world_move` rows, its handle on the host's
  list), AND SHALL answer `Ok` (native-host test in `world_binding_tests.rs` asserting each table
  empty for the caller afterwards).
- **wr261211-d.2:** WHEN the same account later checks in to that world from any identity, THE
  SYSTEM SHALL treat it as a new account with no character to move, AND the join SHALL make one
  new starter character, so the account owns exactly one character there (native-host test).
- **wr261211-d.3:** WHILE the caller is in an ongoing battle or trade, or its account is pending
  deletion, THE SYSTEM SHALL refuse the unbind with no write (native-host test per refusal).
- **wr261211-d.4:** WHEN the account-deletion reaper runs, THE SYSTEM SHALL erase exactly what it
  erased before the extraction (the existing `accounts_tests.rs` cascade tests green, unedited).
- **wr261211-d.5:** WHEN the owner drops a character owner's binding, THE SYSTEM SHALL keep the
  character and behave as `wr261211-c` built it (the existing drop tests green, unedited).

- DoD: d.1–d.5 green; DECISIONS and ARCHITECTURE amended; `just ci` green.
