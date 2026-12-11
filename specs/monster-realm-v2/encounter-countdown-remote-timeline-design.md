# Encounter countdown, lock allowance and the remote timeline — design record

Status: DECIDED by the operator (Drew), 2026-12-04, in an interactive design session opened by
decision issue mdrewt/monster-realm#940 (answered: "Open the design slice. If we make wild battles
partially deterministic (only looking random), could client-side predictions also predict when a
wild battle would stop a character from moving?"). Code base: monster-realm `master` @ `cad99234`
(every `path:line` below is at that SHA; a builder re-measures at its own base, per
`standards/spec-driven.md`'s measured-inventory rule, and folds drift in as `plan-delta:`).
Slices: `M-weekly-review-2026-12-04.spec.md`, `wr261204-f` (design + measurement) and
`wr261204-g` … `wr261204-q` (build). This file is the design those slices cite; it is deleted with
the milestone spec once each decision lives in the project's `docs/DECISIONS.md`.

Provenance of the reasoning (all three are advisory inputs the operator ruled on, not authority):
- Edge-case debate (8 agents: 4 lens finders, 3 advocates, 1 judge; 93 edge cases):
  `memory/projects/monster-realm-wr261204-f-debate-2026-12-04.json` (harness, local).
- Latency/jitter review (7 agents: 3 reviewers + 1 open proposer, red team, judge, planner):
  `memory/projects/monster-realm-wr261204-f-latency-review-2026-12-04.json` (harness, local).
- A fresh independent review of the combined plan, whose blocking and should-fix findings are
  folded in below (§3 lock allowance, §2.6 relatch rule, §2.8 hint shape, §2.2 bands in the cost,
  §7 content version, §2.1 whole table public, §4 cap ≥ M, §2.7 per-zone maximum, §2.9 one fold).

## 0. Intent and principles

1. A held walk on any link must not slide back or stall at a stop the server makes: the client
   predicts every stop the server will make (wild encounter, battle lock) on the tile it happens.
2. Two players side by side, on their own computers, see as little lag and jitter between their
   screens as possible: a remote is drawn at, or minimally behind, the server's present.
3. General, systematic rules with the fewest special cases and bug surfaces. A rule implemented
   twice drifts (DECISIONS "game-core is the rule layer" spirit): every rule a client predicts is
   one game-core function the server also runs.
4. Small-value information leaks to clients are acceptable when the exploit value is small
   (operator). The server stays authoritative for every outcome.

## 1. Operator rulings (verbatim intent, with the source)

| # | Ruling | Source |
|---|---|---|
| R1 | Wild encounters become a server-authoritative countdown that counts down ONLY on tiles where a wild encounter can happen; design for many encounter tile kinds (grass, water, cave …), not grass alone. | session |
| R2 | The countdown is hidden while it is larger than the in-flight horizon; clients read it for prediction. | session |
| R3 | The countdown is PUBLIC (other players may read it). The earlier spec's "anything another player could read is rejected" (old `wr261204-f.2`) was the loop's transcription, not the operator's, and is withdrawn. | session |
| R4 | Rejected: the server deferring the battle to the walker's next step (too many edge cases); hiding the slide-back under the battle transition (observers would still see it). | session |
| R5 | Refusal handling: follow the debate team's best recommendation (L-prime, §2). | session |
| R6 | The owed encounter: keep counting while the player cannot battle, fire after the grace. | judge Q1 |
| R7 | Keep zone 0's deliberate "goes quiet at lead level 9+" as a can-battle condition. | judge Q2 |
| R8 | Per-(zone, tile kind) rates are public content; species, weights and level bands may be public too, as long as a client cannot predict exactly what it meets next. | judge Q3 |
| R9 | Accept the remaining small leaks (§9). | judge Q4 |
| R10 | Inputs in flight: the designer's best judgement (§4). | judge Q5 |
| R11 | Give up as much of the remote display delay as is reasonable; absorb jitter by other means (§5). | judge Q6 |
| R12 | A PvP or practice battle accepted while the challenged player walks: the walker reaches the appropriate tile before the battle commences; generalize to similar cases. Mechanism refined to the lock allowance (§3), which delivers this without a pending state. | judge Q7 + review B1 |
| R13 | Enforce that client and server content/protocol match, if reasonable; formal interface versioning in the spirit of OpenAPI/AsyncAPI, so a client update that does not touch the interface keeps working (§7). | judge Q8 |
| R14 | Steering the final step onto a preferred tile kind or zone is acceptable. | judge Q9 |
| R15 | Repels do not exist yet. Future: a PLAYER's (sprite's) status effect is public within the zone so observers predict with it and can render it (e.g. "stink" particles) (§8). | judge Q10 |
| R16 | Add a whiteout / return-to-healer after a lost battle (§6). | judge Q11 |
| R17 | Remote-rendering latency is fork (c); accept the review team's best recommendations of which techniques are worth implementing (§5). | session |
| R18 | Q1 draw remotes up to one step ahead of the server — yes; Q2 amend "movement intent is private" for a public intent event — yes, gated on the measured bandwidth; Q3 confirmed reads off — only if measured to help. "Use your best judgement." | session |

