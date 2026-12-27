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

### rb-179 — client shell behaviours no test holds (rv-20261227t0600z cluster 2; from st-30 NOTE7794C5)
`touches: client/src/shell/movement.test.ts, client/src/shell/input.test.ts, client/src/shell/battleFrame.test.ts, client/src/shell/account.test.ts, client/src/shell/menu.test.ts, client/src/shell/commands.test.ts`
`after:` — · source: st-30 · residual: R-st-30-NOTE7794C5
`category: netcode-determinism · severity: LOW`

type: feature · tier: routine · size: S
closes: R-st-30-NOTE7794C5, R-wr261204-x2-NOTE152D2C, R-wr261204-x2-NOTE0A8548, R-st-37-NOTECC9537, R-st-24-NOTEF4C359, R-st-26-NOTEAFB8A0, R-st-27-NOTEF726EF

Tests only: no file outside the tests changes. The code is right today. Each row names a behaviour that
could break with every test green: the review made each break at `661140fc` and saw that happen. sws-6 and then sws-7 will edit
`client/src/shell/input.ts` and `client/src/shell/input.test.ts`
(their `touches:` in `M21b-3-steamworks-shell.spec.md`), so the input tests are worth
having first, and this slice cannot run beside either.

Each criterion lists its breaks, 13 in all. **A new test counts only when it fails with its break made
and passes without it.** Four more breaks also passed every test, but nobody could notice them, so they
are left out: the baseline's time, the two of the IME Escape block, and the outcome-edge clear of
R-st-28-NOTE25403B. The table in
`memory/projects/residual-reviews/rv-20261227t0600z.md` says why.

EARS:
- **C2.1** (R-st-30-NOTE7794C5) WHEN a frame is drawn, THE SYSTEM SHALL read the held keys at the frame's
  time, pass a snap on to the resolver, and record a slide along either axis and keep that record;
  and WHEN a reconcile fails inside, THE SYSTEM SHALL log the fault and not throw it.
  Breaks: `held.committedActive(performance.now())` (`client/src/shell/movement.ts:504`); `snapped: false`
  (`client/src/shell/movement.ts:949`); the record reading x only, and the record cleared again by a whole
  tile (`client/src/shell/movement.ts:969-971`); a rethrow in the outer catch
  (`client/src/shell/movement.ts:769`). The record is read only by the test hooks and
  `client/e2e/golden.spec.ts`.
- **C2.2** (R-wr261204-x2-NOTE152D2C) WHEN a frame's first drain has begun a move, THE SYSTEM SHALL
  not begin in that frame a move sent in it. Break: `p.drain(now)` without its condition
  (`client/src/shell/movement.ts:509`).
- **C2.3** (R-wr261204-x2-NOTE0A8548) WHEN a second zone is asked for while a zone switch is held, THE
  SYSTEM SHALL switch to the second one. Break: keep the first zone's id
  (`client/src/shell/movement.ts:640`). The content has two zones, so the test
  gives the module a third one, or checks which id was tried and that the first zone was not entered.
- **C2.4** (R-st-37-NOTECC9537) WHEN a menu accelerator is pressed over a frame the pop cannot take, THE
  SYSTEM SHALL open no menu; and WHEN a bindable key or Escape is pressed while a Pad cell of Controls
  waits for a button, THE SYSTEM SHALL cancel that key's repeats until it is released. Breaks: the length
  guard removed (`client/src/shell/input.ts:248`); `noteNavHeld` removed
  (`client/src/shell/input.ts:412`). For the first, put Help above a dialogue and press Y: with the
  break, the menu opens over the dialogue. A conversation normally drops the player's frames, so the
  test sets that stack itself. For the second, use PageDown: a movement key's repeats are already
  cancelled (`client/src/shell/input.ts:391`).
- **C2.5** (R-st-24-NOTEF4C359) WHEN the save of a data export does not start, THE SYSTEM SHALL keep the
  export so that a second try can save it; and WHEN the store row is picked while a world's gate is up,
  THE SYSTEM SHALL open the store page. Breaks: the export dropped after the save
  (`client/src/shell/account.ts:171-185`); the store opened only with no gate up
  (`client/src/shell/menu.ts:217-219`).
- **C2.6** (R-st-26-NOTEAFB8A0) WHEN the player cancels a queued action in a battle, THE SYSTEM SHALL send
  `cancelQueue` with that battle and unit. Break: `onCancelQueue` emptied
  (`client/src/shell/battleFrame.ts:685-686`).
- **C2.7** (R-st-27-NOTEF726EF) WHEN a Decline of a trade request is refused because the player is in a
  battle, THE SYSTEM SHALL keep the request in the notices. Break: `markAnswered` for
  `cancelTradeSession` moved above the battle refusal (`client/src/shell/commands.ts:91-95`).
