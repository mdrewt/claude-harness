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

### rb-177 — tauriDriver.startServer can give tauri-driver and WebKitWebDriver the same port (from lpw-45 PORTPAIR, deferred 2026-12-26)
`touches: desktop/e2e/tauriDriver.ts`
`after:` — · source: lpw-45 · residual: R-lpw-45-PORTPAIR
`category: loop-ops · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-45-PORTPAIR

Read at `14535c1e`: `startServer` (`desktop/e2e/tauriDriver.ts`) awaits `freePort()` twice, and each
call closes its probe before the next one opens, so both can answer one port. In a local run 34 of
300,000 pairs were equal. Master run 51975156196 (attempt 1) failed [lpw-45.1] that way:
WebKitWebDriver could not listen on 41727, the port `tauri-driver` had been given. `freePorts` in
`desktop/e2e/acme.spec.ts` already holds its probes open together.

Criteria:
- **C1.1** WHEN the Tauri driver picks its two ports, THE SYSTEM SHALL hold both probes open until both
  ports are known, so that the two always differ.
Tests: `just desktop-e2e tauri e2e/shell.spec.ts` green, and a one-off run of the old and the new pick
over at least 300,000 pairs, its two counts of equal pairs in the PR body. No new test file: the
change is to a test helper.

### rb-176 — The desktop shell gets a world's one-use ticket for its player (POST /ticket from the main (from acs-12 NOTEEE8600, deferred 2026-12-26)
`touches: desktop/electron/src/steamTicket.ts, desktop/electron/src/steamTicket.test.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/channels.ts, desktop/electron/src/gamePreload.ts, desktop/electron/src/main.ts, desktop/electron/build.mjs, desktop/launcher/src/bridge.ts, desktop/e2e/steam.spec.ts, desktop/e2e/steamRig.ts, desktop/e2e/steamIssuer.mjs, desktop/e2e/shell.spec.ts, client/src/platform/shellHost.ts, client/src/platform/shellHost.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/main.ts, client/src/main.worldAccount.test.ts, justfile, docs/account-service.md, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md`
`after:` — · source: acs-12 · residual: R-acs-12-NOTEEE8600
`category: security-privacy · severity: HIGH`

type: feature · tier: hard · size: M
closes: R-acs-12-NOTEEE8600

Read at `14535c1e` (nothing here was run):

- acs-12 signs the desktop player in to the official server only. In a desktop shell
  `client/src/main.ts` sets `WORLD_TICKET_ISSUER` to `''`, so the page builds no ticket source,
  `connect` gets no `world`, and a world that checks accounts refuses the player's join.
- The main process already holds the ID token (`desktop/electron/src/steamTicket.ts`,
  `createAccountSession`). `POST /ticket` takes it as a bearer token with the JSON body
  `{ "world": "…" }` (`docs/account-service.md`, "World tickets").
- **The name is what the shell authenticated.** `worldNameFor` (`client/src/net/worldTicket.ts`) was
  written for a browser: for a `private` target it answers the address and ignores a fingerprint,
  because a browser enforces no pin. The shell does enforce one (`desktop/electron/src/tlsPin.ts`),
  and for a pinned server nothing else vouches for the address. A ticket that named the address of an
  invite with somebody else's fingerprint could be passed on to the world that really is at that
  address. A pinned world's ticket therefore names `spki:<pin>/<db>`, the name each world with a
  certificate of its own is told it has (`desktop/electron/src/worlds.ts`, `nameWorld`).
- `desktop/electron/build.mjs` takes `MR_OFFICIAL_URI`, `_DB`, `_ISSUER` and `_CLIENT_ID` all or none.
  No official server is deployed, so a build for private worlds needs to name the account service
  without one. The service must be the one the embedded world module asks.
- `TicketSource.signIn()` answers true once the page is leaving for a sign-in; on false `connect`
  replaces the sign-in screen with "unreachable" (`client/src/net/connection.ts`, the world gate).
  The shell's sign-in leaves no page, so that path needs its own answer.
- No local e2e can run the whole path: the module refuses a check address on loopback.

Contract:

- One more verb of the shell bridge asks for a ticket and takes no argument. The main process works
  the name out from the document and the pin it opened the window on, asks the session for the ID
  token, sends it to `<issuer>/ticket` and to nowhere else, and hands the page the ticket or a
  failure's kind. The page never holds the ID token, and its policy does not name the issuer.
- The client gets a `TicketSource` over that verb, beside `createIdTokenTicketSource`. A build that
  names no account service, and every browser page, behave as they do now.
- Reuse acs-12's session, its bounded fetch and its holds; no second token store.

Criteria:
- **C1.1** WHEN the page of a `local` or `private` world asks for a ticket in a shell whose build names
  an account service, THE SYSTEM SHALL answer a ticket issued for the name the shell authenticated:
  `spki:<fingerprint>/<db>` for a world opened under a pin and for the shell's own world, and
  `worldNameFor`'s answer for an unpinned `wss:` world; and WHEN nothing authenticated the world,
  THE SYSTEM SHALL send no request.
- **C1.2** WHEN the caller is not the main frame of the game window, the window is on the official
  server, or its world changed while the ticket was asked for, THE SYSTEM SHALL answer no ticket;
  no answer, log line or error SHALL hold the ID token, and nothing the page sends SHALL reach the
  request.
- **C1.3** WHEN Steam is not running, the sign-in is refused, or the service gives no ticket, THE SYSTEM
  SHALL show the world's gate with a way to ask again, and send no `join_game` for an identity the
  world does not know; a page that asks repeatedly SHALL cause at most one request at a time.
Tests: `desktop/electron/src/steamTicket.test.ts`, `desktop/electron/src/bridgeHandlers.test.ts`,
`client/src/net/worldTicket.test.ts`, `client/src/main.worldAccount.test.ts`; the Electron e2e against
acs-12's rig as far as the ticket (the issuer sees one `POST /ticket` with the expected name).
Lenses: red-team on the verb, the name and the relay above.

### rb-174 — a player in a battle cannot open or complete a trade (rv-20261226t1139z cluster 1; from wr261204-j NOTE8D5F7E)
`touches: server-module/src/trading_session.rs, server-module/src/trading_session_tests.rs, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` [rb-171] · source: wr261204-j · residual: R-wr261204-j-NOTE8D5F7E
`category: gameplay · severity: MED`

type: feature · tier: routine · size: S
closes: R-wr261204-j-NOTE8D5F7E, R-wr261225-b-NOTE658E57

Measured at `dc66a3ea`:

- The rule at a battle's end reads the party as stored: a player with one conscious party monster is
  not whited out (`server-module/src/raising.rs:473-486`). A traded monster arrives in the lowest free
  party slot (`server-module/src/trading_session.rs:1247-1267`). So a trade that completes during the
  receiver's battle can put a healthy monster into the party, and the lost battle costs nothing.
- **Two honest clients can reach it,** and a host test at this commit showed it: B's confirm put a
  healthy monster into the party of A, who was in a battle, and A was not whited out. A offers items and confirms, then starts a wild battle. B's
  confirm completes the trade. The client refuses every trade command only for the player who is in
  the battle (`client/src/ui/battlePolicy.ts:96-100`), and B is not.
- The server asks about battles only for each offered monster
  (`server-module/src/trading_session.rs:915`). `open_trade_session` never asks at all
  (`server-module/src/trading_session.rs:967-989`).
- `guards::is_in_ongoing_battle` answers for a player in either role, wild or PvP
  (`server-module/src/guards.rs:695`). Buying and selling already use it
  (`server-module/src/economy.rs:204`, `server-module/src/economy.rs:292`).
- **The partner's battle stays private.** Opening reads nothing of the partner's account, wallet,
  monsters or sessions (`server-module/src/trading_session.rs:964-965`), and a test holds it to that
  with a partner who is in a battle (`server-module/src/trading_session_tests.rs:1840-1842`). So
  opening checks the caller only.
- **A confirm already has a way to fail for the other side:** it clears that side's confirm, records the
  caller's, logs the reason and answers Ok (`server-module/src/trading_session.rs:1153-1168`). A
  battle on the other side is one more reason for that path.
- **Tried in a scratch copy:** a check in `open_trade_session`, one in `confirm_trade_session` after
  the caller's own side check, and one for the other side before the swap. All 2,018 module tests
  still pass, so no existing test changes. The place after the own side check
  (`server-module/src/trading_session.rs:1136-1138`) keeps the answer "monster in battle" for an
  offered monster that is fighting (`ts2_execute_rechecks_battle_both_sides`,
  `server-module/src/trading_session_tests.rs:3676`).
- **The drift reset stays first.** When an offered monster has changed since it was reviewed, a confirm
  refreshes the cards, clears both confirms and answers Ok
  (`server-module/src/trading_session.rs:1129-1134`). It runs before the new check, moves no asset
  and needs no exception for a battle.
- Setting an offer and cancelling stay allowed in a battle: neither moves an asset.
- Text to amend: the two reducers' ordered lists (`server-module/src/trading_session.rs:957-965`,
  `server-module/src/trading_session.rs:1074-1092`), the Trade sessions item (`ARCHITECTURE.md:566`)
  and the DECISIONS entry on trade sessions (`docs/DECISIONS.md:1240`).
- `after: [rb-171]`: its section lists both `trading_session` files.

EARS:
- **C1.1** WHEN a player in an ongoing battle calls `open_trade_session` or `confirm_trade_session`,
  THE SYSTEM SHALL refuse the call and write nothing, except that a confirm over a changed monster
  resets the session as it does now; WHEN the caller is in no battle and the partner
  is in one, THE SYSTEM SHALL open the session and tell the caller nothing of the battle; and WHEN a
  confirm would complete the trade while the other side is in an ongoing battle, THE SYSTEM SHALL
  move nothing, clear the other side's confirm, record the caller's, log the reason and answer Ok.
  Tests, each for a wild battle and for a PvP battle in either role:
  - a caller in a battle: opening and confirming are refused, and every row is unchanged;
  - a caller in a battle confirming over a changed monster: Ok, both confirms cleared, nothing moved;
  - a partner in a battle: opening gives the same answer and rows as without the battle;
  - the other side confirmed an offer of items only and is in a battle: the completing confirm answers
    Ok, moves nothing and clears only that side's confirm;
  - the same trade completes once the battle is over and both sides confirm.
Tests: `server-module/src/trading_session_tests.rs`. Lenses: `reducer-security-auditor`.

### rb-171 — a standing player's turns and bumps no longer keep it "moving" to other players (rv-20261224t0428z cluster 2; from wr261204-x NOTEC8C6B3)
`touches: server-module/src/schema.rs, server-module/src/guards.rs, server-module/src/guards_tests.rs, server-module/src/pvp.rs, server-module/src/pvp_tests.rs, server-module/src/trading_session.rs, server-module/src/trading_session_tests.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts_tests.rs, server-module/src/economy_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/load_dev_tests.rs, server-module/src/npc_tests.rs, server-module/src/raising_tests.rs, server-module/src/tactics_tests.rs, server-module/src/world_binding_tests.rs, evals/baselines/table-schemas.json, client/src/module_bindings/**, ARCHITECTURE.md`
`after:` — · source: wr261204-x · residual: R-wr261204-x-NOTEC8C6B3
`category: gameplay · severity: MED`

type: feature · tier: hard · size: L
closes: R-wr261204-x-NOTEC8C6B3

Measured at `0dd7ec3c`:

- The exploit is live: the server applies an input when it accepts it, and since `wr261204-z`
  (monster-realm#1088, merged) that is the only path. `MOVE_APPLY`, the queue and `set_move` are gone,
  and #1088 moved code in most of the files cited here: find each place by symbol.
- A turn, a bump or an in-place jump takes a chained slot (`next_slot`,
  `game-core/src/world.rs:474-483`; `TURN_MS` 150 and `EFFECT_LEAD_MS` 150 at
  `game-core/src/world.rs:260-278`; a bump lasts a step, `STEP_MS` 200 at `game-core/src/world.rs:14`). `Standing::is_moving` is true while the
  latest slot starts more than `EFFECT_LEAD_MS` ahead (`server-module/src/guards.rs:282-284`), whatever
  that slot's kind. So a player who turns every 150 ms stays "moving" on one tile. The red-team PoC
  in the wr261204-x build note: 200 of 200 probes refused over 30 s.
- The other-player gates that read it: `either_is_moving` (`server-module/src/guards.rs:350-354`)
  refuses a PvP challenge (`server-module/src/pvp.rs:525-528`) and a trade session
  (`server-module/src/trading_session.rs:977-979`) with `"moving"`. Both check that *before* range
  (`server-module/src/pvp.rs:529`, `server-module/src/trading_session.rs:980`), so a caller at any distance learns the target is mid-walk.
  `conversation_is_live` keeps a moving owner's NPC conversation at any distance and in any zone
  (`server-module/src/movement.rs:1937`), which pins the NPC.
- **The fix needs a schema change.** `MoveIntent` keeps only the latest slot's kind (`prev_kind`) and
  the start of the slot before it (`prev_slot_start_ms`) (`server-module/src/schema.rs:150-155`).
  `TOO_EARLY_MS` (`game-core/src/world.rs:274`, two steps and a turn) admits a step, turn, turn
  chain, which leaves the same fields as turn, turn, turn: a step two slots back is invisible. A rule
  built on today's fields either keeps the spammer moving or calls an unarrived walker standing. A
  tail-appended `MoveIntent` column fixes it, for example the end of the latest slot that changed the
  tile. Every `MoveIntent { … }` literal then gains the field: 15 server files (`git grep -c` at
  `0dd7ec3c`), listed in `touches:`. `prev_kind = Jump` also marks a warp arrival
  (`server-module/src/schema.rs:153-154`), so an in-place jump needs the same treatment.
- `is_moving`'s callers are `either_is_moving` (`server-module/src/guards.rs:354`),
  `conversation_is_live` (`server-module/src/movement.rs:1937`) and `standing_for_reach`
  (`server-module/src/guards.rs:337`), by CodeGraph callers and `git grep` alike. `standing_for_reach`
  gates only the caller's own reach (`economy.rs:139`, `npc.rs:401,533`, `raising.rs:315`). The fix
  should leave it alone: a new predicate for other players' actions, not a change to `is_moving`.
- `ARCHITECTURE.md` is in the slice, so complete its list of `client-wasm` exports too: it has never named
  `predicted_stop`, `stop_owed`, `stop_bound` and `encounter_horizon` (rb-175's note n1; read at `f6d678b5`).
- Design text to amend with it: `ARCHITECTURE.md:434-436` (in the slice). The supervisor amends the
  harness texts: `movement-design.md` §4 rule 13 (moving before range, blind to the move's kind) and
  the built criterion wr261204-x.16 (`harness:specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md:1284`).

Criteria:
- **C2.1** WHEN a player's slots since its last tile change are turns, bumps or in-place jumps only
  and the slot that changed its tile has ended, THE SYSTEM SHALL treat it as standing for every other player's action: a PvP challenge
  or a trade session aimed at it is not refused as `"moving"`, a caller out of range of the target's
  published tile by more than a walk's maximum lead is refused on range before anything else, and its NPC conversation is judged by zone and talk range. A step that
  has not reached its tile still makes it moving. Tests, one per clause:
  - `pvp_tests.rs` and `trading_session_tests.rs`: the target sends a turn every 150 ms,
    and a challenge or session from an in-range caller opens.
  - `pvp_tests.rs` and `trading_session_tests.rs`: a moving target further away than the maximum
    lead is refused `ERR_OUT_OF_RANGE`, never `"moving"`.
  - `movement_tests.rs`: the tick ends the conversation of an owner who turns every 150 ms in
    another zone.
  - `guards_tests.rs`: a step, turn, turn chain whose step has not reached its tile still reads as
    moving, so the fix does not reopen what the guard is there to stop. The caller's own reach gate's
    `_x16` tests stay green unchanged.

Tests: `cargo test -p monster-realm-module` over `guards_tests`, `pvp_tests`,
`trading_session_tests`, `movement_tests`. Lenses: `reducer-security-auditor`, `desync-guard`
(server-only guard; no game-core rule changes; a schema change, so the schema snapshot evals run).

At merge (supervisor, harness side): amend `movement-design.md` §4 rule 13 and built criterion wr261204-x.16 (`M-weekly-review-2026-12-04.spec.md`) to the other-player predicate this slice adds; the caller's own reach gate (`standing_for_reach`) keeps rule 13 as written.