## 2. Fork (b): the encounter countdown ("L-prime", as refined)

### 2.1 Content: public encounter tables with tile kinds
- The encounter table becomes public content compiled into game-core and shipped in the client
  wasm (R8). Today the server seeds it into the PRIVATE `EncounterRow`
  (`server-module/src/schema.rs:268-277`, documented "must NEVER reach any client") and DECISIONS
  "Table privacy: private tables plus owner-scoped views" (`docs/DECISIONS.md:216`) says it has no
  client read path; `evals/client-surface-privacy.eval.mjs:62` pins `encounter_rate` to no
  subscribable binding (`allowedIn: []`). The row STAYS a private table (no client needs it through
  a subscription — the client has the same content compiled in); what changes is the policy: the
  comment, the DECISIONS entry and the pin's annotation say the encounter content is public through
  wasm and the row is private only because nothing subscribes it. The row's shape changes with the
  per-kind rates below, so the slice that makes that change is a schema slice. Species and level stay unpredictable: they are rolled
  at trigger time from the server's `ctx.random()` (`movement.rs:772-779`), so a client knows the
  odds, never the outcome.
- Today one per-mille rate per zone (`game-core/src/taming/types.rs:21-26`, `encounter_rate: u16`,
  "[0, 1000]"; zone 0 = 200, zone 1 = 150 in `game-core/content/encounters/000-core.ron`) and one
  encounter tile class, tall grass (`game-core/src/world.rs:162` `is_grass`, `:194`
  `stepped_onto_grass`). New shape: a map tile has an `EncounterKind` (`None`, `Grass`, later
  `Water`, `Cave`, …) and a zone's table has a rate per kind. Validation (content load, and
  `sync_content` refusing invalid content): each rate in `0..=999` per mille (1000 would make the
  cost infinite, §2.2); a kind with rate > 0 needs a non-empty entry list.
- Adding a tile kind is content plus one enum variant; no new code path.
- Zone 0's table is marked FROZEN (`game-core/content/encounters/000-core.ron:20`;
  `client/e2e/recruit.spec.ts` derives its walk budgets from rate 200): it keeps Grass = 200 and
  its entries unchanged; only the rate's shape changes.

### 2.2 The cost function (game-core, pure — the one rule both sides run)
`encounter_step_cost(content, zone, from, to, warped, mover, lead_level, cost_state) -> u32`,
returning 0 unless ALL hold:
1. the mover is a player (an NPC never pays; `movement.rs:732`);
2. it moved (`from != to`) and the step did not resolve as a warp (a warp step is not an encounter
   step, `movement.rs:712`);
3. the destination's `EncounterKind` has a rate `r > 0` in this zone's table;
4. some entry of this zone's table has a level band containing `lead_level` (`player.lead_level`,
   public, `schema.rs:69`; `0` = no party → no band → cost 0). This is R7: zone 0's bands are
   3..8, so a lead of 9+ pays nothing there, exactly today's silent `None` from `roll_encounter`
   (`game-core/src/taming/rules.rs:105-109`), with no refusal and no owed encounter carried into
   the next zone.
Otherwise the cost is `C(r) = round(-ln(1 - r/1000) × 2^16)` (fixed point; precomputed per
(zone, kind) at content load). `cost_state` is the player-status input of §8 (empty today) — the
signature carries it from the start so a modifier never changes the fold's shape.

### 2.3 The budget (server-private)
- New private table `encounter_budget { identity (PK), budget: u32, grace: u8, armed: bool,
  seen_entity_id: u64, seen_zone: u32, seen_lead_level: u8 }` (plus a cost-status revision when
  §8 lands),
  durable across disconnect like `last_position` (`schema.rs:113`). Registered wherever
  identity-keyed rows are (the data-lifecycle entry, the rekey on guest claim, character moves,
  the erase cascade); excluded from `account_has_game_data` and from export (it is game state,
  not data about the person).