Tests: the six files in `touches` are the tests. Lenses: `reviewer`, `verifier` (makes each of the 13
breaks again).

### rb-178 — a world's host keeps nothing of the app open, and a quit that leaves processes says which and why (rv-20261227t0600z cluster 1; from lpw-14 QUITFLAKE2)
`touches: desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/e2e/host.spec.ts, desktop/e2e/friends.spec.ts`
`after:` — · source: lpw-14 · residual: R-lpw-14-QUITFLAKE2
`category: loop-ops · severity: MED`

type: feature · tier: routine · size: S
closes: R-lpw-14-QUITFLAKE2, R-lpw-14-QUITFLAKE

**This slice does not claim to end the red.** It fixes the fault that leaves two extra processes, and
makes the next red say why the app had not stopped its host. That cause is not known yet.

Measured at `661140fc`, on Linux only:

- **The two reds are one failure.** Runs 51952797072 and 52027489294 both timed out in `quit()`
  (`desktop/e2e/friends.spec.ts:539`) with three processes left. That wait is 20 s and starts once the
  app has ended or was ended by force, so up to 40 s after the quit was asked for.
- **Which three, by a local run** (the CI logs give only process ids): when the app's main process is
  ended by force while a world is open, exactly three processes are left. They are Electron's network
  process, the launcher window's renderer and the world's host, and they are still there 5 s later.
  With only the launcher open, nothing is left. The gap between the renderer's and the host's process ids was 11 in one local run, as in both reds.
- **Why the two others stay:** the host inherits the app's open files. It had 90 open, 16 of them
  sockets or pipes it shares with the main process, and the browser profile's files among the rest.
  Ending the host ends the other two at once. The app starts it with a plain `spawn`
  (`desktop/electron/src/host.ts:918`, `desktop/electron/src/host.ts:934`), which closes none of them.
- **So on CI the main process most likely ended without stopping its host.** At least four ways lead
  there: the test ended it by force after 20 s (`desktop/e2e/friends.spec.ts:81`,
  `desktop/e2e/friends.spec.ts:520-528`), it crashed, it stopped waiting for the host after 12 s
  (`desktop/electron/src/main.ts:195`, `desktop/electron/src/main.ts:945-962`), or the host outlived
  both stop signals (`desktop/electron/src/host.ts:669-684`). The logs do not say which.
- **Not reproduced:** 229 local quits all ended with exit code 0, the slowest in 895 ms. They include
  runs on one CPU, with a friend connected, and after an upgrade. The gate in front of the host
  closed within 3 ms in 1,424 of 1,424 tries with clients connecting.
- **A way that works:** a scratch build started the host through Electron run as Node
  (`ELECTRON_RUN_AS_NODE`), closed the inherited files there, and replaced itself with the host by
  `process.execve`. The host then had 18 files open and shared none, and it alone was left when the
  main process was ended by force. The process id stays the same.
- **Three cautions for that way.** The record of a host holds its executable
  (`desktop/electron/src/host.ts:317-342`) and is written right after the start
  (`desktop/electron/src/host.ts:757-765`), so it must wait for the replacement. The host must not
  inherit `ELECTRON_RUN_AS_NODE`. And a failed `process.execve` aborts the process instead of throwing,
  so a missing host program must be found before the start: a test expects no process id then
  (`desktop/electron/src/host.test.ts:1937-1941`). The app sets no Electron fuse that turns the mode
  off, and the script can be passed inline, so `build.mjs` need not change.
- `spawnHost` has one caller, `nodeHostDeps` (`desktop/electron/src/host.ts:1045`), which the app and
  the server's command line both use (`desktop/electron/src/serverCli.ts:359`).
- The existing test that ends the main process by force looks only at the host
  (`desktop/e2e/host.spec.ts:638-667`). An orphaned host is by design: the next start stops it.

EARS:
- **C1.1** (R-lpw-14-QUITFLAKE2) WHEN the Electron app's main process ends in any way on Linux while a
  world it hosts is open, THE SYSTEM SHALL leave no process of the app but the world's host, and the host SHALL hold
  none of the app's sockets, pipes or profile files open.
- **C1.2** (R-lpw-14-QUITFLAKE) WHEN a quit in `friends.spec.ts` leaves a process that holds the user
  data directory, or the app had to be ended by force, THE SYSTEM SHALL fail with a message that says how long the main
  process took to end, its exit code or signal, whether the test forced it, and the process id, kind
  and parent of each process left. A forced quit that leaves nothing passes today; failing it is meant.
Tests: `desktop/e2e/host.spec.ts` for C1.1 (end the main process by force with a world open, then read
the processes and the host's open files); `desktop/electron/src/host.test.ts` for the start of the
host; for C1.2, the message is built by one small function with a test of its own in the same spec
file. Lenses: `reviewer`, `red-team`.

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
