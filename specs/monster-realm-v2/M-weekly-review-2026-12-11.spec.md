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

Build note (wr261211-c): PARKED at plan, no code written: E1 cannot be met inside the four touched
files without a schema change, and the launch scope says to park in that case. (1) Refusing the
owner's drop for an identity that owns a character is ruled out by this section ('an owner's drop
must still work') and would regress wr261127-a.5 and a.7 for every joined player. (2) Keeping the
world_account row live on a drop or unbind keeps the handle -> identity pointer, but the row still
counts: access::set_world_access seeds the list from account_checks::admitted_handles, and under
Open is_admitted is true for every identity, so the dropped handle is still seeded and wr261127-a.7
regresses (server-module/src/access_tests.rs:2395 names 'a drop that leaves the account row the seed
reads' as a mutant it kills); arm_recheck_at_connect also re-arms the kept row at the next connect
and stores the service's answer again, so the unbind undoes itself. (3) So the kept pointer needs a
stored 'unbound' state. No existing column or table can hold it honestly (the options are a sentinel
in checked_at_ms or reusing world_move, both an encoding change on live rows). A column on
world_account forces server-module/src/privacy.rs:977 (json_world_account destructures every field),
evals/baselines/table-schemas.json, the generated client/src/module_bindings/types.ts and
client/src/net/wireContract.json (my_world_account returns the row type). Recommended instead: a new
PRIVATE table declared in account_checks.rs, one row per unbound handle (handle primary key,
identity unique), written by unbind/drop only when accounts::owns_character(identity), read by
store_redeem beside world_account (another identity's ticket takes the existing move path; the
identity's own check-in turns the row back into its world_account row; a ticket under another handle
is refused), deleted by erase_world_account. Every existing reader of world_account then sees 'no
row' as today, so admission, entitlement, the re-check, the host mark and the allowlist seed need no
change. Expected extra files, to confirm by probe: server-module/src/schema.rs
(DATA_LIFECYCLE_MANIFEST entry; and the world_account basis string at :2308 says the unbind and the
drop delete the row), server-module/src/privacy.rs (export of the new row),
evals/baselines/table-schemas.json, docs/DECISIONS.md, docs/local-play.md. schema.rs is held by
wr261204-x2, so the re-specced slice is serial after it.

Build note (wr261211-c): Two things the re-spec of wr261211-c has to rule on. (a) Keeping the handle
after a player's own unbind contradicts two built criteria for an identity that owns a character:
lpw-22.1 and lpw-23.10 ('WHEN ... an identity calls unbind_world_account, THE SYSTEM SHALL erase ...
that identity's own world_account row'). The handle -> identity link then stays until the character
is deleted, and the production world profile trusts no login issuer (accounts.rs build_profile, the
'world' row), so whether such a player can reach delete_account there was not confirmed. That is a
privacy-posture choice: amend those two criteria in the re-spec, and ask the operator if the kept
link is not already approved by this section's 'keep the handle -> old identity pointer'. The kept
row should be exported and erased by the deletion cascade. (b) R-lpw-42-NOTE639372 also names the
guest claim, and E1 does not cover it: accounts.rs:1306 erases the retired guest's world_account row
after rekey_all moved its character to the claimer, so the guest's account can later check in from a
fresh identity and start a second character. Both tables exist together on the test and
dev-enforcing profiles (login issuers and an account service); the production world profile was not
confirmed to reach complete_guest_claim. accounts.rs is outside this slice's touches. The original
note's fix is to re-point the guest's row to the claimer. Add a criterion and accounts.rs to
touches, or record why the claim is left out, before the residual is closed.

Build note (wr261211-c): Built with no schema change; note n1's PARKED is superseded.
unbind_world_account refuses (REJECT_UNBIND_OWNS_CHARACTER, no write, after the deletion gate) a
caller that holds a world_account row and owns a character. drop_world_binding keeps that row with
its armed re-check, erases the binding and nonce, withdraws the admission row and takes the handle
off world_allowlist unless the named identity is the world's owner. The three operator-overrulable
defaults this leaves are asked on monster-realm#976 (not blocking).

Build note (wr261211-c): The guest-claim half of R-lpw-42-NOTE639372 is not closed by wr261211-c:
accounts.rs (complete_guest_claim, the erase_world_account call for the retired guest, ~:1306) is
outside the slice's files. docs/DECISIONS.md already lists it under the defaults the operator may
overrule in 'One character per account in a world'.

Build note (wr261211-c): wr261211-c refuses the unbind of an identity that holds a world_account row
and owns a character. On a world build there is no account deletion to reach, so the handle stays
until the character moves or the database owner deletes the rows. An inert marker table keyed on a
hash of the handle would let the unbind erase the row; it needs a schema change, which the slice was
told not to make. Operator question: monster-realm#976 item 1.

Build note (wr261211-c): The kept world_account row is read like any other by accounts::entitled and
by the Allowlist seed of set_world_access. The documented order (change to Password first, then
drop) still trims the seed. Ending entitlement on a drop needs a stored state. Operator question:
monster-realm#976 item 3.

Build note (wr261211-c): drop_world_binding calls delist_account_of for a kept row. Sits beside the
open list-retention question monster-realm#886. Operator question: monster-realm#976 item 2.

Build note (wr261211-c): server-module/src/schema.rs is outside the files of wr261211-c and two of
the four lines are string literals, not comments: the DataLifecycleEntry basis of world_account
(~:2308) and of world_binding (~:2296), and the table comments at ~:2036 and ~:2082 (the last was
stale about the list's writers before this slice). After wr261211-c the unbind is refused, and the
drop keeps the row, for an identity that owns a character.

Build note (wr261211-c): A hypothesis from the wr261211-c review, not reproduced: store_redeem looks
the answered handle up; a row still stored under the account's older handle (its re-check not yet
run) would not match, so the redeem would take the insert path and the second identity could join.
Needs a test in account_checks_tests that seeds the older-handle row with a character and redeems
under the newer handle.

Build note (wr261211-c): Present before wr261211-c and unchanged by it: the unbind of an identity
that owns no character erases the row, and a non-enforcing build's join asks for no row. Enforcing
world builds refuse that join (accounts::entitled needs the row).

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

Build note (wr261211-d): Built: the unbind of a caller that owns a character (and holds a
world_account row or a binding) runs accounts::erase_all, the sweep extracted from
account_deletion_reaper, then deletes the caller's player row through a new lib.rs helper
(erase_player_row). The player-row delete is not in the spec's contract: the plan review found that
the sweep keeps a connected subject's player row with a tombstoned name, which is safe for a deleted
account (the deletion gate refuses its calls) and not for an unbound identity that goes on calling
reducers; six tester tests were red on it before server-module/src/lib.rs was widened. Step order:
build refusal, no link -> Ok, deletion gate, in_battle_or_trade -> REJECT_UNBIND_NOT_NOW for every
linked caller, then ownership. A caller that owns a character and holds neither row keeps getting Ok
with no write. Defaults asked on monster-realm#997 (items 1-6).

Build note (wr261211-d): The sweep anonymizes and keeps the ladder profile row, and
accounts::owns_character counts a profile row. An identity X that unbound with ladder history still
owns a character by that test: once the account checks in from Y, a check from X is refused
REJECT_CALLER_OWNS_CHARACTER (pinned by
a_caller_left_with_its_profile_is_refused_the_handle_another_identity_took_wr261211d_2), a guest
claim into X is refused, and a join under X inherits the old rating. Fix candidates: owns_character
ignores a profile whose name is the tombstone, or the unbind deletes the profile row (DECISIONS
keeps profile rows through every path). Operator question: monster-realm#997 item 1.

Build note (wr261211-d): accounts::erase_all erases every player_session row of its subject, live
ones included. For the unbind the identity goes on: until it reconnects, a rule change away from
Open gives it no admission row (access::set_world_access reads live sessions) and the close of any
one of its sockets is treated as its last, deleting presence rows a second socket is playing.
Documented in DECISIONS. A fix keeps or restores the live rows for the unbind caller only, which
splits the shared sweep.

Build note (wr261211-d): unbind_world_account is the one client reducer the access rule does not
gate, so a removed player can still erase its link. It is refused while
accounts::in_battle_or_trade(caller), and trading_session::open_trade_session needs no consent from
the partner while cancel_trade_session and cancel_trade make the admission check. So a player in
range can hold off the unbind of a caller the access rule refuses for TRADE_SESSION_TTL_MS and renew
it. Found by the reducer-security lens; the refusal is the spec's d.3 and the operator's ruling.
Alternative: the unbind ends the caller's offers and sessions and refuses only an ongoing battle.
Operator question: monster-realm#997 item 5.

Build note (wr261211-d): game-core/content/starter_kit.ron:2 says the kit is granted 'once per
identity, never again'. After wr261211-d a character owner's unbind erases the starter marker, so
the identity's next join is granted it again. The line was left: any edit under game-core/content/,
a comment included, changes the content hash and needs a CONTENT_VERSION bump and a baseline regen
outside this slice's files. DECISIONS ('The starter is a once-per-identity grant...') and
docs/economy-tuning.md were amended.