- A budget is drawn as `round(-ln(u) × 2^16)` with `u` from `ctx.random()` in `(0, 1]`, saturating
  to `u32`: exponential in cost units, so for a single rate the number of encounter steps until a
  fire is exactly geometric with `p = r/1000` up to fixed-point rounding — the same long-run rate
  as today's independent per-step roll. Drawn lazily on a player's first costed step and redrawn
  after each fire. Nothing about a draw is derivable from public data, so no per-player derived
  seed or salt is needed.
- A new row starts `armed = false`, `grace = M + 1`, and `seen_*` equal to the character's current
  values, so a fresh budget can never fire before a hint could have been shown.
- Invariant: only the movement tick writes this table: its drained-step arm (warp steps included)
  and the fire redraw. Joins, spawn fallback, dev placement, battle ends, heals and whiteouts never
  touch it; changes they cause are DETECTED by the tick (§2.6).

### 2.4 Arming: one server-side preflight
- Split `start_wild_tactical` (`server-module/src/tactics.rs:1776`) into
  `wild_preflight(ctx, player) -> Result<Prepared, Refusal>` and the writer. The preflight holds
  every refusal that today sits before the encounter is generated: deletion gate, lead party, party
  size and duplicate checks, already in battle, character, owned monsters, trade lock, conscious
  count. Bands and table emptiness are NOT here any more (they are cost 0, §2.2).
- `Refusal` carries a class. A routine refusal (fainted party, trade lock, deletion gate, in
  battle) never touches `WILD_START_ERR_LIMITER`; only writer faults log. (Fixes today's bug,
  §10.1.)
- Armed ≡ the preflight returns Ok. Stored in `encounter_budget.armed` so a flip is detectable.

### 2.5 Owed budget and the grace latch (R6)
Per drained step of a player (warp steps included), in the tick, after the step resolves:
1. `cost = encounter_step_cost(...)` (0 for a warp step); `budget = budget.saturating_sub(cost)` —
   ALWAYS, armed or not (the encounter is owed, never re-rolled, so toggling a disarm reason cannot
   dodge it).
2. `grace = grace.saturating_sub(1)` for every drained input (costed or not).
3. Relatch (§2.6) and arming, in this one place: if the post-step `entity_id`, zone or
   `lead_level` differs from `seen_*`, set `grace = M + 1` and update `seen_*`; when
   `budget <= REVEAL(zone)` (§2.7), run the preflight and store its result in `armed`, and if it
   flips disarmed → armed, set `grace = M + 1`. Outside the band `armed` is not refreshed; a stale
   stored value can only cause one unneeded grace on entering the band (a delay, never an
   unpredicted fire), and entering the band from above needs no grace of its own because one step
   costs at most `MAX_COST(zone)`.
4. Fire iff `cost > 0 && budget == 0 && grace == 0 && armed`: draw the seeds as today
   (`movement.rs:772-779`), run the writer, redraw the budget. A writer fault still redraws and
   logs.
Why M+1: the client never has more than M inputs undrained past the last row it has seen (§4),
so after a relatch at most M inputs can drain that it sent without seeing the new state; the +1
is margin.

### 2.6 Relatch rule (one rule for every non-step change)
Any change to a cost input that does not come from the step itself sets `grace = M + 1`:
zone entry (warp, whiteout relocation, join/spawn), a change of `lead_level` (level-up, party
reorder, deposit), a change of the player's cost status (§8), and the disarmed→armed flip.
Detection is one comparison in the tick, at §2.5 step 3 of every drained step: the post-step
`entity_id`, zone and `lead_level` (and later the status revision) against `seen_entity_id` /
`seen_zone` / `seen_lead_level`; any difference relatches and updates them. `Character.entity_id`
is `auto_inc` (`schema.rs:33-35`), so a rejoin — even into the same zone with the same lead, where
the join-written row carries no hint — relatches on the first drained step after it. A warp step
relatches on itself. A change made while standing is picked up on the next drained step, before
its fire check. A relatch can
only DELAY a fire, so the worst case on the client is a predicted stop the server does not make
(a stall of about one round trip), never a fire the client did not predict.
Effect durations count steps, never wall time, so they change only through steps.

### 2.7 Reveal threshold
`REVEAL(zone) = (M + 1) × MAX_COST(zone)`, where `MAX_COST(zone)` is the largest `C(r)` over that
zone's encounter kinds (a per-zone maximum, not global — one high-rate kind elsewhere must not
widen the reveal everywhere). Safe across zones because a zone entry relatches (§2.6).
While `budget > REVEAL(zone)`, at least M+1 more costed steps are needed before a fire, and the
client never sends more than M blind, so hiding it cannot cause an unpredicted fire.

