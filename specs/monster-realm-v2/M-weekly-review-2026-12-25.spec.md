# M-weekly-review-2026-12-25 — weekly defect hunt follow-ups

Status: authored by the weekly review, pinned @ 1cda05c505a3d3f093818e4bb6e9325f861ef781
(2026-12-25); elaborate via `milestone-loop-prompt.md` when reached if gates ceremony is
still needed.
Depends on: nothing queued. `wr261225-a` touches `desktop/electron/src/worlds.ts`, which open PR
monster-realm#1094 (`lpw-18`) also edits: launch it after that PR merges or closes (`mr-touches`
serialises it). `wr261225-c`'s client files may be re-pointed by `mr-touches` where open PR
monster-realm#1088 (`wr261204-z`) or a later `st-*` extraction moves the cited code.

Problem/intent: the 2026-12-25 review found one defect the loop missed — the Electron shell
treats any different module as an upgrade, so an older build silently publishes its older module
and content over a world a newer build last played, and the next real upgrade overwrites the only
copy of the newer data (two lenses found it independently; a verifier confirmed it). It also
re-verified two MED gameplay residuals worth building now: party edits during a battle dodge the
whiteout, and a cross-zone whiteout drops the lost battle's result with no word to the player.
Four slices; `-c` and `-d` share files, so `-d` follows `-c`.

## Slices

### wr261225-a — a world last played on a newer build is refused, not downgraded
type: feature · tier: hard · size: M
category: data-integrity · severity: MED
Residuals: R-weekly-review-2026-12-25-F1, R-wr261225-a-NOTE4E34CF
touches: desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/build.mjs, desktop/launcher/src/worldList.ts, desktop/launcher/src/worldList.test.ts, desktop/e2e/worlds.spec.ts, desktop/electron/src/main.ts, desktop/electron/src/openToFriends.ts, desktop/electron/src/openToFriends.test.ts, desktop/e2e/friends.spec.ts, docs/DECISIONS.md, docs/local-play.md

