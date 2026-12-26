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

### rb-175 — the encounter and slot exports answer the same natively and in wasm (rv-20261226t1139z cluster 2; from wr261204-m NOTE4A8C54)
`touches: sim-harness/src/bin/parity_vectors.rs, evals/prediction-parity.eval.mjs, evals/js-path-parity.eval.mjs`
`after:` — · source: wr261204-m · residual: R-wr261204-m-NOTE4A8C54
`category: netcode-determinism · severity: MED`

type: feature · tier: routine · size: S
closes: R-wr261204-m-NOTE4A8C54, R-wr261204-u-NOTE996510

Measured at `dc66a3ea`:

- Six wasm exports carry server rules into the client. `predicted_stop`, `stop_owed` and
  `encounter_horizon` say where a wild battle stops the player's own walk
  (`client-wasm/src/lib.rs:368`, `client-wasm/src/lib.rs:389`, `client-wasm/src/lib.rs:423`).
  `stop_bound` limits a remote's drawn step (`client-wasm/src/lib.rs:406`). `next_slot` and
  `next_held_slot` estimate how far ahead the server would date a send
  (`client-wasm/src/lib.rs:266`, `client-wasm/src/lib.rs:280`). If one disagreed with the native
  rule, the client would walk past a battle, stop where there is none, or send too early.
- `prediction-parity` compares `predict_tick` and `apply_move_dated` native against wasm
  (`evals/prediction-parity.eval.mjs:112`, `evals/prediction-parity.eval.mjs:142`), and
  `movement-parity` compares `predict_move`. No eval or test compares these six. The generator,
  `parity_vectors`, has two cases: the seeds and the dated walk
  (`sim-harness/src/bin/parity_vectors.rs:103-106`). The crate's own tests of these exports run
  natively, so they do not see the wasm boundary.
- The rules live in game-core, which the generator already depends on
  (`game_core::predicted_stop`, `game_core::taming::rules::stop_owed` and `stop_bound`). The exports
  feed them the embedded zone maps and encounter tables (`client-wasm/src/lib.rs:42-45`,
  `client-wasm/src/lib.rs:287-292`), which the generator can load the same way.
- **Tried on a nodejs build:** every export answers from JS. Three facts for the cases: `now_ms` and
  the slot answers are `BigInt`, and a plain number throws; a missing hint can be `undefined` or
  `null`, and both give no stop; a missing answer is `undefined`. In zone 0 from (1,2) facing East,
  on a walk of steps East at lead level 5, `{left: 1, grace: 0}` stops on the first step and
  `{left: 100, grace: 2}` on the second. `{left: 0, grace: 0}` on (2,2) is a battle still owed. Native
  and wasm agreed on every case tried.
- For the refusal case, use a slot that ends soon after `now_ms`: a previous slot at 1,400 with `now_ms`
  1,010 is refused, and one at 5,000 is not, because a slot that ends too far ahead is ignored.
- The marshaled-path eval has seven cases and none steps onto shallow water
  (`evals/js-path-parity.eval.mjs:30-38`), which is walkable (`game-core/src/types.rs:265`). In zone 0
  a step East from (3,12) lands on it at (4,12); both paths agree today. The comparison only holds the
  two paths against each other, so the case also needs its end tile written down.
- Comments in the content files still say shallow water blocks
  (`game-core/content/zone_maps/000-core.ron:4-6`). They are out of date (R-wr261204-u-NOTE1D701F);
  this slice leaves them, because any change to a content file needs a new content version.
- Both evals first prove that their comparison can fail; the new cases go through it.
- R-wr261204-x-NOTE740EC5 asks for a `next_slot` parity case too, so C2.1 includes both slot
  exports. The row stays open for its last part, client text for refusals: "moving" reaches the player
  as the server's raw word (`client/src/ui/statusModel.ts:49`, `server-module/src/guards.rs:340`).

