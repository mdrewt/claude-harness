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

### rb-173 — an event places a remote only when the steps up to it are due (rv-20261226t0049z cluster 2; from wr261204-y2 NOTE817281)
`touches: client/src/render/remoteTimeline.ts, client/src/render/remoteTimeline.test.ts, docs/remote-timeline.md, docs/DECISIONS.md`
`after:` wr261204-z · source: wr261204-y2 · residual: R-wr261204-y2-NOTE817281
`category: netcode-determinism · severity: MED`

type: feature · tier: hard · size: S
closes: R-wr261204-y2-NOTE817281

Measured at `7187ded3`:

- A change event first dates the steps up to its `from` (`#walkTo`,
  `client/src/render/remoteTimeline.ts:434-435`). Then a check on distance alone places the remote on
  `from` when it is two tiles or more away (`client/src/render/remoteTimeline.ts:438-441`), whether
  or not those steps are due. The remote jumps ahead of its own timeline and then stands until the
  timeline catches up.
- The rule for a row already waits: `#placeWhereDue` places only on a tile whose slot is over
  (`client/src/render/remoteTimeline.ts:730-745`), and it runs for steps an event dated too.
- The rule matters more since the buffer went to 80 ms (#1071), because the watcher draws further
  behind. On 20 to 140 ms, the turn walk has a stand over 450 ms in 29 of 400 walks at 80 ms and in
  2 of 400 at 20 ms (`docs/remote-timeline.md:4642-4646`).
- **What the change does, by offline replay.** The 80 ms night (run `20261222T203802-f58cec62`) was
  replayed through the watcher as built and with the four lines at
  `client/src/render/remoteTimeline.ts:438-441` removed. The table covers the turn walk and the
  switch on both uneven links, at both rates: 880 walks.

  | | Recorded | Replayed as built | Replayed with the change |
  |---|---|---|---|
  | Walks with a stand over 450 ms | 36 | 36 | 0 |
  | Walks with a placed step | 53 | 119 | 74 |
  | Mean longest stand, turn walk, 20 to 140 ms, 30 Hz | 200.0 ms | 206.7 ms | 171.3 ms |
  | The same at 60 Hz | 185.5 ms | 189.9 ms | 168.1 ms |

- **What it costs in the same replay.** Three of the 880 walks gain a recoil at the stop of 10 to
  22 px. The time from release to rest rises by about 2 to 15 ms on the turn walk, and by 41 ms on
  the switch at 60 Hz on 20 to 140 ms (20 walks). The even links and 250 ms did not change. Over all
  3,443 walks replayed, 53 changed.
- **How far to trust it.** The replay rebuilds event arrival times with the watcher as built, and it
  places more often than the night recorded. It rebuilds no walk whose events hold a leave
  (`docs/remote-timeline.md:5192-5194`). It supports the direction, not the exact figures. Only
  a rig night confirms them.
- **Tests.** With the lines removed, `remoteTimeline.test.ts` fails in two tests and passes the other
  209, and `scripts/net-experiment/replay.test.mjs` still passes (91). The two:
  - "a `from` 2 tiles from the drawn position places the remote on `from` facing prevDir"
    (`client/src/render/remoteTimeline.test.ts:1029`) pins today's rule with an event 800 ms ahead of
    the render time. It changes with the rule.
  - "a remote at rest off the warp tile placed on it by a StopWarp after a leave is drawn there on the
    next frame, and gone only after" (`client/src/render/remoteTimeline.test.ts:2474`) must stay
    green: a remote that has left should not linger to walk to the door. Keeping the distance check
    for a remote that has left does that; with it, only the first test fails. The tests of leaving
    through a warp tile (`client/src/render/remoteTimeline.test.ts:2104-2161`) stay green too.
- Text to amend in the slice: the module comment (`client/src/render/remoteTimeline.ts:22-24`),
  `docs/remote-timeline.md:1898` and `docs/remote-timeline.md:1980-1984`, and
  `docs/DECISIONS.md:1000-1001`. The supervisor amends, at this slice's merge, the harness texts that fix the distance rule:
  `harness:specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md:1719-1722` (y2.3) and
  `harness:specs/monster-realm-v2/movement-design.md:461-462`.
- `after: [wr261204-z]`: its branch edits the test file and both docs.

EARS:
- **C2.1** WHEN a change event's `from` lies at the known tile or ahead of it along `prevDir`, and the
  remote has not left, THE SYSTEM SHALL draw the steps up to it at their dates and place the remote
  only once it is two tiles or more behind a tile that is due; WHEN `from` is behind the known tile or
  off that line, THE SYSTEM SHALL place it at once, as today; and WHEN the remote has left, THE SYSTEM
  SHALL keep today's rule: placed at once when `from` is two tiles or more from where it is drawn,
  otherwise it walks its known moves. A withdrawal under way ends before the placement (it walks back
  at most one tile). An event any number of tiles ahead follows the same rule. Tests in
  `remoteTimeline.test.ts`:
  - an event two tiles ahead whose steps are not due draws no placement, and the remote walks both
    steps from their dates;
  - the same `from` on a stop event, first drawn with both steps due, places the remote on `from`
    facing `prevDir` (a turn or a move the other way would already have begun on that frame);
  - a row makes two steps known that are not due, then an event arrives with `from` on that known
    tile: no placement;
  - an implied step East half drawn, then a stop whose `from` is two tiles North of the known tile
    with `prevDir` North and both steps due: no placement while the withdrawal is drawn, and placed on
    the first frame after it ends. Steps along the withdrawn direction do not test this: they confirm
    the implied step or are walked;
  - a `from` behind the known tile, and one off the line, place at once.
Tests: `client/src/render/remoteTimeline.test.ts`. Lenses: `desync-guard`. Replay the 80 ms night
before and after with the replay tool, and record both in `docs/remote-timeline.md`.

### rb-172 — a world whose first start was cut short opens on the next start (rv-20261226t0049z cluster 1; from lpw-17 TORNFIRSTKEY)
`touches: desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/e2e/server.spec.ts`
`after:` lpw-50 · source: lpw-17 · residual: R-lpw-17-TORNFIRSTKEY
`category: data-integrity · severity: MED`

type: feature · tier: routine · size: S
closes: R-lpw-17-TORNFIRSTKEY

Measured at `7187ded3`; line numbers restated at lpw-50's head `faca1477` (monster-realm#1105):

- The host makes its key pair in the world's `keys/` directory on its first start
  (`desktop/electron/src/host.ts:167-168`). If it is stopped between the two files, it finds half a
  pair on the next start and refuses: "Unable to read private key for JWT token signing". No later
  start repairs it, so the player's new world never opens.
- Seen on master CI run 51867979569, attempt 1, in the test at `desktop/e2e/server.spec.ts:1480`;
  attempt 2 passed. The test is right: do not retry or loosen it.
- `beforeHost` already treats a world with no recorded module as an unfinished creation and removes
  its `data/`, but not its `keys/` (`desktop/electron/src/worlds.ts:959-961`).
- The owner token is the first thing kept that those keys signed. It is written only after the host
  has answered (`desktop/electron/src/worlds.ts:909-914`), so while there is no module and no owner
  token, nothing depends on the keys and removing them loses nothing. The TLS certificate and the
  invites use a key of their own, and a backup refuses a world that never started.
- With an owner token on file the keys must stay. A test already pins that: "removes the data of an
  unfinished creation before the host starts" (`desktop/electron/src/worlds.test.ts:1169-1178`).
  Decide it by whether the token file exists, not with `readOwnerToken`, which throws on a file it
  cannot use (`desktop/electron/src/worlds.ts:455-460`): an unusable token must keep the keys too.
- The doc comment above `worldSteps` says what is removed (`desktop/electron/src/worlds.ts:819`) and
  changes with it.
- `worldSteps` has two callers, the Electron app (`desktop/electron/src/main.ts:707`) and the
  standalone server (`desktop/electron/src/server.ts:603`), by CodeGraph and `git grep` alike. The
  one change covers both.
- lpw-50 (merged) signs a nonce with `keys/id_ecdsa` before the gate forwards anything
  (`desktop/electron/src/host.ts` `holdsKeys`): a key file it cannot use refuses the opening with a
  message of its own. The keys are still made by the host, so this slice's place is `beforeHost`.

EARS:
- **C1.1** WHEN a world with no recorded module and no owner token is opened, THE SYSTEM SHALL remove
  its `keys/` directory with its `data/` before the host starts, so the host makes a new pair; and
  WHEN an owner token or a recorded module exists, THE SYSTEM SHALL leave `keys/` as it is. Tests:
  - `worlds.test.ts`: with no module and no owner token, `beforeHost` leaves no `keys/`, for a
    directory holding only `id_ecdsa.pub`, only `id_ecdsa`, or both.
  - `worlds.test.ts`: with an owner token and no module, and with a recorded module, `keys/` keeps
    its exact files.
  - `server.spec.ts`: a created world whose `keys/` holds only `id_ecdsa.pub` opens on the real host.
    This is the failure above without its race.
Tests: `worlds.test.ts` in the desktop suite, `server.spec.ts` in the desktop e2e suite.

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

### rb-165 — the release and CI checks look at what they claim to (rv-20261213t1116z cluster 2; from lpw-37 NOTE06009C)
`touches: justfile, justfile.test.mjs, evals/client-surface-privacy.eval.mjs, ARCHITECTURE.md, docs/local-play.md`
`after:` — · source: lpw-37 · residual: R-lpw-37-NOTE06009C
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-37-NOTE06009C, R-wr261127-a-NOTE5623D1, R-lpw-43-NOTE4D9A1A

Measured at `38920c20`:

- `module-definition` (`justfile:293`, in `just ci` at `justfile:14`, and run by CI at
  `.github/workflows/ci.yml:80`) builds the no-feature module and reads only its definition.
  `module-profile` (`justfile:162`) already prints an artefact's `profile=` and
  `enforces_ownership=` lines from its `mr_build_profile` section. `release-module` already checks
  its artefact's profile, but nothing checks the profile of the no-feature build in the real tree.
  `justfile.test.mjs` runs `module-definition` end to end over hand-made artefacts
  (`justfile.test.mjs:1043`).
- The `official_build` tests compile only under `official` without `world`
  (`server-module/src/world_binding_tests.rs:2758`). `test` (`justfile:32-48`), which CI runs as
  `just test` (`.github/workflows/ci.yml:51`), runs the `open_join`, `dev_reducers`,
  `load_test_zones` and `dev_issuers` sets only. `ARCHITECTURE.md:968-971` gives the command that
  runs them and says that no run of `just ci` includes it.
- `HIDDEN_TYPES` (`evals/client-surface-privacy.eval.mjs:81`) lists neither `WorldEgress` nor
  `HostCheckSchedule`, the two private row types lpw-43 added. The module's own tests already prove
  both tables private.
- `docs/local-play.md:592` describes what `just ci` checks of the no-feature build.

Criteria:

- **C2.1:** WHEN `just module-definition` builds the no-feature module, THE SYSTEM SHALL refuse an
  artefact whose build profile is not `profile=default` with `enforces_ownership=true`, naming the
  profile it found, and SHALL pass master's build as it does today.
- **C2.2:** WHEN `just test` runs, THE SYSTEM SHALL also run the `official_build` tests of
  `server-module/src/world_binding_tests.rs` on a build with only the `official` feature.
- **C2.3:** WHEN the client-surface privacy eval runs, THE SYSTEM SHALL treat `WorldEgress` and
  `HostCheckSchedule` as hidden types, so that a binding exposing either fails the eval.

Tests:

- `justfile.test.mjs`: `module-definition` over an artefact whose `mr_build_profile` says
  `profile=open_join` or `enforces_ownership=false` exits non-zero and names the profile. Over a
  default-profile artefact it passes.
- C2.2 adds no test over the recipe's text (a source-text scan protects no category,
  `standards/testing-tdd.md`): `just test`'s own output names the `official_build` tests it ran, and
  the review reads the recipe diff.
- `evals/client-surface-privacy.eval.mjs`: `just eval` stays green with both names in
  `HIDDEN_TYPES`, and a fixture binding that names `WorldEgress` from a public surface makes the
  eval fail.