### 2.8 The public hint
- One new column on the public `character` row:
  `encounter_hint: Option<EncounterHint { left: u32, grace: u8 }>`, `Some` iff the character is a
  player, armed, and `budget <= REVEAL(zone)`; written in the tick's single character write, on
  change only. Always `None` for NPCs.
- Disarmed looks the same as hidden (`None`), so observers never see "hit zero, walked on".
- Shape is settled once: under the wire contract an appended `character` column breaks older
  clients (DECISIONS "The module publishes its protocol numbers…", operator choice #873: nothing
  is deployed, so the break costs nothing now). Locks need no hint (§3); later player status
  effects get their own public home (§8), so this column stays encounter-specific.

### 2.9 The fold: one game-core function for the owner and for observers
- `predicted_stop(row_pos, row_zone, hint, pending_inputs, content, lead_level, cost_state, M)`
  in game-core, exported through client-wasm, replays the pending inputs through
  `game_core::apply_move` from the authoritative tile, applying warps, subtracting each step's
  cost from `hint.left`, decrementing `hint.grace` per input and relatching exactly as §2.5
  step 3 does (a warp or a zone change in the replay sets grace to M + 1), and returns the tile (and input
  index) where a fire would happen, or none.
- Owner: pending inputs = the row's `move_queue` (accepted, undrained) + unacknowledged sends +
  the predictor's local queue. Note `acked_seq` means ACCEPTED, not drained
  (`movement.rs:356-363` `publish_intent`).
- Observer (§5, A4): pending inputs = the remote's public queue plus the accepted inputs the
  intent event announced.
- Never a running counter: always re-folded from the newest authoritative row.

### 2.10 Client send rule
`sendIntent` (`client/src/shell/movement.ts`) is the single choke point. It refuses an input when
(a) M inputs are already undrained past the last row seen (presses, `Jump` and the re-issue path
included), or (b) the input would move the avatar past the predicted stop tile; a turn in place is
allowed. The stop step itself is sent. The client resumes when a row arrives whose fold no longer
predicts a stop; it never asks why no battle came. Moving inputs wait until the first own row seeds
the predictor.

### 2.11 Order of work inside the tick (one character write)
Per player character per tick: read intent → apply a pending whiteout relocation if any (§6; it
must come BEFORE the empty-queue branch, `movement.rs:642`, because a whited-out player usually
stands still) → if the queue is empty, publish standing → drain one input through `apply_move` →
warp check (relocate, clear queue) → §2.5 steps 1–4 (a battle start sets `lock_allowance` on the
tick's own `intent` copy, §3) → compute the hint → ONE `character` write (position, queue, ack,
hint) → write `move_intent` from the tick's own copy (never re-reading a stale one over it). Deciding the encounter before the single write is safe:
the only `character` field the start reads is `zone_id` (`tactics.rs:1796-1806`), which a non-warp
step never changes.

## 3. Locks: the lock allowance (R12)

Today a battle start empties each battler's private queue (`movement::drop_queued_moves`,
`movement.rs:484`; called at `tactics.rs:2000` wild and `:2218` PvP/practice), the intake refuses
mid-battle input (`movement.rs:388-395`, `set_move` at `:443-449`), the drain skips battle-locked
characters (`movement.rs:646-670`), and a warp is skipped for a battler (`movement.rs:680-713`).
An input still on the network when a battle starts is therefore refused and the walker's client,
which already drew it, slides back; observers see the same.

The allowance replaces all four with one bounded rule, shared by every battle start (wild, PvP,
practice — `accept_challenge`, `server-module/src/pvp.rs:662`):
- At a battle start, for each battler: keep the queue, and set
  `move_intent.lock_allowance = M.saturating_sub(queue.len())` (private column). A start inside
  the tick (wild) sets it on the tick's own `intent` copy, which the tick then writes; a start in
  a reducer (`accept_challenge`) writes the row. The value is overwritten at every start, so a
  leftover from an earlier battle is never used.
- While the player is in an ongoing battle, `enqueue_move` and `set_move` accept an input only
  while `lock_allowance > 0`, decrementing it; otherwise the unchanged refusal "cannot move during
  an ongoing battle". `clear_queue` stays allowed (it only removes).
- The tick drains a battler's queue normally — warps included. Battles read the battler's zone
  only at a wild start (`tactics.rs:1796-1806`); `accept_challenge` checks neither zone nor range
  (`pvp.rs:662-760`); so finishing at most M pre-battle steps, a door included, cannot affect a
  running battle. The old battle warp guard (M11b's "C1 security finding", commit `2edd1c23`,
  recorded without further rationale) guarded unbounded mid-battle movement, which the bounded
  allowance still rules out. Only its battle half goes: `skip_warp`'s `unwrap_or(true)`
  (`movement.rs:692`) is also the rule that an NPC stays in its home zone, and stays.