EARS:
- **C2.1** WHEN `just eval` runs, THE SYSTEM SHALL compare the native answer with the wasm answer of
  each of the six exports above on a fixed list of cases, and fail when one differs. The list holds,
  at least: a slot with no move before, one queued behind the last, a late held step, and a refusal as
  too early; a stop on the first input, a stop on a later one, no stop, no hint, and a zone the
  content does not hold; a battle owed and not owed; a stop bound on the row's own tile, one on the
  next tile, and none.
- **C2.2** WHEN `just eval` runs, THE SYSTEM SHALL compare the marshaled and the flat move on a step
  onto shallow water, and fail unless both end on that tile.
Tests: the two evals are the tests; the generator has no other reader. Lenses: `desync-guard`.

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

### rb-170 — server comments and lifecycle text that misstate what a row holds or when it is deleted (rv-20261224t0428z cluster 1; from wr261204-b NOTE51D1BF)
`touches: server-module/src/schema.rs, server-module/src/privacy.rs, server-module/src/accounts_tests.rs`
`after:` — · source: wr261204-b · residual: R-wr261204-b-NOTE51D1BF
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-wr261204-b-NOTE51D1BF, R-wr261211-c-SCHEMATEXT, R-close-M-econ-onboarding-PRIVACY-SYBIL-COMMENT

Measured at `0dd7ec3c`:

- `player_dialogue_state`'s doc says "PRIVATE per-player dialogue state: flags + done-quest history"
  (`server-module/src/schema.rs:980`). Its lifecycle basis says "owned single-player NPC dialogue
  progress" (`server-module/src/schema.rs:2302`). Neither names the server's own records kept in
  `flags`: `sys:starter_claimed` (`server-module/src/npc.rs:622`) and `sys:name:`
  (`server-module/src/npc.rs:664`).
- `world_account`'s lifecycle basis says "the identity's own unbind and the owner's drop delete it
  too" (`server-module/src/schema.rs:2452`). The drop keeps a character owner's row
  (`server-module/src/world_binding.rs:741-746`). The `world_allowlist` table comment
  (`server-module/src/schema.rs:2221-2225`) omits the drop's `delist_account_of` and the re-check's
  handle replace.
- `request_data_export`'s doc (`server-module/src/privacy.rs:1810-1812`) and the cap block comment
  (`server-module/src/privacy.rs:2007-2009`) say the no-wallet tier sheds join-only sybils. A join
  grants the starter kit's currency through `grant_currency`, which creates the wallet row
  (`server-module/src/onboarding.rs:52-61`, as the last review measured).
- The only test that reads a lifecycle `basis` checks that it is not empty
  (`server-module/src/accounts_tests.rs:1097`), so rewording a basis breaks no pin. The manifest's tests
  live in `server-module/src/accounts_tests.rs`. `lifecycle_tests.rs` covers the connection lifecycle. `docs/DECISIONS.md:3591`
  already states the drop's character-owner exception correctly and needs no edit.

Criteria:
- **C1.1** WHEN a reader opens the `player_dialogue_state` lifecycle basis or table doc, THE SYSTEM SHALL state that `flags` also
  holds the server's own records (the starter marker and the kept profile name).
  Test: an `accounts_tests.rs` case reads the `DATA_LIFECYCLE_MANIFEST` entry and requires the basis
  to name both `sys:` records.
- **C1.2** WHEN a reader opens the `world_account` lifecycle basis or the `world_allowlist` comment,
  THE SYSTEM SHALL state that the owner's drop keeps a character owner's row, and SHALL name the drop's delist and the re-check's handle
  replace. Test: an `accounts_tests.rs` case reads the `world_account` manifest entry and refuses a basis that
  says the drop deletes the row without the character-owner exception.
- **C1.3** WHEN a reader opens the `request_data_export` doc or the export cap comment, THE SYSTEM
  SHALL NOT say that the no-wallet
  tier sheds join-only callers. Test: comment-only; the slice's review and `mr-comment-scan`.
Tests: `cargo test -p monster-realm-module accounts_tests` (C1.1, C1.2); C1.3 is comment-only.
