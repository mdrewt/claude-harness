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
finds it safe). Decision issue monster-realm#958 answered: the route stays out until `wss:` exists.
Added 2026-12-05 from decision issue monster-realm#955: `wr261204-u` (shallow water becomes
enterable, so the `Water` kind `wr261204-r` wires reaches players with no content or schema change).
Added 2026-12-05 from decision issue monster-realm#954: the movement design
(`movement-design.md`, this directory; its open items decided by the operator on 2026-12-05, PR
claude-harness#336 under review), cited as
"movement design §N", and its build slices, in build order: `wr261204-v` (the rig's new rows and
`why()`), `wr261204-p` (one server clock on write stamps; rewritten in place under its id, so there
is no second clock slice), `wr261204-w` (a release is sent; `held` on tick rows), `wr261204-x` (the
server applies a step at accept), `wr261204-x2` (the cadence sender), `wr261204-y` (change events),
`wr261204-y1` (recorded link traces: capture and transform tools, added 2026-12-06),
`wr261204-y2` (the new watcher), `wr261204-y3` (`Delta`'s percentile tuned on deterministic link
traces, added 2026-12-06), then `wr261204-l` and `wr261204-m` (rewritten under their ids for
apply-at-accept, their approved intent kept) and `wr261204-z` (deletion; NPCs on dated publication).
`wr261204-q` and `wr261204-s` are replaced and carry `blocked: wontfix`. This chain's schema slices
(`-p`, `-w`, `-x`, `-y`, `-l`, `-z`) are always-serial and chained by `after:`.
Added 2026-12-15 (operator, in session; movement design ruling M9): `wr261204-y6` (a held step
that arrives a little past `ALLOW_MS` late is back-dated at most `ALLOW_MS`; it amends x.1, and
`wr261204-z1` waits for it).

Added 2026-12-19 (operator, in session; "use your best judgement" on the post-merge reviews of
`rb-166` and `rb-167`): `wr261204-lh1` (the local-host login keeps a refused identity and warns,
refuses every other loopback spelling, and the operator-login doc paths it missed) and
`wr261204-np1` (np-a.9 repeats a setup only when a late step explains the failed check).
Post-merge review findings of `rb-*` slices are scheduled by hand as roadmap slices, not promoted
as residuals.

Added 2026-12-21 (operator, in session; movement design ruling M11): `wr261204-y8` switches the
watcher on by the operator's ruling, and `wr261204-y9` (zone changes on the watcher's timeline, the
client's values tuned by an offline replay, the overnight runner reduced to the build it runs on)
comes before `wr261204-z`.

Amended 2026-12-21 (supervisor; decision monster-realm#1057 defaulted, the operator not yet
answered): `wr261204-y9` merged as monster-realm#1058 with only its zone handling built (y9.1 and
y9.2 met); its remainder is three slices built in this order: `wr261204-y10` (the one-build runner
and the door-walk measures), `wr261204-y11` (the clock's fix and the confirmation night) and
`wr261204-y12` (the replay tool and the tuning, with a night of its own). `wr261204-z` waits for
all three.

Answered 2026-12-21 (operator, monster-realm#1057 and #1056): #1057 as defaulted ("Merge (A) now on
the unit and e2e evidence, then build (B)"). #1056 replaces its default: the server publishes a leave
event when a character leaves a zone other than by a door, built in its own slice,
`wr261204-y13`, after `wr261204-y11` (y11's build and its night stay as they are).

Answered 2026-12-22 (operator, monster-realm#1068): the watcher's flat buffer is 80 ms ("+58 ms
start; a smaller gain on the uneven links"), not the replay's first-ranked 100 ms. `wr261204-y12`
merged as monster-realm#1069 with the tool and the scores only; `wr261204-y14` applies 80 ms and runs
y12.3's night for it, after `wr261204-y13`.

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
touches: game-core/src/world.rs, game-core/src/types.rs, game-core/src/taming/types.rs, game-core/src/taming/rules.rs, game-core/src/content.rs, game-core/src/grass_encounter_tests.rs, game-core/content/encounters/000-core.ron, game-core/content/zone_maps/000-core.ron, game-core/src/lib.rs, evals/baselines/content-hash.json, evals/baselines/spacetime-types.json, evals/spacetime-type-snapshot.eval.mjs, server-module/src/marshal.rs, server-module/src/content.rs, server-module/src/schema.rs, evals/client-surface-privacy.eval.mjs, evals/battle-schema-snapshot.eval.mjs, evals/baselines/table-schemas.json, client/src/module_bindings/**, docs/DECISIONS.md, ARCHITECTURE.md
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
touches: server-module/src/movement.rs, server-module/src/tactics.rs, server-module/src/schema.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/battle_tests.rs, server-module/src/content.rs, server-module/src/content_tests.rs, server-module/src/economy_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/marshal_tests.rs, server-module/src/monster_mgmt_tests.rs, server-module/src/movement_tests.rs, server-module/src/npc_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/pvp_tests.rs, server-module/src/raising_tests.rs, server-module/src/tactics_tests.rs, server-module/src/trading_session_tests.rs, server-module/src/trading_tests.rs, server-module/src/accounts.rs, game-core/src/lib.rs, game-core/src/world.rs, client/src/main.accel.test.ts, client/src/main.boot.test.ts, client/src/main.chips.test.ts, client/src/main.controls.test.ts, client/src/main.dialogueDismiss.test.ts, client/src/main.dialogueEnded.test.ts, client/src/main.dispatch.test.ts, client/src/main.feedbackCore.test.ts, client/src/main.frameErrorWiring.test.ts, client/src/main.help.test.ts, client/src/main.hintBar.test.ts, client/src/main.input.test.ts, client/src/main.menu.test.ts, client/src/main.notices.test.ts, client/src/main.noticesRt.test.ts, client/src/main.partyFull.test.ts, client/src/main.reconnectStack.test.ts, client/src/main.remap.test.ts, client/src/main.screensWiring.test.ts, client/src/main.shopBalance.test.ts, client/src/main.signInGate.test.ts, client/src/main.social.test.ts, client/src/main.targetKindGate.test.ts, client/src/main.worldAccount.test.ts, client/src/main.worldReveal.test.ts, client/src/main.zoneCue.test.ts, client/src/net/connection.runtime.test.ts, client/src/net/rowConvert.test.ts, client/src/net/rowConvert.ts, client/src/net/store.test.ts, client/src/net/store.ts, client/src/prediction/movementSim.test.ts, client/src/prediction/predictor.test.ts, client/src/prediction/predictor.ts, client/src/render/config.ts, client/src/render/interpolation.test.ts, client/src/render/renderResolver.test.ts, client/src/shell/config.test.ts, client/src/shell/config.ts, client/src/shell/devHooks.test.ts, client/src/shell/devHooks.ts, client/src/shell/feedback.test.ts, client/src/shell/inputState.test.ts, client/src/shell/interact.test.ts, client/src/shell/movement.slowLink.test.ts, client/src/shell/movement.test.ts, client/src/shell/movement.ts, client/src/shell/screenContext.test.ts, client/src/shell/session.test.ts, client/src/shell/views.test.ts, client/src/ui/interactModel.test.ts, client/src/ui/screens/bagScreen.boot.test.ts, client/src/ui/screens/journalScreen.boot.test.ts, client/src/ui/screens/profileScreen.boot.test.ts, client/src/ui/screens/socialScreen.boot.test.ts, client/src/ui/screens/socialScreen.test.ts, client/src/ui/socialModel.test.ts, client/test-util/mainBootHarness.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**, evals/baselines/table-schemas.json, evals/baselines/spacetime-types.json, docs/remote-timeline.md, docs/DECISIONS.md
after: [wr261204-r, wr261204-y]

- Rewritten 2026-12-05 (same id, same approved intent) from decision issue monster-realm#954: the
  slice builds after `wr261204-y`, when a step is applied in the accepting reducer (movement design
  §4 rule 5, §17). Design §2.3–§2.8 stand, read with three changes: "drained" means "accepted"; the
  reducer's accepted-step arm, not the tick, runs the countdown; and the blind bound is
  `ENCOUNTER_HORIZON`, not M (below). Design §2.11's order of work inside the tick no longer applies.
- Schema: the private `encounter_budget` table and the public `character.encounter_hint` column —
  always-serial; the appended column is a wire-contract break (raise `PROTOCOL_VERSION` and the
  oldest served protocol; operator choice #873). Measured inventory @ `98bd43f2`: `Character {…}`
  literals in 22 server files and row fixtures in 58 client files, all listed in
  `touches:`; re-measure at your own base.
- Who rolls: `enqueue_move`'s accepted-step arm, where `wr261204-x` put `roll_encounter_step`. Per
  accepted step of a player (warp steps included) it runs design §2.5 steps 1–4: the owed budget,
  the grace, the relatch and arming of §2.6 against `seen_entity_id`/`seen_zone`/`seen_lead_level`,
  and the fire. Only this arm writes `encounter_budget` (design §2.3's "only the tick writes" becomes
  "only the accepted-step arm writes"). A new row starts `armed = false`,
  `grace = ENCOUNTER_HORIZON + 1`.
- `ENCOUNTER_HORIZON` (one game-core constant, exported to the client) replaces M in design §2.5–§2.7:
  the most inputs the server can accept past the newest own row a client has seen. It is set to
  `wr261204-x2.6`'s measured maximum over the gated links (model: 2 on even links, 3 on 40–120 ms, 4
  on 20–140 ms), so the reveal and the grace, `ENCOUNTER_HORIZON + 1`, are 3 to 5 steps. Decided
  provisionally under ruling M7 (movement design §14 item 12). A measured maximum above 4 goes back
  to the operator through `mr-ask-drew` before this slice builds.
- Effect lead, the encounter half (ruling M7; movement design §4 rule 12): `wr261204-x`'s
  `pending_effect` gains the kind `Encounter`. On a costed step whose slot starts more than
  `EFFECT_LEAD_MS` after now, the whole countdown arm (budget, grace, relatch, fire) is deferred to
  the first tick or accepted input at or after `due`, and an `enqueue_move` before `due` is refused
  `"effect pending"` with the budget untouched. The lock allowance is computed at execution. Every
  costed step far enough ahead is deferred, whether or not it would fire, so a deferral or a refusal
  tells a client nothing. The tick may therefore write the budget when it executes a pending
  countdown arm; it writes it at no other time.
- Who writes the hint: the tick. At publication it reads the budget row and writes
  `encounter_hint` per design §2.8 in its one `character` write, on change only; it never writes the
  budget. Position and hint come from one transaction's state, so they agree.
- Where `Stop{Encounter}` is emitted: a fire starts the battle in the reducer, which sets the lock
  allowance, clears `held` and emits the event through `wr261204-y`'s `write_intent`. This slice
  changes what decides a fire, not the emission.
- Also in the contract, unchanged: `wild_preflight` split from `start_wild_tactical` with classed
  refusals; `REVEAL(zone)` per design §2.7; the budget registered in the data lifecycle, the
  guest-claim rekey and the erase cascade, excluded from export and `account_has_game_data`. Amend
  DECISIONS (new entry: the encounter countdown; `encounter_budget` added to "Table privacy…"'s
  private tables).

- **wr261204-l.1:** WHEN a player walks encounter tiles of one rate while armed, THE SYSTEM SHALL
  start wild battles at the geometric rate of today (a seeded native-host run of 20,000 accepted
  steps within the i.2 tolerance) and never on a step with grace > 0.

- **wr261204-l.2:** WHEN a player cannot battle (fainted party, open trade, deletion gate), THE
  SYSTEM SHALL keep decrementing the budget to 0, start no battle and log nothing, and SHALL start the
  owed battle on the first costed step at or after the (`ENCOUNTER_HORIZON + 1`)-th accepted input
  following the one that observes arming return.

- **wr261204-l.3:** WHEN the tick publishes a player's row, THE SYSTEM SHALL set `encounter_hint` to
  `Some` only for an armed player whose budget is within `REVEAL` of their zone, computed from the
  same state as the position in that write, and `None` otherwise (NPCs always `None`).

- **wr261204-l.4:** WHEN a player enters a zone, rejoins (a new `entity_id`, same zone included),
  their `lead_level` changes, or they become armed, THE SYSTEM SHALL start no wild battle on the
  accepted input that observes it nor on the next `ENCOUNTER_HORIZON` accepted inputs.

- **wr261204-l.5:** WHEN a player is erased, claimed into an account, or moved between identities,
  THE SYSTEM SHALL delete, rekey or move their budget with their other identity-keyed rows.

- **wr261204-l.6:** WHEN the countdown fires on an accepted step, THE SYSTEM SHALL start the battle
  in that reducer call, clear `held`, and emit one `StopEncounter` event whose `from` is the fire
  tile (native-host test), AND a tick that executes no pending effect SHALL write no row of
  `encounter_budget` (native-host test counting writes across 1,000 ticks).

- **wr261204-l.7:** WHEN a costed step is accepted with its slot more than `EFFECT_LEAD_MS` after
  now, THE SYSTEM SHALL leave the budget, the grace and the battle state unchanged until the first
  tick or accepted input at or after `due`, run the countdown arm then with the lock allowance
  computed at that moment, refuse an `enqueue_move` before `due` as `"effect pending"`, and defer
  alike a step that fires and one that does not (native-host tests, injected time).

- **wr261204-l.8:** WHEN the A0 rig runs `wr261204-v.6`'s encounter rows on every link at 30 and
  60 Hz, THE SYSTEM SHALL start the battle between 60 ms after and 150 ms before the firing step's
  slot start, AND in the hostile burst no more than 150 ms before it.
- DoD: l.1–l.8 green; l.8 recorded in `docs/remote-timeline.md`; the preflight's cost per costed step at the scale-readiness population
  measured and recorded in the PR (design §12); `just ci` green.

### wr261204-m — the client stops on the predicted encounter tile

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/shell/movement.ts, client/src/shell/movement.test.ts, client/src/prediction/predictor.ts, client/src/prediction/predictor.test.ts, client-wasm/src/lib.rs, game-core/src/taming/rules.rs, game-core/src/taming/rules_countdown_tests.rs, client/src/net/rowConvert.ts, client/src/net/store.ts, client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/e2e/slow-link-walk.spec.ts, docs/remote-timeline.md, docs/DECISIONS.md
after: [wr261204-l, wr261204-x2, wr261204-y2]

- Rewritten 2026-12-05 (same id, same approved intent) from decision issue monster-realm#954: the
  slice builds on `wr261204-x2`'s cadence sender and `wr261204-y2`'s watcher (movement design §5, §6,
  §17). Design §2.9 and §2.10 stand, read with `ENCOUNTER_HORIZON` for M (`wr261204-l`) and with no
  server queue: the pending inputs of the fold are the sends whose seq is above the own row's
  `acked_seq`. `frameLoopMaySend` is not touched; `wr261204-z` deletes it.
- Contract, own avatar: client-wasm exports `predicted_stop`, the `encounter_step_cost` inputs and
  `ENCOUNTER_HORIZON`. `sendIntent` is the one choke point. It refuses (a) a moving input while
  `ENCOUNTER_HORIZON` inputs are unreflected past the newest own row, and (b) a move past the
  predicted stop. It also holds back the `Step` onto the predicted stop tile while the estimated
  lead exceeds `EFFECT_SEND_LEAD_MS`, by `wr261204-x2`'s rule for a warp tile (ruling M7: the
  client's countdown helps keep the effect lead down). A turn in place is allowed; the stop step itself is sent; the walk resumes on a row
  whose fold predicts no stop; moving inputs wait for the first own row.
- Contract, game-core: `predicted_stop`'s replay ends at a warp, as the server's walk does
  (`game-core/src/taming/rules.rs:289` @ `98bd43f2` continues past it).
- Contract, watcher: this slice supplies the stop bound that `wr261204-y2.2` injects. For a remote
  with a `Some` hint the bound is `predicted_stop` over the row's tile and the one implied step.
  The `Stop{Encounter}` event itself comes from the movement record (`wr261204-y`, `wr261204-l.6`).
  Amend DECISIONS "Held keys: commit threshold and warp continuity" (the send rules).

- **wr261204-m.1:** WHEN a held walk at 0, 100 and 150 ms each way (60 and 30 Hz) reaches a tile
  where the server starts a wild battle, THE SYSTEM SHALL show the own avatar stopping on that tile
  with no backward move (0 slide-backs over 200 encounters per link).

- **wr261204-m.2:** WHEN the server does not start a battle at a predicted stop (arming lost), THE
  SYSTEM SHALL resume the held walk on the next row, stalling at most one round trip plus one tick.

- **wr261204-m.3:** WHEN no stop is predicted, THE SYSTEM SHALL keep every own-avatar number
  `wr261204-x2.4` recorded (5.00 tiles a second at 75 to 150 ms each way; teleports 0 of 450 at 60 Hz
  and at most 3 of 450 at 30 Hz on a local link; mid-walk turns accepted).

- **wr261204-m.4:** WHEN a remote with a `Some` hint walks to the tile where the server starts a wild
  battle, THE SYSTEM SHALL draw no implied step past the predicted stop (unit test in
  `client/src/render/remoteTimeline.test.ts`), AND on the local, 100 ms, 150 ms, 40–120 ms and
  20–140 ms links SHALL show a recoil of 3 px or more in 0 of 100 encounter stops per link (A0 rig).

- **wr261204-m.5:** WHEN `predicted_stop` replays inputs that cross a warp tile, THE SYSTEM SHALL end
  the replay at the warp and predict no stop beyond it (unit test in
  `game-core/src/taming/rules_countdown_tests.rs`).

- **wr261204-m.6:** WHEN the next held step would land on the predicted stop tile and the estimated
  lead is over `EFFECT_SEND_LEAD_MS`, THE CLIENT SHALL not send it until the estimate is at or under
  that value (vitest in `client/src/shell/movement.test.ts`), AND on `wr261204-v.6`'s encounter rows
  THE SYSTEM SHALL refuse 0 inputs `"effect pending"` in the honest rows, defer at most 2% of firing
  steps other than the second step sent before the stall, and pause the own avatar before the firing
  step for at most 300 ms (A0 rig, every link, 30 and 60 Hz).
- DoD: m.1–m.6 green (vitest simulation in `client/src/shell/movement.test.ts` +
  `client/e2e/slow-link-walk.spec.ts`; m.4 and m.6 recorded in `docs/remote-timeline.md`); `just ci` green.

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
blocked: wontfix — replaced by wr261204-w (movement design §17 slice 2; decision issue monster-realm#954): the held-gated continuation stops a released walk on its tile without the uneven-link pauses this slice's own run measured (PR monster-realm#953, its branch's `docs/remote-timeline.md`, "A walk continued only on a queued input": stand-stills of 50 ms 1.23 per walk against 0.93; the `np-a.9` gap e2e failing 10 of 10). PR monster-realm#953 is parked, and its closure is the operator's (movement design §14 item 9). Lifted only if the operator rejects the movement design on its PR; the supervisor then deletes this line.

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
- Operator answer, decision issue monster-realm#958 (2026-12-05), on the slice's recommendation
  (verdict: the route as documented is unsafe; a locked-down form is safe only with fragile host
  setup): "Keep it out until `wss:` is built" — option A, the slice's default. The SSH-forward
  route stays withdrawn from `docs/PLAYTEST.md` and `docs/local-play.md`; the locked-down steps are
  not restored, and no follow-up slice is opened for them. A second player on another machine
  waits for the `wss:` transport (DECISIONS, #821); until then two testers share the host's
  machine. The DoD's DECISIONS.md record carries this answer.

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

### wr261204-p — one server clock, fed by write stamps (playback on it waits for wr261204-y2)

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/battle_tests.rs, server-module/src/content.rs, server-module/src/content_tests.rs, server-module/src/economy_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/marshal_tests.rs, server-module/src/monster_mgmt_tests.rs, server-module/src/movement_tests.rs, server-module/src/npc_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/pvp_tests.rs, server-module/src/raising_tests.rs, server-module/src/tactics_tests.rs, server-module/src/trading_session_tests.rs, server-module/src/trading_tests.rs, game-core/src/lib.rs, client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, client/src/render/interpolation.ts, client/src/render/renderResolver.ts, client/src/shared/interpConfig.ts, client/src/render/config.ts, client/src/main.ts, client/src/shell/battleFrame.ts, client/src/main.accel.test.ts, client/src/main.boot.test.ts, client/src/main.chips.test.ts, client/src/main.controls.test.ts, client/src/main.dialogueDismiss.test.ts, client/src/main.dialogueEnded.test.ts, client/src/main.dispatch.test.ts, client/src/main.feedbackCore.test.ts, client/src/main.frameErrorWiring.test.ts, client/src/main.help.test.ts, client/src/main.hintBar.test.ts, client/src/main.input.test.ts, client/src/main.menu.test.ts, client/src/main.notices.test.ts, client/src/main.noticesRt.test.ts, client/src/main.partyFull.test.ts, client/src/main.reconnectStack.test.ts, client/src/main.remap.test.ts, client/src/main.screensWiring.test.ts, client/src/main.shopBalance.test.ts, client/src/main.signInGate.test.ts, client/src/main.social.test.ts, client/src/main.targetKindGate.test.ts, client/src/main.worldAccount.test.ts, client/src/main.worldReveal.test.ts, client/src/main.zoneCue.test.ts, client/src/net/connection.runtime.test.ts, client/src/net/rowConvert.test.ts, client/src/net/rowConvert.ts, client/src/net/connection.ts, client/src/net/worldScope.ts, client/src/net/store.test.ts, client/src/net/store.ts, client/src/prediction/movementSim.test.ts, client/src/prediction/predictor.test.ts, client/src/prediction/predictor.ts, client/src/render/interpolation.test.ts, client/src/render/renderResolver.test.ts, client/src/shell/config.test.ts, client/src/shell/config.ts, client/src/shell/devHooks.test.ts, client/src/shell/devHooks.ts, client/src/shell/feedback.test.ts, client/src/shell/inputState.test.ts, client/src/shell/interact.test.ts, client/src/shell/movement.slowLink.test.ts, client/src/shell/movement.test.ts, client/src/shell/movement.ts, client/src/shell/screenContext.test.ts, client/src/shell/session.test.ts, client/src/shell/views.test.ts, client/src/ui/interactModel.test.ts, client/src/ui/screens/bagScreen.boot.test.ts, client/src/ui/screens/journalScreen.boot.test.ts, client/src/ui/screens/profileScreen.boot.test.ts, client/src/ui/screens/socialScreen.boot.test.ts, client/src/ui/screens/socialScreen.test.ts, client/src/ui/socialModel.test.ts, client/test-util/mainBootHarness.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**, evals/baselines/table-schemas.json, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-v]

- Rewritten in place 2026-12-05 (same id) from decision issue monster-realm#954: movement design §6
  (the clock), §7 (`Delta`), §17 slice 1; rulings R11 and R17 of design §1 stand. The change from the
  earlier text: the clock samples write stamps only, never `move_started_at_ms`, which becomes a slot
  time in `wr261204-x` and can lead its write by up to 550 ms.
- Amended 2026-12-06 from decision issue monster-realm#963 (movement design ruling M8, §6, §17
  slice 1). The first run parked on the kill criterion (draft PR monster-realm#962, head
  `ae7c494a`; numbers in its branch's `docs/remote-timeline.md`, "One server clock on write
  stamps"); this slice resumes on that branch. The clock merges with the renderer's default left
  on the adaptive delay; playback on the clock, and the gates on `Delta` and on what the watcher
  draws, move to `wr261204-y2`. The first run's p.5 (falsified, design §6) and p.7 numbers stay
  recorded on that branch; both ids are retired.
- Ruled 2026-12-06 on decision issue monster-realm#964: the resume (draft PR monster-realm#962,
  head `38f8365d`) parked again on the kill criterion. p.3 and p.9 missed the one-frame bound only
  at 60 Hz on the 40–120 ms and 20–140 ms links (worst −23 ms against ±16.7 ms; numbers in
  `docs/remote-timeline.md`, "One server clock on write stamps"). The operator accepted them as
  met for this slice: only the battle countdowns read the clock, nothing drawn changes (p.8), and
  the slice merges as built. The one-frame bound on every link moves to `wr261204-y2.20`, where
  playback first depends on the clock.
- Schema: the public column `character.written_at_ms` (the time of the write) — always-serial; the
  appended column is a wire-contract break (raise `PROTOCOL_VERSION` and the oldest served protocol;
  operator choice #873). Measured inventory @ `98bd43f2`: `Character {…}` literals in 22
  server files and row fixtures in 58 client files, all listed in `touches:`; re-measure at
  your own base.
- Contract, the clock (design §5 A2, with the sample source changed): one per-connection server-time
  estimate on `performance.now()`, generalising `client/src/net/serverClock.ts`. A sample is a
  tick-written `character` row UPDATE in the zone the watcher draws, whose `written_at_ms` is not
  older than the last one sampled; never a subscription insert, a zone-changing update or a row of
  a prefetched or lingering zone. `offset = windowed max(stamp − now)` over about 10–20 s, reset
  fast after N consecutive samples beyond the bound (a clock step, a sleep).
  `lateness = arrival + offset − stamp`. `Delta = p95(lateness)` over the last 64 samples, rising at
  once, falling slowly, floored at one frame, capped at `STEP_MS`. The offset is a receive-only
  estimate, so it reads behind the true offset by the link's fixed (smallest) one-way delay; that
  bias is the same for every row and cancels in playback.
- Contract, playback: the client flag `VITE_MR_REMOTE_PLAYBACK` selects the renderer, and its
  default is `adaptive`: the per-character jitter EWMA and the 0.5–2.5-step adaptive delay, as on
  `master`. Its value `clock` places a row on the server timeline at its `written_at_ms` and reads
  that timeline at `serverNow − Delta − STEP_MS`, as the first run built it; no gate here needs it.
  From `wr261204-x` on, `move_started_at_ms` is a slot time; the renderer does not place rows by it
  until `wr261204-y2`. The battle countdowns read the clock (`client/src/main.ts` and
  `client/src/shell/battleFrame.ts` pass `performance.now()` instead of `Date.now()`). Amend
  ARCHITECTURE "Rendering" and DECISIONS "Remote interpolation: adaptive delay; hold, except a
  bounded continued walk": one server clock exists and feeds the countdowns; the render default
  stays the adaptive delay until `wr261204-y2`, so its "Rules out a single global interpolation
  delay" is reversed there, not here.

- **wr261204-p.1:** WHEN any writer of a `character` row writes it (the zone tick for a player's
  step, a standing write or an NPC step; `join_game`; `arrive`; a dev placement), THE SYSTEM SHALL
  set `written_at_ms` to that transaction's timestamp (native-host tests in
  `server-module/src/movement_tests.rs`).

- **wr261204-p.2:** WHEN the clock is offered a subscription insert, a row whose `written_at_ms` is
  older than the last sampled one, a row whose `move_started_at_ms` is up to 550 ms ahead of its
  `written_at_ms`, a zone-changing update, or a row of a zone the watcher does not draw, THE SYSTEM
  SHALL leave the offset and `Delta` as a clock fed the drawn zone's update stamps alone would have
  them (unit tests in `client/src/net/serverClock.test.ts`, injected clock).

- **wr261204-p.3:** WHEN the A0 rig of `docs/remote-timeline.md` runs on the local, 100 ms, 150 ms,
  40–120 ms and 20–140 ms links at 60 and 30 Hz, with each link's delay on before the pages join,
  THE SYSTEM SHALL estimate, after 64 samples, the server clock within one frame (16.7 ms at 60 Hz,
  33.3 ms at 30 Hz) of the true offset less the link's fixed one-way delay (0, 100, 150, 40 and
  20 ms). The true offset is read in every frame as `Date.now() − performance.now()` (the pages and
  the server share one machine clock; the page's time origin drifts against it on this host). The
  original arm, with the delay switched on after both pages join, is run and reported beside it.
  The bound holds in every frame after 64 samples. The first run's 20–140 ms cell at 60 Hz read
  −17.5 ms against ±16.7 ms; it is the foreseeable miss.

- **wr261204-p.4:** WHEN the runs of p.3 settle (after 64 samples and at least 35 s after any delay
  change), THE SYSTEM SHALL record `Delta`'s median, p95 and largest per cell in
  `docs/remote-timeline.md` (recorded; `wr261204-y2.15` gates them).

- **wr261204-p.6:** WHEN a late or bunched pair of rows arrives on a local link, THE SYSTEM SHALL
  return `Delta` to within 5 ms of its prior value within 64 samples and never exceed `STEP_MS`
  (unit test, injected clock).

- **wr261204-p.8:** WHEN a row trace recorded on the `wr261204-v` rig is replayed through the
  renderer with `VITE_MR_REMOTE_PLAYBACK` at its default and an injected clock, THE SYSTEM SHALL
  draw every remote at exactly the positions a snapshot taken from `master`'s renderer on the same
  trace gives (unit test on a committed fixture, the snapshot generated at the slice's base before
  any change), AND a test in `client/src/shell/config.test.ts` SHALL pin the default to
  `adaptive`, AND the A0 rig on the local and 40–120 ms links at 60 Hz SHALL record first pixel,
  stand-stills and overshoots beside `wr261204-v`'s same cells (recorded, read literally: any cell
  worse is reported).

- **wr261204-p.9:** WHEN a cell switches its link's delay on after both pages join (the original arm
  of p.3), THE SYSTEM SHALL bring the clock within one frame of the true offset less the link's fixed one-way delay by 20 s after the
  switch (the 15 s offset window plus one walk) and keep it there, AND SHALL record when `Delta`
  returns within y2.15's bounds.
- DoD: p.1–p.4, p.6, p.8 and p.9 green; p.3, p.4, p.8 and p.9 measured with the A0 rig and recorded in
  `docs/remote-timeline.md`; `just ci` green (p.3 and p.9 as ruled on monster-realm#964 above). Kill criterion: p.3, p.8 or p.9 missed. The slice then
  parks with the numbers and the decision returns to the operator; nothing drawn has changed. The
  true fallback is `master`'s clock, which the battle countdowns alone feed.

Build note (wr261204-p): wr261204-p.2/spec body: the clock takes ONE sample per write stamp (an
update whose written_at_ms is newer than the last sampled one); further rows of the same stamp are
no sample. A zone tick writes every character with one stamp and its rows arrive together, so
counting each row would let one late frame of a busy zone fill the 64-sample ring. Recorded in
DECISIONS 'Remote interpolation: one server clock on write stamps; ...'.

Build note (wr261204-p): Spec body 'placed at written_at_ms, read at serverNow - Delta': a row's
step STARTS at its stamp (the tick writes the step at its start), so the snapshot ring is read at
serverNow - Delta - STEP_MS: the remote reaches the row's tile a step after its stamp. Reading at
serverNow - Delta would draw every step a step early against its own row and extrapolate. The
interp-gap metric records Delta + STEP_MS under clock playback for the same reason.

Build note (wr261204-p): wr261204-p.1 names server-module/src/movement_tests.rs; the content-sync
writer (content.rs's apply loop) is tested in content_tests.rs mod nh_sync, and the dev placement in
load_dev_tests.rs, both in the touches list.

Build note (wr261204-p): The resume kept the DECISIONS entry's
title 'Remote interpolation: adaptive delay; hold, except a bounded continued walk' (the render
default stays adaptive until wr261204-y2), so the citations of that title in the specs of wr261204-w
and wr261204-y2 stay valid. The one-sample-per-stamp rule of n1 is recorded in that entry under that
title.

Build note (wr261204-p): p.3 and p.9 (one frame at 60 Hz on the jittery links): the windowed-max
estimator does not hold the bound reliably. Measured (docs/remote-timeline.md 'One server clock on
write stamps', branch wr261204-p): delay on before join, the 20-140 ms cell at 60 Hz holds it in 1
of 3 runs (least -14.9, -19.5, -17.8 ms vs +-16.7); after join, the clock returns within a frame
15.5-16.3 s after the switch on every delayed cell, but at 60 Hz leaves the bound later on 40-120 ms
(to -20.1 ms, 5 times in 200 walks) and on 20-140 ms in 3 of 3 runs (to -22.7, -17.7, -19.1 ms). 30
Hz cells and the even links hold it. Cause: the estimate is the earliest arrival in a 15 s window;
with one walker a window holds 42-66 samples, and on a link whose delay spreads over 80-120 ms
(delivered in order) some windows hold none within a frame of the link's floor; other cells running
at the same time stayed at their usual error. The bias is the same for every row in a window, so it
shifts playback, not spacing. Whether the bound, the window, the sample source or the merge scope
changes was the operator's decision (kill criterion): decided on monster-realm#964, the bound moves
to wr261204-y2.20.

Build note (wr261204-p): p.8's fixture: a rig trace has no own rows (the A0 rig's watcher stands
still), so the fixture test asks for 64+ update rows, every branch and a 10% mid-step share instead;
the replay skips own rows exactly as master's snapshot generator did. The doc CHECKs of p.3/p.4/p.9
judge every run of a cell, not one per cell: the 20-140 ms cell at 60 Hz has three runs per arm.

### wr261204-q — the public intent event and remotes on their owner's timeline (only on a measured go)

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/schema.rs, game-core/src/lib.rs, client/src/net/worldScope.ts, client/src/net/store.ts, client/src/render/interpolation.ts, client/src/render/renderResolver.ts, client/e2e/remote-walk.spec.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**
after: [wr261204-m, wr261204-p, wr261204-s]
blocked: wontfix — replaced by wr261204-y and wr261204-y2 (movement design §3, §6, §12; decision issue monster-realm#954): a per-input intent event measured 7.7–8.3 KB/s at 15 of 50 walking and 24.3 KB/s at 48 of 50 (`docs/remote-timeline.md`), and carries no release. Not built. Lifted only if the operator rejects the movement design on its PR; the supervisor then deletes this line with the slices `wr261204-v`, `-w`, `-x`, `-x2`, `-y`, `-y2` and `-z`.

- Design §5 A3, A4 (ruling R18 Q1, Q2). Schema: the public EVENT table `move_intent_event` —
  always-serial; a new wire-contract entry raises `PROTOCOL_VERSION` (DECISIONS "The module
  publishes its protocol numbers…", `docs/DECISIONS.md:1374`) but not the oldest served protocol
  (a new table breaks no older client). Contract: one `write_intent` choke point for
  the intent reducers and the allowance intake, never the tick (`seed_intent` exempt); per-zone
  subscription; remotes scheduled `start_j = max(stamp_j + Delta, end_(j-1))` with the
  `[0.85, 1] × STEP_MS` duration clamp and positions from `predicted_stop`. Amend DECISIONS
  "Movement is public; only the raw input queue is private" (the event is the one exception, with the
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

### wr261204-v — the rig gains stall, loss and jitter rows, and `why()` explains a drawn position

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/shell/devHooks.ts, client/src/shell/devHooks.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/net/store.ts, docs/remote-timeline.md
after: [wr261204-f]

- Added 2026-12-05 from decision issue monster-realm#954. Movement design §17 slice 0, §6 (`why()`)
  and §9 (the rows the models predict). No behaviour changes. The rig stays a scratch build
  (`docs/remote-timeline.md`, "How to repeat"); its recipe and numbers are recorded there and nothing
  measured is committed as an eval (`standards/testing-tdd.md`). Every later slice of the movement
  design compares against this slice's numbers.
- Definitions fixed here for every later gate. A tile is 32 px. A recoil is a backward move along the
  drawn path of 3 px or more; it is also counted at a quarter tile (8 px) or more, per 100 stops and
  per 100 turns, with the largest. Excess stand-stills are the drawn stand-stills of 50 ms or more on
  the watcher minus those the walker's own screen showed in the same walk. A cell is 200 walks of 20
  steps with the release at a random phase (100 walks for a stall row). The stall and lost-release
  rows freeze the walker's uplink on an otherwise local link, so their time bounds carry no link
  delay.
- Contract: `__game().why(entityId)` (DEV builds) returns, for a remote character, the rows it holds
  with their arrival stamps, the delay in use, the branch the resolver took this frame (interpolate,
  hold, continue, slew, place, reduced motion) and the last cause of a branch change. `wr261204-y2`
  extends the same object.

- **wr261204-v.1:** WHEN the extended rig runs at this slice's base on the local, 100 ms, 150 ms and
  40–120 ms links at 60 and 30 Hz, THE SYSTEM SHALL reproduce the baseline of
  `docs/remote-timeline.md`: each cell's mean A keydown to B first pixel within 20 ms of the recorded
  mean, an overshoot on every walk that ends on open ground, 0 stand-stills of 50 ms on the even links
  and 0.7 to 1.2 per walk on the 40–120 ms link; the comparison is recorded beside the baseline.

- **wr261204-v.2:** WHEN the rig runs its new rows on the build as it ships (a 20–140 ms link; a 1 s
  uplink stall with the key held, with the key released inside it, and followed by a turn; a 2.5 s
  stall with the key held; a release that never arrives; 250 ms each way), THE SYSTEM SHALL record in
  `docs/remote-timeline.md`, per row, the first pixel, the release-to-rest time, raw and excess
  stand-stills, recoils at 3 px and at a quarter tile per 100 stops and per 100 turns with the
  largest, the drawn duration of each move kind, and the walker's refusals by named cause.

- **wr261204-v.3:** WHEN the multi-walker recipe runs (the `wr261204-f.3` bot: 15 walking bots, one
  with 40–120 ms of uplink jitter, one watcher on a local link), THE SYSTEM SHALL record the
  watcher's display delay per remote with and without the jittery bot, and the public commits per
  second in the zone.

- **wr261204-v.4:** WHEN `__game().why(id)` is called for a remote character, THE SYSTEM SHALL return
  the contract's fields, and the branch it reports SHALL be the branch the resolver took on that
  frame (unit tests in `client/src/shell/devHooks.test.ts` and
  `client/src/render/renderResolver.test.ts`).

- **wr261204-v.5:** WHEN a recorded sequence of rows with their arrival times is replayed through the
  resolver with an injected clock, THE SYSTEM SHALL draw the same position on every frame as the
  recorded run (unit test in `client/src/render/renderResolver.test.ts`).

- **wr261204-v.6:** WHEN the rig runs its effect rows on the build as it ships (a door tile and an
  encounter tile as the first, second and third step after a 1 s stall, three steps later, after a
  stall then a turn, after a 2.5 s stall, and a walk that ends on a door tile; and a hostile burst of
  8 steps sent 20 ms apart with the effect on steps 2 to 4), THE SYSTEM SHALL record per row, link
  and frame rate the effect lead (the step's slot start less the time the door or the battle acts),
  the walker's own pause before the effect step, and the refusals by named cause.
- DoD: v.1–v.6 green; v.1–v.3 and v.6 recorded in `docs/remote-timeline.md`; `just ci` green. Kill criterion:
  the rig cannot reproduce today's table (v.1). The slice then parks with the numbers and no slice
  after it launches. There is no fallback to name: nothing a player sees changes.

### wr261204-w — a release is sent, and a remote walk is continued only while its key is held

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/battle_tests.rs, server-module/src/content.rs, server-module/src/content_tests.rs, server-module/src/economy_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/marshal_tests.rs, server-module/src/monster_mgmt_tests.rs, server-module/src/movement_tests.rs, server-module/src/npc_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/pvp_tests.rs, server-module/src/raising_tests.rs, server-module/src/tactics_tests.rs, server-module/src/trading_session_tests.rs, server-module/src/trading_tests.rs, game-core/src/world.rs, game-core/src/lib.rs, client-wasm/src/lib.rs, client/src/shell/input.ts, client/src/shell/input.test.ts, client/src/render/interpolation.ts, client/src/render/interpolation.test.ts, client/src/render/renderResolver.ts, client/src/render/config.ts, client/src/main.accel.test.ts, client/src/main.boot.test.ts, client/src/main.chips.test.ts, client/src/main.controls.test.ts, client/src/main.dialogueDismiss.test.ts, client/src/main.dialogueEnded.test.ts, client/src/main.dispatch.test.ts, client/src/main.feedbackCore.test.ts, client/src/main.frameErrorWiring.test.ts, client/src/main.help.test.ts, client/src/main.hintBar.test.ts, client/src/main.input.test.ts, client/src/main.menu.test.ts, client/src/main.notices.test.ts, client/src/main.noticesRt.test.ts, client/src/main.partyFull.test.ts, client/src/main.reconnectStack.test.ts, client/src/main.remap.test.ts, client/src/main.screensWiring.test.ts, client/src/main.shopBalance.test.ts, client/src/main.signInGate.test.ts, client/src/main.social.test.ts, client/src/main.targetKindGate.test.ts, client/src/main.worldAccount.test.ts, client/src/main.worldReveal.test.ts, client/src/main.zoneCue.test.ts, client/src/net/connection.runtime.test.ts, client/src/net/rowConvert.test.ts, client/src/net/rowConvert.ts, client/src/net/store.test.ts, client/src/net/store.ts, client/src/prediction/movementSim.test.ts, client/src/prediction/predictor.test.ts, client/src/prediction/predictor.ts, client/src/render/renderResolver.test.ts, client/src/shell/config.test.ts, client/src/shell/config.ts, client/src/shell/devHooks.test.ts, client/src/shell/devHooks.ts, client/src/shell/feedback.test.ts, client/src/shell/inputState.test.ts, client/src/shell/interact.test.ts, client/src/shell/movement.slowLink.test.ts, client/src/shell/movement.test.ts, client/src/shell/movement.ts, client/src/shell/screenContext.test.ts, client/src/shell/session.test.ts, client/src/shell/views.test.ts, client/src/ui/interactModel.test.ts, client/src/ui/screens/bagScreen.boot.test.ts, client/src/ui/screens/journalScreen.boot.test.ts, client/src/ui/screens/profileScreen.boot.test.ts, client/src/ui/screens/socialScreen.boot.test.ts, client/src/ui/screens/socialScreen.test.ts, client/src/ui/socialModel.test.ts, client/test-util/mainBootHarness.ts, client/e2e/remote-walk.spec.ts, client/e2e/pvp-accept-mid-walk.spec.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**, evals/baselines/table-schemas.json, evals/baselines/client-callable-reducers.json, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-p]

- Added 2026-12-05 from decision issue monster-realm#954 (ruling M2: a release message is sent).
  Movement design §3, §4 rules 6, 8 and 11, §17 slice 2. It supersedes `wr261204-s` and PR
  monster-realm#953, and closes the challenger's-screen half of `wr261204-j.2`.
- Schema: private `move_intent.held: Option<Direction>` and `move_intent.held_until_ms`; public
  `character.held: bool`; the reducer `release_move()` — always-serial; a wire-contract break (raise
  `PROTOCOL_VERSION` and the oldest served protocol; operator choice #873). Measured inventory @
  `98bd43f2`: `Character {…}` literals in 22 server files, `MoveIntent {…}` literals in
  9, row fixtures in 58 client files, all listed in `touches:`; re-measure at your
  own base.
- Contract: an accepted `Face(d)` or `Step(d)` sets `held = d` and
  `held_until_ms = now + HELD_TTL_MS` (one game-core constant, 2,000, exported through client-wasm).
  `release_move`, a battle lock and `arrive` clear it; another press replaces it. With nothing held,
  `release_move` returns `Ok` and writes nothing. The tick publishes
  `character.held = held is set and now ≤ held_until_ms` in its one `character` write, re-read after
  any encounter roll, on change only. The client calls `release_move()` when no direction is held any
  more (keyup, blur, a frame push, the battle gate). The renderer's continued walk runs only while the
  remote's newest row has `held` true; its half-tile cap is unchanged. The tick still drains the
  queue in this slice, and no event is written. Amend DECISIONS "Held keys: commit threshold and warp
  continuity" (a release is sent; it cancels nothing) and "Remote interpolation: adaptive delay; hold,
  except a bounded continued walk" (the continued walk is gated on `held`), and ARCHITECTURE
  "Rendering".

- **wr261204-w.1:** WHEN `enqueue_move` accepts a `Face(d)` or a `Step(d)`, THE SYSTEM SHALL set the
  private `held` to `d` and `held_until_ms` to the accept time plus `HELD_TTL_MS`, AND a
  `release_move`, a battle lock or `arrive` SHALL clear it (native-host tests in
  `server-module/src/movement_tests.rs`).

- **wr261204-w.2:** WHEN `release_move` is called with nothing held, THE SYSTEM SHALL return `Ok` and
  write no row, so that 1,000 such calls in a row cause 0 `character` writes (native-host test).

- **wr261204-w.3:** WHEN `held_until_ms` has passed with no further input, THE SYSTEM SHALL publish
  `held = false` on the next tick, AND a battle that the tick's encounter roll starts SHALL publish
  `held = false` in the same `character` write as the position (native-host tests, injected time).

- **wr261204-w.4:** WHEN the last held direction is let go (keyup, blur, a frame push, the battle
  gate), THE CLIENT SHALL call `release_move` once, and SHALL NOT call it on a keyup that leaves
  another direction held (unit tests in `client/src/shell/input.test.ts` and
  `client/src/shell/movement.test.ts`).

- **wr261204-w.5:** WHEN a remote's newest row has `held` false, THE SYSTEM SHALL draw that remote no
  farther than its tile along its walk, AND while `held` is true SHALL continue the walk as before
  (unit tests in `client/src/render/renderResolver.test.ts`).

- **wr261204-w.6:** WHEN the A0 rig runs on the local, 100 ms and 150 ms links, THE SYSTEM SHALL show
  an overshoot in 0 of 150 walks that end on open ground, and on every link of `wr261204-v` no more
  stand-stills of 50 ms or of 100 ms per walk than `wr261204-v`'s baseline (the 40–120 ms and
  20–140 ms overshoot counts are recorded, not gated).

- **wr261204-w.7:** WHEN a remote takes a step every other tick with an `Idle` row between steps, THE
  SYSTEM SHALL draw it with no interval of 100 ms without movement: the `np-a.9` test of
  `client/e2e/remote-walk.spec.ts` passes with its bound unrelaxed, `--repeat-each=10`.

- **wr261204-w.8:** WHEN a challenged player is holding a walk at 0, 100 and 150 ms each way and the
  challenge is accepted, THE SYSTEM SHALL draw that player on the challenger's screen ending on its
  final tile with no backward move: the settle-back bound of `client/e2e/pvp-accept-mid-walk.spec.ts`
  goes from `CONTINUE_MAX_TILES` to zero (`--repeat-each=10`).

- **wr261204-w.9:** WHEN the send-pipeline probe of `docs/send-pipeline-depth.md` reruns, THE SYSTEM
  SHALL keep the own avatar's numbers: teleports 0 of 450 at 60 Hz and at most 3 of 450 at 30 Hz on a
  local link, 0 of 400 at 100 and 150 ms, at most 25 of 480 refused second directions and at most 64
  of 200 walk-start pauses at 150 ms, and 5.00 tiles a second at 75 to 150 ms each way.
- DoD: w.1–w.9 green; w.6 and w.9 recorded in `docs/remote-timeline.md`; `just ci` green. Kill
  criterion: w.6, w.7 or w.9 missed. The slice then does not merge: it parks with the numbers. The
  true fallback is master's renderer, whose every open-ground stop overshoots (84 of 84,
  `docs/remote-timeline.md`). Closing PR monster-realm#953 is the operator's (movement design §14
  item 9).

Build note (wr261204-w): Contract reading: an input enqueue_move admits under a battle start's lock
allowance (allowance_left is Some) holds nothing; held is set only on an accepted Face or Step
outside that allowance. Reason: grant_lock_allowance clears held when the battle starts, and an
input admitted under the allowance is drained into the battle, not a held walk. set_move (the
single-input reducer) holds as enqueue_move does. A Jump leaves held unchanged
(server-module/src/movement.rs, hold_input).

Build note (wr261204-w): Contract 'The client calls release_move() when no direction is held any
more (keyup, blur, a frame push, the battle gate)': the client owes a release after any Face or Step
it sends and pays it from releaseIfLetGo(), called on the keyup that leaves no direction held
(client/src/shell/input.ts) and on every world frame (client/src/shell/movement.ts stepWorldFrame).
A blur or a hidden tab calls releaseOnFocusLoss (client/src/main.ts, the operator's review commit
on PR monster-realm#966), which releases all input and sends the release at once, with no frame
after it; HELD_TTL_MS (2 s) on the server covers only a release that never arrives.

Build note (wr261204-w): w.5 'draw that remote no farther than its tile along its walk' is
implemented as a one-frame correction: when the newest row has held false and the drawn position is
past the newest tile along the walk direction, the resolver places it on the tile in that frame
(client/src/render/renderResolver.ts). A slew back was not built; the A0 rig counts no recoil from
it (docs/remote-timeline.md, 'A release is sent').

Build note (wr261204-w): Correction to n3's last sentence: the A0 rig at the slice head counts no
recoil at the stop on the local, 100, 150 and 250 ms links (0 of 200 walks per cell, both rates), 0
at 40 to 120 ms, and one stop in about 200 on the 20 to 140 ms link (1 of 197 at 30 Hz, 0.40 tile; 1
of 196 at 60 Hz, 0.26 tile), against a recoil in every stop of wr261204-v's baseline
(docs/remote-timeline.md, 'A release is sent').

Build note (wr261204-w): w.6 stand-still clause: the operator ruled on monster-realm#965
(2026-12-06) for the paired reading — the slice's stand-stills per walk are compared with the base
build run on the same rig at the same time (pooled over the paired cells), not with wr261204-v's
recorded figures, which the base build itself misses. Ledger EXPECT now requires pooled=NOT-OVER;
the overshoot clause is unchanged.

### wr261204-x — the server applies a step when it accepts it

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: game-core/src/world.rs, game-core/src/lib.rs, client-wasm/src/lib.rs, server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/movement_tests.rs, server-module/src/tactics_tests.rs, server-module/src/guards.rs, server-module/src/lib.rs, server-module/src/economy.rs, server-module/src/economy_tests.rs, server-module/src/raising.rs, server-module/src/raising_tests.rs, server-module/src/pvp.rs, server-module/src/trading_session.rs, server-module/src/npc.rs, server-module/src/npc_tests.rs, server-module/src/pvp_tests.rs, server-module/src/trading_session_tests.rs, evals/baselines/table-schemas.json, sim-harness/src/bin/movement_vectors.rs, docs/send-pipeline-depth.md, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-w]

- Added 2026-12-05 from decision issue monster-realm#954 (rulings M3, M4). Movement design §4 rules
  1–5, 8 and 9, §7, §17 slice 3. Server and game-core only: the client keeps its ack-paced sender
  (one step in flight, the slow-link second step) and `wr261204-w`'s renderer, so the game plays as
  before on rows the tick still publishes. `wr261204-x2` changes the sender.
- Schema: private columns on `move_intent` (`pos`, `zone_id`, `facing`, `action`, `slot_start_ms`,
  `slot_dur_ms`, `prev_kind`, `stepped_since_press`, `pending_effect`) — always-serial. No public shape changes, but
  `character.move_started_at_ms` now means the slot start, so `PROTOCOL_VERSION` is raised by hand.
  Measured inventory @ `98bd43f2`: `MoveIntent {…}` literals in 9 server files, listed in
  `touches:`; re-measure at your own base.
- Contract, game-core (names fixed here for the tests): `TURN_MS = 150`, `ALLOW_MS = 50`,
  `TOO_EARLY_MS = 2 * STEP_MS + TURN_MS`; the pure
  `next_slot(prev: Option<Slot>, this: MoveKind, now_ms) -> Result<i64, TooEarly>` with
  `Slot { start_ms, dur_ms, kind }` and `MoveKind { Step(Direction), Turn(Direction), Bump(Direction),
  Jump }`, exported through client-wasm with the three constants.
- Contract, server: `enqueue_move` classifies with `apply_move`, dates with `next_slot` and applies to
  the private state in the same call through one `write_intent`; refusals `"relocating"` and
  `"too early"` go through `log_reject`; a warp step calls `arrive` at once, which writes the
  `character` row as it does today; `roll_encounter_step` runs in the reducer and a battle clears
  `held`; the tick publishes from the private state. One game-core constant, `MOVE_APPLY` (`tick` or
  `accept`), keeps the tick drain in the tree until `wr261204-z`. Amend DECISIONS "Movement intent is
  private; the tick publishes it" (now "Movement is public; only the raw input queue is private") and "Battle lifecycle and PvP" (the allowance counts future slots),
  and ARCHITECTURE "Movement".
- Contract, effect lead (ruling M7; movement design §4 rule 12): `EFFECT_LEAD_MS = 150` in
  game-core. A warp step whose slot starts more than that after now is applied and dated as usual,
  and its `arrive` is deferred: `pending_effect { kind: Warp, due, slot }` on `move_intent`,
  executed at the first tick or accepted input with `now ≥ due`; an `enqueue_move` before `due` is
  refused `"effect pending"`; `release_move` is accepted; a disconnect cancels it and a relocation
  clears it. The encounter half is `wr261204-l`'s: until then the per-step roll still runs at accept.
  On this slice's kept sender a refused client may resend; x.14 records those refusals and
  `wr261204-x2` gates them at 0.
- Contract, disconnect and range: movement design §4 rules 10 and 13 (amended 2026-12-06 on
  decision issue monster-realm#963). Range callers: `characters_in_interact_range` (`guards.rs`;
  its callers `pvp.rs` and `trading_session.rs` return the `"moving"` reason), NPC `talk` and its
  conversation steps (`npc.rs`), the tick's `conversation_is_live` (`movement.rs`, which keeps a
  conversation while either party is moving, refusing nothing), and the reach
  checks of `economy.rs` and `raising.rs`.
- Risk to measure, not assume: two steps accepted inside one tick publish as one two-tile row, which
  `wr261204-w`'s renderer places instead of sliding. x.12 gates it.

- **wr261204-x.1:** WHEN `next_slot` dates a step in the previous step's direction that arrives up to
  `ALLOW_MS` after the previous slot's end, THE SYSTEM SHALL date it at that end, AND SHALL date a
  later one, or any other kind of move, at `max(previous end, now)` (unit tests in
  `game-core/src/world.rs`). Amended 2026-12-15 (operator, in session; ruling M9):
  `apply_move_dated` dates a later `Step` input by `next_held_slot` (`wr261204-y6.1`); `next_slot`
  keeps this rule and dates every other input.

- **wr261204-x.2:** WHEN a move's slot would start later than `now + TOO_EARLY_MS` (550 ms), THE
  SYSTEM SHALL refuse it `"too early"`, AND across any sequence of accepted inputs slot starts SHALL
  be at least the previous move's duration apart (a proptest in `game-core/src/world.rs`).

- **wr261204-x.3:** WHEN `enqueue_move` accepts an input, THE SYSTEM SHALL apply it to the private
  walk state in that reducer call and, except for a warp step (x.6), write no `character` row there,
  AND the next tick SHALL publish it with `move_started_at_ms` equal to the slot start (native-host
  tests in `server-module/src/movement_tests.rs`).

- **wr261204-x.4:** WHEN an input arrives while a relocation is pending, THE SYSTEM SHALL refuse it
  `"relocating"` through `log_reject`, AND the tick SHALL apply the relocation before anything else
  (native-host test).

- **wr261204-x.5:** WHEN the slot of a character's last move has ended, THE SYSTEM SHALL publish its
  `action` as `Idle` on the next tick, so that no row reads `Walking` more than one tick after its
  last slot's end (native-host test; the A0 rig counts 0 such rows).

- **wr261204-x.6:** WHEN an accepted step lands on a warp tile and its slot starts no more than
  `EFFECT_LEAD_MS` after now, THE SYSTEM SHALL call `arrive` in that reducer call, AND for any other
  step SHALL roll the encounter there, a battle start clearing `held` (native-host tests).

- **wr261204-x.7:** WHEN a battle starts for a character with 0, 1, 2 or 3 slots that start in the
  future, THE SYSTEM SHALL set its lock allowance to 2, 1, 0 or 0: two less the future slots, floored
  at 0 (native-host test).

- **wr261204-x.8:** WHEN the A0 rig runs every row of `wr261204-v`, the 1 s stall and the "stall,
  then a turn" rows included, THE SYSTEM SHALL refuse 0 inputs `"too early"`, AND the walker's and
  the server's end tile SHALL agree in every walk.

- **wr261204-x.9:** WHEN the 1 s stall rows run, THE SYSTEM SHALL record the largest lead of a slot
  over its accept time at an encounter roll and at a warp, and the number of steps per walk whose
  lead exceeds `STEP_MS` (recorded as the encounter baseline for `wr261204-l.8`; not gated).

- **wr261204-x.10:** WHEN measured with the `wr261204-f.3` bot at 15 of 50 walking, THE SYSTEM SHALL
  download at most 2.3 KB/s per subscriber (today's 1.6–2.1 KB/s plus 10%), with the tick's p95 and
  the reducer thread's share no worse than the same run at this slice's base.

- **wr261204-x.11:** WHEN the send-pipeline probe reruns on the kept sender, THE SYSTEM SHALL keep the
  own avatar's numbers: teleports 0 of 450 at 60 Hz and at most 3 of 450 at 30 Hz on a local link, 0
  of 400 at 100 and 150 ms, at most 25 of 480 refused second directions and at most 64 of 200
  walk-start pauses at 150 ms, and 5.00 tiles a second at 75 to 150 ms each way.

- **wr261204-x.12:** WHEN the A0 rig runs every link of `wr261204-v` with `wr261204-w`'s renderer,
  THE SYSTEM SHALL show no more stand-stills of 50 ms or of 100 ms, overshoots or placed steps per
  walk on the watcher than `wr261204-w` recorded (the e2e clause on `np-a.9`'s millisecond bound
  is dropped: claude-harness#347 moves that bound to an injected clock; the rig clause carries it).

- **wr261204-x.13:** WHEN an accepted step lands on a warp tile and its slot starts more than
  `EFFECT_LEAD_MS` after now, THE SYSTEM SHALL apply and date the step, record the pending warp with
  `due` at the slot start less `EFFECT_LEAD_MS`, call `arrive` at the first tick or accepted input at
  or after `due`, refuse an `enqueue_move` before `due` as `"effect pending"`, accept a
  `release_move`, and drop the pending warp on a disconnect or a relocation (native-host tests in
  `server-module/src/movement_tests.rs`, injected time).

- **wr261204-x.14:** WHEN the A0 rig runs `wr261204-v.6`'s door rows on every link at 30 and 60 Hz,
  the walk that ends on a door tile included, THE SYSTEM SHALL act on the door between 60 ms after
  and 150 ms before the step's slot start, AND in the hostile burst SHALL act no more than 150 ms
  before it, AND SHALL record the `"effect pending"` refusals per walk.
- **wr261204-x.15:** WHEN the last live connection of an identity whose latest accepted step has not
  yet been published by the tick disconnects, and it joins again, THE SYSTEM SHALL place it on the
  private tile, not the published one, AND after a whiteout SHALL place it on the relocation's tile,
  AND with a warp deferred under rule 12 SHALL place it on the step's tile, not the destination,
  AND with a second connection still live SHALL delete no row (native-host tests in
  `server-module/src/lifecycle_tests.rs`).

- **wr261204-x.16** (its other-player half amended by `rb-171`, monster-realm#1143; the rule is
  `movement-design.md` §4 rule 13): WHEN a character's own reach (NPC talk or a conversation step, a
  shop or heal reach) is asked for while its latest slot starts more than `EFFECT_LEAD_MS` after now,
  THE SYSTEM SHALL refuse it `"moving"`, AND otherwise SHALL judge range on its private position; AND
  WHEN a PvP challenge or a trade session is aimed at another player, THE SYSTEM SHALL judge range
  first, on both private positions, and in range SHALL refuse it `"moving"` while the latest slot that
  changed either party's tile starts more than `EFFECT_LEAD_MS` after now; AND SHALL never refuse
  either kind `"moving"` when the parties' latest slots have started and they owe no warp or
  encounter countdown (native-host tests, injected
  time, one per caller of the range check), AND the tick's live-conversation check SHALL keep a
  conversation only while the owner is in the NPC's zone and either its tile is early in that sense or
  it stands in talk range, AND the A0 rig SHALL record honest `"moving"` refusals per walk.
- DoD: x.1–x.16 green; the rig and bot numbers recorded in `docs/remote-timeline.md` and
  `docs/send-pipeline-depth.md`; `just ci` green. Kill criterion: any of x.8, x.10–x.12 or x.14 worse
  than its bound. The slice then merges only with `MOVE_APPLY = tick`, or parks with the numbers. The true
  fallback is `wr261204-w`'s behaviour: the tick drain, with exact stops on even links only and
  today's response time.

Build note (wr261204-x): Outcome: the accept path is built, tested and NOT in use. The paired A0 run
(base 14f936cb beside an Accept build, same seeds, 125 walks a cell, the walk with a turn) drew
alike on a local link, and on 100 and 150 ms each way the Accept build's watcher drew the walker
half a tile past its corner in 190 of 227 walks against 0 of 500 on the base (26 to 29 % of steps
drawn in 180 ms or less); the four slow Accept cells ended early in a wild battle after a corner
overrun. So game_core::MOVE_APPLY ships as Tick (the kill criterion of the plan), x.8 to x.12 and
x.14 are deferred to wr261204-x2, and the flip to Accept belongs to the change that makes the client
send a held walk's steps by the slide's end. PROTOCOL_VERSION was still raised to 12 as the spec
orders (MIN_CLIENT_PROTOCOL stays 11; the two wire entries are identical), although under Tick
character.move_started_at_ms keeps its old meaning: the slice that turns Accept on must decide
whether the meaning change needs its own number. Numbers and method: docs/remote-timeline.md
'Applied at accept: measured, not in use'; rig copy: gates/wr261204-x.a0-rig.

Build note (wr261204-x): Plan deltas against the spec's contract. Schema: move_intent also carries
prev_slot_start_ms (the lock allowance counts the latest two slots) and an index on zone_id (the
schema snapshot's zoning rule wants every zone_id column indexed; nothing reads it); last_position
carries ready_at_ms (the latest slot's end, so a rejoin does not reset the slot chain; seeded slot =
clamp(ready_at, now, now+750)); new types PendingEffect and EffectKind; stepped_since_press is
declared and always false. game-core adds EFFECT_LEAD_MS, MAX_SLOT_LEAD_MS (a previous slot ending
more than 750 ms ahead is ignored: the clock stepped back), move_kind, effect_is_early,
effect_due_ms, future_slots. Behaviour under Accept: an input that finds a due pending warp is spent
on the arrival (seq accepted, nothing applied on the tile arrived on); a character that owes a warp
is 'moving' even after its slot started, so x.16's 'never refuse once both slots have started' has
that one exception, at most about 50 ms long (until the next tick); only the LAST connection's
disconnect drops a pending warp (x.13 read with x.15); a row that still holds queued inputs stays on
the queue path, where an input sent under a pending relocation is appended as on master, not
refused; a rejoin inside 200 ms of the disconnect can have its first input refused 'too early';
TOO_EARLY_MS lets a client hold three moves still to begin at a battle start (allowance 0), one more
than MAX_INPUTS_IN_FLIGHT. No native-vs-wasm parity case covers next_slot: the parity suite calls
predict_move only and no client code calls next_slot yet.

Build note (wr261204-x): Under Accept a standing player can stay 'moving' for as long as it sends a
turn or a bump every 150 ms (each takes a slot, so the latest slot keeps starting more than
EFFECT_LEAD_MS ahead): every PvP challenge and trade request aimed at it is refused, an NPC it talks
to is pinned because the tick keeps a moving owner's conversation at any distance and in any zone,
and 'moving' is answered before range is judged, so a far caller learns the target is mid-walk.
Red-team PoC: 200 of 200 probes refused over 30 s with the tile unchanged. Not reachable while
MOVE_APPLY is Tick.

Build note (wr261204-x): For the slice that makes the client date its own moves: the server's apply,
kind, date sequence (apply_move, move_kind, next_slot, then the slot start in place of apply_move's
stamp) and the 'free from' slot of a seeded row live in server-module/src/movement.rs; a client that
needs them must get them from one game-core function exported through client-wasm, with a
native-vs-wasm parity case, and not rebuild them in TypeScript. The client also has no text for the
refusals 'moving', 'too early' and 'effect pending'.

### wr261204-x2 — held steps are sent at the slide's end, two at most unsettled

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/shell/movement.ts, client/src/shell/movement.test.ts, client/src/main.ts, client/src/main.dispatch.test.ts, client/src/main.reconnectStack.test.ts, client/src/shell/battleFrame.ts, client/src/net/connection.ts, client/src/shell/movement.slowLink.test.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, client/src/shell/config.ts, client/src/prediction/predictor.ts, client/src/prediction/predictor.test.ts, client/src/prediction/movementSim.test.ts, client/src/prediction/owedInputs.ts, client/src/convert/convert.ts, client/src/convert/convert.test.ts, client/e2e/movement-input.spec.ts, client/e2e/tap-to-turn.spec.ts, client/e2e/slow-link-walk.spec.ts, evals/prediction-parity.eval.mjs, docs/send-pipeline-depth.md, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md, game-core/src/world.rs
after: [wr261204-x]

- Added 2026-12-05 from decision issue monster-realm#954 (ruling M6). Movement design §5, §17 slice
  3. Client only; no schema. The second half of the apply-at-accept step: `wr261204-x` left the
  ack-paced sender in place.
- Contract: the send rule of movement design §5 (press `Face`; `Step` on the frame the own slide
  ends, at most two `Step` calls unsettled by promise; a new key mid-walk is `Face` then `Step`;
  nothing sent from reconcile; the warp-tile guard kept). Effect steps (ruling M7):
  `EFFECT_SEND_LEAD_MS = 100`; a `Step` onto a warp tile is not sent while the client's estimated
  lead exceeds it. The estimate replays the wasm `next_slot` over the client's own steps (a settled
  step's accept time is its promise settle time less half the smallest round trip; an unsettled
  step's is its send time plus half of it) and reads nothing from rows. The predicted-encounter half
  is `wr261204-m`'s. The own chain dates its predicted moves with
  the wasm `next_slot`, `ALLOW_MS` and `TURN_MS` included. A client flag selects this sender; the
  ack-paced sender, its slow-link step, the owed inputs and the divergence re-issue stay in the tree
  behind it until `wr261204-z`. Added 2026-12-06 (decision issue monster-realm#963, movement
  design §5): a new connection clears the unsettled count and the effect-lead estimate's samples,
  and, on a connection that replaces one this page held and finds its rows alive, sends one
  `release_move` unless a press has gone out (a first connection, such as a second tab, never
  does); the own zone swap (at `switchZone`, which both warp paths reach) and an encounter's battle
  intro wait for
  the predicted slide onto that tile to end plus one frame, capped at `STEP_MS` + `TURN_MS` + two
  frames after the row arrives, and a press made meanwhile is replayed once at release. Amend DECISIONS "Held keys: commit threshold and warp continuity"
  (the cadence sender replaces one in flight plus the slow-link step; `TURN_MS`).
- Added 2026-12-11 from decision issue monster-realm#974: `wr261204-x` merged (#973) with
  `MOVE_APPLY = Tick`. This slice turns `MOVE_APPLY` (`game-core/src/world.rs`, and the test there that
  pins it) to `Accept` together with the cadence sender,
  repeats the paired A0 run (base beside the head, same seeds) and gates it at no walk drawn past its
  corner on any link. It carries `wr261204-x`'s deferred x.8–x.12 and x.14 (residuals
  `R-wr261204-x-wr261204-x.8` … `.12`, `.14`) with the numbers `wr261204-x` recorded in
  `docs/remote-timeline.md` "Applied at accept: measured, not in use", and decides whether the new
  meaning of `character.move_started_at_ms` needs its own `PROTOCOL_VERSION`. Kill criterion as
  `wr261204-x`'s: worse than a bound → merge with `Tick`, or park with the numbers.
- Added 2026-12-11 from decision issue monster-realm#977: merged (#979) with both switches off
  (`MOVE_APPLY = Tick`, sender default `'ack'`) under the kill criterion (x2.7 missed). The operator
  ruled both switched on now; `wr261204-x3` turns them.

- **wr261204-x2.1:** WHEN the own predicted slide ends while a direction has been held for
  `HOLD_COMMIT_MS` or more, THE CLIENT SHALL send `Step(d)` on that frame, never with more than two
  `Step` calls unsettled and never from reconcile (vitest in `client/src/shell/movement.test.ts`,
  injected clock, 30 and 60 Hz frame schedules).

- **wr261204-x2.2:** WHEN a direction the character faces is tapped (R-tap), THE SYSTEM SHALL draw the
  own first pixel at a median of at most 43 ms at 60 Hz and 85 ms at 30 Hz on every link (today's
  25–26 and 49–51 ms plus one frame; A0 rig, 50 presses a cell), AND a tap of another direction SHALL
  turn without moving (`client/e2e/tap-to-turn.spec.ts`, `--repeat-each=10`).

- **wr261204-x2.3:** WHEN a tap-turn is followed at once by a tap (R-turn-wait), THE SYSTEM SHALL
  start the step on the own screen at most `TURN_MS` plus one frame after the turn began (167 ms at
  60 Hz, 184 ms at 30 Hz; A0 rig, 50 pairs a cell on the local, 100 ms and 150 ms links).

- **wr261204-x2.4:** WHEN the send-pipeline probe reruns, THE SYSTEM SHALL keep the own avatar's
  numbers: teleports 0 of 450 at 60 Hz and at most 3 of 450 at 30 Hz on a local link, 0 of 400 at 100
  and 150 ms, at most 25 of 480 refused second directions and at most 64 of 200 walk-start pauses at
  150 ms, and 5.00 tiles a second at 75 to 150 ms each way.

- **wr261204-x2.5:** WHEN the A0 rig runs every row of `wr261204-v`, the 1 s stall and the "stall,
  then a turn" rows included, THE SYSTEM SHALL refuse 0 inputs `"too early"`, AND the walker's and
  the server's end tile SHALL agree in every walk.

- **wr261204-x2.6:** WHEN the rig runs the local, 100 ms, 150 ms, 40–120 ms and 20–140 ms links at 60
  and 30 Hz, THE SYSTEM SHALL record the largest number of inputs the server accepted past the newest own row the client
  had seen (recorded for `wr261204-l`'s `ENCOUNTER_HORIZON`; not gated).

- **wr261204-x2.7:** WHEN the A0 rig runs every link of `wr261204-v` with `wr261204-w`'s renderer,
  THE SYSTEM SHALL show no more stand-stills of 50 ms or of 100 ms, overshoots or placed steps per
  walk on the watcher than `wr261204-x` recorded.

- **wr261204-x2.8:** WHEN the next held step would land on a warp tile and the estimated lead is over
  `EFFECT_SEND_LEAD_MS`, THE CLIENT SHALL not send it until the estimate is at or under that value,
  SHALL send every other step as x2.1 states, and SHALL compute the estimate from its own send
  times, promise settle times and smallest round trip alone (vitest in
  `client/src/shell/movement.test.ts`: the estimate is unchanged by any row fed to the store).

- **wr261204-x2.9:** WHEN the A0 rig runs `wr261204-v.6`'s door rows on every link at 30 and 60 Hz,
  THE SYSTEM SHALL keep the door's effect lead between −60 and 150 ms, refuse 0 inputs
  `"effect pending"` in the honest rows, and defer at most 2% of door steps other than the second
  step sent before the stall.

- **wr261204-x2.10:** WHEN a door step follows a 1 s stall, THE SYSTEM SHALL pause the own avatar
  before it for at most 300 ms, AND in ordinary walks with no stall on the 40–120 ms and 20–140 ms
  links SHALL show no more own stand-stills of 50 ms per walk than `wr261204-x` recorded.
- **wr261204-x2.11:** WHEN the connection drops with one or two `Step` calls unsettled and a new
  connection joins, THE CLIENT SHALL send the next held step on the first frame its slide rule
  allows, AND when the rejoin finds the old session's rows alive with no press sent yet SHALL call
  `release_move` exactly once, AND a second page joining the same identity SHALL send none (vitests in `client/src/shell/movement.test.ts` and
  `client/src/main.reconnectStack.test.ts`, injected connection).

- **wr261204-x2.12:** WHEN the own step lands on a warp tile or rolls an encounter, THE SYSTEM SHALL
  draw the own slide onto that tile to its end before the map swaps or the battle intro starts,
  never holding longer than the cap, AND a press made during the hold SHALL be replayed once, its
  refusals recorded (vitest in `client/src/shell/movement.test.ts` with an injected clock; A0 rig door rows on the local and 150 ms links at 30 and 60 Hz:
  the fraction of the slide drawn before the swap recorded, at least 0.9 in every walk).
- DoD: x2.1–x2.12 green; the rig numbers recorded in `docs/remote-timeline.md` and
  `docs/send-pipeline-depth.md`; `just ci` green. Kill criterion: any of x2.2–x2.5, x2.7, x2.9,
  x2.10 or x2.12 worse than its bound. The slice then merges only with the sender flag on the ack-paced sender, or parks with
  the numbers. The true fallback is `wr261204-x`'s behaviour: steps applied at accept, sent one at a
  time on the own row's ack.

### wr261204-x3 — the build applies steps at accept and sends held steps at the slide's end

type: feature · tier: routine · size: S
category: netcode-determinism · severity: MED
touches: game-core/src/world.rs, client/src/shell/config.ts, client/src/shell/config.test.ts, client/e2e/movement-input.spec.ts, client/e2e/slow-link-walk.spec.ts, client/e2e/zone-scope.spec.ts, docs/remote-timeline.md, docs/send-pipeline-depth.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-x2, wr261204-y]

- Added 2026-12-11 from decision issue monster-realm#977. `wr261204-x2` merged (#979) with both
  switches off under its kill criterion: the paired A0 run met the corner gate (0 of 1,500 walks
  drawn past the corner) and missed x2.7 (the watcher is shown 1.23–1.83 stand-stills of 100 ms or
  more a walk on the 40–120 and 20–140 ms links against 0.35–0.40 on the base). The operator ruled:
  "Switch both on now: the corner gate holds, the own avatar is much better on poor links, and the
  watcher is somewhat worse on jittery links until wr261204-y lands". The watcher cost on jittery
  links is accepted until `wr261204-y2` draws from change events; x2.3, x2.7, x2.9, x2.10 and x2.12
  stay deferred to `wr261204-y2`.
- Re-tiered 2026-12-11 from hard to routine, size S, under the harness tier rule (`docs/routing.md`
  §Model, operator-approved 2026-12-11): the slice turns two decided switches and retitles docs; its
  criteria are a pinning unit test, a vitest and four e2e suites at `--repeat-each=10` (x3.4 adds
  `zone-scope.spec.ts` and a fix to its warp test's sampling), with no A0-rig
  or byte/latency gate (`wr261204-x2`'s paired run is its measurement); the decision is closed (#977);
  it is not a resume. Its netcode surface still brings `desync-guard` and the merge audit's
  `--tier hard` read.
- Contract: `game_core::MOVE_APPLY = Accept` (and the test in `game-core/src/world.rs` that pins
  it) and the `VITE_MR_MOVE_SENDER` default `'cadence'` (unset or empty → cadence; `'ack'` still
  selects the ack-paced sender until `wr261204-z` deletes it) turn in one change. No new rig run:
  `wr261204-x2`'s paired run is the measurement of this build. Amend DECISIONS (the `wr261204-x2`
  entries "built, not in use, the two switches turn together") to in use, citing #977 and the
  accepted watcher cost; retitle the "measured, not in use" sections of `docs/remote-timeline.md`
  and `docs/send-pipeline-depth.md`. No `PROTOCOL_VERSION` change (`wr261204-x2`'s decision on
  `move_started_at_ms` stands). Test suites that pin the ack sender for their own purpose keep the
  pin. The x2 entries sit in DECISIONS "Movement is public; only the raw input queue is private" (renamed on
  monster-realm#983). Also turn `wr261204-y`'s "not in use" text to in use (x3 waits for y):
  `docs/remote-timeline.md`'s summary bullet ("which the build does not do"), the "Move events:
  measured, not in use" heading and its "The build runs `Tick`, so it publishes none".

- **wr261204-x3.1:** WHEN the game-core crate is built, THE SYSTEM SHALL set `MOVE_APPLY` to
  `Accept`, AND the server SHALL apply each accepted step at accept (the pinning test in
  `game-core/src/world.rs`; the existing `apply_at_accept` native-host tests in
  `server-module/src/movement_tests.rs` green).

- **wr261204-x3.2:** WHEN `VITE_MR_MOVE_SENDER` is unset or empty, THE CLIENT SHALL select the
  cadence sender, AND `'ack'` SHALL still select the ack-paced sender (vitest in
  `client/src/shell/config.test.ts`).

- **wr261204-x3.3:** WHEN the default build runs, THE SYSTEM SHALL pass `client/e2e/movement-input.spec.ts`,
  `client/e2e/tap-to-turn.spec.ts` and `client/e2e/slow-link-walk.spec.ts` with `--repeat-each=10`.

- **wr261204-x3.4:** WHEN the default build runs and a player walks in a zone, THE SYSTEM SHALL
  deliver that walk's `move_event` rows to a watcher in the same zone and none to a watcher in
  another zone (`client/e2e/zone-scope.spec.ts`: y.4's no-delivery check from `wr261204-y`, plus a
  same-zone check that the watcher's `worldScope.moveEvents.received` rises when a player walks in
  its zone), AND `client/e2e/zone-scope.spec.ts` SHALL pass with `--repeat-each=10`. Under a local
  `Accept` build of `wr261204-y`'s head (`28a7eca6`), its test "A walks to the warp with B standing
  in zone 1…" failed its ANTI-VACUITY assertion ("frames were sampled on both sides of the warp")
  in 3 of 3 runs. This slice makes it pass by fixing the test's sampling. If the diagnosis shows a
  client defect instead, widen `touches:` with `mr-touches widen`, naming the measured need.

- DoD: x3.1–x3.4 green; DECISIONS and the two docs amended; `just ci` green. No kill criterion:
  the operator accepted the x2.7 numbers (#977). The true fallback is `wr261204-x2`'s build: both
  switches off.

### wr261204-y — input changes are published at once as events

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/tactics_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, game-core/src/types.rs, game-core/src/lib.rs, client/src/net/worldScope.ts, client/src/net/worldScope.test.ts, client/src/net/connection.ts, client/src/net/store.ts, client/src/net/store.test.ts, client/e2e/zone-scope.spec.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/module_bindings/**, evals/baselines/table-schemas.json, evals/baselines/client-visible-tables.json, evals/baselines/spacetime-types.json, evals/client-surface-privacy.eval.mjs, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-x2]

- Added 2026-12-05 from decision issue monster-realm#954 (rulings M2, M5). Movement design §3, §4
  rule 7, §8, §17 slice 4. It replaces the server half of `wr261204-q`. Nothing drawn changes: the
  client subscribes and stores the events, and `wr261204-y2` draws from them.
- Schema: the public EVENT table `move_event { entity_id, zone_id (btree), seq, kind, dir, from_x,
  from_y, from_slot_ms, prev_dir, accepted_at_ms }`, the flat, tail-append-only enum
  `MoveEventKind { Move, Turn, Bump, Jump, StopReleased, StopLock, StopWarp, StopEncounter }`, and the
  private bucket fields on `move_intent` — always-serial; a new wire-contract entry raises
  `PROTOCOL_VERSION` but not the oldest served protocol.
- Contract: `write_intent` inserts one event per input change as movement design §3 defines a change,
  never for a steady step or a steady bump; a token bucket per character (3 a second, burst 4) skips
  an over-budget event and never the input; a stop, and the one change that ends a held run, are
  always published and still spend a token (design §4 rule 7, amended 2026-12-06 on decision issue
  monster-realm#963, with the run-open flag, `prev_kind`'s steady-bump test and
  `stepped_since_press` defined there). The client
  subscribes the table per zone like `character` and keeps the newest events per remote in the store.
  Amend DECISIONS "Movement is public; only the raw input queue is private" (renamed on monster-realm#983: other players must see movement; the event is the one public
  accept-time write besides a warp's `arrive`).

- **wr261204-y.1:** WHEN an input is accepted, THE SYSTEM SHALL insert a `move_event` for the first
  move after rest, a move whose kind or direction differs from the previous one, a turn, the first
  bump of a run, a jump and a stop (`StopReleased` only while `stepped_since_press` is set, so a
  facing-direction tap publishes its stop), AND SHALL insert none for a steady step, a steady bump,
  a refused input or a tap-turn followed by a release (native-host tests in
  `server-module/src/movement_tests.rs`, one per case).

- **wr261204-y.2:** WHEN a character causes more than 3 events a second beyond a burst of 4, THE
  SYSTEM SHALL skip the over-budget events that are not exempt, apply every input all the same, and
  publish every stop and every change that ends a held run (native-host tests: 20 alternating taps
  inside one second; 3 s held into a wall emits one `Bump`, and the `Turn` and the first `Move` away
  after it are both published; Step → release → `Face(d′)` publishes one exempt event).

- **wr261204-y.3:** WHEN an event is inserted, THE SYSTEM SHALL set `from` and `from_slot_ms` to the
  tile and slot time the change begins at, `prev_dir` to the direction of the run that reached
  `from`, and for a stop `from` to the stop tile and `from_slot_ms` to the end of the last slot
  (native-host tests, a turn after three steady steps included).

- **wr261204-y.4:** WHEN two clients stand in different zones, THE SYSTEM SHALL deliver each only the
  events of its own zone and keep no event row in the client cache (unit test in
  `client/src/net/worldScope.test.ts`; `client/e2e/zone-scope.spec.ts`, `--repeat-each=10`).

- **wr261204-y.5:** WHEN measured with the `wr261204-f.3` bot, THE SYSTEM SHALL download at most
  6.5 KB/s per subscriber at 15 of 50 walking and at most 19 KB/s at 48 of 50, AND SHALL record the
  public commits per second and the bytes with 48 tap-walking bots (recorded for movement design §14
  item 10; not gated).
- **wr261204-y.6:** WHEN any sequence of inputs is accepted, THE SYSTEM SHALL publish no more exempt
  events (stops and run-ending changes) in any window than one plus the moves onto a new tile
  accepted in it (a `Step`, or a `Face` that resolves as one) (a native-host property test in
  `server-module/src/movement_tests.rs`, a rolling-key staircase and a facing-direction tap among
  the cases).
- DoD: y.1–y.6 green; y.5 recorded in `docs/remote-timeline.md`; `just ci` green. Kill criterion:
  y.5's byte bound missed. The slice then does not merge: it parks with the numbers, and the movement
  design is re-planned before `wr261204-y2`. The true fallback is `wr261204-x2`'s behaviour: no
  events, a watcher that learns every change from the tick row.

### wr261204-y1 — recorded link traces: a capture client, the trace format and seeded transforms

type: feature · tier: routine
category: netcode-determinism · severity: LOW
touches: scripts/net-profiles.mjs, scripts/net-profiles.test.mjs, scripts/net-capture.mjs, scripts/net-capture.test.mjs, scripts/net-echo.mjs, client/e2e/net-profiles/**, docs/net-capture.md, justfile
after: []

- Added 2026-12-06 (operator, in session). Tooling only: no client, server or schema change. It
  gives `wr261204-y3`'s percentile experiment recorded link behaviour from real
  connections, captured on the operator's machine against public endpoints (no server of ours to
  host), plus seeded transforms for variety. Rig delays stay deterministic: a recording is
  captured once, committed, and replayed by time.
- Contract, the trace: a JSON file with a header (label, network kind, the side it was taken on,
  time-of-day bucket, route label such as "near", "cross-continent" or "overseas", capture mode,
  send rate, duration, tool version, the machine's load, the counts of skipped sends and of
  reconnects, optionally a speed test's idle latency, jitter and loaded latency as numbers, and for
  a derived trace its source's SHA-256, the transform, its parameters and seed) and rows of (ms
  since start, delay in ms), one file per direction. It holds no IP address, host name, URL or
  wall-clock time: the endpoint is given on the command line and never written.
- Contract, the code: plain Node 24 with no dependencies (built-in `https` keep-alive agents and
  the global `WebSocket`), so the same files run on Windows and inside WSL. The format, the
  round-trip-to-one-way conversion, the in-order lane and the transforms live in
  `scripts/net-profiles.mjs`; the capture client in `scripts/net-capture.mjs`; a local echo server
  (HTTP, and WebSocket for small unfragmented text frames only, hand-written to RFC 6455 because
  Node has no WebSocket server built in) in `scripts/net-echo.mjs`, which the tests use and the
  operator may run if no public endpoint suits. The two new test files raise the `justfile` door
  "scripts node suites" from 7 to 9 files, its test floor re-derived from the new count.
- Capture modes. HTTP (the default): a small request timed from its write to the response's first
  byte over connections kept open, a pool of several so that at the set rate a slow round trip
  (300 ms overseas at 10 a second) never holds back the next send; one request in flight per
  connection; connections opened and warmed before timing starts. Its endpoints are public
  regional ones (cloud providers' per-region ping or health URLs, such as the ones latency
  comparison sites time), chosen at capture time for the three routes; the runbook checks each
  endpoint's minimum round trip against its geography first, because an endpoint behind an
  anycast CDN answers from the nearest edge and an "overseas" route can turn out near. WebSocket: messages to a
  public echo service, used only if one is up and documented on the day. Request handling at the
  far end adds about a millisecond, far below the jitter measured. Either mode keeps to about 10
  requests a second, one session at a time, stops on a refusal or rate-limit response, and is used
  within the endpoint's published terms, which the operator checks before recording. A refusal is
  a 403, 429 or 503 response, or three connection failures in a row.
- Recording is the operator's, after this slice merges, by the runbook `docs/net-capture.md`, and
  its traces are committed under `client/e2e/net-profiles/recorded/` by a later doc-and-data PR.
  The matrix: the router's Wi-Fi and a mobile hotspot; peak hours and after midnight; one session
  per network with a large download or upload running (a filled queue is the main real cause of
  a latency ramp); three routes (near the game host, cross-continent, overseas); the Windows side
  and the WSL side. Every session is recorded on its own, one after another (sequentially), at
  about 10 requests a second for about 5 minutes (about 3,000 round trips, enough for a p95), so a
  time window of 2 networks × 3 routes × 2 sides takes about an hour; within a window the order
  alternates (Windows then WSL, then the reverse) so a drift in conditions does not line up with
  one side. A speed test (Speedtest or Cloudflare's, in the browser) on each network at the start
  of each window labels its conditions; its numbers go in the header, and it is never the recording. The same
  matrix repeated on a second day is the held-out set.
- What counts as independent (the runbook and y2.22 state it): each sequential session is its own
  sample, but sessions of one network × time-of-day cell share their access-network conditions
  (routes differ in path beyond the access link), so the matrix covers four such conditions
  sampled several times each, plus the two loaded sessions as a condition of their own, not
  twenty-four conditions; a WSL-side trace
  includes WSL's own network overhead, which a player's browser does not have, so it is kept as a
  labelled, slightly pessimistic sample, and that overhead is estimated by comparing the two
  sides' distributions (sequential sessions cannot measure it exactly); a transform of a tuning
  trace is never a held-out trace.

- **wr261204-y1.1:** WHEN the capture client runs in HTTP mode at a set rate, THE SYSTEM SHALL send
  one request per period over a pool of kept-open, pre-warmed connections, never more than one in
  flight on a connection, time each from its write to the response's first byte on a monotonic
  clock, and count as skipped (never delay) a send that finds no free connection, AND SHALL stop
  on a refusal or rate-limit response (node tests against `scripts/net-echo.mjs`, including one
  whose responses are held longer than the period and one that answers 429).

- **wr261204-y1.2:** WHEN the capture client runs in WebSocket mode against an echo endpoint, THE
  SYSTEM SHALL send small messages at the set rate and time each round trip on a monotonic clock,
  AND in either mode SHALL write a trace whose header and rows match the contract, with the
  endpoint, every address and every wall-clock time absent (node test against
  `scripts/net-echo.mjs`).

- **wr261204-y1.3:** WHEN a round-trip trace is converted to one-way delays, THE SYSTEM SHALL take
  each round trip less the session's minimum as the variation and half that minimum as each
  direction's base delay (both recorded in the header), split the variation between the directions
  by a named rule (half each, all on the uplink, or all on the downlink) recorded in the header,
  and give byte-identical output for the same input and rule (node tests).

- **wr261204-y1.4:** WHEN a transform (scale the variation, shift the base, stretch or compress time,
  splice segments of two traces, inject a stall or a step at a given time) is applied with a seed,
  THE SYSTEM SHALL write a trace whose header names the source's SHA-256, the transform, its
  parameters and seed, AND the same source, transform, parameters and seed SHALL give a
  byte-identical file (node tests).

- **wr261204-y1.5:** WHEN the lane replays a trace from a given start instant and trace offset, THE
  SYSTEM SHALL take each message's delay from the trace at (offset + time since the start) modulo
  the trace's duration, never by message count, holding the previous row between samples, and
  never let a message pass the one ahead of it (node tests with an injected clock, including the
  wrap at the trace's end).

- **wr261204-y1.6:** WHEN the node suite runs, THE SYSTEM SHALL check every committed file under
  `client/e2e/net-profiles/` against an allow-list of header keys with typed values (numbers,
  enumerated labels) and fail on an unknown key, a missing required key, or a free-text field
  holding an IPv4 or IPv6 address, a host name, a URL or an ISO date-time, AND the same check SHALL
  fail on planted bad fixtures (one per kind) written to a temporary directory, so it is not
  vacuously green on an empty directory (node tests).

- **wr261204-y1.7:** WHEN `docs/net-capture.md` is read, THE SYSTEM SHALL give the session matrix,
  its sequential order and the alternation of sides within a window, installing Node 24 on Windows,
  how to choose the three regional endpoints, check their terms and check each one's minimum round
  trip against its geography, the speed-test label per network, the
  rate and duration, the independence rules above and the commands that turn a session into
  committed traces (MANUAL: the operator follows it once on one network and confirms).
- DoD: y1.1–y1.6 green; y1.7 confirmed; `just ci` green.

### wr261204-y2 — a watcher draws dated moves with a one-tile continuation

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/render/config.ts, client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, client/src/net/store.ts, client/src/net/store.test.ts, client/src/shell/devHooks.ts, client/src/shell/devHooks.test.ts, client/e2e/remote-walk.spec.ts, client/e2e/tap-to-turn.spec.ts, client/e2e/reduced-motion.spec.ts, client/e2e/pvp-accept-mid-walk.spec.ts, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-y]
Absorbs residuals: the game half of R-weekly-review-2026-12-11-F1 (wr261211-a owns the row; this slice's PR dispositions nothing): the operator answered DECISION(rev-2026-12-11-e2e-ms-bounds) "yes" (claude-harness#347, 2026-12-11), so np-a.9 (`client/e2e/remote-walk.spec.ts`) and np-c2.6 (`client/e2e/tap-to-turn.spec.ts`) assert the flow, and their millisecond bounds are carried by the A0 rig and wr261204-y1's traces.
Absorbs residuals: R-ci-fix-20261211T0001-NOTE86B2B4 (decision monster-realm#972, y2.23).
Absorbs residuals: R-wr261204-y-NOTEF7E1BF (filed by `wr261204-y` on monster-realm#983): model the movement design §14 item 10 third option for a zone over the byte budget, recorded in `docs/remote-timeline.md` before y2.4's stop rule is built; this slice's PR dispositions it `fixed`.

- Added 2026-12-05 from decision issue monster-realm#954 (rulings M2, M4). Movement design §6, §16,
  §17 slice 4. Client only; no schema. It replaces the client half of `wr261204-q`.
- Contract: a pure module `client/src/render/remoteTimeline.ts` (a new file, as is its test
  `client/src/render/remoteTimeline.test.ts`) takes rows and events in arrival order, an injected
  clock and an optional injected stop bound (a tile on the path; `wr261204-m` supplies it), and
  returns the drawn position at a render time. It holds the schedule, continuation, change-event,
  stop, expiry and withdrawal rules of movement design §6. A client render flag selects it; with the
  flag off the renderer is `wr261204-w`'s. Playback on the server clock turns on here
  (`wr261204-p` merged it with the adaptive delay drawing). The clock keeps sampling only the drawn
  zone's tick-row `written_at_ms` (design §6, amended 2026-12-06 on decision issue
  monster-realm#963); event stamps join only under y2.6's condition. Render time and row
  back-dating: design §6, gated by y2.18 and y2.19.
  `__game().why(id)` gains the known moves, the implied tile, what set `held`, the stamps, `Delta`
  and each move's scheduled start and duration. Amend DECISIONS "Remote interpolation: adaptive
  delay; hold, except a bounded continued walk" (replaced) and ARCHITECTURE "Rendering".
- Amended 2026-12-06 (operator, in session; movement design §6, §7, §16): the playback keeps the
  flat buffer `INTERP_FLAT_BUFFER_MS` (10 ms) that monster-realm#967 added to the adaptive delay
  (y2.21), so y2.8's first-pixel bounds rise by those 10 ms; and `Delta`'s percentile becomes a
  named constant, P95 by default (y2.22), which `wr261204-y3` tunes in a controlled experiment.
  Precondition: built only after monster-realm#967 merges (`INTERP_FLAT_BUFFER_MS` exists only on
  its branch until then); if it has not merged, the slice parks with `blocked:`.

- **wr261204-y2.1:** WHEN the watcher schedules a known move, THE SYSTEM SHALL start it no earlier
  than the render time, draw a move that starts late over 0.9 of its duration and the next on-time
  move over its full duration, and never draw faster than 1/0.9 of walking speed (a fast-check
  property in `client/src/render/remoteTimeline.test.ts`).

- **wr261204-y2.2:** WHEN the last known move ends while `held` is true and that move is a step in
  the held direction, THE SYSTEM SHALL draw one implied step at cadence and never a second one, AND
  SHALL draw none onto an unwalkable tile, off a warp tile, past an injected stop bound, after a pure
  turn or with reduced motion on (unit tests in `client/src/render/remoteTimeline.test.ts`).

- **wr261204-y2.3:** WHEN a change event's `from` is ahead of the known tile along `prev_dir`, THE
  SYSTEM SHALL make the moves up to `from` known, dated back from `from_slot_ms` by `STEP_MS` per
  step and `TURN_MS` per turn, confirm an implied tile on that path and withdraw one beyond `from`
  before drawing the change, and draw those moves at their dates (unit tests). Amended 2026-12-26
  (`rb-173`, monster-realm#1110): the event itself places the character only when `from` is behind the
  known tile or off the line of `prev_dir`, or when the remote has left and `from` is two or more tiles
  from the drawn position. Otherwise it is placed only once it is two or more tiles behind a tile whose
  slot is over, after a withdrawal under way has ended. The moves left after a placing are scheduled
  from the placing frame, and while no move is under way the distance is measured from where the
  finished moves end.

- **wr261204-y2.4:** WHEN a stop event arrives, THE SYSTEM SHALL draw to its tile and stand, AND a
  stop that arrives after the implied step began, or a row with `held` false and no stop, SHALL
  withdraw the implied tile at walking speed, AND a tap-turn followed by a release SHALL draw no
  movement (unit tests).

- **wr261204-y2.5:** WHEN recorded rows and events are replayed through the watcher with an injected
  clock, THE SYSTEM SHALL reproduce every drawn position of the recorded run, AND with every event
  dropped SHALL never draw more than one tile past the newest row's tile and SHALL come to rest on it
  (unit tests in `client/src/render/remoteTimeline.test.ts`).

- **wr261204-y2.6:** WHEN the clock is offered a drawn-zone row update's `written_at_ms`, THE SYSTEM
  SHALL sample it, AND SHALL never sample `from_slot_ms`, `move_started_at_ms` or, unless y2.17
  shows on every link a p95 lateness of event stamps no greater than the tick rows' over at least
  640 samples of each, an event's `accepted_at_ms` (unit tests in
  `client/src/net/serverClock.test.ts`; the builder records which branch y2.17 decided and the
  tests pin that branch).

- **wr261204-y2.7:** WHEN `__game().why(id)` is called for a remote, THE SYSTEM SHALL report the
  known moves, the implied tile, what set `held`, the stamps, `Delta`, each move's scheduled start
  and duration, the branch taken this frame and the last cause (unit test in
  `client/src/shell/devHooks.test.ts`).

- **wr261204-y2.8:** WHEN the A0 rig measures A keydown to B first pixel at 60 Hz, THE SYSTEM SHALL
  show a mean of at most 65 ms on the local link, 270 ms at 100 ms, 370 ms at 150 ms, and 220 ms on
  the 40–120 ms and 20–140 ms links with a p95 of at most 275 ms and 305 ms, each bound 20 ms higher
  at 30 Hz. Each bound is 35 ms above the bound of 2026-12-05: 10 ms for the flat buffer of y2.21,
  which the operator accepted on 2026-12-06 as too small to notice, and 25 ms from movement design
  ruling M10 (2026-12-16): 10 ms for the buffer's raise to 20 ms (`wr261204-y7`) and 15 ms because
  the operator judged the bound set too tightly.

- **wr261204-y2.9:** WHEN the A0 rig counts excess stand-stills per walk, THE SYSTEM SHALL show on
  the local, 100 ms and 150 ms links at most 3 walks in 100 with an excess stand-still (ruling
  M10, which replaced 0), at most 0.2 per walk on the 40–120 ms link, at most 0.5 on the
  20–140 ms link, and at most 0.3 beyond the stall itself in the 1 s stall row.

- **wr261204-y2.10:** WHEN the A0 rig counts recoils per 100 stops and per 100 turns, THE SYSTEM SHALL
  show 0 of 3 px or more on the even links; at most 4 on the 40–120 ms link and 5 on the 20–140 ms
  link at 3 px or more; at most 1 and 2 at a quarter tile or more; and none over half a tile outside
  the 2.5 s stall and lost-release rows.

- **wr261204-y2.11:** WHEN the stall rows run (the walker's uplink frozen on an otherwise local
  link), THE SYSTEM SHALL withdraw nothing in the 1 s stall with the key held (0 of 100 walks); in
  the 2.5 s stall withdraw at most one tile, the withdrawal beginning no later than 2.3 s after the
  walker's last accepted input; and after a lost release withdraw at most one tile, the withdrawal
  beginning no later than 2.3 s after that input.

- **wr261204-y2.12:** WHEN the A0 rig reads each drawn move's duration (from `why()` on the uneven
  links; from B's frames on the even links, whose rates were set from the first night's frame-read
  figures), THE SYSTEM SHALL
  show at most 45% of moves compressed on the 40–120 ms and 20–140 ms links, and on the even links
  at most 2 % at 60 Hz and 4 % at 30 Hz (ruling M10, which replaced none).

- **wr261204-y2.13:** WHEN A's walk ends at a wall, a turn in place, a warp or a battle lock, THE
  SYSTEM SHALL draw the remote on B ending on the tile A's own screen shows with no backward move
  (two-context e2e, `--repeat-each=10`). (The `np-a.9` e2e-bound clause is dropped by
  claude-harness#347: np-a.9 asserts the flow, and its millisecond bound is carried by the A0 rig
  and `wr261204-y1`'s traces.)

- **wr261204-y2.14:** WHEN the A0 rig runs the 250 ms each way row, THE SYSTEM SHALL record its first
  pixel, stand-stills and recoils in `docs/remote-timeline.md` (movement design §10: links slower
  than 150 ms each way are reported, not gated).
- **wr261204-y2.15:** WHEN the runs of `wr261204-p.3` settle, THE SYSTEM SHALL hold `Delta` at or
  under one frame plus 5 ms on the local, 100 ms and 150 ms links, 90 ms on the 40–120 ms link and
  130 ms on the 20–140 ms link, AND after a delay switch (`wr261204-p.9`'s arm) SHALL bring it back
  within them by 35 s after the switch (design §6 states why, and the foreseeable miss).

- **wr261204-y2.16:** WHEN the fifteen-walker test runs on this build with 1 and then 3 walkers on
  40–120 ms uplinks, and with 1 hostile walker on a 20–400 ms uplink sending at the seq-guard and
  bucket limits, THE SYSTEM SHALL draw the undelayed walkers on the local watcher with at most
  3 walks in 100 with an excess stand-still (ruling M10, which replaced none) and no recoil of 3 px or
  more (design §16; the 3-walker and hostile rows are the
  crowd and hostile checks the 2026-12-06 synthesis attached to withdrawing the downlink-only
  claim, accepted under ruling M8).

- **wr261204-y2.17:** WHEN the A0 rig runs before the gates of this slice, THE SYSTEM SHALL record in
  `docs/remote-timeline.md` the watcher's `Delta` with the jittery walker's delay on its uplink only,
  on its downlink only, and with that walker in another zone; the lateness of event
  `accepted_at_ms` stamps beside the tick rows' in one session on every link (p95, at least 640
  samples of each, for y2.6); and the extra stand at each corner
  of a rolling-key staircase (design §10) (recorded, not gated).
- **wr261204-y2.18:** WHEN `Delta` rises or falls by any amount up to `STEP_MS` in one frame, at 30
  or 60 Hz frame schedules, THE SYSTEM SHALL never decrease render time, never cross its target,
  draw every move at a wall-clock speed within [0.9, 1/0.9] of walking speed outside a forward
  jump over `STEP_MS`, and never draw a remote backward because of a clock change (fast-check
  properties in `client/src/render/remoteTimeline.test.ts`).

- **wr261204-y2.19:** WHEN a row arrives k tiles ahead of the known tile along a straight walk, with
  no event between, THE SYSTEM SHALL draw the k − 1 moves before it at cadence, dated back from its
  slot by `STEP_MS` each, and place the character only when the row is off that walk or two or more
  tiles from the drawn position after back-dating (unit tests in
  `client/src/render/remoteTimeline.test.ts`), AND the A0 rig SHALL record placed steps per walk on
  every link.

- **wr261204-y2.20:** WHEN the A0 rig runs the cells of `wr261204-p.3` and `wr261204-p.9` with
  playback on the clock, THE SYSTEM SHALL hold the clock within one frame (16.7 ms at 60 Hz,
  33.3 ms at 30 Hz) of the true offset less the link's fixed one-way delay on every cell and in
  every run, after 64 samples (delay on before join) and from 20 s after the switch (delay on
  after join), and record the numbers beside `wr261204-p`'s. The estimator in
  `client/src/net/serverClock.ts` may change to meet it (decision issue monster-realm#964: the
  60 Hz jittery-link miss of `wr261204-p` was accepted there only because no playback read the
  clock); y2.6's sample rule stands.
- **wr261204-y2.21:** WHEN playback on the clock is on and computes a remote's render target, THE
  SYSTEM SHALL target `serverNow − Delta − bufferMs`, where `bufferMs` is a parameter of the pure
  module defaulting to `INTERP_FLAT_BUFFER_MS` imported from `client/src/render/config.ts` (unit
  tests in `client/src/render/remoteTimeline.test.ts` with an injected clock: the default equals
  `INTERP_FLAT_BUFFER_MS`, and the target with `bufferMs` 10 is exactly 10 ms behind the target with
  `bufferMs` 0).

- **wr261204-y2.22:** WHEN `Delta` is computed, THE SYSTEM SHALL take the nearest-rank percentile
  named by one constant, `DELTA_PERCENTILE` in `client/src/net/serverClock.ts`, 95 in this slice,
  AND changing that constant alone SHALL change `Delta` and nothing else of the estimator (unit
  tests in `client/src/net/serverClock.test.ts` at 75, 90 and 95 over one fixed sample ring).

- **wr261204-y2.23:** WHEN a walker holds one direction and its steps reach the watcher with two
  on consecutive ticks and the next one two steps later (a link near the slow-link threshold sends
  a second step in flight; the four CI arrival streams of `ci-fix-20261211T0001`, e.g. tiles
  1@2330 2@2630 3@3030 4@3430 5@3613 6@4030 7@4430 ms), THE SYSTEM SHALL draw the walk at the
  walker's cadence with no stand-still longer than the same walk shows on its steady stream (each
  step one tick late), AND WHEN the walker releases the key between steps (a row with `held`
  false before each step) SHALL draw the pause at each tile (unit tests in
  `client/src/render/remoteTimeline.test.ts` replaying those streams on an injected clock).
  Decision monster-realm#972 (operator, 2026-12-11): a held key is the player's intent to walk
  smoothly and the watcher draws that intent, not the transport's burst; a deliberate release and
  re-press is drawn with its pauses. If y2 merges with the watcher flag off, the residual stays
  open against `wr261204-w`'s renderer (`client/src/render/interpolation.ts` `walkOf`, which
  reads the cadence from the last two changes).

- DoD: y2.1–y2.23 green; R-wr261204-y-NOTEF7E1BF's modelling recorded in `docs/remote-timeline.md`; y2.8–y2.17, y2.19's and y2.20's rig records measured with the A0 rig and recorded in
  `docs/remote-timeline.md` beside the model figures of movement design §9; `just ci` green. Kill
  criterion: any of y2.8–y2.13 or y2.16 missed, or the rig and the models differing by more than 2× on
  stand-stills or recoils. The slice then merges only with the watcher flag off, or parks with the
  numbers, and the movement design is re-planned before `wr261204-z`. A miss of y2.15 or y2.20 alone parks
  the slice and returns the decision to the operator (design §17, slice 6). The true fallback is
  `wr261204-w`'s renderer on tick rows: exact stops on even links, the events unused, the response
  time of the tick rows.
- Amended 2026-12-16 (operator, in session; movement design ruling M10): whether the watcher is
  switched on is decided by M10's three-arm comparison on `wr261204-z1`'s night (z1.10), acted on by
  `wr261204-y8`. The bounds above, and the rig-against-model comparison, are recorded beside that
  verdict; a miss no longer keeps the flag off by itself, and the re-plan before `wr261204-z` is
  replaced by y8's park when the verdict does not favour the watcher. When it does, a rig-to-model
  ratio over 2× (z1.9) is named in y8's PR and does not block y8, but y8 raises it in a
  non-blocking `mr-ask-drew` issue and `wr261204-z` waits on the operator's answer (the re-plan
  rule is kept for the deletion). A miss of y2.15 or y2.20 on that night still returns the decision
  to the operator: y8 parks as in y8.2.

### wr261204-y3 — `Delta`'s percentile chosen by a paired experiment on deterministic link traces

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, client/e2e/netProfiles.ts, client/e2e/net-profiles/**, scripts/net-profiles.mjs, scripts/net-profiles.d.mts, scripts/net-profiles.test.mjs, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-y2, wr261204-y1]

- Added 2026-12-06 (operator, in session; movement design §6, §7). A tuning problem: a higher
  percentile draws every remote later on a jittery link, a lower one risks more overshoots,
  recoils and stand-stills. This slice weighs the two in a controlled experiment and sets
  `DELTA_PERCENTILE` (y2.22). It was split out of `wr261204-y2` so the watcher lands on P95 first
  and the experiment cannot turn a tuning question into y2's kill. `INTERP_FLAT_BUFFER_MS` is held
  at 10 ms throughout, so the two knobs are not confounded; its own tuning is deferred (operator).
- Contract: the link profiles are committed traces in `wr261204-y1`'s format under
  `client/e2e/net-profiles/`. This slice adds the seeded generators of the synthetic profiles to
  `scripts/net-profiles.mjs` (y1's tests stand), a type declaration `scripts/net-profiles.d.mts` so
  the strict client typecheck accepts the import, and `client/e2e/netProfiles.ts`, which routes a
  page's WebSocket through y1's lane; every timer stays in the `.mjs` lane (`scripts/e2e-lint.mjs`
  scans `client/e2e/*.ts`). The rig itself is scratch code, as in `docs/remote-timeline.md` "How to
  repeat"; its run logs record each trace's SHA-256 (recorded, not tested). The chosen percentile
  is recorded in this repository (`docs/remote-timeline.md`, DECISIONS); movement design §7 in the
  harness is updated by a follow-up doc PR, as y1's recordings are committed by one.
- Order: y3.1, then y3.2's runs, then y3.3's choice, then y3.4.

- **wr261204-y3.1:** WHEN the rig replays a profile, THE SYSTEM SHALL start the walker's and the
  watcher's lanes together at each walk's start (one instant the rig chooses), read walk k's
  delays from trace time (k × W) mod D onward (W the profile's fixed walk window, D the trace's
  duration), hold the previous row between samples and wrap at the trace's end, so walk k of every
  variant meets the same delays, AND regenerating each synthetic trace from its header's
  generator, parameters and seed SHALL reproduce the committed file byte for byte (node tests in
  `scripts/net-profiles.test.mjs`). The profiles, each with a tuning trace and a held-out trace of
  different seeds: heavy-tailed (most messages near a base latency, rare large spikes, a lognormal
  or Pareto tail), bursty (a two-state good/bad link whose bad periods last seconds), ramp (latency
  climbing over seconds and draining back), loss stall (one direction held 200–400 ms, then
  released in order, as a TCP retransmission does), step (the base latency jumping and staying),
  and recorded (the operator's sessions by y1's runbook, Windows-side and WSL-side traces both,
  labelled, plus seeded transforms of them; reported, not gated, if none are committed). Held-out
  traces come from sessions the tuning never used: the second recording day, or else whole
  sessions chosen before tuning starts (one or two from each network × time-of-day cell), stated
  as the weaker split; a transform of a tuning trace is never held out.

- **wr261204-y3.2:** WHEN builds that differ only in `DELTA_PERCENTILE` (75, 90 and 95) run on the A0
  rig, THE SYSTEM SHALL run the jittery set J (`wr261204-v`'s 40–120 ms and 20–140 ms links, which
  keep their per-message definition with the seed logged, and the heavy-tailed, bursty, ramp, loss
  stall and recorded profiles on their tuning traces) at 60 and 30 Hz, about 200 walks per cell
  per variant, in two passes with the order of the variants swapped, one cell at a time with the
  variants alternating cell by cell (never side by side in one test runner), plus the
  fifteen-walker phase of y2.16; run the local, 100 ms and 150 ms links once at 60 Hz as a check
  that the three agree there; report the step profile without judging on it; AND SHALL record in
  `docs/remote-timeline.md` one table per variant and link of the delay's cost (keydown to first
  pixel mean and p95, release to rest, `Delta` median and p95) against its glitches (overshoots past
  the last tile on open ground and recoils of 3 px at the stop, per 100 stops; excess stand-stills
  per walk; settle-backs; slews), the passes pooled, each variant's difference from P95 with its
  interval (y3.3), each pass's machine load and the trace hashes.

- **wr261204-y3.3:** WHEN y3.2's table is complete, THE SYSTEM SHALL call a variant a candidate when,
  on every profile of J, (a) the upper end of the exact 95 % interval of its pooled difference from
  P95 is at most 0.5 per 100 stops for overshoots and for recoils of 3 px, and at most 0.05 per
  walk for excess stand-stills; (b) its p95 first pixel is at least 10 ms below P95's; and (c) it
  meets every bound of y2.8–y2.16 that P95 meets in the same runs; AND SHALL choose the lowest
  candidate, then run it and P95 on J's held-out traces and keep it only if (a) and (c) hold there
  too; AND SHALL keep P95 when there is no candidate; AND only when there is no candidate and some
  variant meets (b) but not (a), or the held-out run rejects the chosen one, SHALL raise an
  `mr-ask-drew` decision with the table and a recommendation, and park until it is answered. The
  rule accepts the error of keeping P95 when a lower percentile was in fact as good: across this
  many comparisons joined by "every", it is deliberately conservative.

- **wr261204-y3.4:** WHEN a percentile other than 95 is chosen, THE SYSTEM SHALL set
  `DELTA_PERCENTILE` to it (y2.22's tests at the new value), re-measure y2.8–y2.16's rig rows on
  that build and record them beside y2's, AND in every case SHALL record the choice and the table's
  summary in DECISIONS "Remote interpolation" and ARCHITECTURE "Rendering".
- Operator ruling (monster-realm#1012, 2026-12-13T02:05:29Z): y3 merged y3.1 only (#1013); y3.2–y3.4
  are not run as one ~20 h serial experiment nor shrunk to fit a builder run. They move to
  `wr261204-y4` (an unattended runner the operator starts overnight: a first night of calibration,
  the watcher's rig rows and a pilot, then a second night only if the pilot finds a candidate) and
  `wr261204-y5` (the choice and its records from that data). The criteria text above stays the
  definition y4 and y5 cite; amended 2026-12-13 (operator, in session) for parallel lanes and the
  two stages.
- DoD: y3.1–y3.4 green, or parked on y3.3's decision; y3.2's table and y3.4's records in
  `docs/remote-timeline.md`; `just ci` green. Kill criterion: none of its own; a re-measured
  y2.8–y2.16 miss reverts `DELTA_PERCENTILE` to 95 and records why.

### wr261204-y4 — an unattended, two-stage overnight runner for the percentile experiment and the watcher's rig rows

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/**, client/e2e/netProfiles.ts, client/e2e/net-profiles/**, scripts/net-profiles.mjs, scripts/net-profiles.d.mts, scripts/net-profiles.test.mjs, docs/net-experiment.md, docs/remote-timeline.md, docs/DECISIONS.md, justfile
after: [wr261204-y3, wr261204-y2]

- Added 2026-12-13 from decision issue monster-realm#1012 (operator ruling, a compromise between
  "split the ~20 h experiment into its own slice" and "shrink it to fit a builder run"): a script
  that runs and monitors the experiment overnight, unattended, recording all its data in a form
  easy to analyse in several ways ("it might also be useful when making other decisions if we
  capture enough"). The operator starts it by hand; `wr261204-y5` analyses the result. The
  measurement itself is NOT this slice's gate; the runner, its plan and its dry run are.
- Amended 2026-12-13 (operator, in session, "use your best judgement"), for three reasons:
  - Sizing: y3.3(a) needs the upper end of a 95 % interval at most 0.5 per 100 stops. Even with
    no glitch in either variant, that takes about 770 stops per variant and profile (Wilson score
    bound for 0 of n: 0.95 at 400, 0.48 at 800). A serial ~8 h run gives at most ~300, so it
    could only ever keep P95.
  - Two stages: y3.3(b), a p95 first pixel at least 10 ms below P95's, is a continuous measure
    that a small pilot settles. The expensive glitch counts are run only for a variant that
    passes it.
  - Parallel lanes: the machine (16 cores, 32 threads, 45 GB) can run cells in parallel. It may
    do so only where a calibration shows that parallel lanes do not change what is measured.
    CPU contention makes the long frames that become stand-stills and recoils, reads as link
    jitter to the `Delta` estimator, and delays the trace replay's timers.
- Defaults taken (reversible):
  - The runner spends no model tokens: plain node/shell driving the rig, no `claude` call, no API
    key. It reuses y3.1's profiles and replay link.
  - Stage 2's plan is computed by the runner from stage 1's data by the fixed rules below, so no
    builder run is needed between nights.
  - One measured stop per walk (its last). Each measure counts only its countable cases (y4.8),
    and the exact intervals are paired across variants (walk k of every variant is the same walk).
  - y3.3's thresholds are unchanged. Its "on every profile" reads one pooled table per profile and
    variant (both passes, both frame rates); the per-frame-rate tables are reported beside it.
    Its stand-still bar (0.05 excess per walk, set on the L walk) is restated per 100 tiles of
    stand-still window, converted from the L walk's window length, so that short walks in the mix
    neither loosen nor tighten it.
- Data and telemetry:
  - The raw data lives outside the repository, under one run directory per run
    (`~/mr-experiments/<run-id>/` unless the operator names another). The issue says where;
    `wr261204-y5` reads it from the path in the operator's reply and commits only derived tables.
  - The run directory is the only record: the per-walk rows, the manifest, a schema file naming
    every column (so DuckDB, pandas or a spreadsheet read the rows directly), and copies of the
    SpacetimeDB host's module logs and each page's console errors for the run's window.
  - The existing observability stack (`ops/observability/`) is a sidecar, never the record
    (operator, in session, 2026-12-13: "use your best judgement"). Its ingest keeps only
    allow-listed attributes under a cardinality budget and its histograms are pre-bucketed, so
    it cannot carry per-walk rows or the exact paired counts; opening the allowlist would weaken
    a control on a public ingest.
    - What runs: Prometheus scraping node_exporter and the SpacetimeDB host's `/v1/metrics` (the
      machine's and the server's context, every 15 s), and optionally Grafana to watch the night.
      They are started from an override file under `scripts/net-experiment/`. Alloy, Loki, Tempo
      and the browser OTLP path do not run, and nothing in `ops/observability/` or the client's
      instrument catalogue changes for the experiment.
    - At the end of each night the runner exports the run window's Prometheus series into the
      run directory, so nothing depends on the stack's retention.
    - Browser telemetry stays off in every rig page: its exporter would post from inside the
      pages being timed. The manifest records the client's resolved telemetry config, which
      must be disabled (the normal state of a dev or test build).
    - The calibration (y4.3) runs with the sidecar on, so its cost is measured, not assumed.
- Walk patterns (operator, in session, 2026-12-13; plan reviewed by a `reviewer` pass before it was
  written in):
  - The rig's walks were a few fixed scripts: a 650 ms press from rest, a straight 20-tile held
    walk, the 20-step L with one turn (`docs/remote-timeline.md` "The rig", "A walk with a turn").
    Real play also has short walks, several turns, reversals, taps, turning then walking, short
    stops then walking on, and bumps into walls, which is where a lower percentile is likeliest
    to overshoot or recoil.
  - So every percentile cell (calibration, pilot and stage 2) walks a seeded mix of patterns
    (y4.7), with each measure defined for any path (y4.8). The watcher's y2 rig rows keep their
    own protocols, because their bounds are defined on them; y3.3(c) is checked on those
    protocols (y4.4).
  - No source holds recorded movement inputs (`docs/net-capture.md` records link delays), so the
    mix is synthetic: its classes, shares and parameters are fixed in the reviewed plan before
    any pilot data exists. The shares change how much each class weighs in the pooled tables.

- **wr261204-y4.1:** WHEN the experiment is planned, THE SYSTEM SHALL write `docs/net-experiment.md` with both
  stages, their cells, durations and tolerances, and SHALL put it through a `reviewer` pass whose
  findings are answered in the plan before any runner code is written (the verdict and the answers
  are kept in the PR body). The plan states:
  - Stage 1 (one night, about 8 h, at most 9): the calibration (y4.3), then y2.8–y2.17, y2.19
    and y2.20's rig rows (and m.4's encounter-stop recoil row if the rig can place encounter
    stops), then the pilot.
  - The pilot: P75, P90 and P95 on every profile of J at 60 Hz, about 50 walks per cell, enough
    for each variant's p95 first pixel and its difference from P95's with an interval.
  - Stage 2's rules (y4.4) and its estimated length per number of variants carried.
  - Each cell's estimated duration from a timed pilot cell. Every cut is named with the interval
    width it leaves.
  - The calibration's tolerances, fixed before any calibration run.
  - The walk-pattern mix (y4.7): its classes (a partition: each walk in exactly one), their shares
    and parameters, and the walks per night it allows, from a timed pilot cell.
  - The measures for any path (y4.8), and the paired interval method (for example an exact
    interval on the discordant pairs).
  - The walk window W (y4.7) and the number of distinct trace offsets it gives.
- **wr261204-y4.2:** WHEN the runner runs a stage, THE SYSTEM SHALL run its cells in isolated, pinned lanes
  with every variant rotated through every lane, and record one row per walk that a restart keeps:
  - run cells in isolated lanes, each with its own walker and watcher browsers, its own replay
    process and its own database (one SpacetimeDB host may serve them all: every watcher's
    `ServerClock` samples every character row of its zone, so lanes sharing a database would
    feed each other's `Delta`), each pinned to its own cores, at the lane count y4.3 chose;
  - rotate every variant through every lane, staggered so that at any time each variant runs in
    about the same number of lanes (no variant holds a quieter slot);
  - record each walk as one row: stage, lane, cell, variant, profile, trace SHA-256, pass, frame
    rate, walk index, seed, pattern class and parameters (turn count and kinds, start facing,
    pause regime), every measure y3.2, y4.8 and the rig rows name with a countable flag for each
    (a measure that does not apply is n/a, never 0), the measured stop's trace time, whether each
    interior stop was sent to the server, the walk's long frames, the replay's lateness against
    its schedule, and the machine load;
  - write rows to an append-only, line-delimited file plus a run manifest (git SHA, build flags
    per variant, plan hash, lane count and pinning, start and end times, machine facts, the
    client's resolved telemetry config and the sidecar's services);
  - on a restart, keep every finished walk and resume at the first unfinished cell.
- **wr261204-y4.3:** WHEN stage 1 starts, THE SYSTEM SHALL choose the largest lane count whose long frames,
  first pixel and replay lateness stay within the plan's tolerances of a 1-lane run:
  - Run the P95 build, walking the seeded mix (y4.7), in 1 lane and at each candidate lane count
    (for example 2, 4, 6, 8), about 30 minutes in all.
  - Compare each count with 1 lane on the share of walks with a long frame, the median and p95
    first pixel, and the replay's p99 lateness.
  - Choose the largest count within the plan's tolerances (defaults, unless the reviewed plan
    sets others: long-frame share within 1 percentage point, p95 first pixel within 5 ms, p99
    replay lateness at most 2 ms).
  - Record the comparison in the run directory. A run where no count above 1 passes goes on with
    1 lane and says so.
- **wr261204-y4.4:** WHEN stage 1 ends, THE SYSTEM SHALL compute stage 2's plan from its data: only the
  variants whose pilot p95 first pixel is at least 10 ms below P95's go on, sized for about 800
  countable cases per gated measure, variant and profile, with y2's own protocol rows for each
  candidate:
  - The candidates are the variants other than P95 whose pilot p95 first pixel is at least 10 ms
    below P95's (y3.3(b)).
  - None: stage 2 is skipped, and the runner prints that P95 stands on (b).
  - Otherwise: stage 2 runs P95 and the candidates on every profile of J at 60 and 30 Hz in two
    passes with the order swapped, plus J's held-out traces (on pattern seeds the tuning never
    used) and y2.16's fifteen-walker phase, split over one or two nights as the plan's estimate
    requires; each night is one command.
  - Sizing: walks per profile = 800 ÷ the share of walks countable for the scarcest gated measure
    (overshoot, 3 px recoil at the stop), pooled over passes and frame rates; stand-stills are
    sized on their window tiles.
  - y3.3(c): stage 2 also runs y2.8–y2.16's own protocol rows (press from rest, the L walk, the
    stall rows, the fifteen walkers) for each candidate at y2's walk counts, beside stage 1's P95
    rows.
  - A variant leaves a profile early, per measure, once its glitches on that profile are so far
    above P95's that y3.3(a) cannot hold even if every remaining countable case is clean; the
    remaining countable cases are known from the seeded plan.
- **wr261204-y4.5:** WHILE the runner runs, THE SYSTEM SHALL skip a failed or stalled cell with its error
  recorded and write a heartbeat and progress line:
  - A cell that fails or stalls past twice its planned duration is recorded with its error and
    log, and the run moves on.
  - A heartbeat and progress line (cells done, elapsed, projected end) are written where the
    operator can read them.

  Proved on a short dry run of both stages (a few walks per cell, two lanes) in the PR, which also
  shows a stalled cell being skipped and a restart resuming.
- **wr261204-y4.6:** WHEN the runner and dry run are green, THE SYSTEM SHALL raise a non-blocking
  `mr-ask-drew` issue (slug `wr261204-y4-overnight-run`; never `--blocking`: the loop keeps
  working, and only `wr261204-y5` waits). The issue gives:
  - the exact commands to start, watch, stop and resume each night;
  - each night's expected length;
  - what the machine must not do meanwhile: pause the loop (`mr-hold`), no other builds, no
    Windows sleep or updates (the settings to change);
  - where the data lands;
  - how to tell whether a second night is needed (the line stage 1 prints);
  - how to reply when it is all over (the run directory's path).

  The slice then merges.
- **wr261204-y4.7:** WHEN a percentile cell runs, THE SYSTEM SHALL walk a continuous seeded sequence
  of patterns from the plan's mix, on paths it checks against the zone map's own data, giving walk
  k of every variant the same pattern, the same key timings fired in the page, and the same link
  delays, with W covering the longest walk:
  - The mix covers at least: held walks from 1 tile to the longest the map's open region allows
    (a leg of about 19 tiles on row 7 of zone 1, plus a column), skewed short; 0 to 3 turns,
    reversals included; a tap (one step from a press shorter than a step); turning in place then
    walking; stop-and-go in two named regimes ("re-press before the next send" and "a real stop
    of at least one step"); a walk ending in a bump against a wall. The release falls at a random
    phase of a step. A tap that only turns, with no step, is not a walk of the mix.
  - Paths: walkability is read from the zone map's source or the wasm map, never a hand copy. Every
    path keeps one walkable, open tile beyond its end and beyond every turn corner along the
    incoming leg (so an overshoot is possible there), and keeps off grass, sand, warps, the
    watcher's tile and the tile in front of the shopkeeper (the L walk's route rule), so no
    measured stop is an encounter or an interaction. Each pattern starts where the last ended,
    with B drawing A at rest for four steps plus an offset swept over one tick before the first
    key; a repositioning walk, where one is needed, is in the seeded plan and the night's estimate.
  - Pairing: every random draw (lengths, turns, pauses, release phase, press timings) comes from a
    seed of (profile, frame rate, pass, walk k), and the page itself changes keys at the planned
    frame, as the L walk does, with no round trip through the test runner. A trace profile gives
    walk k its stretch by y3.1's rule; a per-message link (40–120 ms, 20–140 ms) reseeds its
    generator from (seed, k, direction) at each walk's start.
  - W: covers the longest walk from its rest lead-in to B drawing it settled, and keeps every
    trace's distinct offsets (W in whole seconds coprime with the trace's length, for example
    11 s for 120 s traces); y3.1's tests follow the new value.
  - The walk's measured stop is its last. Interior stops are recorded on the row; their recoils are
    a reported measure (y4.8), not y3.3's stops.
  - Wall-bump walks are reported only and leave every gated denominator: the watcher draws a bump
    as no displacement, so their overshoots and recoils are 0 by construction.
  - Encounter stops are not in the mix: `wr261204-m.4`'s row measures them.
- **wr261204-y4.8:** WHEN the plan is written, THE SYSTEM SHALL define, in `docs/remote-timeline.md`
  "What is measured" and before the pilot, every measure of y3.2 for any path of the mix, with its
  countable cases, plus turn overshoots and recoils per 100 turns and interior-stop recoils per
  100 interior stops:
  - Progress is distance along the path. "The last tile" and an overshoot are taken along the last
    leg, after its last turn. A turn's overshoot is the furthest drawn point past the corner along
    the incoming leg, and a turn recoil is a backward run along the incoming leg after the turn's
    keydown, for 90° and 180° turns alike (a reversal's second leg is not a recoil in itself).
  - The stand-still window runs from the first frame more than one tile along the path to the
    first frame on the last tile along the path, with any stop-and-go pause left out; excess
    stand-stills are counted per 100 window tiles.
  - First pixel, and so y3.3(b), is taken only on walks that start facing their first direction
    from rest; a walk that turns first is reported apart.
  - The definitions are cited by `docs/net-experiment.md`, checked by y4.1's reviewer, and
    unchanged for the L walk (its figures stay comparable).
- DoD: y4.1–y4.8 green; the dry run's output under `docs/net-experiment.md`'s "Dry run"; `just ci`
  green. The runner is a tool, not a check: it adds no test to `just ci` beyond the unit tests of
  its own pure parts (cell order, lane rotation, resume point, row schema, the stage-2 rules and
  the early-stop bound, the pattern generator's seeded reproducibility and pairing across
  variants, and the path checker against the zone map's data); the dry run walks the mix.

### wr261204-y5 — `Delta`'s percentile chosen from the overnight data, and the watcher's rig rows recorded

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, docs/net-experiment.md, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-y4]

- Added 2026-12-13 from decision issue monster-realm#1012; amended the same day with `wr261204-y4`.
- Unblocked 2026-12-14 by the operator's answer on monster-realm#1026: the overnight run is over.
  Run directory `~/mr-experiments/20261214T002101-ca510a9d` (`/home/mdrewt/mr-experiments/…`), stage 1
  only; its `progress.log` ends `STAGE2 skipped: P95 stands on (b); no variant is 10 ms below it on
  every link of J` (cells 76, failed 0, ~7 150 walks; the Prometheus sidecar export failed, so the
  machine's own `machine.jsonl`/`host-metrics.jsonl` are the load record). Stage 2 did not run, so
  y5.1's stage-2 tables are absent and y5.2's "P95 stands, no decision" branch applies.
- Closes:
  - R-wr261204-y3-wr261204-y3.2, R-wr261204-y3-wr261204-y3.3 and R-wr261204-y3-wr261204-y3.4;
  - each R-wr261204-y2-* rig-row residual whose row the run measured (named in the PR);
  - R-wr261204-m-wr261204-m.4 if its encounter-stop row ran.

  A row the run did not measure stays open.

- **wr261204-y5.1:** WHEN the overnight data is present, THE SYSTEM SHALL record the calibration, the
  watcher's rig rows, the pilot and (if stage 2 ran) y3.2's pooled tables in
  `docs/remote-timeline.md`:
  - the calibration's result and the lane count used;
  - the watcher's rig rows beside y2's bounds;
  - the pilot's first-pixel table;
  - if stage 2 ran, y3.2's tables (one per variant and profile, pooled over both passes and both
    frame rates, the per-frame-rate tables beside them), each variant's paired difference from
    P95 with its exact 95 % interval, the machine load and the trace hashes;
  - beside them, per pattern class pooled over profiles, frame rates and passes: countable cases,
    overshoots, 3 px recoils at the stop, turn overshoots and recoils, interior-stop recoils and
    excess stand-stills, each candidate's paired difference from P95 with its interval (a class
    with few cases shows its counts and interval, not a bare rate);
  - y2's protocol rows for each candidate beside P95's (y3.3(c)).

  Cells the run lost, and walks flagged by their long frames or replay lateness, are listed, not
  imputed. A flagged walk counts in the tables unless the plan excluded it before the run.
- **wr261204-y5.2:** WHEN the tables are complete, THE SYSTEM SHALL apply y3.3's rule on the pooled
  tables (its held-out step on stage 2's held-out cells included, (c) on y2's protocol rows), AND,
  when the chosen variant passes it but a one-sided exact sign test on the discordant pairs of some
  pattern class and measure (overshoot, 3 px recoil at the stop, turn overshoot or recoil,
  interior-stop recoil) rejects at 0.05 divided by the number of class × measure tests with an
  excess of at least 1 per 100, SHALL raise y3.3's `mr-ask-drew` decision with the per-class table
  and a recommendation, and park until it is answered. When stage 2 was skipped, no variant met
  (b), so P95 stands and no decision is raised.
- **wr261204-y5.3:** THE SYSTEM SHALL meet y3.4, setting `DELTA_PERCENTILE` only on a chosen variant and
  recording the choice in every case:
  - set `DELTA_PERCENTILE` only on a chosen variant, its tests at the new value;
  - record the choice and the summary in DECISIONS "Remote interpolation" and ARCHITECTURE
    "Rendering" in every case.

  A re-measure of y2.8–y2.16 on a new value needs another night. It is requested by a new
  non-blocking `mr-ask-drew` issue with the commands, as y4.6.
- DoD: y5.1–y5.3 green, or parked on y3.3's decision; `just ci` green. Kill criterion: y3.4's.

### wr261204-y6 — a held step that arrives a little past `ALLOW_MS` late is back-dated at most `ALLOW_MS`

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: game-core/src/world.rs, game-core/src/lib.rs, client-wasm/src/lib.rs, client/src/shell/movement.ts, client/src/shell/movement.test.ts, client/test-util/mainBootHarness.ts, server-module/src/movement.rs, server-module/src/movement_tests.rs, sim-harness/src/bin/parity_vectors.rs, evals/prediction-parity.eval.mjs, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: []

- Added 2026-12-15 (operator, in session; movement design ruling M9, §4 rule 4, §7). Built in the
  operator's session on branch `wr261204-y6`; not queued for the loop. A slice of its own, not part
  of `wr261204-y2`: y2 is client-only, and this is a game-core rule the server and both renderers
  use.
- Why: in the first overnight run (`~/mr-experiments/20261214T002101-ca510a9d`, P95, the walk with
  a turn), 290 of the 323 excess stand-stills of 50 ms or more on the four uneven-link cells are a
  known step drawn at full speed after B stood on the known tile: the step's data had arrived and
  its slot had not begun, so the gap is in the server's dating. The other 33 involve the implied
  step and are not attributed. Under x.1 a held step 50 ms late leaves no gap and one 51 ms late
  leaves 51 ms.
- Evidence for the rule (not a gate): a replay of the game's own `RemoteWatcher`, `RenderClock`,
  `ServerClock` and `SlideClock` over modelled per-message uniform links, a 200 ms tick and the
  cadence sender, scored by the rig's `measureWalk`, 1,000 straight walks of 8 steps a cell, release
  at a uniform point of the last step. Excess stand-stills of 50 ms or more a walk, x.1 against
  y6.1: 40–120 ms 0.149 → 0.034 (60 Hz), 0.184 → 0.066 (30 Hz); 20–140 ms 0.336 → 0.107 (60 Hz),
  0.375 → 0.120 (30 Hz). Compressed share +0.6 to +2.0 points on uneven links, unchanged on even
  links (1.1–1.4 % under both, as the rig's about 1 %); recoils within 0.1 per 100 stops; first
  pixel unchanged. The same rule applied to presses as well compressed 64.7 % of tapped steps on an
  even link, so a press keeps x.1. A cap of 75 ms gained mainly on 20–140 ms uplinks, for more
  compressed moves and recoils; `ALLOW_MS` stays 50 (ruling M7). The replay models no doors and no
  sender waits.
- The rule's bounds do not depend on the input kind being honest: a client that sends `Step`
  without holding a key gets a start no earlier than `max(previous end, now − ALLOW_MS)`, today's
  bound, and no faster cadence.
- Unchanged: `ALLOW_MS`; `TOO_EARLY_MS` and `MAX_SLOT_LEAD_MS`; presses (`Face`), turns, bumps and
  jumps; `next_slot`; `PROTOCOL_VERSION` (no wire change; reconcile compares tile and facing).
- The own screen: the client dates its held steps with the same `apply_move_dated`, so a held step
  the sender holds back more than `ALLOW_MS` past its own chain end (a cap on unsettled calls, a wait
  for the lead or a warp, a frame over 50 ms) is back-dated up to 50 ms there too. The next step
  then goes 150 ms into the drawn slide, which draws up to 1.25 tiles in one step, as a held step
  sent up to 50 ms late does under x.1: the same bound, more often (y6.5).
- **wr261204-y6.1:** WHEN `apply_move_dated` dates a `Step(d)` input whose move is a step in the
  direction of a previous step that passes the `MAX_SLOT_LEAD_MS` filter, and the input arrives `L`
  ms after that slot's end (`L` may be negative), THE SYSTEM SHALL date it with `next_held_slot` at
  `max(previous end, now − b)`, where `b = max(0, min(L, ALLOW_MS, LATE_STEP_SPAN_MS + ALLOW_MS −
  L))` and `LATE_STEP_SPAN_MS` = `STEP_MS` (200), AND SHALL date a `Face(d)` input, a held step that
  bumps, and every other move with `next_slot` by x.1 (unit tests at L = −100, 0, 50, 51, 120, 199,
  200, 201, 225, 249, 250 and 251 for both input kinds, and a held bump at 120, in
  `game-core/src/world.rs`; `next_held_slot` and `next_slot` share one filter and one `TooEarly`
  check).
- **wr261204-y6.2:** THE SYSTEM SHALL date every held step no more than `ALLOW_MS` before `now`, never
  before the end of a previous slot that passes the filter, AND, for two arrivals `now` and `now + 1`
  that are both accepted with the same filter verdict, with starts no further apart than 2 ms and
  never decreasing, AND SHALL keep x.2's refusal and spacing (proptests in `game-core/src/world.rs`;
  `i64` extremes saturate).
- **wr261204-y6.3:** WHEN the client estimates the server's lead (`estimatedLeadMs`), THE SYSTEM
  SHALL replay `apply_move_dated`'s choice for each input sent, a held step by `next_held_slot` and
  any other by `next_slot`, both exported by `client-wasm` (a client unit test with a held step
  estimated 120 ms late; prediction-parity's dated walk gains a held step 120 ms late and one 225 ms
  late, native == wasm).
- **wr261204-y6.4:** WHEN a character arrives through a warp or a relocation, THE SYSTEM SHALL keep
  its latest slot's end and start but end the continuation, so that the first step accepted after
  it is dated at `max(previous end, now)`, as the walker's own client dates it after a zone change
  (native-host tests in `server-module/src/movement_tests.rs`: a held step 30 ms and one 120 ms after
  the warp step's end, each dated at accept; `moves_ahead` unchanged).
- **wr261204-y6.5:** WHEN the cadence sender sends a held step more than `ALLOW_MS` after its own
  chain end, THE SYSTEM SHALL date it by y6.1 on the own chain and send the next held step at that
  chain's new end, with the own avatar slid, never snapped (a client unit test in
  `client/src/shell/movement.test.ts`).
- To measure on the next overnight night (`wr261204-z1`; not gates here): a tap walk on an even link;
  a held walk through a door with a watcher in the destination zone; recoils with the release at a
  uniform point of the last step; A's drawn time per tile (fast own slides).
- DoD: y6.1–y6.5 green; `just ci` and `just mutate-diff origin/master` green; lenses
  `desync-guard`, `reducer-security-auditor` and `reviewer` closed. Kill criterion, on the next
  overnight night, which runs this build and its parent on the same plan, seeds and lanes
  (`wr261204-z1`, its arms W2 and W1 = `db32b1a7`, y6's parent, z1.4; W2 also carries `wr261204-y7`'s 20 ms
  buffer):
  pooled over the even links, a compressed share above the parent's (the uncorrected paired 95 %
  interval wholly above zero); a y2.10
  recoil bound missed where the parent meets it; or, pooled over the uneven links, excess
  stand-stills of 50 ms per walk not below the parent's. Any of these reverts y6.1 to x.1, and
  z1.3's record states which tripped. On that night the comparison measures y6 and y7 together (W2
  carries both, and a larger buffer can lower stand-stills, compressed moves and recoils); the
  record states this beside the criterion's result.

### wr261204-y7 — the flat render buffer is 20 ms for both renderers

type: feature · tier: routine · size: S
category: netcode-determinism · severity: LOW
touches: client/src/render/config.ts, client/src/render/interpolation.test.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.test.ts, client/src/shell/movement.test.ts, client/src/shell/devHooks.test.ts, client/src/main.worldReveal.test.ts, client/src/render/remoteReplay.fixture.json, ARCHITECTURE.md, docs/DECISIONS.md, docs/remote-timeline.md
after: [wr261204-y6]

- Added 2026-12-16 (operator, in session; movement design ruling M10, §6, §7). The operator raised
  `INTERP_FLAT_BUFFER_MS` from 10 ms to 20 ms "to give the watcher a little more time to receive
  data about the other player's movement before it would have to start rendering them", for the
  watcher and the adaptive-delay renderer both. Measured before it: 290 of the 323 uneven-link
  excess stand-stills of the first night were gaps in the server's dating, not late data, and 33
  were not attributed (`wr261204-y6`, "Why"), so the night records the buffer's effect rather than
  presuming it. y2.8's bounds include it. Every test that pins the 10 ms, or a delay derived from
  it (210 ms), is in `touches:` (inventory of 2026-12-16; re-measure at your base).
- **wr261204-y7.1:** WHEN either renderer computes a remote's render time, THE SYSTEM SHALL use a
  flat buffer of 20 ms, the one constant `INTERP_FLAT_BUFFER_MS` in `client/src/render/config.ts`
  (unit tests: the watcher's target with the default is 20 ms behind its target with `bufferMs` 0;
  the adaptive delay with no jitter is one step plus 20 ms).
- **wr261204-y7.2:** WHEN `ARCHITECTURE.md` "Rendering", `docs/DECISIONS.md` "Remote
  interpolation" and "The watcher", and `docs/remote-timeline.md` "The watcher: built, not in use"
  are read, THE SYSTEM SHALL state the 20 ms buffer (ruling M10) wherever they state the buffer as
  current.
- DoD: y7.1–y7.2 green; `just ci` green, the full e2e run on a private host before the PR. Kill
  criterion: none of its own; `wr261204-z1`'s night measures it inside arm W2.

### wr261204-y8 — the watcher is switched on (the three-arm night favours it, or the operator rules it on)

type: feature · tier: routine · size: S
category: netcode-determinism · severity: MED
touches: client/src/render/config.ts, client/src/render/config.test.ts, client/src/render/renderResolver.test.ts, client/src/shell/devHooks.test.ts, client/src/shell/movement.test.ts, client/src/main.worldReveal.test.ts, client/e2e/remote-walk.spec.ts, client/e2e/tap-to-turn.spec.ts, client/e2e/pvp-accept-mid-walk.spec.ts, ARCHITECTURE.md, docs/DECISIONS.md, docs/remote-timeline.md, docs/net-experiment.md
after: [wr261204-z1]

- Added 2026-12-16 (operator, in session; ruling M10): "If the A/B test shows that the new renderer
  (y2 + the recent changes) is better than the old renderer and better than the original y2 used in
  the first overnight run, then I will want to enable the y2 renderer."
- Amended 2026-12-21 (operator, in session; movement design ruling M11). The night `20261220T032515-c3986e99`
  (4 lanes by the operator's ruling of 2026-12-20; 282 of 282 cells, 28,740 walks, no cell lost, no walk
  flagged; resampling seed the run id, which the night's request did not state) did not favour W2:
  (a) failed only through B1 on the door walk at 60 Hz on local and c100 (W2 43 % and 49 % of walks;
  O 44–57 %, W1 47–48 %); (b) through W2's first pixel against W1 (the paired interval's lower end
  12.4 ms on the even pool and 10.6 ms on the uneven pool at 60 Hz, above 10 ms); (d) through B6, on
  the door walk (62–69 % in every arm) and the press at 60 Hz on the even links (4–5 %; W1 1–5 %,
  O 0–1 %); (c) held in all 40 comparisons. The door walk's two failures are the rig's (`wr261204-z1`
  note n6): its excess subtracts A's own warp stand, which sits at the 50 ms threshold at 60 Hz on the
  short links, and its compressed share counts the five moves before the door, which B never draws,
  as drawn in zero time; with them left out, (a) holds. The largest rig-to-model ratio is 1.32 (press
  recoils on c250), so y8.4 raises nothing. The operator, having weighed the results by "Keep in mind that while optimizing all the metrics is important, the walkbacks, pauses, and locasl response times are slightly more noticable to players than the remote player's response times, and are more likely to be disruptive to a player's experience with the game. The highest priority is the overall player experience.",
  ruled: "I want to switch W2 on. Go ahead and record my decision and the reasoning, including the priorities." The reasoning recorded with the ruling: on walk-backs and pauses W2 is level
  with or better than both other arms on every link (on the uneven pool 0.58–0.64 fewer excess
  stand-stills a walk than O and 0.13–0.16 fewer than W1; no stop recoil or overshoot on the even
  links) and the best of the three at doors; its costs are a remote's start 9.5–13.5 ms later than W1's
  (and 285–300 ms earlier than O's), the measure the ruling ranks lowest, and the second tile of 8–10 %
  of 60 Hz presses drawn in 10 frames, which W1 shares. So y8.1 holds by this ruling, y8.2 does not
  apply, and y8.3 cites the ruling beside the night.
- Amended 2026-12-21 (operator, in session). On the night, from B's frames of every counted walk
  (warm-ups left out; after a switch, the clock from 20 s and `Delta` from 35 s): y2.15 holds in
  every cell of every arm, and after the switch `Delta` is within its bound by 18.5 s at the latest.
  In W2, y2.20 holds on the even links, on 40–120 ms at 30 Hz and after the switch, and is missed on
  the uneven links: the clock is more than a frame behind in 3,555 frames of 46 of 554 walks on
  20–140 ms at 60 Hz (least −30.9 ms), 580 frames of 11 walks on 40–120 ms at 60 Hz (least −21.6 ms)
  and 13 frames of one walk on 20–140 ms at 30 Hz (least −34.1 ms against 33.3 ms), 43 of the 58
  walks door walks; O 56, 6 and 1 walks (and from 20 s after the switch on 20–140 ms at 60 Hz), W1
  38, 5 and 0 (`client/src/net/serverClock.ts` is the same in every arm). The question below
  named the two 60 Hz cells; the 30 Hz walk was found after the answer. Asked: "Before switching the watcher on, y8 must check two more conditions on the night: Delta (y2.15) and the clock (y2.20). Delta is within its limits everywhere. The clock is not: on the uneven links at 60 Hz it fell more than a frame behind in 46 of 554 walks on 20–140 ms (worst 31 ms) and 11 of 554 on 40–120 ms (worst 22 ms), mostly door walks. All three builds miss it about equally (the old renderer 56 and 6 walks), because they share the same clock code; the first night missed the same cell too. The night's W2 results already include this effect. The spec says a clock miss hands the switch-on decision back to you. Should the watcher still be switched on?"
  the operator answered: "Switch it on first, then fix the clock". So y8.1 holds with the y2.20 miss
  accepted, y8.2 does not apply, y8 records the two criteria's figures beside z1.10's verdict in
  `docs/remote-timeline.md`, and the clock's fix is `wr261204-y9.10`.
- Before building: a measured inventory of every client test and e2e spec that does not stub
  `VITE_MR_REMOTE_WATCHER` and so changes renderer with the default (2026-12-16: `config.test.ts`
  pins `'off'` unset; `devHooks.test.ts` asserts "off by default" and relies on it;
  `main.worldReveal.test.ts` stubs only `VITE_MR_REMOTE_PLAYBACK=adaptive`, which the watcher flag
  overrides, so it needs `VITE_MR_REMOTE_WATCHER=off` stubbed; three e2e
  specs skip unless the watcher is on, with messages that the default makes false); a file outside
  `touches:` is a widening by proof.
- **wr261204-y8.1:** WHEN `wr261204-z1`'s recorded verdict (z1.10) favours arm W2, or the operator
  has ruled the watcher on (ruling M11, 2026-12-21), and `wr261204-y6`'s kill criterion did not trip (derived from y6's revert, so the build the night
  measured is the one shipped) and neither y2.15 nor y2.20 missed (or the operator accepted the miss,
  2026-12-21), THE SYSTEM SHALL
  draw remotes with the watcher by default (`REMOTE_WATCHER` defaults to `'on'`), the adaptive-delay
  renderer kept behind the flag until `wr261204-z`.
- **wr261204-y8.2:** WHEN the verdict does not favour W2 and no ruling switches it on, y6's kill
  criterion tripped, or y2.15 or
  y2.20 missed and the operator has not accepted the miss, THE SYSTEM SHALL leave the default off,
  raise a non-blocking `mr-ask-drew` issue with the verdict table, and park with `blocked:` naming
  that issue, so `wr261204-z` (which deletes the adaptive-delay renderer) stays unbuilt until the
  operator answers.
- **wr261204-y8.3:** WHEN y8.1 holds and `ARCHITECTURE.md` "Rendering", `docs/DECISIONS.md` "The
  watcher" and `docs/remote-timeline.md` "The watcher" are read, THE SYSTEM SHALL state that the
  watcher draws remotes by default, citing the night's verdict and the operator's ruling M11 with its
  priorities.
- **wr261204-y8.4:** WHEN y8.1 holds and z1.9 records a rig-to-model ratio over 2× on stand-stills
  or recoils, THE SYSTEM SHALL name it in the PR and raise a non-blocking `mr-ask-drew` issue with
  the ratios, on whose answer `wr261204-z` waits (y2's amendment).
- DoD: y8.1, y8.3 and y8.4 green with `just ci` and the full e2e run with the default on before the PR;
  or y8.2's park. Kill criterion: none of its own; the verdict is z1.10's.

### wr261204-y9 — the watcher draws zone changes on its timeline and is tuned for the player; the overnight runner measures the build it runs on

type: feature · tier: hard · size: L
category: netcode-determinism · severity: MED
touches: client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/render/config.ts, client/src/render/config.test.ts, client/src/render/remoteReplay.fixture.json, client/src/net/store.ts, client/src/net/store.test.ts, client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, client/e2e/remote-door.spec.ts, client/e2e/remote-walk.spec.ts, scripts/net-experiment/**, docs/net-experiment.md, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md, .claude/skills/netcode-smoothness/SKILL.md, justfile
after: [wr261204-y8]

- Added 2026-12-21 (operator, in session; movement design ruling M11): "Then I want you to create and schedule a slice specifically for fixing the doors and other zone changes that can't be fixed by tuning. In addition, the slice should also include tuning the values in order to achieve the best reasonable player experience, and it should handle editing the overnight test by removing the two unnecessary arms (the old renderer and W1) in order to just measure whatever the current renderer happens to be when it is run. You may include the replay-tool work in the slice. The slice may also allow refactors. You may make edits to previous plans accordingly. The slice should be scheduled so that it is the next one the loop will pick up." The queue
  takes the queue's head once `wr261204-y8` merges; it waits for y8, the switch-on, because it tunes
  the renderer players see and its runner drops the old renderer's arm, so y8 is built first.
- Amended 2026-12-21 (supervisor; `decision-defaulted:` monster-realm#1057 and #1056, both
  reversible, neither answered when this was written). The slice merged as monster-realm#1058
  (`feefd978`) as a decision park: one build in the slice's budget held only the zone handling.
  y9.1 and y9.2 are met on unit tests and `client/e2e/remote-door.spec.ts` (local link, 30 of 30 at
  `--repeat-each=10`); their rig bounds on the other links and rates are unmeasured. #1057's default:
  the PR merged before the night (the kill criterion's revert rule stands for the later night), and the
  remainder is split into `wr261204-y10` (y9.4, y9.5), `wr261204-y11` (y9.8, y9.10, and the
  rig bounds of y9.1 and y9.2) and `wr261204-y12` (y9.6, y9.7, with y9.8's comparison re-run on the
  tuned values). #1056's default (y9.3): a departure that reaches a watcher only as a delete (a
  whiteout's return, a reconnect elsewhere or a sign-out, seen from the zone left with no row of the
  zone entered) carries no server stamp, so it is dated by the client's server-time estimate at the
  first frame that misses the row — never the receipt frame and never earlier than the change — and
  no server leave event is published; every other case is dated by the row as y9.3 states. y9.9's
  remaining statements (tuned values, one-build runner) move to y10 and y12. If the operator answers
  either issue otherwise, the latest answer rules and these slices are re-specced.
- Answered 2026-12-21 (operator): #1057 as defaulted. #1056: "Publish a leave event from the server
  when a character leaves a zone other than by a door", built by `wr261204-y13` after `wr261204-y11`;
  until y13 merges, the delete-only rule above is the built one.
- What the night `20261220T032515-c3986e99` showed (`wr261204-z1` notes n6–n8; this slice closes residuals
  `R-wr261204-z1-NOTE50201B`, `R-wr261204-z1-NOTEBEB662` and `R-wr261204-z1-NOTE5772AA`):
  - Zone changes, the one finding a value cannot reach. The server moves a walker's row into the
    door's zone when it accepts the door step, about 150 ms before the step's slot, and every arm
    drops or places a remote on a zone change at once while drawing about a step behind. A watcher
    in the zone left sees the walker vanish 1.1–1.6 tiles before the door in W2 (O 1–3 tiles), on
    every door kind but `after1`, about 220 ms before the walker's own zone swap on the local link;
    a watcher in the zone entered sees it appear at the doorway early and stand 266–367 ms (median
    on the even links; O 350–667 ms) before its next step.
  - Tunable findings: a remote's start 10–13 ms later than W1's, 1–4 ms of it beyond the 10 ms the
    buffer explains (slot dating and `Delta` are equal in both arms, so it is in the drawing); the
    second tile of 8–10 % of 60 Hz presses drawn in 10 frames after an implied step is confirmed
    late (`COMPRESS`); walk-backs on c250 (press 49 %, turn 15 %, door walk 16 % of walks) from the
    one implied step drawn while a key is held when the release arrives late; the catch-up after a
    stall (14–20 % compressed, by design).
  - The door walk's excess stand-stills and compressed share are the rig's faults (note n6).
- Priorities (ruling M11): walk-backs and pauses, and the player's own response ("locasl response
  times": keydown to the walker's own first pixel, which the watcher's values do not touch and which
  must not worsen), matter more to players than a remote's start delay; the overall player
  experience comes first. The ranking for the watcher's values: walk-backs and excess stand-stills,
  then sped-up moves, then a remote's start. Every choice between values, and every trade-off this
  slice makes, is ranked that way and says so in its record.
- Refactors are allowed within `touches:` (the watcher's zone handling, the resolver's remote loop,
  the runner's arm machinery); each move is covered by the existing tests or new ones and listed in
  the PR body as `moved-tests:` rows where a test moves. The slice stays `type: feature`.
- The plan it edits: the runner's three arms (O and W1, the per-arm builds and trees, the
  `db32b1a7` build) and `verdict.mjs`'s three-arm rules and Holm family are removed; the bound checks
  B1–B8 (`docs/net-experiment.md`, "The bound checks") and the model figures stay, as the one
  build's record. `wr261204-z`'s z.4 rerun uses this
  runner.
- Before building: a measured inventory of where a remote whose zone changes is dropped or placed
  (2026-12-21: `renderResolver.ts` skips a character whose `zoneId` is not the drawn zone, lines 336
  and 371; `remoteTimeline.ts` places on a zone change, line 278; the store keeps a lingering zone's
  rows), and of whether the rows of each zone change (a warp, a whiteout's return to the healer, a
  reconnect into another zone; a sign-out only leaves) carry a slot or write stamp the watcher can
  date the change by. A client file outside `touches:` is a widening by proof. A change the server
  must make to date a zone change is a schema and wire change: the slice parks with a non-blocking
  `mr-ask-drew`, the uncontested part built, rather than widen into the server module.
- **wr261204-y9.1:** WHEN a remote drawn in the watcher's zone leaves it by walking onto a warp tile,
  THE SYSTEM SHALL keep drawing it along its known moves to the warp tile after its row has left the
  zone, and stop drawing it on the first frame that draws it there, never while it is drawn 1 px or
  more short of a warp tile its known moves reach (unit tests; the rig's door rows, 8 walks a kind,
  the door walk aside: B's last frame of the walker off the door tile in no walk, on each link and
  frame rate).
- **wr261204-y9.2:** WHEN a remote enters the watcher's zone through a warp, THE SYSTEM SHALL draw it
  first at the render time its warp step ends (the step's slot plus a step), not on receipt, and walk
  its known moves from there (unit tests; the rig's door walk: `arrival_stand_ms`, y9.5, under 50 ms
  in at least 97 walks in 100 on each even link and frame rate, recorded on the others).
- **wr261204-y9.3:** WHEN a remote's zone changes other than by a warp tile it walks onto (a
  whiteout's return to the healer, a reconnect into another zone, a sign-out), THE SYSTEM SHALL stop
  drawing it in the zone it left and start drawing it in the zone it entered at the render time of
  the change, dated by the row, never on receipt (unit tests).
- **wr261204-y9.4:** WHEN the overnight runner plans and runs a night or a dry run, THE SYSTEM SHALL
  run each row once, on the checkout's own build with the renderer it draws with by default, with no
  arm choice, no per-arm build or tree and no `db32b1a7` build, and record each row's figures beside
  its bound (B1–B8 and z.4's) and the model figures (z1.9). Given an earlier night's run directory and
  arm (`--against <run-dir>:<arm>`), it SHALL run that night's walk plans, seeds and link traces
  (read from its manifest), re-score that night's walks from its recorded frames with the current
  measures, pair each measure by seed and trace position, and give per pool and frame rate the paired
  difference, its 95 % interval and a one-sided p-value by the verdict's stratified resampling (tests
  in `scripts/net-experiment`).
- **wr261204-y9.5:** WHEN the door walk is measured, THE SYSTEM SHALL count its excess stand-stills
  and compressed share only over what B can draw (moves from B's first frame of the walker), and give
  B's stand on the arrival tile less A's own stand on that tile in a column of its own
  (`arrival_stand_ms`), left out of the excess (tests on recorded door-walk frames: re-scored, the
  night's W2 door walks give a compressed share under 10 % where the old count gave 62–63 %).
- **wr261204-y9.6:** WHEN a night's recorded walks (B's message log, the walk plans, the key times and
  A's frames) are replayed offline through the watcher at given values, THE SYSTEM SHALL compute each
  walk's measures as the runner computes them from B's frames, and, at the values the night ran,
  reproduce its W2 per-cell means within these tolerances: `excess_stand` ±0.01 a walk,
  `recoils_3px` ±1 per 100 counted events, the share of walks with `overshoot_px` above 0 and
  `compressed_share` ±1 percentage point each, and `first_px_ms` ±one frame interval (a fidelity
  test on a committed
  excerpt of `20261220T032515-c3986e99`; `just net-replay <run-dir> [--set name=value ...]`).
- **wr261204-y9.7:** WHEN the client's values are tuned (`INTERP_FLAT_BUFFER_MS`, `COMPRESS`, the
  continuation's conditions, among them `CONTINUE_TILES` and whether a remote whose `Delta` is high
  continues at all, `DELTA_PERCENTILE`, and y9.1–y9.3's timing), THE SYSTEM SHALL choose them with the
  replay tool on `20261220T032515-c3986e99`'s W2 walks, ranking candidates by ruling M11: fewer walk-backs
  (recoils of 3 px or more, overshoot) and excess stand-stills first, then fewer compressed moves,
  then an earlier remote start; refuse a candidate worse than the night's values on walk-backs or
  excess stand-stills in any pool; and record each candidate's scores and the values chosen in
  `docs/remote-timeline.md`. The server's values (`ALLOW_MS`) are out of scope: a replay of B's log
  cannot redate the server's moves.
- **wr261204-y9.8:** WHEN the slice's build is measured by a night of the one-build runner (an operator
  night requested like `wr261204-y4.6`, by a non-blocking `mr-ask-drew` with the commands and
  expected length; the PR does not merge before it), THE SYSTEM SHALL, paired by seed and trace
  position against `20261220T032515-c3986e99`'s arm W2 (y9.4's `--against`): be worse in no
  comparison of the family `excess_stand` and `recoils_3px` × the even, uneven and c250 pools × 60
  and 30 Hz (worse: Holm-adjusted one-sided p below 0.05, as z1.10's (c)); have each pool's and
  rate's paired first-pixel interval's lower end at most (the chosen `INTERP_FLAT_BUFFER_MS` − 20) +
  5 ms; and hold y9.1's and y9.2's rig bounds. B1–B8 are recorded; a miss of B6 on the press at
  60 Hz is named in the PR (the operator ruled the watcher on with it missed; z.4 reads it so).
- **wr261204-y9.9:** WHEN `ARCHITECTURE.md` "Rendering", `docs/DECISIONS.md` "The watcher",
  `docs/remote-timeline.md`, `docs/net-experiment.md` and the netcode-smoothness skill are read, THE
  SYSTEM SHALL state the watcher's zone-change rules, the tuned values with ruling M11's ranking, and
  the one-build runner as current.
- **wr261204-y9.10:** WHEN the confirmation night (y9.8) runs, THE SYSTEM SHALL hold the clock within
  one frame of the true offset less the link's fixed one-way delay (y2.20's bound) in every frame of
  every counted walk of every cell after 64 samples, the uneven links at 60 Hz and the door walks
  included, and from 20 s after a delay switch; `client/src/net/serverClock.ts` may change to meet it,
  and y2.6's sample rule stands unless the change records why it cannot. Added 2026-12-21 (operator, in
  session): "Switch it on first, then fix the clock"; on `20261220T032515-c3986e99` the clock was more
  than a frame behind in 46 and 11 of 554 W2 walks on the two uneven links at 60 Hz, and in one on
  20–140 ms at 30 Hz (y8's amendment).
- DoD: y9.1–y9.10 green; `just ci` green; the full e2e run on a private host, the new
  `client/e2e/remote-door.spec.ts` (a watcher in each zone of a door crossing) with
  `--repeat-each=10`, before the PR. Kill criterion: y9.8 shows a comparison worse, or y9.1's or
  y9.2's rig bound misses. A worse comparison is attributed by y9.6 replays of each value change
  and of the zone handling on the confirmation night's walks; what it is attributed to is reverted
  and re-measured, and if no replay attributes it, every value returns to the night's. A missed
  y9.1 or y9.2 bound reverts that zone handling to placing on the change. The slice merges what
  holds (the runner, the replay tool, and the zone handling and values that pass) and DEFERs the
  rest with the measured figures.

### wr261204-y10 — the overnight runner measures the one build it runs on, and the door walk counts only what B can draw

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
Residuals: R-wr261204-y9-wr261204-y9.4, R-wr261204-y9-wr261204-y9.5, R-wr261204-z1-NOTE5772AA
touches: scripts/net-experiment/**, docs/net-experiment.md, docs/remote-timeline.md, .claude/skills/netcode-smoothness/SKILL.md, justfile
after: [wr261204-y9]

- Added 2026-12-21 (supervisor; decision monster-realm#1057 defaulted, `wr261204-y9`'s amendment):
  part (B) of y9's remainder. Its criteria are y9.4 and y9.5, unchanged in substance; it changes no
  client code, so the build it measures is master's. The plan y9 edits stands: the runner's three
  arms (O and W1, the per-arm builds and trees, the `db32b1a7` build) and `verdict.mjs`'s three-arm
  rules and Holm family are removed; the bound checks B1–B8 and the model figures stay as the one
  build's record. Refactors of the runner's arm machinery are allowed within `touches:`, listed as
  `moved-tests:` rows where a test moves.
- Before building: a measured inventory of the arm machinery (2026-12-21, from y9's PR: spread over
  about 9 script files and 600 test lines) and of every test that pins three arms; a file outside
  `touches:` is a widening by proof.
- **wr261204-y10.1:** y9.4 as written: one run of each row on the checkout's own build and default
  renderer, no arm choice, each row's figures beside its bound (B1–B8 and z.4's) and the model
  figures (z1.9); `--against <run-dir>:<arm>` replays that night's plans, seeds and traces from its
  manifest, re-scores its recorded walks with the current measures, and gives per pool and frame rate
  the paired difference, its 95 % interval and a one-sided p-value by the verdict's stratified
  resampling (tests in `scripts/net-experiment`).
- **wr261204-y10.2:** y9.5 as written: the door walk's excess stand-stills and compressed share
  counted only from B's first frame of the walker, and `arrival_stand_ms` (B's stand on the arrival
  tile less A's own) in a column of its own, out of the excess (tests on recorded door-walk frames:
  re-scored, the night's W2 door walks give a compressed share under 10 % where the old count gave
  62–63 %).
- **wr261204-y10.3:** WHEN `docs/net-experiment.md` and the netcode-smoothness skill are read, THE
  SYSTEM SHALL state the one-build runner, `--against` and the door walk's counting as current
  (y9.9's runner part).
- DoD: y10.1–y10.3 green; `just ci` green; a dry run of every row on one link before the PR. Kill
  criterion: re-scoring the night's W2 walks with `--against` against themselves gives a non-zero
  paired difference on any measure other than the door walk's two changed counts.

### wr261204-y11 — the clock holds within a frame, and the confirmation night measures the watcher's zone handling

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
Residuals: R-wr261204-y9-wr261204-y9.8, R-wr261204-y9-wr261204-y9.10, R-wr261204-y9-wr261204-y9.3, R-wr261204-z1-NOTE50201B, R-wr261204-z1-NOTEBEB662
touches: client/src/net/serverClock.ts, client/src/net/serverClock.test.ts, client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/net/store.ts, client/src/net/store.test.ts, client/e2e/remote-door.spec.ts, docs/remote-timeline.md, docs/net-experiment.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-y10]

- Added 2026-12-21 (supervisor; decision monster-realm#1057 defaulted, `wr261204-y9`'s amendment):
  part (D) of y9's remainder: the clock's fix (y9.10, the operator's "Switch it on first, then fix
  the clock") and the confirmation night (y9.8) that measures it with y9's zone handling, on
  `wr261204-y10`'s runner. The values are not tuned here (`INTERP_FLAT_BUFFER_MS` stays 20 ms), so
  y9.8's first-pixel bound reads (20 − 20) + 5 ms. y9's kill criterion applies to the zone handling:
  a missed y9.1 or y9.2 rig bound reverts that handling to placing on the change, in this slice.
- **wr261204-y11.1:** y9.10 as written: the clock within one frame of the true offset less the
  link's fixed one-way delay in every frame of every counted walk of every cell after 64 samples,
  the uneven links at 60 Hz and the door walks included, and from 20 s after a delay switch; y2.6's
  sample rule stands unless the change records why it cannot (unit tests on recorded sample streams
  of `20261220T032515-c3986e99`'s missed walks; the night).
- **wr261204-y11.2:** y9.8 as written, on this slice's build: an operator night requested like
  `wr261204-y4.6` (a non-blocking `mr-ask-drew` with the commands and expected length; the PR does
  not merge before it), paired by seed and trace position against `20261220T032515-c3986e99`'s arm W2
  with `--against`: worse in no comparison of `excess_stand` and `recoils_3px` × the even, uneven and
  c250 pools × 60 and 30 Hz (Holm-adjusted one-sided p below 0.05); each pool's and rate's paired
  first-pixel interval's lower end at most 5 ms, the `door-walk` row and every `door:*` row left out
  (operator ruling, monster-realm#1061, 2026-12-21: their first-pixel change is recorded apart and
  attributed to y9.2's arrival dating, never read as a regression nor a kill-criterion revert; the
  rows keep their raw values); y9.1's and y9.2's rig bounds held. B1–B8 recorded;
  a miss of B6 on the press at 60 Hz is named in the PR.
- **wr261204-y11.3:** WHEN `docs/DECISIONS.md` "The watcher" and `docs/remote-timeline.md` are read,
  THE SYSTEM SHALL state y9.3's rule as amended by #1056's default (a delete-only departure dated by
  the client's server-time estimate at the first frame that misses it, never on receipt; no server
  leave event), the clock's fix, and the night's figures beside y9.1's, y9.2's and y9.10's bounds.
- DoD: y11.1–y11.3 green; `just ci` green; the full e2e run on a private host and
  `client/e2e/remote-door.spec.ts` with `--repeat-each=10` before the night is requested. Kill
  criterion: y9's, read for this build (a worse comparison attributed and reverted; a missed y9.1 or
  y9.2 bound reverts that zone handling); a clock change that misses y11.1 on the night is reverted and
  the miss DEFERred with its figures.

### wr261204-y12 — the offline replay tool, and the watcher's values tuned for the player by ruling M11

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
Residuals: R-wr261204-y9-wr261204-y9.6, R-wr261204-y9-wr261204-y9.7, R-wr261204-y9-wr261204-y9.9
touches: client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/render/config.ts, client/src/render/config.test.ts, client/src/render/remoteReplay.fixture.json, scripts/net-experiment/**, docs/net-experiment.md, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md, .claude/skills/netcode-smoothness/SKILL.md, justfile
after: [wr261204-y11]

- Added 2026-12-21 (supervisor; decision monster-realm#1057 defaulted, `wr261204-y9`'s amendment):
  part (C) of y9's remainder, after the confirmation night so the tuning starts from a build whose
  zone handling and clock are measured. y9's priorities (ruling M11) rank every choice: walk-backs
  and excess stand-stills, then sped-up moves, then a remote's start; the player's own response must
  not worsen. The server's values (`ALLOW_MS`) are out of scope.
- **wr261204-y12.1:** y9.6 as written: `just net-replay <run-dir> [--set name=value ...]` replays a
  night's recorded walks offline through the watcher and, at the values the night ran, reproduces its
  W2 per-cell means within y9.6's tolerances (a fidelity test on a committed excerpt of
  `20261220T032515-c3986e99`).
- **wr261204-y12.2:** y9.7 as written: the values chosen with the replay tool on that night's W2
  walks (and `wr261204-y11`'s night's, when it has run), ranked by ruling M11, a candidate worse than
  the night's values on walk-backs or excess stand-stills in any pool refused, each candidate's scores
  and the values chosen recorded in `docs/remote-timeline.md`.
- **wr261204-y12.3:** y9.8's comparison re-run on this slice's build by an operator night (requested
  as `wr261204-y11.2`'s; the PR does not merge before it), paired against `wr261204-y11`'s night with
  `--against`: worse in no comparison of that family; the first-pixel lower end at most
  (the chosen `INTERP_FLAT_BUFFER_MS` − 20) + 5 ms; y9.1's, y9.2's and y9.10's bounds held.
- **wr261204-y12.4:** y9.9's remaining part: `ARCHITECTURE.md` "Rendering", `docs/DECISIONS.md` "The
  watcher", `docs/remote-timeline.md` and the netcode-smoothness skill state the tuned values with
  ruling M11's ranking as current.
- DoD: y12.1–y12.4 green; `just ci` green; the full e2e run on a private host before the night is
  requested. Kill criterion: y9's — a worse comparison is attributed by replays of each value change;
  what it is attributed to is reverted and re-measured, and if no replay attributes it, every value
  returns to `wr261204-y11`'s. The slice merges what holds (the replay tool and the values that pass)
  and DEFERs the rest with the measured figures.

### wr261204-y13 — the server publishes a leave event when a character leaves a zone other than by a door

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
touches: server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, game-core/src/types.rs, game-core/src/lib.rs, client/src/net/store.ts, client/src/net/store.test.ts, client/src/net/wireContract.json, client/src/net/wireContract.ts, client/src/net/wireContract.test.ts, client/src/module_bindings/**, client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/e2e/remote-door.spec.ts, evals/baselines/client-callable-reducers.json, evals/baselines/table-schemas.json, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261204-y11]

- Added 2026-12-21 (supervisor; operator answer monster-realm#1056, 17:06Z, and its ruling at 17:23Z):
  "Publish a leave event from the server when a character leaves a zone other than by a door." Its own
  slice after `wr261204-y11`, not part of it: y11's night has no sign-out, reconnect or whiteout walks,
  so it measures the delete-only departure neither way, and y11's build stays the one its night ran.
  It replaces y9.3's delete-only rule (#1056's default, stated by `wr261204-y11.3`).
- Contract (the default; the build may choose another shape and records why): the leave is a dated
  event in the zone left, on `wr261204-y`'s public `move_event` path (a tail-appended `MoveEventKind`
  variant), carrying the server's time of the change; always-serial (schema and wire contract: the
  wire-contract rules of `docs/DECISIONS.md` decide which protocol numbers rise). The event names no
  more than the zone-left row already shows a watcher in that zone (the privacy eval covers it).
- **wr261204-y13.1:** WHEN a character leaves a zone other than by a warp tile it walks onto (a
  whiteout's return to the healer, a reconnect into another zone, a sign-out), THE SYSTEM SHALL publish
  to the zone it left one leave event dated with the server's time of the change, and none for a
  door's zone change (server unit tests for each case).
- **wr261204-y13.2:** WHEN a watcher in the zone left receives that event, THE CLIENT SHALL stop drawing
  the remote at the render time of the event's date, never on receipt, and WHEN the delete arrives
  without the event (an older server, a lost event), SHALL date it as y9.3's delete-only rule does
  (unit tests on recorded sequences).
- **wr261204-y13.3:** WHEN `docs/DECISIONS.md` "The watcher" and `docs/remote-timeline.md` are read,
  THE SYSTEM SHALL state the leave event as the rule for a departure other than by a door, with the
  delete-only dating as its fallback.
- DoD: y13.1–y13.3 green; `just ci` green, `bindings-drift` clean; the full e2e run on a private host.

Build note (wr261204-y13): scripts/net-experiment/wslog.mjs lists eight move event kinds
(MOVE_EVENT_KINDS) and decodeMoveEvent throws on a tag past them ('a move event kind tag of 8').
wr261204-y13 appends MoveEventKind::Leave (tag 8), published to a zone when a character in it signs
out, is erased or moved, or is relocated out of it (a whiteout's return). A night's message-log
decode therefore fails once any character in B's zone leaves that way while B records (the encounter
rows' walker losing its battle; another page closing). scripts/ is outside this slice's touches and
not grantable to it. Add 'Leave' to wslog.mjs's MOVE_EVENT_KINDS and to wslog.test.mjs's MOVE_KINDS
(its 'names the eight kinds' test becomes nine), and decide whether effects.mjs reads a leave,
before the next night.

Build note (wr261204-y13): Adds to n1: scripts/net-experiment/effects.mjs line 178 also throws on an
event kind other than StopWarp and StopEncounter when a caller hands it one, so a caller that picks
'the walker's newest stop' must not pick a Leave. Both land before the next night that runs on a
build with wr261204-y13.

Build note (wr261204-y13): Adds to n1: scripts/net-experiment/replay.mjs line 185 accepts a walk's
event list only when every kind is Move, Turn or StopReleased, so a recorded walk whose list holds a
Leave is reported as one that cannot be rebuilt ('a Leave event') and is left out of the replay.
That is the safe outcome; whether a walk with another character's leave in the zone should replay is
decided with the decoder change.

Build note (wr261204-y13): The leave event is published for every removal or relocation of a
player's character out of a zone that is not a door: the last-out disconnect (sign-out, and the
first half of a reconnect into another zone), the erase of an account's character rows, an account
move's source character, the tick's relocation into another zone (a whiteout's return), and the load
build's dev_place_character. An NPC's character row deleted by a content sync
(server-module/src/content.rs, the npc removal) publishes none: the watcher dates it by the
delete-only rule. The spec names three cases as examples; the build covers the five player paths and
records the NPC path in docs/DECISIONS.md 'The watcher', Consequences.

Build note (wr261204-y13): just mutate-diff reads mutants.out/missed.txt after each crate's
cargo-mutants run. When a crate's diff holds no mutant ('No mutants to filter'), cargo-mutants
writes no mutants.out, so a missed.txt left by an earlier failed run is read and the recipe exits 1
naming that crate ('1 missed mutant(s) in the game-core diff', listing a server-module mutant). Seen
on wr261204-y13 after a first run missed one server-module mutant; moving mutants.out aside gave
exit 0 on the same commit. The recipe should clear or ignore mutants.out before each crate's run.

### wr261204-y14 — the watcher draws remotes with an 80 ms flat buffer (operator ruling #1068), measured by a night

type: feature · tier: hard · size: S
category: netcode-determinism · severity: MED
Residuals: R-wr261204-y12-wr261204-y12.3
touches: client/src/render/config.ts, client/src/render/config.test.ts, client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/render/renderResolver.ts, client/src/render/renderResolver.test.ts, client/src/render/remoteReplay.fixture.json, docs/remote-timeline.md, docs/DECISIONS.md, ARCHITECTURE.md, .claude/skills/netcode-smoothness/SKILL.md
after: [wr261204-y12, wr261204-y13]

- Added 2026-12-22 (supervisor; operator answer monster-realm#1068, 05:56Z): "80 ms: +58 ms start; a
  smaller gain on the uneven links." The operator chose 80 ms over the replay's first-ranked 100 ms
  (`wr261204-y12` PR #1069, `docs/remote-timeline.md` "The replay and the candidate values"): the
  later start weighs more than the extra walk-backs 100 ms would remove. `compress` stays 0.9 (no
  candidate taken by y12). After `wr261204-y13` because both touch the watcher and the night should
  measure the build that ships the leave event.
- **wr261204-y14.1:** WHEN the game draws a remote with no values passed, THE CLIENT SHALL use a flat
  buffer of 80 ms (`WATCHER_VALUES.bufferMs`, `INTERP_FLAT_BUFFER_MS`) and `compress` 0.9; the watcher
  tests and the recorded-trace fixture that pin 20 ms are re-pinned to 80 ms, no other assertion
  edited (unit tests; `just net-replay` at the night's values reproduces y12's candidate row for 80 ms).
- **wr261204-y14.2:** y12.3 as written, for 80 ms: an operator night on this slice's build, paired
  against `20261221T172813-adf269f2` (`wr261204-y11`'s night) with `--against`: worse in no comparison
  of that family; the first-pixel lower end at most (80 − 20) + 5 ms; y9.1's, y9.2's and y9.10's
  bounds held. The PR does not merge before the night.
- **wr261204-y14.3:** WHEN `docs/DECISIONS.md` "The watcher", `docs/remote-timeline.md`,
  `ARCHITECTURE.md` "Rendering" and the netcode-smoothness skill are read, THE SYSTEM SHALL state 80 ms
  as the value in use, ruling #1068 as its reason, and the night's figures beside y12's replay scores.
- DoD: y14.1–y14.3 green; `just ci` green; the full e2e run on a private host before the night is
  requested. Kill criterion: y9's — a worse comparison on the night returns the buffer to 20 ms, and
  the miss is DEFERred with its figures.
- Operator, 2026-12-23, monster-realm#1078 (night `20261222T203802-f58cec62` met y14.2; it also showed
  longer stands at a turn on the 250 ms and 20 to 140 ms links, which no rule reads): "Keep 80 ms and
  merge." The supervisor's default (`decision-defaulted:#1078=80ms-stays-merge`; PR #1071 merged)
  is confirmed; the turn pauses stay with residual `R-wr261204-y14-NOTE5B61B8`, and no follow-up
  slice returns the buffer to 20 ms or runs a 40 or 60 ms night.

### wr261204-z1a — the night's analysis: the M10 verdict, the model figures, the streamed export and the disk budget

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/verdict.mjs, scripts/net-experiment/verdict.test.mjs, scripts/net-experiment/model.mjs, scripts/net-experiment/model.test.mjs, scripts/net-experiment/disk.mjs, scripts/net-experiment/disk.test.mjs, scripts/net-experiment/export.mjs, scripts/net-experiment/export.test.mjs, scripts/net-experiment/stats.mjs, scripts/net-experiment/stats.test.mjs, scripts/net-experiment/run.mjs, docs/net-experiment.md
after: [wr261204-y5]

- Added 2026-12-16 (operator, in session; the split amendment of 2026-12-16 in `wr261204-z1`). The pure analysis
  of the three-arm night, built and pinned before any runner change: it decides whether the
  watcher is switched on (`wr261204-y8`), so its rules are merged, and its family fixed in z1.2's
  request, before the night runs.
- **wr261204-z1a.1:** WHEN three arms' walk records are given, THE SYSTEM SHALL compute `wr261204-z1.10`'s
  verdict exactly as z1.10 defines it, cells and pairing included, in a pure module pinned by
  z1.10's unit test on synthetic arms (one favoured, one failing each of (a)–(d), one lacking a
  cell), by synthetic cases of a measure not applying in one arm, of a flagged walk, of a cell with
  no pair for a measure and of a cell flagged throughout in one arm, and by a hand-worked Holm
  example. Contract: the module exports `verdict(records, family, cells, { seed })`, independent of
  the runner's row columns, `seed` being the resampling seed z1.2's request states. A record is one
  walk of one arm, `{ arm, cell, pair, cluster, seed, measures }`: `arm` is `O`, `W1` or `W2`; `cell` is `{ row_key, link, rate_hz }`
  (`row_key` the scheduled row: its part and scheduled stall, door, encounter or crowd kind);
  `pair` a string naming the same walk in every arm and unique in its cell and arm (a crowd walk's
  walker included); `cluster` the resampling unit (the walk, shared by a crowd walk's walkers;
  `pair` otherwise); `seed` an integer (0 for a protocol walk, which then pairs on `pair` alone);
  `measures` maps each measure of z1.10's table, exported as `MEASURES`, to `{ applies: boolean,
  value: number or null }`. `row_key` is `press`, `turn`, `switch`, `tap`, `door-walk`, `x2.3`,
  `stall:<held1|rel1|turn1|held25|lostrel>`, `door:<kind>`, `encounter:<kind>` (the scheduled
  kind) or `crowd:<1|3>`. Warm-up and off-plan walks are not records. `cells` is the plan's
  scheduled `{ row_key, link, rate_hz }` cells. The module exports `familyFor(cells)`, every (c)
  and (d) comparison the table gives those cells as `{ rule, measure, comparator, pool, rate_hz }`
  (`comparator` `O` or `W1`, `pool` `even`, `uneven`, `c250`, `local` or one even link), pinned by
  a test on a given cell list; `verdict` throws on a family other than `familyFor(cells)`, a
  duplicate `pair` or a pair whose seeds differ. It returns `{ favoured, rules: { a, b, c, d },
  comparisons, bounds, per_cell, flagged, lacking, unpaired }`: `favoured` and each rule a
  boolean; a comparison `{ rule, measure, comparator, pool, rate_hz, n_pairs, diff }` (`diff` W2
  less the comparator), with `interval: [lo, hi]` in (a) and (b), `p95: { W2, comparator }` in (b),
  and `p_adj` and `worse: boolean` in (c) and (d); `bounds` each bound check `{ rule, measure,
  cell, value, bound, met }`, one per cell, each with the statistic its criterion names (y2.9,
  y2.11, y2.12, y2.16) as the first night read it in `docs/remote-timeline.md`, a table of them
  with their citations written in `docs/net-experiment.md` before the tests; `per_cell` each
  measure's mean per arm and cell over its walks with a value; `flagged` `{ [arm]: { [measure]:
  count } }`; `lacking` `[{ cell, measure (null for a whole cell), arms }]`; `unpaired` `[{ cell,
  measure }]`.
- **wr261204-z1a.2:** WHEN a row is recorded, THE SYSTEM SHALL give `wr261204-z1.9`'s model figure,
  ratio or difference, or "not modelled", each figure carrying its source in the movement
  design's §9, as `modelFigure({ row_key, link, rate_hz, measure })` returning `{ kind:
  'ratio' | 'difference' | 'not_modelled', figure or range: [lo, hi], source }` for every
  `row_key` of z1a.1, read from a table in `docs/net-experiment.md` written before the tests, each
  figure citing its line of §9 or §10 and any combination without one `not_modelled`; where §9 gives a range (as the 30 Hz first pixel, 16–18 ms after the 60 Hz one),
  the range is kept and every comparison with it is given against both ends.
- **wr261204-z1a.3:** WHEN the night writes its records, THE SYSTEM SHALL meet `wr261204-z1.8`: the
  Prometheus export streamed to its files without building one string of the whole hour (pinned
  by a test streaming a sample over the 512 MiB string limit to a counting sink), and the plan refused before its first cell
  when its estimated disk use, host metrics included (per-sample size × the plan's samples,
  pinned by a test), does not fit above the 5 GB free-disk floor.
- DoD: z1a.1–z1a.3 green; `just ci` green. No night. Kill criterion: none of its own.

### wr261204-z1b — the three-arm runner: per-arm builds, interleaved cells, random key phase, B's message log

type: feature · tier: hard · size: L
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/**, client/e2e/netProfiles.ts, docs/net-experiment.md
after: [wr261204-z1a]

- Added 2026-12-16 (operator, in session; the split amendment of 2026-12-16 in `wr261204-z1`). The runner changes
  every row needs, proved on the rows the runner already has.
- **wr261204-z1b.1:** WHEN the plan is built, THE SYSTEM SHALL meet `wr261204-z1.4` (three arms, each
  on its own build's module and client, interleaved cell by cell, rows naming arm and build SHA,
  walks paired by seed and trace position, each cell run once per arm in one pass, at y4's walk
  counts without its cuts: 50 a press cell, 200 a turn cell, 100 a stall cell, 20 a switch cell),
  add the row columns `arm`, `build_sha`, `row_key` and `encounter_kind`, export `toWalkRecords(rows)` that
  maps the night's rows to `wr261204-z1a`'s records (a test on the existing rows pins it; z1c and
  z1d extend it and the schema for their rows), and leave out `wr261204-y4`'s percentile pilot and agreement cells
  (`wr261204-z1.7`).
- **wr261204-z1b.2:** WHEN a row presses or releases a key, THE SYSTEM SHALL meet `wr261204-z1.5`,
  and record a walk whose release started another step with the number of steps it actually took
  (recorded, not imputed, as z1.3 records).
- **wr261204-z1b.3:** WHEN B receives a row update in the drawn zone, THE SYSTEM SHALL meet
  `wr261204-z1.6` (the runner's log of B's page WebSocket, `Delta` before its floor replayed
  offline and checked within one measured frame interval, each excess stand-still attributed).
- **wr261204-z1b.4:** WHEN a walk A's browser drives is recorded, THE SYSTEM SHALL record A's drawn
  time per tile (`wr261204-z1.7`).
- DoD: z1b.1–z1b.4 green, with a dry run of the existing rows in all three arms on one even and
  one uneven link: every row names its arm and build, a paired walk's recorded key phase is the same
  in every arm (the uniform draw pinned by a unit test on the seeded stream), and the `Delta`
  replay is within one frame interval on every walk; `just ci` green.
  Kill criterion: the frozen W1 build cannot be built or driven without a change to its code: park
  with `blocked:` on a non-blocking `mr-ask-drew`; unanswered, the night is not requested.

### wr261204-z1c — the new two-page rows: x2.3, the door and encounter rows, the tap and door walks, the hostile burst

type: feature · tier: hard · size: L
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/**, client/e2e/netProfiles.ts, client/e2e/net-profiles/**, scripts/net-profiles.mjs, scripts/net-profiles.d.mts, scripts/net-profiles.test.mjs, docs/net-experiment.md
after: [wr261204-z1b]

- Added 2026-12-16 (operator, in session; the split amendment of 2026-12-16 in `wr261204-z1`).
- **wr261204-z1c.1:** WHEN the runner is asked for the deletion rows, THE SYSTEM SHALL run
  `wr261204-z1.1`'s rows except y2.16's crowd, the door and encounter rows at the walk counts of
  the split amendment in `wr261204-z1`, and `wr261204-z1.7`'s tap-to-tap walk and held walk
  through a door with a watcher in the destination zone, the door walk on every link and frame
  rate of the walk with a turn, in all three arms.
- **wr261204-z1c.2:** WHEN an encounter row records a battle, THE SYSTEM SHALL label it by the step
  it fired on relative to the walk's stall, read after the walk, in `encounter_kind` (operator:
  "Label afterwards"), and
  record each kind's count, which is uneven; a walk on which no battle fires, or one fires on a
  step that is no kind, is recorded as such and counted, never imputed.
- **wr261204-z1c.3:** WHEN a row needs a burst, THE SYSTEM SHALL drive it with
  a scripted walker built against its arm's own bindings that sends the client's step, release and
  turn messages to the server: the burst sends 8 steps 20 ms apart (v.6), its effect on step 2, 3,
  4, 2, 3, 4, 2, 3 of its eight walks, alike in every arm. The walker starts as `startScriptedWalker({ arm, uri, db, link,
  rate_hz, mode, path })` on the link's lanes, keeping frames at `rate_hz`, and returns `{ stop }`,
  where `stop()` resolves to `{ sends:
  [{ at_ms, kind }], refusals: { [cause]: count } }`, each send timed as it enters the uplink lane;
  `mode` is `burst`, and `wr261204-z1d` adds `honest` and `hostile`.
- DoD: z1c.1–z1c.3 green, with a dry run of each new row on one link in each arm (z1.1's gate);
  `just ci` green. Kill criterion: `wr261204-z1b`'s, for the scripted walker driving W1.

### wr261204-z1d — the crowd: fifteen scripted walkers and a hostile walker, drawn by one browser

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/**, client/e2e/netProfiles.ts, client/e2e/net-profiles/**, scripts/net-profiles.mjs, scripts/net-profiles.d.mts, scripts/net-profiles.test.mjs, docs/net-experiment.md
after: [wr261204-z1c]

- Added 2026-12-16 (operator, in session; the split amendment of 2026-12-16 in `wr261204-z1`).
- **wr261204-z1d.1:** WHEN the crowd row runs, THE SYSTEM SHALL run y2.16's crowd as fifteen scripted
  walkers in z1c.3's `honest` mode, which also takes `keys`, a key trace `[{ at_ms, key, down }]`
  (operator: "Bots are fine"), each sending held steps by its
  arm's own client's rule (operator: "Each arm's own"; W1's is `db32b1a7`'s client's rule, before
  `wr261204-y6`), with 1 and then 3 of them on 40–120 ms uplinks, and a walker in `hostile`
  mode sending at the seq-guard and bucket limits on a 20–400 ms uplink (y2.16; the link profile
  `h20-400`, which this slice adds), and
  B a real browser recording all fifteen, in all three arms. A's drawn time per tile and z1.5's
  frame-phase keying apply to browser walkers only. A crowd walk gives one record per undelayed
  walker (`row_key` naming 1 or 3 jittery walkers, `pair` the walk and walker, `link` local, the
  watcher's), and a scripted walker's excess stand-still is B's stands of 50 ms or more less the
  walker's own gaps of 50 ms or more between its predicted slide end and its next send, read from
  its send log, 0 at least as `excess_50`.
- **wr261204-z1d.2:** WHEN the honest walker is checked, THE SYSTEM SHALL show, on one key trace on
  the local link at 60 Hz and at 30 Hz in each arm, the same number of held-step sends as that
  arm's own browser client's on the same trace, each within the browser's measured p99 frame
  interval at that rate of the browser's, both timed from the trace's first keydown as each send enters the uplink lane, before
  any delay (the browser's sends pass Playwright's socket hop first, well inside a frame); the
  walker's frames start at the trace's first keydown.
- **wr261204-z1d.3:** WHEN the plan is built, THE SYSTEM SHALL give each crowd cell a slot of its
  own (the y4 calibration behind `wr261204-z1`'s kill criterion never ran that load) and count
  those slots in z1.2's expected length.
- DoD: z1d.1–z1d.3 green, with a dry run of one crowd cell in each arm; `just ci` green. Kill
  criterion: `wr261204-z1b`'s, for the scripted walkers driving W1.

### wr261204-z1 — the rig rows the deletion's kill gate needs are built into the overnight runner and measured

type: feature · tier: hard · size: M
category: netcode-determinism · severity: MED
touches: scripts/net-experiment/**, client/e2e/netProfiles.ts, client/e2e/net-profiles/**, scripts/net-profiles.mjs, scripts/net-profiles.d.mts, scripts/net-profiles.test.mjs, docs/net-experiment.md, docs/remote-timeline.md, justfile
after: [wr261204-y5, wr261204-y6, wr261204-y7, wr261204-z1a, wr261204-z1b, wr261204-z1c, wr261204-z1d]

- Added 2026-12-14 from decision issue monster-realm#1028 (option 1, operator: "use your best
  judgement"). `wr261204-z.4` names rows no rig has: x2.3 (a tap-turn followed by a tap),
  x2.9/x2.10/x2.12 (`wr261204-v.6`'s door rows), l.8 and m.6 (`wr261204-v.6`'s encounter rows),
  m.4 (an encounter stop seen on a watcher) and y2.16 (fifteen walkers, 1 and 3 jittery, plus a
  hostile walker). The y4 runner states it runs none of them. This slice adds them to the runner
  (same plan, lanes calibration and data layout as y4) and has them measured once on the shipped
  build, so the deletion's z.4 compares against recorded figures.
- Amended 2026-12-15 (operator, in session; ruling M9): z1 waits for `wr261204-y6`, so its baselines
  are on y6's dating, and its night also runs y6's parent build as a dating-rule arm on the same
  plan, seeds and lanes, for y6's kill criterion.
- Amended 2026-12-16 (operator, in session; ruling M10): the night is a three-arm comparison that
  decides whether the watcher is switched on (`wr261204-y8`), and it gathers what the first night
  lacked. The operator: "I want the test to run for both the old renderer and y2's new renderer so
  we can do an A/B comparison", "During the overnight test, fire the keys at a random point in the
  frame to help settle whether the even-link response misses are real", and of the builder's list
  (record the server's step times on B, the crowd, drop the pilot and agreement cells, fix the
  runner's two known faults, the model figures, `Delta` before its floor, releases at a random
  point of the last step, a tap walk and a door walk): "all the other changes we already discussed,
  approved, and planned". `db32b1a7` (master before y6) and the first night's build `ca510a9d` differ in no movement
  code (`git diff ca510a9d db32b1a7`: a comment in `client/src/render/config.ts`, and server
  changes to access and world binding only), so arm W1 is both master before y6 and the first night's watcher.
- Amended 2026-12-16 (operator, in session, choosing among the builder's options after its plan
  put the work near 4,600 lines and the night near 94 lane-hours): "Split into 5", so
  `wr261204-z1a` (the analysis), `wr261204-z1b` (the three-arm runner), `wr261204-z1c` (the new
  two-page rows) and `wr261204-z1d` (the crowd) build z1.4–z1.10 and z1.1's rows, each merged
  before this slice, which runs the full dry run, requests the night and records it. "Trim to ~10
  hours", then, when the reviewer showed that leaving out the 20–140 ms link would change z1.10's
  rule (c) and leave z.4 no baseline there, "Keep 20–140 ms": z1.1's door rows (x2.9, x2.10,
  x2.12) run 8 walks a kind, and its encounter rows (l.8, m.4, m.6) 8 walks per kind scheduled,
  labelled afterwards so the labelled counts are uneven (z1c.2), each at every link and frame rate
  their criteria name; v.6's hostile burst counts as one kind of the door rows and one of the
  encounter rows, at the same count. z1.7's door walk
  and tap walk are not trimmed: they run the plan's walks per cell, as the walk with a turn does.
  Those rows' figures are weaker, and the door and encounter rows weigh less in (c)'s pooled mean
  per walk, having fewer walks (z1.10's (c) lists v.6's door rows, as M10's "not
  worse on any other row" has them); a row
  whose criterion counts more walks than it has (m.4's 100 encounter stops a link) is recorded at
  the count it has, the shortfall named. "Bots are fine" for the crowd's walkers,
  sending by each arm's own client's rule ("Each arm's own"); encounters are labelled after the
  walk ("Label afterwards").
- Amended 2026-12-17 (operator, in session, answering the builder's questions after `wr261204-z1a`'s
  final review): z1.10's lacking measure counts only the walks the measure applies to ("Keep the
  stricter code": a cell whose applying walks are all flagged lacks, though walks it does not
  apply to have none); a gap in any arm a rule compares fails that rule, the bound checks of (a)
  included ("Follow the spec: fail"); and a measure that applies in a comparator's walks of a cell
  but in none of W2's lacks in W2 ("Fail the rule"), where it was left unpaired with p = 1, save
  `withdraw_start_ms`, whose absence is the good outcome (no withdrawal to time; `withdraw_px`
  still compares the withdrawal: "Exclude withdraw_start_ms").
- Amended 2026-12-20 (operator, in session; asked "Do you want to keep the current 2-lane night
  running, or stop it and restart with `--lanes 4` under a recorded ruling?"): "I stopped it and
  restarted with `--lanes 4`. Go ahead and record the ruling." The night runs at 4 lanes, set by the
  operator, not at the calibration's choice. The calibration of the run it replaces
  (`20261220T025617-c3986e99`, on `c3986e99`, 32 CPUs, removed when it was stopped) chose 2 lanes,
  a night of 38.3 h. Its pooled figures, 60 counted walks a lane, against the two 1-lane runs'
  baseline (0 % of walks with a long frame, first pixel 258 ms median and 265 ms p95, lateness
  1.5 ms at p99), the long-frame tolerance being 1 percentage point and the first pixel's 5 ms:

  | Lanes | Walks with a long frame | First pixel median, p95 | Lateness p99 | Passed |
  |---|---|---|---|---|
  | 2 | 0.83 % | 259.7, 268.2 ms | 1.5 ms | yes |
  | 4 | 1.25 % (3 of 240) | 258.7, 268.5 ms | 1.5 ms | no: the long-frame share |
  | 6 | 12.78 % | 258.3, 268.8 ms | 1.5 ms | no |
  | 8 | 99.58 % | 280.4, 305.4 ms | 2 ms | no |

  At 4 lanes only the long-frame share left the tolerance: three lanes had one walk each with a
  long frame. The machine averaged 11 % CPU busy over the calibration. The kill criterion's "a row
  whose measurement changes with lane count" therefore applies to no figure but the long-frame
  share at 4 lanes; z1.3's record names the ruling, the night's lane count and source
  (`lanesSource: operator (--lanes)` in the manifest), and the calibration figures above beside the
  rows a long frame can move (the stand-stills and the compressed moves). The three arms run
  interleaved in the same lanes, so z1.10's paired comparisons see the same lanes in every arm.
- **wr261204-z1.1:** WHEN the runner is asked for the deletion rows, THE SYSTEM SHALL run x2.3, the
  door rows of x2.9/x2.10/x2.12, the encounter rows of l.8, m.4 and m.6, and y2.16's crowd with a
  hostile walker on every link and frame rate those criteria name (the door and encounter rows as
  the amendment above trims them), writing one `rows.jsonl` line per walk in y4's schema (a dry
  run of each new row on one link is the builder's gate; z1c and z1d build them).
- **wr261204-z1.2:** WHEN the rows are built, THE SYSTEM SHALL request the night by a non-blocking
  `mr-ask-drew` issue with the commands and expected length, as `wr261204-y4.6`, and park until it
  is answered with the run directory.
- **wr261204-z1.3:** WHEN the run directory is given, THE SYSTEM SHALL record each row's figures
  beside its criterion's bound in `docs/remote-timeline.md`, listing lost cells and flagged walks,
  not imputing them; a row that misses its bound in arm W2 (the renderer `wr261204-z` keeps if
  `wr261204-y8` switches the watcher on) is recorded as the baseline z.4 is held to, and named in
  the PR.
  The record gives the door and encounter rows' walk counts and each shortfall, and says the
  door and encounter rows contribute fewer walks to z1.10 (c)'s pooled mean (the split amendment
  above).
- **wr261204-z1.4:** WHEN the night runs, THE SYSTEM SHALL run every row in three arms on the same
  plan, seeds, link traces and lanes, interleaved cell by cell, each arm on its own build's server
  module and client: O, the head build with the watcher off; W1, `db32b1a7` (`wr261204-y6`'s
  parent: y6 merged on it as `e6dd3b47`, monster-realm#1040) with the watcher on; W2, the head build with the watcher on;
  each `rows.jsonl` line naming its arm and build SHA, and walks paired across arms by seed and trace
  position. The night runs as one, however long the plan takes (ruling M10); z1.2's request states
  its expected length.
- **wr261204-z1.5:** WHEN a row presses or releases a key in a browser, THE SYSTEM SHALL fire it at
  a uniformly random phase of the walker's frame from a seeded stream, the same phase for the paired walk in
  every arm, and record that phase on the walk's line;
  a release that ends a held walk falls at a uniformly random point of the walk's last step.
- **wr261204-z1.6:** WHEN B receives a row update in the drawn zone, THE SYSTEM SHALL record every
  update, from a log of B's page WebSocket kept by `scripts/net-experiment` (so the frozen W1
  build needs no hook): its write stamp, when B received it, and for a remote's step the slot
  start the server dated it at (`move_started_at_ms`). `Delta` before its one-frame floor is
  reconstructed offline by replaying `ServerClock` over that log, and checked against the
  recorded floored `Delta` to within one measured frame interval. Each excess stand-still is
  attributed by `wr261204-y6`'s rule ("Why"): a step whose data had arrived before its slot began
  is a gap in the server's dating; any other is late data.
- **wr261204-z1.7:** WHEN the plan is built, THE SYSTEM SHALL add to z1.1's rows a tap-to-tap
  walk on the even links and a held walk through a door with a watcher in the destination zone,
  and record A's drawn time per tile on every walk A's browser drives (fast own slides;
  `wr261204-y6`'s list), and leave out `wr261204-y4`'s percentile
  pilot and agreement cells (the percentile stands at 95, `wr261204-y5`).
- **wr261204-z1.8:** WHEN the night writes its records, THE SYSTEM SHALL export the Prometheus
  sidecar's samples without building one string of the whole hour (the first night's export failed
  at the 512 MiB string limit), and keep the plan's estimated disk use, host metrics included,
  within the 5 GB free-disk check for the plan's length (the first night grew host metrics about
  1.1 GB an hour), each pinned by a test (the export on a sample over the limit; the per-sample
  size times the plan's samples).
- **wr261204-z1.9:** WHEN a row is recorded, THE SYSTEM SHALL set beside arm W2's figure the
  movement design's model figure for that row, link and frame rate, as §9 gives it (at 30 Hz as
  §9 states: the 60 Hz figure but for the first pixel, 16–18 ms later, and case 4's own 30 Hz
  figures), the stand-stills and recoils from the design's own model (§9 "Where the two models
  differ"), not §9's raw stand-still row or the review's recoil figures, and the first pixel with the 20 ms buffer added; and the ratio of rig to model
  on stand-stills and recoils (y2's 2× comparison). Where the model figure is 0 the difference is
  recorded instead of a ratio, and a row the design does not model is marked so.
- **wr261204-z1.10:** WHEN the three arms are recorded, THE SYSTEM SHALL give ruling M10's verdict:
  W2 is favoured if and only if (a)–(d) all hold at both frame rates. Each comparison pairs W2's
  walks with its comparator's by seed and trace position, whatever the third arm holds. A cell is a scheduled row (its
  stall, door or encounter kind as scheduled, never an encounter's label), link and frame rate.
  Every measure is a per-walk value in one of three states: it does not apply by design (no battle
  fired, no straight move, no withdrawal to time), it applies and has a value, or it applies and
  has none because data is missing (B never drew the move), which makes a flagged walk, counted
  per arm and measure in the record. A comparison pairs W2 with its comparator over the walks that
  have a value in both; the bound checks read every W2 walk that has a value. A cell with no pair
  for a measure is named in the record and left out of that measure; it lacks only when, in a
  compared arm, every walk the measure applies to is flagged for it (at least one applying), or
  when it applies in a comparator's walks of the cell and in none of W2's (save
  `withdraw_start_ms`), W2 then lacking it. A
  pooled figure is the mean per
  walk over the pool's paired walks, resampled by paired walk stratified by cell (10,000 seeded
  resamples). The pools are the even links, and the 40–120 ms and 20–140 ms links together, at each
  frame rate; the even links are local, c100 and c150, the uneven u40-120 and u20-140, and c250,
  which §10 leaves without a bound, is a pool of its own in (c) alone, where it gates by M10's "not
  worse on any other row" (M10's (c) lists the 250 ms row). A lacking
  cell (a scheduled cell with no walk outside warm-ups and off-plan walks, or one lacking for a
  measure as above) in an arm a rule compares (O, W1 and W2 in (a)–(c); W1 and W2 in (d)) makes
  that rule, and so the verdict, fail. A comparison with no pair has p = 1 and is not worse; a
  bound with no value is met. In (a) and
  (b), "below" means the paired 95 % interval of the difference lies wholly below zero (for this
  verdict only, in place of §14 item 13's literal reading).
  (a) Excess stand-stills of 50 ms or more per walk, from the walk with a turn, the tap walk and
  the door walk: on the uneven pool, below both O's and W1's; on each even link and frame rate, at
  most 3 walks in 100 with an excess stand-still (y2.9's rate; no comparison with O or W1).
  (b) Keydown to first pixel, the press from rest, mean per walk: below O's on each pool; against
  W1, the interval's lower end at most 10 ms (not shown to be more than 10 ms slower). The p95 is
  recorded beside it.
  (c) On every row outside (d) (the walk with a turn, the presses, the tap walk, the door walk,
  x2.3, the 250 ms row, v.6's door rows and the encounter rows), each measure pooled over those
  rows as above (not
  per row), not worse than O or W1 in: recoils of 3 px or more
  per 100 stops and turns; the compressed share on the uneven pool, read from B's frames; the share
  of walks drawn ending off the walker's own tile, as y2.13 counts them; the share of effect leads
  outside −60 to 150 ms, the hostile bursts' walks included.
  (d) The rows where O scores near zero by design, judged by their bounds and against W1 only: the
  stall rows by y2.11 (the withdrawal's beginning read as the first night read it, at B's last
  frame before the backward run, `docs/remote-timeline.md` "A stalled uplink") and by y2.9's 0.3
  in the 1 s stall row, and not worse than W1 in `withdraw_px` or `withdraw_start_ms`; the
  compressed share on each even link and frame rate within y2.12's rates and not worse than W1's;
  the crowd's undelayed walkers within y2.16 (at most 3 walks in 100 with an excess stand-still, no recoil
  of 3 px or more) and not worse than W1's.
  The rows and measures (the walk with a turn is the turn and switch rows; every measure is worse
  when higher; a rate per walk is the walk's count over its counted events):

  | Measure | Per walk | Applies when | Rows | Rules |
  |---|---|---|---|---|
  | `excess_stand` | `excess_50` (a scripted walker's as z1d.1 defines) | `c_standstill` | turn, switch, tap, door walk; crowd | (a); (d) |
  | `first_px_ms` | keydown to first pixel | `c_first_px` | press | (b) |
  | `recoils_3px` | 100 × recoils of 3 px or more at its stop, turns and interior stop over those counted | `c_stop`, `c_turns` or `c_interior` | the rows of (c); crowd | (c); (d) |
  | `compressed_share` | `compressed_moves` / `straight_moves` | a straight move drawn | press, turn, switch, tap, door walk, x2.3 (no stall-bearing kind): the uneven pool in (c), each even link in (d) | (c), (d) |
  | `off_tile` | 1 when drawn ending off the walker's own tile (y2.13) | always | the rows of (c) | (c) |
  | `lead_outside` | 1 when the effect lead is outside −60 to 150 ms | an effect acted | door walk, door rows, encounter rows | (c) |
  | `withdraw_px` | the longest backward run after the stall (0 when none) | always | stall rows | (d) |
  | `withdraw_start_ms` | the withdrawal's start, as y2.11 reads it | a withdrawal of 3 px or more | stall rows | (d) |

  The rows of (c) are press, turn, switch, tap, door walk, x2.3, the door rows and the encounter
  rows, on every pool. A stall-bearing walk's catch-up after its stall is compressed by design, so
  it is not in `compressed_share`, as M10 judges stalls against W1 only. A burst walk (a scripted
  sender with no A screen) carries `lead_outside` alone, every other measure not applying. y2.9's
  0.3 reads the held1 stall row. The stall and crowd comparisons of (d) are on the `local` pool,
  and the crowd's records are resampled by walk, its walkers a cluster.
  "Not worse" in (c) and (d) is a one-sided bootstrap p-value of the difference (the share of
  resamples at or below zero), Holm-adjusted at a family-wise 5 % over a family fixed in z1.2's
  request (each measure × comparator × pool × frame rate); a difference is worse when its adjusted
  p-value is below 0.05. `Delta` and the clock (y2.15, y2.20) are recorded beside the verdict. The
  computation is pinned by a unit test on synthetic arms (one favoured, one failing each of
  (a)–(d), one lacking a cell). The record gives each pooled comparison with its interval or
  adjusted p-value, the per-cell figures beside them, and the verdict.
- DoD: z1.1–z1.10 green (the full dry run: every row in every arm on one link, before the night
  request), or
  parked on z1.2's night; `just ci` green. Kill criterion: a row whose
  measurement changes with lane count in the y4 calibration runs serially or is not merged as met.

### wr261204-z — the tick drain, the queue and the old sender and renderer are deleted; NPCs publish dated steps

type: feature · tier: hard
category: netcode-determinism · severity: MED
touches: server-module/src/schema.rs, server-module/src/movement.rs, server-module/src/npc.rs, game-core/src/npc/rules.rs, .claude/skills/netcode-smoothness/SKILL.md, .claude/skills/wasm-boundary/SKILL.md, ARCHITECTURE.md, client-wasm/src/lib.rs, client/e2e/movement-input.spec.ts, client/src/main.accel.test.ts, client/src/main.boot.test.ts, client/src/main.chips.test.ts, client/src/main.controls.test.ts, client/src/main.dialogueDismiss.test.ts, client/src/main.dialogueEnded.test.ts, client/src/main.dispatch.test.ts, client/src/main.feedbackCore.test.ts, client/src/main.frameErrorWiring.test.ts, client/src/main.help.test.ts, client/src/main.hintBar.test.ts, client/src/main.input.test.ts, client/src/main.menu.test.ts, client/src/main.notices.test.ts, client/src/main.noticesRt.test.ts, client/src/main.partyFull.test.ts, client/src/main.reconnectStack.test.ts, client/src/main.remap.test.ts, client/src/main.screensWiring.test.ts, client/src/main.shopBalance.test.ts, client/src/main.signInGate.test.ts, client/src/main.social.test.ts, client/src/main.targetKindGate.test.ts, client/src/main.worldAccount.test.ts, client/src/main.worldReveal.test.ts, client/src/main.zoneCue.test.ts, client/src/net/connection.runtime.test.ts, client/src/net/rowConvert.test.ts, client/src/net/rowConvert.ts, client/src/net/store.test.ts, client/src/net/store.ts, client/src/net/wireContract.json, client/src/observability/interpGap.test.ts, client/src/observability/interpGap.ts, client/src/prediction/ackOnRow.property.test.ts, client/src/prediction/movementSim.test.ts, client/src/prediction/predictor.test.ts, client/src/prediction/predictor.ts, client/src/render/config.ts, client/src/render/interpolation.test.ts, client/src/render/interpolation.ts, client/src/render/renderResolver.test.ts, client/src/render/renderResolver.ts, client/src/shared/interpConfig.ts, client/src/shell/config.test.ts, client/src/shell/config.ts, client/src/shell/devHooks.test.ts, client/src/shell/devHooks.ts, client/src/shell/feedback.test.ts, client/src/shell/inputState.test.ts, client/src/shell/interact.test.ts, client/src/shell/movement.slowLink.test.ts, client/src/shell/movement.test.ts, client/src/shell/movement.ts, client/src/shell/screenContext.test.ts, client/src/shell/session.test.ts, client/src/shell/views.test.ts, client/src/ui/interactModel.test.ts, client/src/ui/screens/bagScreen.boot.test.ts, client/src/ui/screens/journalScreen.boot.test.ts, client/src/ui/screens/profileScreen.boot.test.ts, client/src/ui/screens/socialScreen.boot.test.ts, client/src/ui/screens/socialScreen.test.ts, client/src/ui/socialModel.test.ts, client/test-util/mainBootHarness.ts, docs/DECISIONS.md, docs/local-play.md, docs/refactors/idle-tick.md, docs/remote-timeline.md, docs/send-pipeline-depth.md, evals/baselines/client-callable-reducers.json, evals/baselines/table-schemas.json, game-core/src/lib.rs, game-core/src/types.rs, game-core/src/world.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/battle_tests.rs, server-module/src/content.rs, server-module/src/content_tests.rs, server-module/src/economy_tests.rs, server-module/src/guards_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/marshal_tests.rs, server-module/src/monster_mgmt_tests.rs, server-module/src/movement_tests.rs, server-module/src/npc_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_enforcement_tests.rs, server-module/src/privacy_tests.rs, server-module/src/pvp_tests.rs, server-module/src/raising_tests.rs, server-module/src/tactics_tests.rs, server-module/src/trading_session_tests.rs, server-module/src/trading_tests.rs, sim-harness/src/bin/mr_load_driver.rs, sim-harness/src/lib.rs, sim-harness/src/world.rs, client/src/prediction/owedInputs.ts, client/src/prediction/owedInputs.test.ts, client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, client/src/net/wireContract.ts, client/src/net/wireContract.test.ts, client/src/module_bindings/**, evals/battle-schema-snapshot.eval.mjs, scripts/net-experiment/wslog.mjs, scripts/net-experiment/wslog.test.mjs, scripts/net-experiment/ws-frames.fixture.json, scripts/net-experiment/page.mjs, scripts/net-experiment/effects.test.mjs, scripts/net-experiment/replay.mjs, server-module/src/world_binding_tests.rs, client/src/shell/movement.encounterSim.test.ts
after: [wr261204-y2, wr261204-m, wr261204-y5, wr261204-z1, wr261204-y8, wr261204-y9, wr261204-y10, wr261204-y11, wr261204-y12]

- Added 2026-12-05 from decision issue monster-realm#954. Movement design §11, §17 slice 6.
- Decision monster-realm#1028 (2026-12-14, operator: "investigate and use your best judgement"):
  option 1 — the deletion waits. PR monster-realm#1029 merged only what was true without it (z.2's
  dated NPC step, pinned by tests; replay tests toward z.5); z.1, z.3 and z.4 are unbuilt and the deletion
  is NOT built until, in order, `wr261204-y5` (the watcher's rows recorded; since ruling M10 the flag's
  default is decided by `wr261204-y8`, the last of this slice's `after:`, and if y8 raised a
  models-ratio issue, the operator's answer to it)
  and `wr261204-z1` (the rig rows z.4 names that never existed, built and measured) have
  merged. Options 2 (narrow z.4 to the rows that exist) and 3 (delete the server path only) were
  declined: each leaves door, encounter and crowd rows unmeasured with no fallback in the tree, and
  the wire break is not cheap to undo. z.4's rerun on this slice's build is an operator night like
  `wr261204-y4.6` (a non-blocking `mr-ask-drew` with the commands); the PR does not merge before it.
  Measured inventory @ `98bd43f2` (`git grep -l`, generated bindings excluded): `move_queue` or
  `moveQueue` in 95 files, 91 outside `docs/debloat/` (frozen baselines, left
  alone); `MOVE_QUEUE_CAP` also in `sim-harness/src/lib.rs` and `sim-harness/src/world.rs`;
  `set_move` or `clear_queue` also in `docs/local-play.md` and
  `evals/baselines/client-callable-reducers.json`. All are listed in `touches:`. Re-measure at your
  own base and fold drift in as `plan-delta:`. `client/src/render/remoteTimeline.ts` and its test are
  created by `wr261204-y2`.
- Amended 2026-12-21 (operator, in session; ruling M11): waits for `wr261204-y9`. z.4's rerun uses
  y9's one-build runner, its figures recorded beside `20261220T032515-c3986e99`'s arm W2 and y9's
  confirmation night, with the baselines `wr261204-z1.3` records. y2.12 in z.4 is held as y2.12
  states except the press at 60 Hz on the even links, which the operator switched on missing it
  (B6, 4–5 %): there it is held to no more than y9's confirmation night records. z.5's fixture is
  recorded on y9's build, which changes what the watcher draws at a zone change.
- Amended 2026-12-21 (supervisor; decision monster-realm#1057 defaulted): y9's remainder is
  `wr261204-y10`, `-y11` and `-y12`, all in `after:`. "y9's one-build runner" is y10's, "y9's
  confirmation night" is y12's night (y11's where y12 DEFERs its values), and z.5's fixture is recorded
  on y12's build.
- Amended 2026-12-24 (decision monster-realm#1086, operator: "Declare it"): this slice is a
  schema consolidation (ships with a wipe of every database). The column removal goes in this PR; the
  merge-base comparison in `evals/battle-schema-snapshot.eval.mjs` accepts it via a `wr261204-z`
  entry in `DECLARED_CONSOLIDATIONS` and the baseline's `consolidation` marker (as `wr261204-r` did).
  `touches:` gains the eval, the overnight runner's `character` decoder and its readers
  (`scripts/net-experiment/wslog.mjs`, `page.mjs`, `replay.mjs`, `wslog.test.mjs`,
  `effects.test.mjs`, `ws-frames.fixture.json`), so z.4's night runs on the PR's final head, and
  two test files the builder found holding `move_queue`/`moveQueue` (`server-module/src/world_binding_tests.rs`,
  `client/src/shell/movement.encounterSim.test.ts`). Options 2 (the columns stay, unused, until a later
  consolidation) and 3 (a separate consolidation slice) were declined.
- Amended 2026-12-24 (decision monster-realm#1089, operator, of the z.4 night
  `20261224T180135-993d6f14` on PR monster-realm#1088's head `993d6f14`, paired by `--against` with
  the 80 ms night `20261222T203802-f58cec62`): "The overnight test hasn't finished and is still running.
  However, you should use the data that it has gathered so far instead of waiting for it to finish.
  Use your best judgement to extrapolate results and determine next steps. You may make changes to
  the bounds if you determine that it is best." z.4 is read on the night as far as it had walked,
  and its bound is changed as follows. The changes are the builder's judgement under that answer,
  made with the night's figures in view; the reading and every figure are in the game repo's
  `docs/remote-timeline.md`, "The deletion's night".
  (1) **A bound the 80 ms night is over is held to that night.** z.4 is met when no comparison of
  y9.8's family is worse than the 80 ms night (y14.2's rule), and each bound z.4 names is met as its
  criterion states it or, where the 80 ms night is over it too, is no higher than that night's:
  over the bound's row, by pool of links and frame rate, a share or a count has a paired 95 %
  interval that reaches zero or below, and a time either has such an interval or differs by under
  5 ms at the mean (y14.2's allowance on the first pixel; the lane calibration's tolerance). A door
  or encounter kind has eight walks a cell and is read over every cell walked. Reason: y2.8's and
  y2.12's
  figures were set for a 20 ms buffer. Rulings monster-realm#1068 and #1078 shipped 80 ms, whose
  night is over y2.8 in every bounded press cell and misses B6 in eight cells, and z.4 was not
  amended then: as written it stops the deletion for misses the tree has without it.
  (2) **Ruling M11's allowance is replaced by (1).** "y2.12 in z.4 is held as y2.12 states except
  the press at 60 Hz on the even links … held to no more than y9's confirmation night records": the
  80 ms night is itself over the confirmation night's figure there (4 % against 2 % on the local
  link).
  (3) **Where B6 is held to the 80 ms night it is read by row over the even links, not by cell.** A
  press cell is 50 walks of two straight moves, so its 2 % is two moves; five of the eight cells
  the 80 ms night misses are cells the confirmation night met.
  (4) **A row the night had not walked when it was read** is read from the 80 ms night's walks of it
  and from the dry run on the same head (`dry-20261224T122251-993d6f14`), and the record names it as
  not walked. The night stopped at 23:05 UTC with 26 of its 94 cell groups not walked (ten of the
  door rows', the encounter rows' twelve and the crowd's four): the builder committed the record in
  the worktree the night ran from, and the runner ends a run whose checkout moves. The operator did
  not ask for the stop. The night resumes at its first unfinished cell from a checkout at `993d6f14`
  on a quiet machine (`just net-experiment night --run-dir <dir>`), on the operator's word. Resumed
  and ended, it is scored whole by the runner; the scripts kept with the gate files
  (`$MEM/gates/wr261204-z.night/z4-run.sh`, `z4.mjs`, `z4-section.mjs`, `z4-check.mjs`) read that
  record the same way, and a bound they then read as missed is raised to the operator as a
  decision, before or after the merge.
  (5) **x2.2, x2.4 and y.5 are not rows of the one-build runner** that ruling M11 made z.4's rerun
  (the own first pixel of a tap, the send-pipeline probe, the bot's download). The record names
  them as not measured on this build; they are not read as held.
  Unchanged: what each criterion measures, the kill criterion (z.3 or z.4 read as missed: the slice
  does not merge) and the DoD's mechanism count (the PR reads 38 against "36 or fewer", for whoever
  merges).
  **The reading** (game repo commits `07b812bb` and `035b9652` on PR monster-realm#1088; the night at
  23:00 UTC,
  66 of 94 cell groups ended, 8,116 walks counted): no bound z.4 names is read as missed in the
  rows walked. No comparison of the family is worse (least Holm-adjusted p 0.2256). Met as stated:
  y2.9, y2.10, y2.11 on every cell; x2.5, x2.9, x2.10, x2.12, y2.15 on the cells walked. Held to
  the 80 ms night: x2.3, y2.8, y2.12. Not walked (the encounter rows and the crowd): y2.16, l.8,
  m.4, m.6. Not the runner's: x2.2, x2.4, y.5, and y2.13, which z.3's e2e run asserts.
  **The open risk** is m.6's own pause, over 300 ms on three encounter kinds in every night. The
  door kinds walked (2 of 12 cells) pause 9.5 ms and 9.4 ms longer than the 80 ms night's on
  `door:after6` and `door:turn`, 16 pairs each, intervals wholly above zero; no criterion bounds
  the pause there. A like difference on the encounter kinds reads as m.6 missed under (1).
  **Load beside the night:** the lpw-13 build session ran installs, a wasm build, type checks, a
  linter and unit tests from 18:11:56 to 18:19:30 and 18:21:25 to 18:24:40 UTC. 391 walks are
  inside those windows; the record gives every comparison a bound is read on with them left out,
  and no reading changes.
- Merged 2026-12-26 as monster-realm#1088 (`26712751`), on the operator's later answer to
  monster-realm#1089: "Merge." The night is not resumed. z.4 is accepted on the partial reading above
  and is not proven: its gate stays unmet in the ledger, and the encounter rows and the crowd have no
  measurement of this build. `R-wr261204-m-wr261204-m.4` and `R-wr261204-m-wr261204-m.6` therefore
  stay open. The build notes below were written while the slice was built; where one says a part is
  unbuilt, or that `reduced-motion.spec.ts` races, the merged PR settled it.
- Schema: `character.move_queue` and `move_intent.queue` deleted — a declared schema consolidation
  (ships with a wipe of every database; decision #1086); the reducers `set_move` and
  `clear_queue` deleted — always-serial; a wire-contract break (raise `PROTOCOL_VERSION` and the
  oldest served protocol; operator choice #873).
- Contract: the `MOVE_APPLY` constant and the client flags (clock, sender, watcher) are removed with
  the code they kept: the tick drain, `MOVE_QUEUE_CAP`, the ack-paced sender with its slow-link step
  and owed inputs, the divergence re-issue, and the remote ring, jitter average, adaptive delay,
  `walkOf`, `continueWalk` and `slewToward`. An NPC step is written by the tick with
  `move_started_at_ms` as its slot start and `written_at_ms`, `held` false, and is drawn by the same
  watcher as a player. Amend DECISIONS "Bounded client prediction" (its bound is the unsettled cap,
  not a queue cap) and ARCHITECTURE "Movement" and "Rendering".

- **wr261204-z.1:** WHEN the client bindings are generated from the module, THE SYSTEM SHALL expose
  no `set_move` or `clear_queue` reducer and no `move_queue` column on `character`
  (`client/src/net/wireContract.test.ts` against the regenerated contract).

- **wr261204-z.2:** WHEN an NPC wanders, THE SYSTEM SHALL publish each step with `move_started_at_ms`
  at its slot start, `written_at_ms` at the write and `held` false, at one step a second as today
  (native-host tests), AND a watcher SHALL draw it through `remoteTimeline` with no continuation
  (unit test).

- **wr261204-z.3:** WHEN the flags are removed, THE SYSTEM SHALL pass the movement e2e files
  (`movement-input`, `remote-walk`, `slow-link-walk`, `tap-to-turn`, `reduced-motion`,
  `pvp-accept-mid-walk`, `zone-scope`, `zoneSync`) with `--repeat-each=10` and no bound relaxed.

- **wr261204-z.4:** WHEN the A0 rig and the bot rerun the measured rows of `wr261204-x2`,
  `wr261204-y`, `wr261204-y2` and `wr261204-m` on this slice's build, THE SYSTEM SHALL hold every
  bound of x2.2–x2.5, x2.9, x2.10, x2.12, y.5, y2.8–y2.13, y2.15, y2.16, l.8, m.4 and m.6.

- **wr261204-z.5:** WHEN a case recorded on `wr261204-y2`'s build is replayed through the watcher on
  this slice's build, THE SYSTEM SHALL reproduce every drawn position (unit test on a committed
  fixture).
- DoD: z.1–z.5 green; the mechanism list of movement design §11 recounted in the PR body against the
  code (36 or fewer; a count read by whoever merges, not a test); `just ci` green. Kill criterion:
  z.3 or z.4 missed. The slice then does not merge. The true fallback is the tree as `wr261204-m`
  left it, flags in place.

Build note (wr261204-z): The deletion (z.1, z.3, z.4, z.5) was not built: decision issue
monster-realm#1028. z.4 is the kill gate and reads rig rows that were never measured on any build
(y2.8-y2.12, y2.15, y2.16: the overnight run of monster-realm#1026 has not been made and wr261204-y5
is unbuilt) or that have no rig row at all (x2.3; x2.9, x2.10, x2.12: the door rows of wr261204-v.6;
l.8, m.6: its encounter rows; m.4: encounter stops on a watcher; y2.16's hostile walker:
docs/net-experiment.md 'Not run by the runner'). The section needs after: wr261204-y5 and a slice
that builds and runs those rows, or a z.4 narrowed by the operator. The move_queue inventory at
87d3732e is unchanged: 95 files, 91 outside docs/debloat/.

Build note (wr261204-z): z.2 built: an NPC's step was already written with move_started_at_ms =
written_at_ms = the tick's time and held false. One defect on that path is fixed: the wander cadence
counter is now / STEP_MS, so two ticks in one counter value stepped a due NPC twice, 190 ms apart in
the test; game_core::npc::rules::npc_slot_free now gates the step (the latest move's STEP_MS slot
has ended, or the stamp is further ahead than now + MAX_SLOT_LEAD_MS and is ignored as next_slot
ignores it). A counter value skipped by a late tick still costs the NPC that step (at most one step
a second, sometimes none for 2 s): not changed. The watcher half of z.2 is a unit test on
RemoteWatcher/replay; the default build draws NPCs with the old renderer (VITE_MR_REMOTE_WATCHER
off).

Build note (wr261204-z): sim-harness's ServerWorld (sim-harness/src/world.rs) is a headless model of
the queue-and-tick-drain loop this slice deletes from the server; evals/netcode-convergence.eval.mjs
and evals/netcode-determinism.eval.mjs run on it. The slice keeps the model on a private constant
and stops calling it a mirror of the reducer. Rework it onto game_core::apply_move_dated (the accept
path) or retire it with its evals: both evals are gate files a slice cannot self-grant.

Build note (wr261204-z): Decision issue monster-realm#1086 (2026-12-24): the column removal
(character.move_queue, move_intent.queue) needs evals/battle-schema-snapshot.eval.mjs
(DECLARED_CONSOLIDATIONS) and six runner files under scripts/net-experiment/ (wslog.mjs,
wslog.test.mjs, ws-frames.fixture.json, page.mjs, effects.test.mjs, replay.mjs); mr-touches refused
all seven. The section needs them in touches: and the words 'schema consolidation'. Until answered
the slice builds step A: everything but the columns. Inventory at 0dd7ec3c: move_queue|moveQueue in
104 files (100 outside docs/debloat/), eight outside touches: (the six runner files,
server-module/src/world_binding_tests.rs, client/src/shell/movement.encounterSim.test.ts). The
renderer deletion also reaches client/e2e/remote-walk.spec.ts, zone-scope.spec.ts,
tap-to-turn.spec.ts (ring history and INTERP constants), pvp-accept-mid-walk.spec.ts and
remote-door.spec.ts (the watcher skip), client/src/main.ts (owed), client/src/shell/input.test.ts,
client/src/prediction/heldKeys.ts, client/src/i18n-no-html-sink.test.ts and
server-module/src/guards.rs: none is in touches:. __game().clock().watcher stays as the literal 'on'
because scripts/net-experiment/page.mjs:232 reads it; it goes when the runner files are granted.

Build note (wr261204-z): desync-guard (2026-12-24): the client's bound on unanswered movement inputs
is two TypeScript literals, UNSETTLED_STEP_CAP = 2 and UNSETTLED_INPUT_CAP = 3
(client/src/shell/movement.ts, same values on master), paired with game_core::MAX_INPUTS_IN_FLIGHT
by value only: MAX_INPUTS_IN_FLIGHT has no wasm export. A drift costs a refused input the client
repairs, not a desync. Export max_inputs_in_flight() from client-wasm and derive the step cap from
it (a new export needs its parity case and the boot-test pkg mocks).

Build note (wr261204-z): Mechanism recount for the DoD (movement design section 11), at bfb5989e:
the design's 36 are all present and this slice adds none, but the watcher's Entering and Leaving
arms (client/src/render/remoteTimeline.ts:25-33, with the Leave event; wr261204-y9 to -y12) are not
on the design's list. Counted by the design's rule R5 that is 38. The design's section 11 was not
amended when those slices merged. Files this slice could not correct because they are outside
touches and not grantable: .claude/skills/spacetimedb-client/SKILL.md:99 ('the store's interpolation
buffer'), evals/netcode-convergence.eval.mjs:3-4 (names the queue model as the server's),
scripts/net-experiment/measures.mjs:427 (a 'slew' branch), and
specs/monster-realm-v2/build-loop-prompt.md where it names the DECISIONS entry 'Remote
interpolation', now titled 'The server clock: write stamps, Delta and the offset'.

Build note (wr261204-z): e2e race, measured 2026-12-24, present on master:
client/e2e/reduced-motion.spec.ts 'RENDERER ARM mirror image' (line 470) fails with
sawFractionalOwnMotion false. Whole spec, --project=reduced-motion --repeat-each=60: 5 of 60 on
master 3de489a5, 3 of 60 on this slice at bfb5989e; the test alone (-g), --repeat-each=150 on
bfb5989e: 0 of 150. z.3's CHECK had run --project=default only, which ignores this spec
(client/playwright.config.ts:100), so wr261204-y2.13's CHECK of the same form never ran it either;
the CHECK now runs both projects and requires eight files, and its first run was 399 of 400 with
this one failure. Not diagnosed. Builder's reading, unproven: the test steps as soon as the own row
exists (rendererArmReady: identity and ownAuthTile), and drawWorldFrame places the avatar on the
first tile it sees after a reset without a slide (client/src/shell/movement.ts, 'A tile first seen
after a reset starts no slide'), so a step predicted before the first drawn frame never draws a
fractional position. At about 5 to 8 % a run, ten repeats pass about half the time: z.3 cannot be
held green until the spec waits for a drawn frame of the own avatar before it steps. The spec is
outside this slice's touches.

Build note (wr261204-z): red-team (2026-12-24), present on master: AuthoritativeStore's per-entity
feed count (client/src/net/store.ts, #feedCount) gains an entry for every entity id a page has ever
been sent and is never cleared, reset() included. About 100 bytes an id; read from the code, not
measured.

Build note (wr261204-z): red-team (2026-12-24, step B): no test runs the in-page functions of
scripts/net-experiment/page.mjs. Mutants that survive every runner suite: ownAtRest reading
g.ownSync.moveQueue again (a TypeError inside waitForFunction in a real night) and ownAtRest without
its Idle clause (present on master). Only a dry run or a night executes them; the slice's dry run on
its final head is the check it has. A node test can load page.mjs with a stub window.__game and call
ownAtRest, ownAt and the recorders.

Build note (wr261204-z): z.4 was read on a night stopped at 68 of 94 cell groups (decision
monster-realm#1089, harness PR 437): the encounter rows and the crowd have no rows of this build. If
the night is resumed and ends, re-read it with $MEM/gates/wr261204-z.night/z4-run.sh; m.6's own
pause is the open risk (door:after6 and door:turn read 9.5 and 9.4 ms over the 80 ms night's in 16
pairs each).

Build note (wr261204-z): x2.2, x2.4 and y.5 (the own first pixel of a tap, the send-pipeline probe,
the bot's download) are bounds z.4 names that the one-build runner does not walk: no figure of them
exists for a build without the move queue.

### wr261204-lh1 — the local-host login keeps a refused identity and warns; every loopback spelling but three is refused

type: feature · tier: hard · size: S
category: loop-ops · severity: HIGH
touches: scripts/local-host-login.mjs, scripts/local-host-login.d.mts, scripts/local-host-login.test.mjs, client/e2e/global-setup.ts, client/src/e2eGlobalSetup.test.ts, justfile, docs/runbooks/observability-dr.md, docs/runbooks/playtest-ops.md, README.md, docs/DECISIONS.md, docs/local-play-transport-security.md, docs/net-experiment.md
after: [wr261204-z1d]

- Added 2026-12-19 (operator, in session) from the post-merge review of `rb-166` (merged `9c27878d`).
  It waits for `wr261204-z1d` because the overnight runner calls the same helper
  (`scripts/net-experiment/run.mjs:388`) and `docs/net-experiment.md` describes its run directory.
  Measured at `cbde4695`:
  - `localHostLogin` (`scripts/local-host-login.mjs:355-370`) keeps a config whose token the host
    accepts and otherwise calls `storeToken(configPath, await mintToken(origin))`, which renames a new
    config over the old one (`:304-332`). Nothing keeps the refused token and nothing is printed. A
    failed mint leaves the old config in place, by the code alone: `storeToken` renames only after
    reading the new token back (`:324-328`); no test starts from an existing config. The config is keyed by host address (`127.0.0.1_<port>`), and every standalone
    host names itself the issuer "localhost" (`docs/local-play.md:213-215`), so any other host on that
    port (for example a CI step reproduced locally: `.github/workflows/nightly.yml:217` runs
    `spacetime start --in-memory --listen-addr 127.0.0.1:3000`) answers the token check with 401. The
    shared host's identity is then overwritten, and every database it owns refuses that address's
    recipes with "has another owner" for good: `ownerRefusal` (`:385-389`) names a fresh data
    directory as the way out.
  - Callers of `localHostLogin`: the helper's CLI `main` (`:420`, run by the `justfile` recipes and the
    doc snippets), `evals/account-e2e.eval.mjs:3184`, and the overnight runner
    (`scripts/net-experiment/run.mjs:388`, whose config lives in its run directory).
  - `BARE_LOOPBACK` (`:51`) and `isLoopbackServer` (`:67`) accept `http(s)://127.0.0.1`, `localhost`
    and `[::1]` (with any port and path) as loopback and refuse their scheme-less forms; every other
    spelling is "not loopback", so `http://0.0.0.0:3000`, `http://127.0.0.2:3000`,
    `http://[::ffff:127.0.0.1]:3000`, `http://[::]:3000` and `http://localhost.:3000` reach a local
    host with the operator's cloud login. The e2e `globalSetup` (`client/e2e/global-setup.ts:87-93`)
    checks `bareLoopbackAdvice` and `isLoopbackServer` itself, so it would publish to those with the
    operator's login too. A test pins scheme-less `127.0.0.10` and `127.0.0.10:3000/x` as "prints
    nothing, exit 0" (`scripts/local-host-login.test.mjs:1172-1190`).
  - `LOCK_WAIT_MS` equals `LOCK_STALE_MS` (60 s, `:42-43`); the give-up message says "gave up after
    60 s" (`:232`).
  - `docs/runbooks/observability-dr.md:77` runs `spacetime sql -s http://127.0.0.1:3000 <db> …` as the
    operator's own login; a loopback host refuses that token (401 `InvalidSignature`, the incident
    `rb-166` fixed).
  - The one-time cleanup list in `docs/runbooks/playtest-ops.md:55-59` omits `monster-realm-load` (the
    `load-smoke` recipe's database, `justfile:635-641`).
  - `XDG_CONFIG_HOME="$cfg" spacetime …` (`README.md:137`, `docs/runbooks/playtest-ops.md:46`, `:187`,
    `:190`, `:232`, `docs/runbooks/observability-dr.md:175`, `:179`) sets an empty value when the
    helper prints nothing (a server that is not loopback), which blanks an operator's own custom
    `XDG_CONFIG_HOME`; CLI 2.16.1 reads an empty value as unset.
  - `docs/local-play-transport-security.md:78-81` lists `cli.toml` as an asset on the host.
  - Inferred, not measured: `docs/runbooks/spacetimedb-upgrade.md:66` places a dev host's signing keys
    at `~/.config/spacetime/id_ecdsa*`, so a host started with a per-host config directory as its
    `XDG_CONFIG_HOME` may make new keys there.
- **wr261204-lh1.1:** WHEN the host refuses the kept token (401), THE SYSTEM SHALL first copy the refused
  config to `<config>.refused-<YYYYMMDDTHHMMSSZ>` (UTC; created exclusively, mode 0600, in the same 0700
  directory; a name already taken gets a `-<n>` suffix, never an overwrite), keep the config in place
  until the new one is renamed over it (a failed mint leaves both), AND SHALL print on stderr one line
  naming the host, that a new identity was minted, the kept file, and that moving it back over the
  config restores the old identity. A token the host accepts writes no file and prints nothing. This
  holds for every caller of `localHostLogin`, the overnight runner's run-directory config included.
- **wr261204-lh1.2:** WHEN a server's host, read from the raw input lowercased, is any address in
  127.0.0.0/8 other than 127.0.0.1, `0.0.0.0`, `[::]`, `[::ffff:<IPv4 in 127.0.0.0/8>]`, or `localhost.`
  (trailing dot), with or without a scheme, port or path, THE SYSTEM SHALL refuse it before any request,
  naming `http://127.0.0.1:<its port, or 3000 when it has none>` as the spelling to use, through
  `bareLoopbackAdvice`, so the helper's CLI and the e2e `globalSetup` (before any `execSync`) both
  refuse it. `http(s)://127.0.0.1`, `localhost` and `[::1]` stay accepted as now.
- **wr261204-lh1.3:** WHEN a waiter starts as a live holder takes the lock, THE SYSTEM SHALL break the
  lock once it turns stale rather than give up: the wait lasts at least `LOCK_STALE_MS` plus ten poll
  intervals, and the give-up message states the real wait. (A test may scale the times through an
  option the helper takes; the default times are unchanged but for the wait.)
- **wr261204-lh1.4:** WHEN a standalone host 2.16.1 is started with `XDG_CONFIG_HOME=<dir>`, the slice
  SHALL measure where it writes its signing keys and record it; WHEN they land under `<dir>`, the
  DECISIONS amendment (lh1.5) SHALL say a host is never started with a per-host config directory as its
  `XDG_CONFIG_HOME`.
- **wr261204-lh1.5:** THE SYSTEM SHALL state every `spacetime` call against a loopback host in
  `docs/runbooks/observability-dr.md` through the helper; SHALL list `monster-realm-load` in
  `docs/runbooks/playtest-ops.md`'s one-time cleanup; SHALL use, at every `XDG_CONFIG_HOME="$cfg"`
  line listed above, a form that leaves `XDG_CONFIG_HOME` untouched when the helper prints nothing;
  SHALL name the refused copies in `ownerRefusal`'s message, in `docs/runbooks/playtest-ops.md` and in
  `docs/local-play-transport-security.md`'s asset list; SHALL describe the widened refusal where the
  bare-spelling refusal is described (`README.md:126-129`, `docs/runbooks/playtest-ops.md:36-39`, the
  comment at `client/e2e/global-setup.ts:44-49`); SHALL add the refused copy to
  `docs/net-experiment.md`'s run-directory list; AND SHALL amend `docs/DECISIONS.md` "Local runs own
  loopback databases …" in place (its refusal sentence at `:3738-3739`, the kept refused config, and
  lh1.4's finding).
- DoD: lh1.1–lh1.3 by node tests in `scripts/local-host-login.test.mjs` (lh1.1 includes a 401 followed
  by a mint answering 500: both files kept, no new identity) and a vitest case in
  `client/src/e2eGlobalSetup.test.ts` (lh1.2: refused before any exec); lh1.4 by a recorded measurement;
  lh1.5 by reading; `just ci` green.

### wr261204-np1 — np-a.9 repeats a setup only when a late step explains the failed check

type: feature · tier: hard · size: S
category: loop-ops · severity: MED
touches: client/e2e/remote-walk.spec.ts, docs/DECISIONS.md, ARCHITECTURE.md, scripts/e2e-shard-union.mjs
after: []

- Added 2026-12-19 (operator, in session) from the post-merge review of `rb-167` (merged `cbde4695`).
  It amends `rb-167.2`'s "any check of the PRECONDITION block earns a repeat". Evidence files are in the
  harness repository under `memory/projects/gates/rb-167/`. Measured at `cbde4695`:
  - `streamFault` (`client/e2e/remote-walk.spec.ts:750`) turns every `PRECONDITION:`/`INCONCLUSIVE:`
    failure into a repeat (`:894-906`). A fault that fails every setup already fails with `SETUP:`, but
    an intermittent server- or store-side fault (one or two setups of three) with every held step on
    time passes with a `::warning`.
  - Two arrival logs exist: the watcher's frame times (`arrivalsOf(w).log`, already in every check's
    message) and the server-dated `heldStepArrivals(w)` (`:179`), the only one with `≤50` and `?`.
  - Every recorded stream failure had a held step arriving 200 ms or more after its tick
    (`heldStepArrivals` maxima: 252–1494 ms over the 12 failures of `r0-red-2cpu.json`, 240 and 291 ms
    in `r0-red-4cpu.json`, 669 and 219 ms in the two repeated setups of `r3-loaded-80.json`). In all 8
    recorded "a step missed two ticks" failures the late step was on the tile that ended the failing
    gap (r0-red-2cpu.json lines 169, 258, 347, 485, 752, 1402; r3-loaded-80.json 307, 1058). Passing
    runs under load also had late steps (all 8 passing runs of `r0-red-2cpu`, 5 of 18 of
    `r0-red-4cpu`, 6 of the 18 first-setup passes of `r3`), so "any late step" would excuse almost every failure on a loaded
    runner. No run logged `≤50` or `?`.
  - The PRECONDITION checks read the watcher's frame times (`:761-827`); a watcher stall of about
    100 ms or more breaks the consecutive-tick check with every server arrival on time.
  - The 2-CPU load of `rb-167`'s R0 (`r0-red-2cpu.log` header: "load copies: 2; cpus: 30,31", 12 of 20
    failed at the 100 ms release delay) was not re-run at 80 ms.
  - Added 2026-12-26: monster-realm#1108's run 51887668994, attempt 1, failed with `SETUP:` on a diff
    that cannot reach this test. All three setups missed two ticks at tile 4 (gaps 617, 600 and 583 ms),
    and tile 4's `heldStepArrivals` were 216, 221 and 202 ms; attempt 2 passed. np1.1 would repeat each
    of those setups, so this failure stays possible after this slice (R-wr261225-b-NPA9SETUPS).
  - `ARCHITECTURE.md:2570` and the header comment of `scripts/e2e-shard-union.mjs` (`:18-22`) say "one
    `::warning` annotation naming each failed setup"; the script emits one per test
    (`scripts/e2e-shard-union.mjs:189-191`).
- np1.1 is the rule as first built. Since ci-fix-20261226T2204 (monster-realm#1129) the
  consecutive-tick check also reads the tile that starts each gap and needs every named gap
  explained; the game's `docs/DECISIONS.md` states the rule in force.
- **wr261204-np1.1:** WHEN a held walk's stream fails a check that names a gap's ending tile (the
  missed-two-ticks and consecutive-tick checks), THE SYSTEM SHALL repeat the setup only if
  `heldStepArrivals` shows a step at or past `SERVER_STEP_MS`, a `≤50` or a `?` on a tile that check
  names; WHEN it fails a check that names no tile (the two median checks, the Idle-row count and the
  `INCONCLUSIVE:` check), only if such a step is anywhere in the checked span; otherwise it SHALL fail
  the test at once with the check's own message, the `heldStepArrivals` log, and the records of any
  earlier repeated setups. The checks return which check and tiles failed (`streamFault` restructured
  to return them), never parsed from message text.
- **wr261204-np1.2:** WHEN a setup is repeated, THE SYSTEM SHALL put that walk's `heldStepArrivals` log
  in its `setup-repeated` record.
- **wr261204-np1.3:** WHEN np-a.9 runs 20 times at the release delay in force under a 2-CPU load (this
  slice's recipe: two `node -e 'for(;;){}'` busy loops and the Playwright run, each under
  `taskset -c 30,31`, the SpacetimeDB host unpinned; `rb-167`'s R0 recorded only "load copies: 2; cpus:
  30,31" in its log header, so the comparison with its 12 of 20 failures is approximate), THE SYSTEM SHALL record the repeated setups, the
  `SETUP:` failures and the immediate failures (a stream check failed with no late step on its tiles).
  Kill criterion: any immediate failure in those 20 runs; the slice then does not merge, and the record
  says which check and tiles. A change to `MAX_SETUPS` or the delay is not part of this slice.
- **wr261204-np1.4:** THE SYSTEM SHALL amend `docs/DECISIONS.md` "The e2e job lists the tests that
  passed only on a rerun …" in place with np1.1's rule, its rule for the checks that name no tile, and its limit (under load a
  late step on the named tiles still excuses a check), AND SHALL say "one `::warning` per test, naming each failed setup"
  in `ARCHITECTURE.md:2570` and in the union script's header comment.
- DoD: np1.1–np1.4 green, with two forced faults recorded: (a) on-time steps and a broken stream (the
  `1.5 * stepMs` gap bound temporarily raised to `2.1 * stepMs`, so the median and consecutive-tick
  checks fail with every step on time) fails at once
  with no repeat; (b) the first setup's release delay temporarily 300 ms (as `rb-167`'s R6) still
  repeats once and passes; `just ci` green.