- Bound: undrained (queued + in network) ≤ M at any instant by the client's own gate (§2.10, §4),
  so the in-network inputs at a start are ≤ M − queue length; nothing beyond is admitted, and a
  hostile client gains at most M tiles, all before its battle could matter.
- A wild encounter cannot fire during the allowance (the preflight refuses "in battle"); the
  budget still decrements (owed, §2.5).
- Result: the walker reaches the tile its inputs aim at, on every screen, and the battle opens
  over it. No pending-challenge state, no cancel rule. Self-initiated gates need nothing: the
  deletion request is sent after the inputs before it on the same connection, and reducer calls
  on one connection run in order.
- Also amended: ARCHITECTURE "Movement" (`ARCHITECTURE.md:356`, "A battle start empties each
  battler's private queue").

## 4. Fork (a): inputs in flight (R10)

- `MAX_INPUTS_IN_FLIGHT` (M) becomes ONE game-core constant, exported to the client, with a
  compile-time assertion `MOVE_QUEUE_CAP >= MAX_INPUTS_IN_FLIGHT` (`game-core/src/world.rs:16`,
  cap 2 today): with M above the cap, "queue full" refusals return (`movement.rs:397`) and with
  them the Face-resolved-as-Step flip.
- Default M = 2 (today's shipped pipeline, wr261204-d). M = 3 with cap 3 ships only if
  `wr261204-f`'s scratch measurement shows the 150 ms-each-way walk-start pause gone (today 68 of
  200 presses; measured per 200 presses throughout) and the refused mid-walk second direction gone, with NO rise in own-avatar
  teleports (local 0/450 at 60 Hz, 3/450 at 30 Hz) or refused mid-walk turns. A larger M also
  widens the reveal and lengthens the grace (§2.5, §2.7), so it has to earn its place.

## 5. Fork (c): the remote timeline (R11, R17, R18)

Superseded 2026-12-05 by `movement-design.md` (this directory; its open items were decided by the
operator on 2026-12-05, rulings on decision issue monster-realm#954; PR claude-harness#336 is under
review). A0, A1 and A5 stand as built. A2 is amended:
the clock samples write stamps only. A3 and A4 are replaced by that record's change events and its
one-tile continuation. The text below is kept as the reasoning the rulings R11, R17 and R18 were
given on; where it and `movement-design.md` differ, that record is the design.

Measured premise (from the code): on a local link one step is in flight, so the tick-published
`move_queue` is empty at every tick of a held walk; neighbours never learn a step before the
server runs it, and A's own avatar runs about one step ahead of the server. B therefore lags A by
about one tile (~200 ms) in a held walk, plus up to one tick (0–200 ms) from rest, plus today's
adaptive display delay of 0.5–2.5 steps (`client/src/render/interpolation.ts`,
`render/config.ts`, `shared/interpConfig.ts`). `enqueue_move` writes only the private
`move_intent` (`movement.rs:384-405`); the public `character` row is written by the 200 ms zone
tick (`STEP_MS`).

Accepted (the review's best recommendations, improved):
- **A0 — measurement first (in `wr261204-f`).** Two Chromium contexts on one machine (one clock)
  against a DISK-BACKED `spacetime start` on the operator's real host (WSL2), not the in-memory
  e2e host; links: local, 100 ms each way, 150 ms each way, uneven 40–120 ms; 60 and 30 Hz.
  Per remote step log: server stamp, B arrival, B scheduled start, B first moved frame, A drawn
  start. Report: A keydown → B first moved pixel from rest (50 presses); A-drawn minus B-drawn
  gap over a 20-tile held walk; remote step-start spread against the tick schedule; stand-stills,
  overshoots and settle-backs; and bytes per walker per zone subscriber with a client-protocol
  (v3 BSATN) bot — the load driver speaks v1.json (`sim-harness/src/bin/mr_load_driver.rs:404-405`).
  A scratch build only; nothing committed as an eval (`standards/testing-tdd.md`).
- **A1 — confirmed reads off** app-wide, i.e. on every SpacetimeDB connection the client opens
  (`withConfirmedReads(false)`, SDK 2.16.1
  `dist/sdk/db_connection_builder.d.ts:85`), set explicitly, ONLY if A0 measures ≥ 1 ms gain at
  p95 delivery lateness on the operator's host; otherwise unchanged and recorded why. Accepted
  risk: a host crash in the milliseconds before its disk sync can roll back a write the screen
  briefly showed (a trade, a purchase, a hint); the server stays authoritative and a reconnect
  resyncs.
- **A2 — one server clock.** One per-connection server-time estimate on `performance.now()`
  (generalising `client/src/net/serverClock.ts`, today a battle-clock estimate fed `Date.now()`).
  Samples from every row UPDATE carrying a new server stamp (`move_started_at_ms`, later the
  intent event's accept stamp); never subscription inserts. `offset = windowed max(stamp − now)`
  over ~10–20 s, reset fast after N consecutive samples beyond the bound (clock step, sleep).
  `lateness = arrival + offset − stamp`; `Delta = p95(lateness)` over the last ~64 samples, rising
  at once, falling slowly, floored at one frame, capped at `STEP_MS`. Replaces the per-character
  jitter EWMA and the 0.5–2.5-step delay outright (R11): it wrongly counts the remote's input
  cadence and B's own frame stalls as network jitter.
- **A3 — the public intent event.** A public SpacetimeDB EVENT table
  `move_intent_event { entity_id, zone_id (btree), seq, accepted_at_ms, queue }` (rows exist only
  inside the writing transaction and are broadcast on commit; clients get `on_insert` only), written
  by one choke point `write_intent` used by `enqueue_move`, `set_move`, `clear_queue` and the lock
  allowance's intake; NOT by the tick (it publishes through the `character` row; `seed_intent` is
  exempt). Rejected inputs emit nothing. A new public table is a new wire-contract entry: it raises
  `PROTOCOL_VERSION` (`docs/DECISIONS.md:1374`) but not the oldest served protocol. Clients subscribe it per zone like `character`. The event
  is a hint keyed `seq > acked_seq`; a gap (zone entry, reconnect, missed event) degrades to A2
  playback. Gates (both measured in `wr261204-f`): a per-zone filtered subscription on an event
  table works on 2.16.1 (the module has no event table yet — `playtest_event` is an ordinary
  private table), and the measured bytes per walker keep a full zone inside the 20 KB/s per-client
  budget (`docs/DECISIONS.md:2328`). If either fails, A3 and A4 do not ship and the fallback is A1 + A2.
- **A4 — remotes drawn on their owner's timeline**, up to one step ahead of the server (R18 Q1).
  Per remote: the authoritative tile from the row plus pending inputs (`seq > acked_seq`), each
  with a knowledge stamp (the event's `accepted_at_ms`, else the row's `move_started_at_ms`).
  One scheduling rule: `start_j = max(stamp_j + Delta, end_(j-1))`; slide duration
  `clamp(STEP_MS − lag_j, 0.85 × STEP_MS, STEP_MS)` (the whole catch-up law — at most ~18 % fast,
  never a sprint). Positions from `predicted_stop`'s replay (§2.9), so bumps, turns in place,
  warps and encounter stops match the server by construction. Corrections are rare and bounded by
  M tiles (a disconnect, a refused input); the lock allowance (§3) removed the PvP-accept case.
- **A5 — docs:** `docs/PLAYTEST.md` and `docs/local-play.md` make "run the server on one of the
  players' machines or on the LAN, disk-backed" the side-by-side default (note WSL2's NAT hop and
  vhdx sync, which interact with A1).

Predicted (A0 measures; estimates only): local, A keydown → B pixel from rest ~115 ms mean today →
~30–40 ms; held-walk gap ~200 ms → ~25–35 ms. 100 ms each way: ~310 → ~215–225 ms. 150 ms each
way: ~410 → ~315–330 ms. The floor is one-way(A) + one-way(B) + Delta.

Rejected, with reasons:
- Publishing the queue on the `character` row from `enqueue_move` (the first proposal): reverses
  the private input queue of "Movement is public; only the raw input queue is private" for the hottest table, about twice A3's bytes, breaks "position,
  queue and ack arrive together" for the owner, and forces the send-pipeline budgets to be
  re-measured.
- A faster or per-character server tick: no visible gain once A4 times steps from the accept
  stamp, at 4× the scheduled reducer cost.
- WebSocket compression changes: per the latency review's reading of the 2.16.1 server source, frames of 1 KB or less are never compressed, so step updates pay no compression cost; switching it off would only grow the large zone frames that bind the budget. (Re-check in `wr261204-f` if A0 shows compression time.)
- A narrower `character` row: a risky schema change for ~0.02 ms.
- Sending held steps from an input timer: 0 ms on a local link; breaks the invariant the teleport
  budgets rest on (only the frame loop sends continuations, and only after the drain — `docs/send-pipeline-depth.md:329`, `client/src/shell/movement.ts` `stepWorldFrame`).
- Gentle speed adjustment, frame-steadiness and stop prediction as separate features: folded into
  A4 (one clamp; `predicted_stop`); frame attribution stays rig instrumentation only.
- A gamepad press edge off the frame clock: unverified gain, A4 already mirrors A's own timing.
- Recovering the zone tick phase from stamps: nothing needs it under A4.

## 6. Whiteout / return to the healer (R16)

- Trigger on party state, not battle kind: when a battle settles (`tactics.rs` `finish`, after HP
  persistence — wild through `write_back_party_hp`, PvP through `pvp::settle_pvp_battle`, both
  sides) and a human participant's party has no conscious monster, that player whites out. This
  covers wild, PvP and practice alike; it removes the commonest routine refusal (a fainted party
  walking home through grass — the game has no whiteout or respawn today).
- Effect: the party is healed in full (the effect of `heal_party`, `server-module/src/raising.rs:286`,
  without its item cost or cooldown) and the character is relocated to the destination heal
  location's tile. Destination (stateless): the lowest-`location_id` heal location in the
  player's current zone, else the lowest-`location_id` heal location overall (today the only one:
  `location_id 1`, zone 0, tile (8, 3), `game-core/content/heal_locations/000-core.ron`).
