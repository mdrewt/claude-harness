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
Added 2026-12-04 from decision issue monster-realm#940 and the operator's design session:
`wr261204-f` (measure what the decisions left conditional) and the build slices `wr261204-g`
… `-q` (the wild-encounter countdown, the battle lock allowance, whiteout, the content-version
check, inputs in flight, and the remote timeline). Their design, every ruling and the evidence at
`cad99234` are in `encounter-countdown-remote-timeline-design.md` (this directory), cited as
"design §N". The schema slices (`-i`, `-j`, `-k`, `-r`, `-l`, `-q`) are always-serial and chained by `after:`.
Added 2026-12-05 from decision issue monster-realm#946: `wr261204-r` (the per-kind encounter
rates as a declared consolidation, and two more encounter kinds).
Added 2026-12-05 from decision issue monster-realm#947: `wr261204-s` (a remote walk is not
continued past its tile once its published queue is empty), pulled forward ahead of `-q`; it closes
the challenger's-screen half of `wr261204-j.2` that `-j` deferred.
Added 2026-12-05 from decision issue monster-realm#951: `wr261204-t` (a security analysis of the
SSH-forward route for a second player on another machine; the route stays only if the analysis
finds it safe).
Added 2026-12-05 from decision issue monster-realm#955: `wr261204-u` (shallow water becomes
enterable, so the `Water` kind `wr261204-r` wires reaches players with no content or schema change).

## Slices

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

### wr261204-f — slow-link design: measure fork (a), baseline the remote timeline, gate the intent event (design)

type: design · tier: hard
category: netcode-determinism · severity: MED
touches: docs/send-pipeline-depth.md, docs/remote-timeline.md
after: [wr261204-d]

- Absorbs residuals: R-wr261204-d-X3 (wr261204-d's deferred gate X3).
- Design: DECIDED by the operator on 2026-12-04 (decision issue monster-realm#940 and the session
  that followed). The whole design, every ruling with its source, the rejected alternatives and the
  evidence at `cad99234` are in `encounter-countdown-remote-timeline-design.md` (this directory);
  that file is the contract every slice below cites as "design §N". This slice no longer decides
  forks (a)/(b)/(c) with a judge; it MEASURES what the decisions left conditional and records the
  measurements. Superseded and withdrawn: the earlier text's rule "a design that gives the client
  anything another player could read is rejected" (the loop's transcription, not the operator's; the
  countdown is public, design §1 R3).
- `decision-defaulted:slow-link-grass-second-step=keep-full-speed` stands, and is made exact by the
  countdown: the client sends nothing past a predicted stop (design §2.10).
- Scratch builds only; nothing measured here is committed as an eval or a source scan
  (`standards/testing-tdd.md`). Re-measure at your own base first (measured-inventory rule).