- Supervisor (2026-12-25), after `lpw-18` (monster-realm#1094) and `lpw-14` (#1096) merged; the line
  numbers below are 1cda05c5's, so find each place by symbol. `parseWorldState` also knows
  `access`, `recordAccess`, `touchPlayed` and `admitPlayer` rewrite `state.json` from the parsed
  state (each must keep the ordinal), the publish is `published` inside `worldSteps`, and a world is
  also started by "Play and open to friends" (`openListed(id, true)`), which must meet the same
  refusal. `openToFriends.test.ts` and `friends.spec.ts` are in `touches:` because they build
  module records and world states; edit them only where the new field makes them fail to compile
  or run, or for a.5.
- Supervisor (2026-12-25), after the first build parked on the kill criterion (monster-realm#1097,
  a.1 to a.4 built and green): the kill criterion stands as written, over the world's whole
  directory, and a.5 states it as a criterion. Two steps of an opening write before `worldSteps`
  refuses: the certificate (`withWorldCert`, and `openRefusal` from the friends panel) and the stop
  of a host a dead shell left (`openWorld`, which removes `host.json`). `main.ts` and
  `openToFriends.ts` joined `touches:` for it. Neither is in open PR monster-realm#1088: `mr-touches`
  refused them only because it reads that PR's file list in part.

**F1 (data-integrity, MED).** EARS:
- **wr261225-a.1:** WHEN a world is opened and its `state.json` records a data ordinal greater
  than the running build's, THE SHELL SHALL refuse to open it with `CANNOT_OPEN` and a message that
  the world was last played on a newer version of the game, before any copy, publish or content
  sync, leaving `data/`, the backup and `state.json` byte-for-byte unchanged.
- **wr261225-a.2:** WHEN the build writes `module.json`, THE BUILD SHALL record, beside `sha256`, an
  ordinal that rises with every release, including a release that changes only reducer logic or
  only content (CONTENT_VERSION alone does not order a logic-only release); and WHEN a world's
  module is recorded (create, and the end of an upgrade), THE SHELL SHALL record that ordinal in
  `state.json` in the same atomic write.
- **wr261225-a.3:** WHEN `state.json` carries no ordinal (a world from a build before this slice),
  THE SHELL SHALL treat it as older than any build that records one, so today's upgrade path is
  kept for it.
- **wr261225-a.4:** WHEN the ordinals are equal and the hashes differ, THE SHELL SHALL keep today's
  behaviour (it is a rebuild of the same release, not a downgrade).
- **wr261225-a.5:** WHEN a world whose recorded ordinal is greater than the running build's is
  opened, from the plain button or from "Play and open to friends", THE SHELL SHALL refuse it before
  any step that writes in the world's directory or stops a process, so that a world with no usable
  certificate gains none and a `host.json` a dead shell left stays, with the host it names still
  running.

Evidence @ 1cda05c5: `desktop/electron/src/worlds.ts:47-58` (`WorldState` is `name`, `module`,
`lastPlayed`, `upgrading?`, `player?` — no ordering value; `parseWorldState` at `:116-118` refuses
any other key); `desktop/electron/build.mjs:103-104` writes only `sha256` and `profile` into
`module.json`; `worlds.ts:680` `if (state.module !== embedded.sha256) await copy();` with `copy()`
dropping the previous backup at `:654-655` (`await files.removeTree(backup); await
files.rename(partial, backup);`); `:685` `if (state.module === embedded.sha256) return;` then
`:709-712` mark `upgrading`, `upgradeDatabase`, `syncContent`, record the module. `publish.ts:293-322`
asks `pre_publish` and requires `AutoMigrate`, comparing no versions; `server-module/src/content.rs:39`
re-seeds on any `content_version != CONTENT_VERSION` (equality, not order), rewriting species, skill,
item, shop, type-chart and evolution rows and re-deriving every monster's stats with `current_hp`
clamped (`content.rs:282-329`); `server-module/src/module_info.rs:15-35` overwrites the protocol
numbers whenever they differ. The client protocol check (`client/src/net/protocolCheck.ts`, DECISIONS
"protocol numbers") runs after publish and sync and matches the older pair. DECISIONS "A world's
upgrade is undone from a copy, by one file's say" (`docs/DECISIONS.md:2816-2843`) keys on a record that
"differs" and does not address a downgrade.

Impact: a player who opens their world on an older install (a rollback, a beta-branch switch, a
second install on the same app data) gets old rules and content with no notice; returning to the
newer build then replaces the one backup with the downgraded data. Limits (verifier): a schema the
host cannot auto-migrate back is refused and restored; a host-version bump refuses earlier (but
`copy()` has already replaced the backup by then — a.1's refusal before `copy()` also fixes that).

Fix: the builder picks the ordinal's source (a release sequence constant the release process bumps,
or a pair with CONTENT_VERSION) and records the choice by amending the DECISIONS entry above in
place; `parseWorldState` accepts the key as optional. Test sketch (`worlds.test.ts`): state at
module B with ordinal N+1, embedded module A with ordinal N; `beforeHost` refuses, no `session` /
`upgradeDatabase` call, files unchanged. Land it before the first distributed build: older builds
already list a world carrying an unknown key as unreadable rather than downgrade it.

Kill criterion: **SAFETY** — a.1's refusal leaves the world's files unchanged (any write in the
refused path parks the slice).

Build note (wr261225-a): Nothing checks that a release raised RELEASE_ORDINAL
(desktop/electron/build.mjs:26). A release that keeps the last release's number is read as a rebuild
of it (wr261225-a.4), so between those two releases the older build still publishes over a world the
newer one played. A release gate needs the justfile or CI, outside this slice's touches: refuse to
package a world build whose ordinal is not greater than every released ordinal while its module hash
differs from theirs.

Build note (wr261225-a): Two steps outside worlds.ts run before worldSteps' beforeHost refuses a
world from a newer release: a world with no usable certificate gets one written under tls/
(desktop/electron/src/worldCert.ts:196 from the plain button,
desktop/electron/src/openToFriends.ts:86 from the friends panel), and a host a dead shell left
running is stopped and host.json removed (desktop/electron/src/host.ts:563), which may let that host
write under data/ as it stops. wr261225-a.1 names data/, the backup and state.json, which the shell
itself leaves unchanged; moving the refusal ahead of both steps needs worldCert.ts, openToFriends.ts
and host.ts.

Build note (wr261225-a): An older build meets a state.json that a later release gave a new key or
value as a world that cannot be read, not as one last played on a newer version: parseWorldState
refuses the unknown key before the ordinal is looked at (desktop/electron/src/worlds.ts:128), and
the list refuses to open an unreadable world before the opening's steps run
(desktop/electron/src/bridgeHandlers.ts:333). The world is safe (nothing opens it) and Delete is
still offered. Saying 'newer version' there needs bridgeHandlers.ts and the launcher's WorldSummary.

Build note (wr261225-a): structure: desktop/electron/src/worlds.ts :: worldSteps — the refusal of a
newer release's world, the restore of an unfinished upgrade, the copy before an upgrade, the
creation and the upgrade publish with their records, and the reset of the friends rule

Build note (wr261225-a): The kill criterion says 'any write in the refused path parks the slice';
wr261225-a.1 names data/, the backup and state.json. The build reads the criterion as a.1's three,
which worldSteps leaves untouched (unit tests compare the whole worlds and backups roots; the e2e
compares the whole world directory). The certificate step and the stop of a leftover host run
earlier, in files outside the touches.

Build note (wr261225-a): A build whose own module record cannot be read (module.json missing,
damaged or with no usable ordinal) has no ordinal to compare, so newerRefusal
(desktop/electron/src/worlds.ts) answers nothing and the opening goes on as it did before
wr261225-a.5: openWorld stops a host a dead shell left and removes host.json
(desktop/electron/src/host.ts stopRecordedHost), withWorldCert and openRefusal make a missing
certificate, and only then does worldSteps' beforeHost refuse with the module record's own words.
That holds for every listed world of such a build, a newer release's among them. Such a build can
open no listed world at all, so openListed and openRefusal could answer the module record's refusal
before anything starts, as the create handler already does (main.ts, 'Checked before a directory is
made'). Found by the a.5 red-team (INFO); not a.5's case, which needs a recorded ordinal greater
than the build's.

### wr261225-b — the party cannot be rearranged during a battle (pulled)
type: feature · tier: routine · size: S
category: gameplay · severity: MED
Absorbs residuals: R-wr261204-k-NOTE9A78A4
touches: server-module/src/monster_mgmt.rs, server-module/src/monster_mgmt_tests.rs

**R-wr261204-k-NOTE9A78A4 (gameplay, MED, age 19.8d).** EARS:
- **wr261225-b.1:** WHEN `set_party_slot` is called by a player in an ongoing battle (wild or PvP,
  either role), THE SYSTEM SHALL refuse with `Err` through `log_reject` and write nothing.

Re-verified @ 1cda05c5: `server-module/src/monster_mgmt.rs:89-129` runs `require_admitted`,
`require_not_deleting`, `require_owner`, `reject_if_monster_in_trade` and
`game_core::check_party_slot`, then `m.party_slot = slot;` (`:128`) — no battle check. The battle
snapshots its roster (`tactics.rs:2015` `party_monster_ids: party_ids.clone()`; deploy checks the
snapshot at `tactics.rs:2497`), but the whiteout reads the live party (`raising.rs:478-487`,
`lead_party_ids(...)` then "any `current_hp > 0`"), so slotting a healthy boxed monster mid-battle,
or boxing the whole party, dodges the whiteout. No DECISIONS entry permits party edits in battle.

Fix: after the ownership check, `if guards::is_in_ongoing_battle(ctx, me)` (`guards.rs:700`, both
roles, wild and PvP; already used by raising, economy, npc and pvp) refuse via `log_reject`. Do not
use `accounts::in_battle_or_trade` — `set_party_slot` deliberately allows session trades
(comment at `monster_mgmt.rs:100-104`). Host tests beside the existing `set_party_slot` cases
(`monster_mgmt_tests.rs:502-569`): refused in a wild battle and in a PvP battle, row unchanged;
accepted again after the battle ends.

Kill criterion: **SAFETY** — b.1 (a refused call writes nothing).

Build note (wr261225-b): A monster received through a trade session can enter the party during the
receiver's battle and dodge the whiteout (R-wr261225-b-NOTE658E57).

### wr261225-c — a cross-zone whiteout keeps the lost battle's result on screen (pulled)
type: feature · tier: hard · size: S
category: gameplay · severity: MED
Part of R-wr261204-k-NOTE516E09; `wr261225-d` closes it.
touches: client/src/shell/battleFrame.ts, client/src/shell/battleFrame.test.ts, client/src/shell/movement.ts, client/src/shell/movement.test.ts, client/src/main.ts, client/src/main.battle-reseed.test.ts, client/src/main.dispatch.test.ts, client/e2e/whiteout-zone.spec.ts, ARCHITECTURE.md
after: []

Split 2026-12-26: this slice is c.1, which is client code only. Telling the player about the whiteout
(c.2) needs a schema change and is `wr261225-d`.

**R-wr261204-k-NOTE516E09 (gameplay, MED).** EARS:
- **wr261225-c.1:** WHEN a lost battle's whiteout relocates the player to another zone, THE CLIENT
  SHALL keep that battle's results panel (and any result still held for playback) on screen until
  the player dismisses it, exactly as a same-zone whiteout does.
- **wr261225-c.3:** WHEN the player has dismissed a battle's result and then changes zone, THE CLIENT
  SHALL NOT show that result again, AND WHEN the connection is replaced, THE CLIENT SHALL still treat a
  battle already finished at first sight as dismissed, as today.

Read again at `2c3dc866`:

- The server whites out last in the finishing path (`white_out_if_fainted`, `server-module/src/raising.rs`,
  through `request_relocation`), and the zone tick applies it in a later batch.
- `commitZoneSwitch` (`client/src/shell/movement.ts`) calls `resetPredictionState`, which calls
  `resetBattleFrame` (`client/src/shell/battleFrame.ts`). That clears `dismissedBattleId` and
  `battleSynced`, so the next `refreshBattle` meets a finished battle at "first sight", and
  `decideBattleOverlay` (`client/src/ui/battleModel.ts`) dismisses it.
- `resetBattleFrame` also resets and hides the tactical shell and clears `resultsAwaitDrain`. A
  result that waits for the playback is lost there, so keeping the two latches alone is not enough:
  the playback under way keeps its shell and its log across a zone switch.
- `resetPredictionState` has two callers: `commitZoneSwitch`, and `onReconnect` in `client/src/main.ts`. The
  battle state is dropped on the reconnect only.
- The only healer is in zone 0 (`game-core/content/heal_locations/000-core.ron`) and zone 1 has wild
  encounters (`game-core/content/encounters/000-core.ron`), so a lost wild battle in zone 1 is the case.

Tests: `battleFrame.test.ts`'s tests of `resetBattleFrame` pin what a reconnect drops, and they stay as
the reconnect's. `ARCHITECTURE.md` says `resetPredictionState` calls `resetBattleFrame` "on a reconnect and
on a zone switch": corrected with the code.

Kill criterion: **SAFETY** — c.1 (a cross-zone whiteout's results panel is still shown after the
zone switch, proved by a client test and an e2e).

Build note (wr261225-c): A battle finish and a zone change applied in one client batch emit no
battleEnd on the DEV event ring: the zone switch re-baselines the battleStart/battleEnd latch
(resetEmitLatches, client/src/shell/movement.ts resetPredictionState) before stepBattleEmit
(client/src/shell/session.ts) reads the finished battle. It is so on master too and wr261225-c keeps
it, as its brief says to keep that latch reset; the usual whiteout arrives in a later batch and is
not affected. Now that the battle frame survives a zone switch, the spec could say whether that
latch should survive it as well; client/src/ui/battleEmitModel.ts:94 and
client/src/net/serverClock.ts:282 describe the zone switch's part in words that fit the reconnect
only.

### wr261225-d — the results panel says when the party whited out (pulled)
type: feature · tier: hard · size: M
category: gameplay · severity: MED
Absorbs residuals: R-wr261204-k-NOTE516E09
touches: client/src/shell/battleFrame.ts, client/src/shell/battleFrame.test.ts, client/src/tactics/results.ts, client/src/tactics/results.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/net/store.ts, client/src/ui/battleEmitModel.ts, client/src/net/serverClock.ts, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, server-module/src/schema.rs, server-module/src/raising.rs, server-module/src/raising_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, evals/baselines/table-schemas.json, docs/DECISIONS.md, ARCHITECTURE.md
after: [wr261225-c]

Serial: it changes the schema, so it launches with nothing else in flight.

- **wr261225-d.1:** WHEN the server has whited the player out, THE CLIENT SHALL say so on the
  results panel ("You whited out — your party was healed at <place>", en and fr catalogs), and
  SHALL NOT say it after a loss that did not white the player out.

Since `wr261225-c` (monster-realm#1112) a zone switch keeps the battle frame and only `onReconnect`
resets it, so the results panel is still up, or still waiting for the playback, when the whiteout
moves the player to another zone. The line is shown there too.

From `-c`'s note n1: the comments at `resetBattleEmit` (`client/src/ui/battleEmitModel.ts`) and
`forgetWindows` (`client/src/net/serverClock.ts`) fit the reconnect only. Correct both to cover
the zone switch: comments, no code. The battleStart/battleEnd latch still resets on a zone switch, so
a finish and a zone change in one client batch leave no battleEnd in the session event ring. That
stays as it is.

Read at `2c3dc866`: a truthful signal needs a schema change. The server heals in the finishing
transaction and the trigger is the party's state, not the outcome, so "defeat means whited out" is only a
guess. The whiteout is recorded in the private `move_intent.pending_relocation` and a log line. One
inside a zone publishes no event, and one onto the tile the player already stands on changes nothing
the client can see. DECISIONS "A fainted party whites out: a free heal, and a relocation only the tick
applies" covers the server only.

The builder chooses how the client learns it (an additive column, or an event, written by
`white_out_if_fainted`: new columns at the end with `#[default]`, `just gen`, the publish-over-data
proof). That choice is internal design, recorded in DECISIONS. The touches above are the likely
set; the plan phase widens them to the table it picks. The signal is readable by the player it
concerns and by nobody else, unless the row it sits on is already public.

Kill criterion: **SAFETY** — d.1 (no whiteout line after a loss with a conscious party member).

Build note (wr261225-d): The whiteout line is on the results panel, so a player who gets no results
panel is never told: one who was disconnected when the battle finished (the finish whites them out
and saves the destination; on rejoining, decideBattleOverlay in client/src/ui/battleModel.ts
dismisses a battle that is already finished at first sight), and one whose opponent's account
deletion ended the battle (the cascade erases the battle_tactical row in the finishing transaction,
server-module/src/accounts.rs erase_tactical_rows). Both players find themselves at the healer with
a healed party and no word why. The signal for the first case is still on the tactical row for 24
hours; the second has none left.