- The relocation is applied by the zone tick through the warp arm (`move_intent.pending_relocation`,
  private), checked before the tick's empty-queue branch (`movement.rs:642`) because a whited-out
  player usually stands still, so the tick stays the only writer of position, queue and ack (DECISIONS "Movement
  intent is private", now "Movement is public; only the raw input queue is private"): it clears the queue, sets `Idle`, arms the destination zone's tick and
  relatches the grace (§2.6). It never touches the budget (§2.3): an owed encounter stays owed and
  fires on the first eligible step after the grace.
- A player who disconnected before the relocation is applied gets it in `last_position`.
- `decision-defaulted:whiteout-penalty=none` — no currency or item penalty; the operator may add
  one later.

## 7. Interface and content compatibility (R13)

- Already built, and matching the ruling's model: game-core holds `PROTOCOL_VERSION` (9 @ cad99234,
  `game-core/src/lib.rs:122`) and the oldest client protocol the module serves; the module
  publishes both in a fixed module-info table; a committed wire contract records the generated
  bindings per protocol number and CI makes any interface change raise it; each connection checks
  the numbers before anything else, and a refusal names the side to update and lasts until reload
  (DECISIONS "The module publishes its protocol numbers…", "A client checks the server's protocol
  numbers before anything else…"). So a client update that does not touch the interface already
  keeps working.
- Added: the content check. Prediction now computes with content (costs, walkability, warps), so a
  content mismatch mispredicts silently. Move `CONTENT_VERSION` (today
  `server-module/src/lib.rs:78`, value 29, enforced by `evals/content-version.eval.mjs`, which reads
  that path, and sed-patched by `scripts/smoke-republish.sh`) into game-core, export it through client-wasm as `protocol_version()` is
  (`client-wasm/src/lib.rs:246`), and judge the public `config.content_version` against it right
  after the protocol verdict (module-info's columns are frozen and nothing else may be subscribed
  before the verdict): server lower → "update the server", server higher → "update the game",
  terminal until reload, re-judged on row change only toward refusal — the protocol check's exact
  semantics. No separate "rules content version": a hand-kept subset counter drifts. Accepted
  consequence: any content change needs a matching client (content is compiled into the client,
  so a stale client is wrong anyway); interface-free client changes still need nothing.
- An AsyncAPI/OpenAPI-style document would restate the generated, CI-enforced wire contract; not
  added unless an outside client or tool needs to read it.

## 8. Player status effects (R15) — a design constraint for later

Anything that changes encounter cost (a repel, a lure, a traversal mode) is a PLAYER status,
public within the zone (its own public table, zone-filtered like `character`), and an input to
`encounter_step_cost` through `cost_state`. Durations count steps (§2.6). A change relatches the
grace. Observers then predict with it and can render it (e.g. particles around the sprite). A repel
is "cost 0" while active, so the owed rule keeps its value.

## 9. Accepted leaks (R9, R14)

- A player's budget is visible within `REVEAL`: anyone in the zone can time that player's next
  wild battle a few steps ahead.
- A rare `Some` → `None` flip of a visible hint tells observers the player just became unable to
  battle (fainted, trade opened, deletion requested).
- Inside the reveal or grace window a player may steer the firing step onto the tile kind or zone
  whose table they prefer.
- The encounter table (odds, species, bands) is public; the next encounter is not predictable.
- A battler may finish at most M pre-battle steps, a door included, after the battle starts.

## 10. Bugs to fix regardless (found by the debate, verified @ cad99234)

1. A trade-locked party's refusal (`REJECT_MONSTER_IN_TRADE`, `tactics.rs:1808-1818` via
   `guards.rs:369-379`) is not in the tick's routine-skip list (`movement.rs:783-808`, which
   covers only `REJECT_DELETION_GATED` and `NO_CONSCIOUS_MONSTER_REASON`), so a routine state is
   logged as `wild_start_error` and consumes the shared limiter window, masking real faults.