- **wr261204-f.1:** WHEN fork (a) is measured, THE SYSTEM SHALL record in
  `docs/send-pipeline-depth.md` the shipped pipeline (two inputs in flight, `MOVE_QUEUE_CAP` 2) beside
  a scratch build with three inputs in flight AND `MOVE_QUEUE_CAP` 3, at 100 ms and 150 ms each way
  and on a local link, 60 Hz and 30 Hz: walk-start pauses per 200 presses (the shipped baseline's unit: 68 of 200 at 150 ms), own-avatar
  teleports per 450 presses, refused mid-walk turns per 30, and refused second directions at walk start; and SHALL
  state the verdict line `fork-a: go` only if the 150 ms pause and the refused second direction are
  gone with no rise in teleports or refused turns, else `fork-a: no-go` with the numbers.

- **wr261204-f.2:** WHEN the remote timeline is baselined, THE SYSTEM SHALL record in
  `docs/remote-timeline.md` the A0 recipe (design §5: two Chromium contexts on one machine against a
  disk-backed `spacetime start` on the operator's host; local, 100 ms, 150 ms and uneven 40–120 ms
  links; 60 and 30 Hz) and today's numbers: A keydown to B first moved pixel from rest over 50
  presses (mean, p95, worst), the A-drawn minus B-drawn gap over a 20-tile held walk, remote step-start
  spread against the tick schedule, and stand-stills, overshoots and settle-backs per walk.

- **wr261204-f.3:** WHEN the intent event (design §5 A3) is gated, THE SYSTEM SHALL record whether a
  per-zone filtered subscription to a public EVENT table delivers `on_insert` rows on SpacetimeDB
  2.16.1 (scratch module), and the bytes per walker per zone subscriber with and without the event,
  measured with a bot speaking the client's protocol (not the v1.json load driver), against the
  20 KB/s per-client budget (`docs/DECISIONS.md:2328`) at the population that DECISIONS entry
  names; and SHALL state `intent-event: go` only if both hold, else `intent-event: no-go`.

- **wr261204-f.4:** WHEN confirmed reads are measured, THE SYSTEM SHALL record the p50/p95/p99
  delivery lateness on the operator's host with confirmed reads on and off, and SHALL state
  `confirmed-reads-off: go` only if p95 improves by at least 1 ms, else `no-go`.

- **wr261204-f.5:** WHEN the verdicts are recorded, THE SYSTEM SHALL dispose R-wr261204-d-X3 by
  them: closed by `wr261204-n` on `fork-a: go`; otherwise wontfix with the measured reason (the
  countdown and the lock allowance already remove the encounter and battle slide-backs; the
  walk-start pause stays one short pause on the slowest measured link).
- DoD: f.1–f.5 recorded; the three verdict lines present (the supervisor lifts or dispositions the
  `blocked:` lines of `wr261204-n`, `-o` and `-q` from them).

Build note (wr261204-f): fork-a: no-go (docs/send-pipeline-depth.md, 'A third input in flight'). The
change the spec names (MOVE_QUEUE_CAP 3 with three inputs in flight) pauses in 194 of 200 walk
starts at 150 ms each way (shipped 64) and in 113 of 200 at 100 ms (shipped 0). A paced variant
measured beside it (while two inputs are unanswered, no frame-loop send sooner than STEP_MS after
the last send) clears the walk-start pause (0 of 200) and the refused second direction (0 of 480, 0
of 400 swept) with no rise in teleports or refused turns, and fails only the held-walk clause: 3 of
52 held walks at 150 ms stand once for 100 to 117 ms (shipped 0 of 52) and the 30 Hz median walk is
4.94 tiles a second. On f.1's four named measures alone the paced build passes; the no-go rests on
the doc's own 'What a change to the send gate must hold' bar and on verdict rules fixed before the
deciding runs. It is a default the operator may overrule: wr261204-n stays blocked on this line, and
its n.1 has no held-walk criterion. R-wr261204-d-X3 is wontfix by this line; the registry
disposition is left to the supervisor at merge (mr-gates residuals disposition --id R-wr261204-d-X3
--as wontfix --pr N). f.5's parenthetical cites the countdown and the lock allowance, which are not
in the build at 5d4a109c, so the doc gives the measured reasons only.

Build note (wr261204-f): intent-event: go (docs/remote-timeline.md). A per-zone filtered
subscription to a public event table delivers on_insert rows on SpacetimeDB 2.16.1: the seq sets
received equal the sets accepted, no row crosses zones, nothing stays in the client cache. The event
costs 81 to 83 bytes per accepted input (412 B/s per walker at five steps a second). At the
DECISIONS entry's run of record, read as one zone of 50 with 15 walking, a subscriber downloads 7.7
to 8.3 KB/s with the event and 1.6 to 2.1 KB/s without (39 to 41 percent of 20,000 B/s); the budget
is crossed at about 39 walkers in the subscriber's zone and a zone with 48 of 50 walking is 24.3
KB/s. That population reading postdates the first byte table and is the operator's to overrule;
wr261204-q's byte criterion should name its population. The scratch write_intent reads the character
row for zone_id on every accepted input; only enqueue_move was exercised; a client within
PREFETCH_TILES of a warp also holds the next zone. How much sooner the event reaches a watcher than
the character row was not measured.

Build note (wr261204-f): confirmed-reads-off: go (docs/remote-timeline.md). On SpacetimeDB 2.16.1 a
connection with no confirmed parameter, which is what the client opens, gets confirmed reads (0.00
ms median apart from confirmed=true). Off is 3.1 to 3.2 ms earlier at p95 on a mostly idle machine
and 3.6 to 5.1 ms earlier beside nine browsers, 2.8 to 3.3 ms at the median, in all six repeats. In
the two-browser rig the watcher's drawn gap is 3 to 6 ms smaller, which 20 walks do not separate
from walk-to-walk spread. What confirmed reads protect (a client that has drawn a row a crashed
server then loses) was not measured; that trade is the operator's when wr261204-o is built.

Build note (wr261204-f): Remote-timeline baseline (docs/remote-timeline.md) for the slices that
compare against it. Measures: A keydown to B's first frame one pixel off rest (50 presses a cell);
the gap as A-drawn minus B-drawn at every frame of B from A's third tile to key release; step start
against move_started_at_ms; stand-stills from 50 and from 100 ms; overshoot and settle-back.
Findings: the gap at 150 ms each way is within 10 ms of the gap at 100 ms (about 1.9 tiles; the
walker's own screen is bounded by two inputs in flight, so a third input would widen it); one walk
in 20 at 60 Hz runs about 115 ms further behind from start to end (cause not measured); every walk
that ends on open ground overshoots by up to half a tile and slides back (continueWalk,
CONTINUE_MAX_TILES), none against a wall; on a 40 to 120 ms link the server stamps one step in five
to seven 400 ms after the last and the walker covers 4.2 to 4.4 tiles a second on both screens. The
client has no scheduled-step-start value for the rig to log; the first moved frame stands in. The
spec's A0 'operator's host' is read as the operator's WSL2 development machine.

### wr261204-g — the two encounter-path bugs (fixed before the countdown)

type: feature · tier: hard
category: data-integrity · severity: MED
touches: server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs
after: []

- Design §10. Re-verified @ cad99234: the tick's routine-skip list (`movement.rs:783-808`) covers
  only `REJECT_DELETION_GATED` and `NO_CONSCIOUS_MONSTER_REASON`, so a trade-locked party's
  `REJECT_MONSTER_IN_TRADE` (`tactics.rs:1818` → `guards.rs:369`) logs `wild_start_error` and
  consumes `WILD_START_ERR_LIMITER`; the tick writes the public `character` row (`movement.rs:717-721`)
  before the encounter block (`:724-808`), and `drop_queued_moves` (`:478-496`) writes only the
  private queue.
- Contract: refusals carry a class (routine vs fault) at their source; only faults reach the
  limiter. The tick decides the encounter before its one `character` write, and writes `move_intent`
  from its own copy after the start (never re-inserting the dropped queue).

- **wr261204-g.1:** WHEN a player whose party holds a monster in an open trade offer or confirmed
  trade session steps onto grass and the encounter triggers, THE SYSTEM SHALL refuse the start without
  logging `wild_start_error` and without consuming `WILD_START_ERR_LIMITER`, as it does for a fainted
  party; a writer fault (e.g. a missing species) SHALL still log.

- **wr261204-g.2:** WHEN a tick starts a wild battle for a player with steps queued, THE SYSTEM SHALL
  publish the empty `move_queue` on that player's `character` row in the same transaction, and the
  private queue SHALL stay empty after the tick.
- Tests: `movement_tests.rs` and `tactics_tests.rs` (native host), each failing on `cad99234`.
- DoD: g.1–g.2 green; `just ci` green.

### wr261204-h — the client checks the server's content version

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: game-core/src/lib.rs, server-module/src/lib.rs, client-wasm/src/lib.rs, client/src/net/protocolCheck.ts, client/src/net/protocolCheck.test.ts, client/src/net/connection.ts, evals/content-version.eval.mjs, scripts/smoke-republish.sh
after: []

- Design §7 (operator ruling R13). `CONTENT_VERSION` is today `server-module/src/lib.rs:78` (29),
  enforced by `evals/content-version.eval.mjs` reading that path; the client cannot read it. The
  protocol numbers and their check already exist (DECISIONS "The module publishes its protocol
  numbers…" and "A client checks the server's protocol numbers before anything else…").
- Contract: `CONTENT_VERSION` moves to game-core (one definition; the server module and client-wasm
  read it; client-wasm exports `content_version()` beside `protocol_version()`,
  `client-wasm/src/lib.rs:246`); the eval and `scripts/smoke-republish.sh` (which sed-patches the
  constant at its old path) read the new path, and the eval keeps its teeth. The client judges
  the public `config.content_version` against it right AFTER the protocol verdict, with the protocol
  check's semantics.
- Amend DECISIONS "Content is data compiled into game-core" (where the number lives; the client check)
  and the protocol-check entry (the content verdict follows it).

- **wr261204-h.1:** WHEN an admitted connection reads `config.content_version` lower than the
  client's, THE CLIENT SHALL end the connection and show that the server must update; WHEN higher,
  that the game must update; in both cases until reload, as the protocol refusal does.

- **wr261204-h.2:** WHEN `config.content_version` changes on an admitted connection, THE CLIENT
  SHALL judge it again, only toward refusal.

- **wr261204-h.3:** WHEN content under `game-core/content` changes without a `CONTENT_VERSION` bump,
  THE SYSTEM SHALL fail `evals/content-version.eval.mjs`, as it does today.
- Tests: `protocolCheck.test.ts` (the verdict as a pure function), the eval's own self-test.
- DoD: h.1–h.3 green; `just ci` green.

### wr261204-i — encounter kinds, the cost function and the fold (game-core)

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: game-core/src/world.rs, game-core/src/taming/types.rs, game-core/src/taming/rules.rs, game-core/src/content.rs, game-core/src/grass_encounter_tests.rs, game-core/content/encounters/000-core.ron, game-core/src/lib.rs, evals/baselines/content-hash.json, server-module/src/marshal.rs, server-module/src/content.rs, server-module/src/schema.rs, server-module/src/movement.rs, evals/client-surface-privacy.eval.mjs, client/src/module_bindings/**
after: [wr261204-g, wr261204-h]

- Design §2.1, §2.2, §2.3 (the draw), §2.9, §8. game-core plus the server's adaptation; server
  BEHAVIOUR is unchanged (the tick still rolls once per encounter step, now with the rate of the
  destination's kind — grass only today). Schema: the private `EncounterRow`'s single rate becomes a
  per-kind rate — always-serial; private, so the wire contract and protocol number are unaffected,
  but the bindings regenerate. Zone 0's table is FROZEN (`000-core.ron:20`; `client/e2e/recruit.spec.ts`
  budgets from rate 200): Grass stays 200 and its entries unchanged. The privacy pin
  (`evals/client-surface-privacy.eval.mjs:62`) follows the renamed field and its annotation, the
  `EncounterRow` comment and DECISIONS "Table privacy…" (`docs/DECISIONS.md:216`) say the encounter
  content is public through wasm and the row stays private only because nothing subscribes it.
- Contract: `EncounterKind` per map tile (`None`, `Grass`; the `~` glyph is `Grass`); a zone table
  holds a per-mille rate per kind, validated `0..=999`; `encounter_step_cost(...)` exactly as design
  §2.2 (player, moved, not warped, rate > 0, a band holding `lead_level`; `C(r) =
  round(-ln(1 - r/1000) × 2^16)`; a `cost_state` argument, empty today); `draw_budget(u)` as design
  §2.3; `predicted_stop(...)` as design §2.9; `MAX_INPUTS_IN_FLIGHT = 2` beside `MOVE_QUEUE_CAP`
  with a compile-time `MOVE_QUEUE_CAP >= MAX_INPUTS_IN_FLIGHT`. `CONTENT_VERSION` bumped.

- **wr261204-i.1:** WHEN a step is not a player's, did not move, resolved as a warp, lands on a kind
  with rate 0, or the lead level is in no band of the zone's table (lead level 0 included), THE
  SYSTEM SHALL cost it 0; otherwise `C(r)` of the destination kind.

- **wr261204-i.2:** WHEN budgets are drawn from 100,000 seeded `u` and walked over steps of one rate
  `r` (200 and 150), THE SYSTEM SHALL fire after a number of steps whose distribution matches the
  geometric distribution with `p = r/1000` (chi-square over the first 30 bins at α = 0.001; mean
  within 1 %).

- **wr261204-i.3:** WHEN content declares a rate of 1000 or more, or a kind with rate > 0 and no
  entries, THE SYSTEM SHALL refuse the content at validation.

- **wr261204-i.4:** WHEN `predicted_stop` folds a hint over pending inputs that cross a warp, bump
  a wall, turn in place, or stay inside the grace, THE SYSTEM SHALL return the tile a fire would
  happen on, or none, equal to the tick's own outcome for the same inputs (a property test over
  random walks against a reference that drains them one tick at a time).
- DoD: i.1–i.4 green; zone 0's quiet-at-9+ behaviour unchanged (an existing or new test); `just ci`.

### wr261204-r — the encounter row's per-kind rates and two more encounter kinds (declared consolidation)

type: feature · tier: hard
category: data-integrity · severity: MED
touches: game-core/src/world.rs, game-core/src/types.rs, game-core/src/taming/types.rs, game-core/src/taming/rules.rs, game-core/src/content.rs, game-core/src/grass_encounter_tests.rs, game-core/content/encounters/000-core.ron, game-core/content/zone_maps/000-core.ron, game-core/src/lib.rs, evals/baselines/content-hash.json, evals/baselines/spacetime-types.json, evals/spacetime-type-snapshot.eval.mjs, server-module/src/marshal.rs, server-module/src/content.rs, server-module/src/schema.rs, evals/client-surface-privacy.eval.mjs, client/src/module_bindings/**, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-k]

- Operator decision monster-realm#946 (2026-12-05), overriding DECISIONS "Schema changes are
  additive" for this change: no server runs in production, only engineers' local development
  servers, and the engineers wipe and re-initialise their databases once this feature is complete.
  So the change wr261204-i deferred (PR #945 kept one `encounter_rate` column, the Grass rate) ships
  as written, and this spec DECLARES it a consolidation: the snapshot checks' declared list names
  `wr261204-r`, and the declaration lasts this one schema change. The table is private, so the wire
  contract and both protocol numbers stay as they are (the operator's override waives the clause
  that raises the oldest served protocol); the bindings regenerate. The wipe is the existing wipe
  runbook (`ARCHITECTURE.md` "Schema and privacy model"), nothing new.
- Schema: the private `EncounterRow`'s `encounter_rate: u16` is replaced by one per-kind rate field
  (a `Vec` of `(kind, rate)` pairs or an equivalent `SpacetimeType` struct; the builder picks the
  shape that reads one kind's rate without a scan per step and records it as plan-delta). Adding a
  later kind must cost a content line and an enum arm, not a column.
- Two more encounter kinds (the operator asked for two, with room for more). Default, reversible
  (`decision-defaulted:946-kinds=Water+Sand`): `Water` on `w` (`TileKind::ShallowWater`) and `Sand`
  on `:` (`TileKind::Sand`); both glyphs already exist and are walkable, so no new art. If either is
  not walkable at the base, the builder picks another walkable non-grass class and records it as
  plan-delta. Zone 0's table stays FROZEN (Grass 200 and its entries unchanged); the new kinds reach
  players through a shipped zone that already holds those tiles, or the builder places a few in a
  non-frozen zone map — never in zone 0's Grass-budgeted path.
- DECISIONS: amend "Schema changes are additive" in place — its "Rules out" sentence about
  `encounter` holding one rate column per kind goes, and the record names #946 as the operator's
  authority for this consolidation. `CONTENT_VERSION` bumped.

- **wr261204-r.1:** WHEN the module is built, THE SYSTEM SHALL hold a zone's encounter rates in one
  per-kind field of `EncounterRow` and no `encounter_rate` column, and the schema snapshot check
  SHALL pass only because the declared list names `wr261204-r` (with the marker removed it refuses).
- **wr261204-r.2:** WHEN a step lands on a `Water` or `Sand` tile of a zone whose table gives that
  kind a rate above 0, THE SYSTEM SHALL cost it `C(r)` of that kind, exactly as wr261204-i.1 does
  for `Grass`; a kind the table does not name has rate 0.
- **wr261204-r.3:** WHEN the server marshals shipped content into `EncounterRow`, THE SYSTEM SHALL
  store every kind's rate the content declares, and reading any kind back SHALL return the content's
  rate (a test over every shipped zone and every kind).
- **wr261204-r.4:** WHEN shipped content is loaded, THE SYSTEM SHALL give each of `Water` and `Sand`
  a rate above 0 with entries in at least one zone, and zone 0's table SHALL equal its frozen value.
- DoD: r.1–r.4 green; zone 0 quiet-at-9+ unchanged; `just ci` green; the PR body names the wipe.
- Operator answer, decision issue monster-realm#955 (2026-12-05), accepting the build's
  recommendation (a): `ShallowWater` blocks movement, so `Water` ships fully wired (the rule, zone
  1's rate, its own slot in the row) but DORMANT — no step reaches it — and `Sand` is the one live
  added kind. That satisfies r.4 as written (a rate above 0 with entries); nothing moves onto Path or
  Floor, and no new terrain class is added. Making shallow water enterable is its own slice,
  `wr261204-u`, which owns residual `R-wr261204-r-NOTEC6059F`.

### wr261204-j — the lock allowance: a battle start lets in-flight steps finish

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/schema.rs, client/src/module_bindings/**, client/e2e/pvp-accept-mid-walk.spec.ts
after: [wr261204-i]

- Design §3 (operator ruling R12, mechanism per the final review). Schema: one private
  `move_intent` column, `lock_allowance` — always-serial.
- Contract: every battle start (wild `tactics.rs:2000`, PvP and practice `:2218`) keeps the queue
  and sets `lock_allowance = MAX_INPUTS_IN_FLIGHT − queue length` (saturating) in place of
  `drop_queued_moves`; while in battle, `enqueue_move`/`set_move` admit an input only while the
  allowance is > 0 (decrementing), else the unchanged refusal; `clear_queue` stays allowed; the tick
  drains a battler's queue normally, warps included (the drain lock `movement.rs:646-670` and the
  battle warp guard `:680-713` give way to the bounded allowance; only the guard's battle half goes —
  `skip_warp`'s `unwrap_or(true)`, `movement.rs:692`, still keeps an NPC in its home zone). A start
  inside the tick sets the allowance on the tick's own `intent` copy. `wr261204-g.2`'s test (the
  queue empty after a wild start) is rewritten to the allowance. Amend DECISIONS "Battle lifecycle
  and PvP" ("a battle start empties… never runs after it"; "blocked twice") and ARCHITECTURE
  "Movement" (`ARCHITECTURE.md:356`).

- **wr261204-j.1:** WHEN a battle starts for a player with queued steps and inputs still on the
  network, THE SYSTEM SHALL drain them, at most `MAX_INPUTS_IN_FLIGHT` in all, ending on the tile they
  aim at (through a warp if one is among them), and SHALL refuse every later movement input until the
  battle ends.

- **wr261204-j.2:** WHEN a challenged player is holding a walk at 0, 100 and 150 ms each way and the
  challenge is accepted, THE SYSTEM SHALL show that player's avatar, on its own screen and on the
  challenger's, reaching the same final tile with no backward move (two-context e2e,
  `--repeat-each=10`).

- **wr261204-j.3:** WHEN a client sends more movement inputs than its allowance during a battle, THE
  SYSTEM SHALL refuse the excess and move the character at most `MAX_INPUTS_IN_FLIGHT` tiles in all.

- **wr261204-j.4:** WHILE a player is in a battle, THE SYSTEM SHALL start no wild encounter for them
  on an allowance step.
- DoD: j.1–j.4 green; `just ci` green.

### wr261204-k — whiteout: a party with no conscious monster after a battle returns to the healer

type: feature · tier: hard
category: gameplay · severity: MED
touches: server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/raising.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/schema.rs, client/src/module_bindings/**
after: [wr261204-j]

- Design §6 (operator ruling R16). Schema: one private `move_intent` column,
  `pending_relocation` — always-serial. `decision-defaulted:whiteout-penalty=none` and the
  destination rule are the documented defaults.
- Contract: in `finish` after HP persistence, each human participant whose party has no conscious
  monster is healed in full (the `heal_party` effect, no item cost, no cooldown) and gets a pending
  relocation to the destination heal location; the zone tick applies it through the warp arm, BEFORE
  its empty-queue branch (`movement.rs:642` — a whited-out player usually stands still) (queue
  cleared, `Idle`, destination zone tick armed), so the tick stays the only writer of position, queue
  and ack. A player offline when it applies gets it in `last_position`. Record a new DECISIONS entry.

- **wr261204-k.1:** WHEN a wild, PvP or practice battle settles and a participant's party has no
  conscious monster, THE SYSTEM SHALL heal that party in full and, within one tick (with no input
  from that player), place the
  character `Idle` on the destination tile with an empty queue: the lowest-`location_id` heal location
  in its zone, else the lowest overall.

- **wr261204-k.2:** WHEN a battle settles with at least one conscious monster in a participant's
  party, THE SYSTEM SHALL neither heal nor move that participant.

- **wr261204-k.3:** WHEN a whiteout applies to a player who disconnected before it, THE SYSTEM SHALL
  restore them on the destination tile at their next join.
- DoD: k.1–k.3 green (native-host tests); `just ci` green.

### wr261204-l — the encounter countdown on the server

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/schema.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/privacy.rs, server-module/src/lifecycle_tests.rs, game-core/src/lib.rs, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**
after: [wr261204-r]

- Design §2.3–§2.8, §2.11. Schema: the private `encounter_budget` table and the public
  `character.encounter_hint` column — always-serial; the appended column is a wire-contract break
  (raise `PROTOCOL_VERSION` and the oldest served protocol; operator choice #873).
- Contract: `wild_preflight` split from `start_wild_tactical` with classed refusals; per drained step
  the owed budget, grace and arming exactly as design §2.5; the relatch rule of §2.6 (zone entry,
  `lead_level` change, rejoin, arming flip — detected by the tick at design §2.5 step 3 against
  `seen_entity_id`/`seen_zone`/`seen_lead_level`, so only the tick writes the table; a new row starts
  `armed = false`, `grace = M + 1`); `REVEAL(zone)` per §2.7; the hint per §2.8 in the tick's ONE
  `character` write; the budget registered in the data lifecycle, the guest-claim rekey and the erase
  cascade, excluded from export and `account_has_game_data`. Amend DECISIONS (new entry: the encounter
  countdown; `encounter_budget` added to "Table privacy…"'s private tables).

- **wr261204-l.1:** WHEN a player walks encounter tiles of one rate while armed, THE SYSTEM SHALL
  start wild battles at the geometric rate of today (a seeded native-host run of 20,000 steps within
  the i.2 tolerance) and never on a step with grace > 0.

- **wr261204-l.2:** WHILE a player cannot battle (fainted party, open trade, deletion gate), THE
  SYSTEM SHALL keep decrementing the budget to 0, start no battle and log nothing, and SHALL start the
  owed battle on the first costed step at or after the (`MAX_INPUTS_IN_FLIGHT + 1`)-th drained input
  following the one that observes arming return.

- **wr261204-l.3:** THE SYSTEM SHALL publish `encounter_hint` as `Some` only for an armed player
  whose budget is within `REVEAL` of their zone, in the same transaction as the position it belongs
  to, and `None` otherwise (NPCs always `None`).

- **wr261204-l.4:** WHEN a player enters a zone, rejoins (a new `entity_id`, same zone included),
  their `lead_level` changes, or they become armed, THE SYSTEM SHALL start no wild battle on the
  drained input that observes it nor on the next `MAX_INPUTS_IN_FLIGHT` drained inputs.

- **wr261204-l.5:** WHEN a player is erased, claimed into an account, or moved between identities,
  THE SYSTEM SHALL delete, rekey or move their budget with their other identity-keyed rows.
- DoD: l.1–l.5 green; the preflight's cost per costed step at the scale-readiness population
  measured and recorded in the PR (design §12); `just ci` green.

### wr261204-m — the client stops on the predicted encounter tile

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/shell/movement.ts, client/src/shell/movement.slowLink.test.ts, client/src/prediction/predictor.ts, client-wasm/src/lib.rs, client/src/net/rowConvert.ts, client/src/net/store.ts, client/e2e/slow-link-walk.spec.ts
after: [wr261204-l]

- Design §2.9, §2.10. Contract: client-wasm exports `predicted_stop`, `encounter_step_cost` inputs
  and `MAX_INPUTS_IN_FLIGHT`; `sendIntent` is the one choke point refusing (a) a move with
  `MAX_INPUTS_IN_FLIGHT` inputs undrained past the last row and (b) a move past the predicted stop;
  turns in place allowed; resume on a row whose fold predicts no stop; moving inputs wait for the
  first own row. `frameLoopMaySend`'s literal bounds become the constant. Amend
  DECISIONS "Held keys: commit threshold and warp continuity" (the send rules).

- **wr261204-m.1:** WHEN a held walk at 0, 100 and 150 ms each way (60 and 30 Hz) reaches a tile
  where the server starts a wild battle, THE SYSTEM SHALL show the own avatar stopping on that tile
  with no backward move (0 slide-backs over 200 encounters per link).

- **wr261204-m.2:** WHEN the server does not start a battle at a predicted stop (arming lost), THE
  SYSTEM SHALL resume the held walk on the next row, stalling at most one round trip.

- **wr261204-m.3:** WHILE no stop is predicted, THE SYSTEM SHALL keep every number wr261204-d
  recorded (5 tiles/s at 100 and 150 ms; teleports 0/450 at 60 Hz and at most 3/450 at 30 Hz on a
  local link; mid-walk turns accepted).
- DoD: m.1–m.3 green (vitest simulation + `client/e2e/slow-link-walk.spec.ts`); `just ci` green.

### wr261204-n — three inputs in flight (only on a measured go)

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: game-core/src/world.rs, client/src/shell/movement.ts, client/src/shell/movement.slowLink.test.ts, docs/send-pipeline-depth.md
after: [wr261204-f, wr261204-m]
blocked: wontfix — `docs/send-pipeline-depth.md` records `fork-a: no-go` (wr261204-f.1, monster-realm#944): three inputs in flight with `MOVE_QUEUE_CAP` 3 pauses in 194 of 200 walk starts at 150 ms each way (shipped: 64), and the paced variant moves a stand-still into 3 of 52 held walks. Not built; R-wr261204-d-X3 is wontfix by the same line.

- Design §4. Contract: `MOVE_QUEUE_CAP` 3 and `MAX_INPUTS_IN_FLIGHT` 3 together; the reveal and the
  grace follow from the constant. Amend DECISIONS (the held-key entry's in-flight rule).

- **wr261204-n.1:** WHEN a held walk starts at 150 ms each way, THE SYSTEM SHALL show a walk-start
  pause in 0 of 200 presses, accept a second direction pressed at walk start, and keep teleports and
  refused mid-walk turns at or below wr261204-f.1's shipped numbers.
- DoD: n.1 green on the slow-link e2e and simulation; `just ci` green.

### wr261204-o — confirmed reads (only on a measured go) and hosting near players

type: feature · tier: routine
category: netcode-determinism · severity: LOW
touches: client/src/net/connection.ts, docs/PLAYTEST.md, docs/local-play.md, docs/spacetimedb-2.16.md
after: [wr261204-f]

- Design §5 A1, A5. The A1 half applies only when `docs/remote-timeline.md` records
  `confirmed-reads-off: go` (wr261204-f.4); on `no-go` it records why in
  `docs/spacetimedb-2.16.md` and ships the docs half alone.

- **wr261204-o.1:** WHEN the verdict is `go`, THE CLIENT SHALL open every SpacetimeDB connection
  with confirmed reads explicitly off (a unit test on the builder options), and `docs/spacetimedb-2.16.md`
  SHALL record the setting and the accepted risk (a host crash can roll back a write shown moments
  before; the server stays authoritative).

- **wr261204-o.2:** THE docs (`docs/PLAYTEST.md`, `docs/local-play.md`) SHALL make a disk-backed
  server on one of the players' machines or the LAN the side-by-side default, naming WSL2's NAT hop.
- DoD: o.1 (when go) and o.2; `just ci` green.

### wr261204-s — a remote stop is not drawn past its tile (pulled forward, operator-ruled)

type: feature · tier: hard
category: netcode-determinism · severity: LOW
touches: client/src/render/interpolation.ts, client/src/render/interpolation.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/render/config.ts, client/e2e/pvp-accept-mid-walk.spec.ts
after: [wr261204-j]

- Operator ruling, decision issue monster-realm#947 (2026-12-05): "Pull a small renderer fix
  forward into its own slice before -q: do not continue a remote walk past its tile when the
  published queue is empty; that changes every remote stop, not only this one." Builds before
  `wr261204-q` (its `after:` names this slice).
- Measured at `a67f3186` (`docs/remote-timeline.md` "Stand-stills, overshoots and settle-backs"):
  every remote walk that ended on open ground overshot by up to half a tile and slid back, 84 of 84,
  on every link. The cause is `continueWalk` (`client/src/render/interpolation.ts`, called from
  `client/src/render/renderResolver.ts` while `renderTime > c.latest.receivedAt`), capped by
  `CONTINUE_MAX_TILES` (`client/src/render/config.ts`). The `-j` e2e
  (`client/e2e/pvp-accept-mid-walk.spec.ts`) holds the challenger's screen to a settle-back of at most
  `CONTINUE_MAX_TILES`: the `wr261204-j.2` deferral.
- Contract: the continued walk runs only while the remote's newest row publishes a non-empty move
  queue (the store keeps the published queue current on same-tile rows,
  `client/src/net/store.ts`). A row with an empty queue ends it, and the remote holds on that row's
  tile. Risk to measure, not assume: the server writes an empty-queue `Idle` row between the steps of
  a held walk as well as after it (the "Why" of DECISIONS "Remote interpolation: adaptive delay; hold,
  except a bounded continued walk", item pt3-2026-10-159), so the change can bring back the per-tile
  pause that entry ruled out. Amend that entry in place (the stop now ends the continued walk; the
  half-tile cap is no longer the backward correction a stop shows) and ARCHITECTURE "Rendering".

- **wr261204-s.1:** WHEN a remote's newest row publishes an empty move queue, THE SYSTEM SHALL draw
  that remote no farther than its tile along its walk (unit tests on the resolver and
  `continueWalk`'s caller).

- **wr261204-s.2:** WHEN the A0 rig of `docs/remote-timeline.md` runs on the local, 100 ms, 150 ms
  and uneven 40–120 ms links, THE SYSTEM SHALL show no overshoot and no settle-back for a walk ending
  on open ground, and no more stand-stills of 50 ms or of 100 ms per walk than the baseline at
  `a67f3186`.

- **wr261204-s.3:** WHEN a challenged player is holding a walk at 0, 100 and 150 ms each way and the
  challenge is accepted, THE SYSTEM SHALL draw that player's avatar on the challenger's screen ending
  on its final tile with no backward move: the `-j` e2e's settle-back bound goes from
  `CONTINUE_MAX_TILES` to zero (`--repeat-each=10`).
- DoD: s.1–s.3 green; s.2 measured with the A0 rig and recorded in `docs/remote-timeline.md`; on a
  measured stand-still regression the slice does not merge: it parks with the numbers. `just ci`
  green.

### wr261204-t — is the SSH-forward route for a second player safe? (security analysis)

type: design · tier: hard
category: security-privacy · severity: MED
touches: docs/local-play-transport-security.md, docs/PLAYTEST.md, docs/local-play.md
after: [wr261204-o]

- Operator answer, decision issue monster-realm#951 (2026-12-05), on `wr261204-o.2`'s route (the
  second player opens `ssh -L 3000 / -L 4173` to the host so the client only ever opens
  `ws://127.0.0.1`, keeping DECISIONS "Private servers carry their own encryption…"): "Do a proper
  security analysis of the SSH proposal and try to accurately determine whether or not this is a
  risk. If [it] determines that allowing random clients to connect to a server through SSH is safe,
  then I am ok with … keeping the SSH-tunnel route. But only if it is safe. If it is not safe, we
  will have to find an alternative. What about encrypting and decrypting the messages before and
  after sending them over the WS connection as plaintext? … Is that correct or do we need another
  alternative?"
- No verdict is assumed here. The analysis names its threat model (a stranger on the LAN, a
  dishonest second player, a stolen invite) and works from what the documented commands actually
  grant, not from what the route is meant to grant: an SSH login is a host account, not a port; what
  `authorized_keys` options (`restrict`, `permitopen=`, `command=`) or a dedicated no-shell account
  remove, and whether the docs can make that the only path a tester follows.
- The operator's alternative is answered on its own terms: whether a websocket carries pre-encrypted
  payloads unchanged; where the SpacetimeDB SDK and server sit between the game and the socket (who
  could encrypt and decrypt, and with what keys); and what hand-built message encryption would have
  to get right that TLS already does (key exchange, authentication of the server, replay). Other
  alternatives are weighed beside it, including the `wss:` route DECISIONS already rules for.

- **wr261204-t.1:** THE analysis (`docs/local-play-transport-security.md`) SHALL state, for the
  SSH-forward route as `docs/PLAYTEST.md` and `docs/local-play.md` document it, what each party in
  the threat model can do, each claim tied to a cited source (OpenSSH manual page, SpacetimeDB
  docs, the repo's own code) or to a command run and its recorded output, and a verdict: `safe`,
  `safe-with-restrictions` (naming them) or `unsafe`.

- **wr261204-t.2:** THE analysis SHALL answer the operator's question on encrypting messages
  before they enter the websocket (whether it works, what it would take in this stack, and its
  risks) and compare it with at least the `wss:` route, recommending one.

- **wr261204-t.3:** WHEN the verdict is not `safe`, THE docs (`docs/PLAYTEST.md`,
  `docs/local-play.md`) SHALL carry the restrictions the analysis requires, or withdraw the route and
  say so, and the slice SHALL raise the recommendation to the operator through `mr-ask-drew`
  (a security disposition is the operator's).
- DoD: t.1–t.3; the verdict and its reason recorded in `docs/DECISIONS.md` beside "Private
  servers carry their own encryption…" (amended in place if the route changes). `just ci` green.

### wr261204-u — shallow water is enterable: wading, so the Water kind goes live

type: feature · tier: hard
category: gameplay · severity: MED
touches: game-core/src/types.rs, game-core/src/world.rs, game-core/src/npc/mod.rs, game-core/src/grass_encounter_tests.rs, client-wasm/src/lib.rs, client/src/render/world.ts, client/src/render/terrainLayout.ts, docs/art/style-guide.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-r]

- Operator answer, decision issue monster-realm#955 (2026-12-05): "I accept the recommended
  decision" — option (a): leave `wr261204-r` as shipped and make shallow water enterable in a slice
  of its own; `Water` then goes live with no content or schema change. Owns residual
  `R-wr261204-r-NOTEC6059F`.
- `TileKind::ShallowWater` becomes walkable (`is_walkable`, and the class table `class_row` that
  pins it); `DeepWater` stays blocked. The server's step check and the client's predictor both read
  the one game-core rule (through `client-wasm`), so they cannot disagree.
- The three questions #955 left to this slice, each settled here and recorded in `docs/DECISIONS.md`
  (one entry, title-keyed): how a character on shallow water is drawn (default, reversible:
  `decision-defaulted:955-wading-draw=lower body clipped by the water surface`, no new art);
  whether NPCs wander into it (default, reversible: `decision-defaulted:955-npc-wade=no`, so wander
  paths and talk positions are unchanged); and zone 0's pond, which stays encounter-free because
  zone 0's frozen table rates no `Water`.
- `docs/art/style-guide.md`'s class table: `ShallowWater` reads walkable and names its encounter
  kind; ARCHITECTURE's terrain/movement section matches.

- **wr261204-u.1:** WHEN a character steps onto a `ShallowWater` tile, THE SYSTEM SHALL accept the
  step on the server and in the client's prediction alike, AND a step onto `DeepWater` SHALL stay
  rejected.
- **wr261204-u.2:** WHEN a step lands on a `ShallowWater` tile of a zone whose table rates `Water`
  above 0 (zone 1 as shipped), THE SYSTEM SHALL cost it `C(r)` of the `Water` kind, AND a step onto
  zone 0's pond SHALL never start an encounter.
- **wr261204-u.3:** WHEN an NPC wanders, THE SYSTEM SHALL never move it onto a `ShallowWater` tile.
- **wr261204-u.4:** WHEN a character stands on a `ShallowWater` tile, THE client SHALL draw it per
  the recorded wading decision (a render test on the draw it produces, not a source scan).
- DoD: u.1–u.4 green; zone 0 quiet-at-9+ unchanged; the zone 1 shop, zone-sync and movement e2e
  routes unchanged; `just ci` green.

### wr261204-p — one server clock replaces the interpolation delay

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/net/serverClock.ts, client/src/render/interpolation.ts, client/src/render/renderResolver.ts, client/src/shared/interpConfig.ts, client/src/render/config.ts, client/src/net/store.ts, client/src/main.ts, client/src/shell/battleFrame.ts
after: [wr261204-f]

- Design §5 A2 (rulings R11, R17). Contract: one per-connection server-time estimate on
  `performance.now()` with `Delta = p95 lateness` as design §5 states; remote playback on server
  stamps; the per-character jitter EWMA and the 0.5–2.5-step adaptive delay are deleted. The battle
  countdowns keep working off the same estimate (its feeders, `client/src/main.ts` and
  `client/src/shell/battleFrame.ts`, pass `performance.now()` instead of `Date.now()`). Amend
  ARCHITECTURE "Rendering" and DECISIONS "Remote interpolation: adaptive delay; hold, except a
  bounded continued walk" (`docs/DECISIONS.md:640`; its "Rules out a single global interpolation
  delay" is reversed, with the reason).

- **wr261204-p.1:** WHEN the A0 rig of `docs/remote-timeline.md` runs on the uneven 40–120 ms link,
  THE SYSTEM SHALL draw each remote step with a duration spread no wider than one frame and no more
  stand-stills than the baseline.

- **wr261204-p.2:** WHEN a late or bunched pair of rows arrives on a local link, THE SYSTEM SHALL
  return `Delta` to within 5 ms of its prior value within 64 samples, and never exceed `STEP_MS`.

- **wr261204-p.3:** WHEN measured on the local, 100 ms and 150 ms links, THE SYSTEM SHALL show an A
  keydown to B first pixel and a held-walk gap no worse than the baseline at every percentile.
- DoD: p.1–p.3 green, measured with the A0 rig and recorded in `docs/remote-timeline.md`; `just ci` green.

### wr261204-q — the public intent event and remotes on their owner's timeline (only on a measured go)

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/schema.rs, game-core/src/lib.rs, client/src/net/worldScope.ts, client/src/net/store.ts, client/src/render/interpolation.ts, client/src/render/renderResolver.ts, client/e2e/remote-walk.spec.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**
after: [wr261204-m, wr261204-p, wr261204-s]

- Design §5 A3, A4 (ruling R18 Q1, Q2). Schema: the public EVENT table `move_intent_event` —
  always-serial; a new wire-contract entry raises `PROTOCOL_VERSION` (DECISIONS "The module
  publishes its protocol numbers…", `docs/DECISIONS.md:1374`) but not the oldest served protocol
  (a new table breaks no older client). Contract: one `write_intent` choke point for
  the intent reducers and the allowance intake, never the tick (`seed_intent` exempt); per-zone
  subscription; remotes scheduled `start_j = max(stamp_j + Delta, end_(j-1))` with the
  `[0.85, 1] × STEP_MS` duration clamp and positions from `predicted_stop`. Amend DECISIONS
  "Movement intent is private; the tick publishes it" (the event is the one exception, with the
  measured bytes) and ARCHITECTURE "Rendering".

- **wr261204-q.1:** WHEN A holds a 20-tile walk on a local link, THE SYSTEM SHALL keep B's drawn
  remote within 50 ms of A's drawn own avatar at p95 (A0 rig), and A keydown to B first pixel from
  rest at most 60 ms at p95.

- **wr261204-q.2:** WHEN A's walk reaches a predicted encounter stop, a warp, a wall or a turn in
  place, THE SYSTEM SHALL draw the remote on B ending on the same tile as A's own screen with no
  backward move (two-context e2e, `--repeat-each=10`).

- **wr261204-q.3:** WHEN an intent event is missed (zone entry, reconnect), THE SYSTEM SHALL fall
  back to `-p`'s playback and never draw a remote more than `MAX_INPUTS_IN_FLIGHT` tiles from its
  authoritative tile.

- **wr261204-q.4:** WHEN measured with the f.3 bot, THE SYSTEM SHALL stay inside the 20 KB/s
  per-client budget at the population f.3 used.
- DoD: q.1–q.4 green (q.1 and q.4 measured with the A0 rig, numbers in `docs/remote-timeline.md`); `just ci` green.
