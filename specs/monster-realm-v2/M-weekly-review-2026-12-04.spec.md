# M-weekly-review-2026-12-04 — weekly defect hunt follow-ups

Status: authored by the weekly review, pinned @ 701a30f6cc091cfd0ad08571fe72627ad3768c21
(2026-12-04); elaborate via `milestone-loop-prompt.md` when reached if gates ceremony is
still needed.
Depends on: nothing queued. `touches:` into `client/src/main.ts` may be re-pointed by
`mr-touches` where a later `st-*` extraction moves the cited code.

Problem/intent: the 2026-12-04 review found two defects the loop missed (a reject-don't-clamp
violation in a dev reducer; a recurring spec-authoring cause) and re-verified four backlog
residuals worth building now (two MED gameplay bugs, one MED dev sign-in hardening, the
operator-promoted slow-link walking item). All six are grouped below into five slices with
pairwise-disjoint `touches:` (`wr261204-e` is F2's harness half of the original `-a`).

### wr261204-a — grant_bait rejects instead of clamping
category: security-privacy · severity: LOW · size: S
Residuals: R-weekly-review-2026-12-04-F1
touches: server-module/src/taming.rs, server-module/src/taming_tests.rs

(Split 2026-12-04: `mr-spawn` refused the original combined slice as REPO-MIXED — F1 is
project code, F2 is a harness `standards/` edit. F2 now builds as `wr261204-e` below.)

**F1 (security-privacy, LOW).** EARS: WHEN `grant_bait` is called with `qty == 0` or
`qty > 99`, THE SYSTEM SHALL refuse with `Err` through `log_reject` and write nothing.
Evidence: `server-module/src/taming.rs:61 @ 701a30f6` — `let capped = qty.min(99);` then
`grant_item(ctx, ctx.sender(), item_id, capped); Ok(())`. The reducer (`taming.rs:47`, behind
`#[cfg(feature = "dev_reducers")]`, dev/e2e builds only — release publishes assert its absence)
silently turns 150 into 99 and returns `Ok`, against AGENTS.md "reject instead of clamping".
`grant_item` (`inventory.rs:25-56`) never rejects either. Fix: replace the clamp with a
`qty == 0 || qty > 99` rejection in the two-checks-above shape (`log_reject("grant_bait", …)`),
pass `qty` unchanged; update the `taming.rs:44` doc comment and
`taming_tests.rs:424-439` (`nh_grant_bait_is_self_scoped_and_capped`) to assert the refusal;
first check no e2e helper calls `grantBait` with 0 or >99 (a zero grant is a silent no-op today).

### wr261204-b — the guest claim and the rename both lose player state (pulled, gameplay)
category: gameplay · severity: MED · size: L
Absorbs residuals: R-eo-1-TOMBSTONE-CLAIM, R-close-M-identity-handles-RENAME-LOST-AT-JOIN
touches: server-module/src/accounts.rs, server-module/src/npc.rs, server-module/src/onboarding.rs, server-module/src/movement.rs, server-module/src/ranking.rs, client/src/main.ts, client/src/net/connection.ts

**R-eo-1-TOMBSTONE-CLAIM (gameplay, MED, age 19.3d).** EARS: WHEN an account completes a guest
claim whose retired guest holds only the starter tombstone (the `sys:starter_claimed` marker and
done quests, no monster), THE SYSTEM SHALL leave that account able to obtain the starter monster,
or refuse the claim — never a spent claim and no monster. Re-verified @ 701a30f6:
`npc.rs:669-715` (`rekey_npc_state` always leaves the retired guest the marker),
`onboarding.rs:26-31` (`monster: !claimed && !owns_monster, kit: !claimed` — a rejoined guest
gets a player row and nothing else), `accounts.rs:1175-1205` (`start_guest_claim` does not check
the guest has anything left to claim), `accounts.rs:1213-1295` (`complete_guest_claim` guards 9
and 11 pass; `rekey_all` moves only the tombstone; guard 4 then spends the account's one claim).
The wr261127 erase additions (`accounts.rs:1285-1296`) do not touch this path. Fix sketch:
`start_guest_claim` (or guard at complete) refuses a guest whose claimable state is
tombstone-only, or the claim transfers starter eligibility.

**R-close-M-identity-handles-RENAME-LOST-AT-JOIN (gameplay, MED, age 18.9d).** EARS: WHEN a
player who has set a profile name disconnects and joins again, THE SYSTEM SHALL show them under
the name they set, not 'Player'. Re-verified @ 701a30f6: `client/src/main.ts:1905` passes
`name: 'Player'` to connect; `client/src/net/connection.ts:955` sends it to `joinGame`;
`server-module/src/movement.rs:241, 271-275` inserts the player row from the argument;
`lib.rs:353-375` (`on_disconnect`) deletes the row; `ranking.rs:145-165` (`set_profile_name`)
updates only the live row. Nothing re-applies the name at join, so every rename lasts one
session and same-named 'Player' rows are the common case. Fix sketch: persist the profile name
server-side (private per-identity row or the profile store) and have `join_game` prefer it over
the argument; the client stops sending a hard-coded literal.

### wr261204-c — the dev sign-in gets per-address limits (pulled, security-privacy)
category: security-privacy · severity: MED · size: S
Absorbs residuals: R-acs-2-NO-PER-ADDRESS-LIMIT
touches: account-service/src/interactions/devPassword.ts, account-service/src/provider.ts

**R-acs-2-NO-PER-ADDRESS-LIMIT (security-privacy, MED, age 12.7d).** EARS: WHEN one address
drives dev sign-in failures, concurrent hashes, or sign-in starts, THE SYSTEM SHALL bound that
address's share so other addresses can still sign in. Re-verified @ 701a30f6:
`devPassword.ts:178-215` — the failure limiter is keyed by normalised email only
(`failures.take(id)`, :205), so anyone can lock an email; the module-global `hashing` counter
(:201, `MAX_CONCURRENT_HASHES`) can be filled by one caller; `provider.ts:69-72, :89` — the
sign-in-started cap is keyed by the constant `'sign-in'`, exhaustible by one caller.
`addressLimitKey` exists (used by `worldTicket.ts:355`, `steamTicket.ts:113`) but the password
route never uses it. Fix sketch: key the failure and start limiters by `addressLimitKey` as the
ticket grant does (same trusted-proxy rule), and reserve part of the hash budget per address.
Built as merged in monster-realm #937 (the failure lock is keyed by email + source address, not
address alone — the sketch's variant would let five typos behind a shared NAT lock every account
there). The four limits — 5 failures per 10 min per (email, address); 2 of the 4 concurrent hashes
per address; 600 of the 20,000 sign-ins started per 10 min per address; an unknown source address
answered `400` and counted nowhere — were APPROVED as built by the operator via decision issue
mdrewt/monster-realm#936 (answered "Keep all four as built." 2026-12-04T19:53Z).

### wr261204-d — slow-link walking speed (pulled, operator-promoted)
category: netcode-determinism · severity: MED · size: M (measure-first)
Absorbs residuals: R-np-b-SLOWLINK (promoted by operator ruling monster-realm#786; its
residuals.spec.md section is deleted by this scheduling PR per that file's own rule)
touches: client/src/shell/movement.ts, docs/send-pipeline-depth.md (widened to the send
pipeline's files by `mr-touches`; a `type: design` slice precedes the remedy if the measured
fix changes the server's queue)

EARS (from the promoted section, verbatim): WHEN a player holds a direction over a link that
adds 100 ms or 150 ms each way, THE SYSTEM SHALL move that player at five tiles a second with
no stop of their own avatar between tiles, WHILE the share of presses that teleport the own
avatar stays at depth 1's (0 of 450 at 60 Hz, 6 of 450 at 30 Hz), a turn pressed mid-walk is
accepted, and a held walk on a local link travels no further than it does today.
Re-verified @ 701a30f6 (fresh citations — the emitters left `main.ts`):
`client/src/shell/movement.ts:427` — `if (predictor.outstandingSteps === 0 && owed.count === 0
&& movementGate())` then `sendIntent({ Step: heldDir })` (the depth-1 in-flight gate); same gate
at `:262`; `docs/send-pipeline-depth.md:3` still records "No-go… from about 100 ms every step
does [miss a tick] and the walk halves in speed" (the doc still names `main.ts` for the
emitters — re-point it in this slice). The operator's direction (#786): movement as smooth as
possible, the predictor assuming a moving player keeps direction until an event or block;
where rubber-banding cannot be avoided, the cases named and worked around. Measure first.

### wr261204-e — measured-inventory spec rule (harness)
category: loop-ops · severity: LOW · size: S
Repo: harness (`mdrewt/claude-harness`, branch `main`) · type: docs
Residuals: R-weekly-review-2026-12-04-F2
touches: standards/spec-driven.md
Gate: `mr-selfcheck` (SELFCHECK-OK) plus a reviewer read of the added rule against the EARS
line; no project `just ci`.

**F2 (loop-ops, LOW — the week's recurring cause).** EARS: WHEN a spec pins a measured
inventory (a count, or a list of names/keys) over a surface other open slices are changing,
THE SPEC SHALL name the measurement's base SHA, and the build's first step SHALL re-measure at
its own base, folding differences in as `plan-delta:` rather than treating them as spec defects.
Evidence: three of the week's thirteen slices hit the same cause — a spec-time measured list of
`main.ts` stale or miscounted by build time: st-30 (two catalog keys moved, not one), st-33
(sixteen names planned, five more added by lpw-24 after the spec's measurement base 192b8b3d),
st-34 (catalog list wrong on one key; PARITY-02's union spread needed an unnamed line). Each was
absorbed cleanly as plan-delta — the deltas read as corrections, not scope growth — but each cost
an adjudication round. Fix: ONE rule added to `standards/spec-driven.md` (spec-authoring), as
stated by the EARS line. APPROVED by the operator via decision issue mdrewt/claude-harness#319
(answered "yes" 2026-12-04T15:14Z; precedent: wr261127-d / #914) — the anti-reaccretion
`standards/` touch is cleared for this slice.

### wr261204-f — three inputs in flight, and a wild battle the predictor can see coming (design)

type: design · tier: hard
category: netcode-determinism · severity: MED
touches: docs/send-pipeline-depth.md
after: [wr261204-d]

- Absorbs residuals: R-wr261204-d-X3 (wr261204-d's deferred gate X3).
- Operator ruling, monster-realm#940 (2026-12-04): open the design slice (question 1's
  alternative: the server's move-queue cap 3, the predictor's bound 3, the teleport and turn
  rules measured again). The operator also asked: if wild battles were made partially
  deterministic (only looking random), could client-side prediction also predict when a wild
  battle will stop the character? Question 2 (the second step sent on grass, a battle that starts
  under it takes one predicted tile back) was not overruled:
  `decision-defaulted:slow-link-grass-second-step=keep-full-speed`, revisited by the answer to (b).
- Decides, with a `judge` over at least two alternatives each: (a) whether three inputs in
  flight (server queue cap 2 → 3, the predictor's outstanding-input bound 3) removes the
  measured first-tiles pause at 150 ms each way and the refused second direction, at what cost to
  the server's bound on queued inputs and to the teleport and mid-walk-turn shares
  `docs/send-pipeline-depth.md` records; (b) whether the wild-encounter roll can be made
  predictable to the owning client (e.g. a per-player seed or a pre-committed next-encounter step
  count the server owns and reveals only to that player's private rows) so the predictor stops the
  avatar on the tile a battle starts on instead of sliding it back — and what that costs:
  encounter manipulation (a player who knows the next roll can steer around or into it), the
  private-row exposure, and whether the roll stays server-authoritative.

- **wr261204-f.1:** WHEN the design is recorded, THE SYSTEM SHALL state in
  `docs/send-pipeline-depth.md` the chosen answer to (a) with the rejected alternative, measured
  on a scratch build at 100 ms and 150 ms each way (60 Hz and 30 Hz): first-tiles pauses per 50
  starts, teleports per 450 presses, and refused mid-walk turns, beside the shipped file's numbers.

- **wr261204-f.2:** WHEN answer (b) is recorded, THE SYSTEM SHALL name what the client learns,
  from which owner-only row, how the server still decides every encounter, and what a player who
  reads that row could do with it that they cannot do today; a design that gives the client
  anything another player could read is rejected.

- **wr261204-f.3:** WHEN either answer is "build it", THE SYSTEM SHALL name the follow-up
  feature slice(s) with their `touches:` (the schema/queue change is always-serial) and the test
  each runs; when neither is, it SHALL name the residual disposition (wontfix with the reason).
- DoD: the record, a `docs/DECISIONS.md` entry per decided fork, and the follow-up slices named
  for the supervisor to add to this spec.