2. The tick writes the public `character` row (`movement.rs:717-721`) BEFORE the encounter block
   (`:724-808`); a wild start then empties only the private queue (`drop_queued_moves`,
   `movement.rs:478-496`: "Writes only the private `move_intent` row"), so for one tick the
   public row lists queued steps that never run. Fix: decide the encounter before the single
   write (§2.11); write `move_intent` from the tick's own cleared copy (the `intent` local held
   across the block would otherwise put the dropped queue back).

## 11. Recorded decisions to amend (each lands with the slice that builds it)

- "Movement is public; only the raw input queue is private" (titled "Movement intent is private; the tick publishes it" until monster-realm#983; DECISIONS `docs/DECISIONS.md:312-336`):
  amended as `movement-design.md` §13 states (a private walk state written at accept, and one
  public event per input change), not for A3's per-input intent event.
- "Battle lifecycle and PvP" (`:826-850`): "a battle start also empties each battler's private
  move queue … so a step queued before a battle never runs after it" and "movement is blocked
  twice" become the lock allowance (§3).
- "Held keys: commit threshold and warp continuity" (`:540`, the send rules and their "Rules
  out"): the send choke point's predicted-stop rule (§2.10) and M as one constant.
- "Content is data compiled into game-core" (`:140-149`): `CONTENT_VERSION` moves into game-core
  and the client checks it (§7).
- "Table privacy: private tables plus owner-scoped views" (`docs/DECISIONS.md:216`): encounter
  content public through wasm (§2.1); `encounter_budget` joins its private-table list.
- "Remote interpolation: adaptive delay; hold, except a bounded continued walk"
  (`docs/DECISIONS.md:672` @ `98bd43f2`): replaced as `movement-design.md` §13 states (the write-stamp clock and
  `Delta`, the `held`-gated continuation, the dated schedule) — its "Rules out a single global
  interpolation delay" is reversed, with the reason.
- The client-surface privacy pin's annotation (`evals/client-surface-privacy.eval.mjs:62`) and the
  `EncounterRow` comment (`schema.rs:268-270`).
- New entries: the encounter countdown (§2), whiteout (§6), the movement design
  (`movement-design.md`, in place of §5's remote timeline), and, if measured, M = 3.

## 12. Still open (not owner decisions; for the builders)

- `Face` resolved as a step after a refused press ("queue full") — same under every option;
  reconcile repairs it visibly. Re-measure under the chosen M and cap.
- A disarm while standing still leaves a stale `Some` hint until the next drained step: one stall
  of about one round trip. Accepted.
- Preflight cost per costed step inside `REVEAL` (party, monsters, offers, sessions scans) at the
  scale-readiness population — measure; a per-tick cache is the mitigation if needed.
- A zone that cannot load stays frozen, as today. A remote's first sighting gets no A4 schedule
  until the clock offset settles (A2 playback until then).
- `movementGate` is not re-synced inside reconcile; the divergence re-issue could fire in the batch
  that carries new battle rows. Nothing is sent past a predicted stop, so low risk; add a test.

## 13. Build order (slices in `M-weekly-review-2026-12-04.spec.md`)

`wr261204-f` design + measurement (A0, fork (a), the intent-event gates, the confirmed-reads gain).
Independent of it, in parallel: `-g` the two bug fixes and `-h` the content-version check. Then,
serial over `server-module/src/movement.rs` and the schema: `-i` encounter kinds + the cost
function and fold (game-core) → `-j` the lock allowance → `-k` whiteout → `-l` the server
countdown → `-m` the client's predicted stop → `-n` three inputs in flight (only on `fork-a: go`).
Fork (c), after `-f`: `-o` confirmed reads (only on a measured go) + hosting docs. The rest of
fork (c) is built from `movement-design.md` §17: `-v` the rig rows, `-p` one server clock on write
stamps (rewritten), `-w`, `-x`, `-x2`, `-y`, `-y2` and `-z`; `-q` (the intent event and
owner-timeline remotes) is replaced by `-y` and `-y2` and not built. `-l` and `-m` are rewritten
for a step applied at accept and build after `-y`, not straight after `-r` as the chain above says.
