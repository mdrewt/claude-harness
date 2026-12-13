# lpw-32 plan — built; PR 903 open, finish phase done (2026-11-27)

Base: `origin/master` fb5cea26. Worktree `.claude/worktrees/lpw-32`, branch `slice/lpw-32`, head
eb583d8d, PR https://github.com/mdrewt/monster-realm/pull/903. The four acceptance gates are met
with evidence. The resume brief put `evals/client-surface-privacy.eval.mjs` in the slice's set and
its four dead roster rows are deleted (f4bb40db), which cleared the blocker described below. The
lens batch ran on the built diff and its fixes are in eb583d8d. What is below is the plan as
written before the build; where the build differs, the PR body's `plan-delta:` and spec notes n2
to n4 say how.

## The blocker as measured before the build (cleared by the resume brief)

`evals/client-surface-privacy.eval.mjs` is outside `touches:` and `mr-touches` refuses it
(`TOUCHES-REFUSED lpw-32 evals/client-surface-privacy.eval.mjs — gate or loop-control file: never
self-granted, the spec declares it`). The slice cannot reach a green `just ci` without editing it.

- Its rule (C) fails a `HIDDEN_TYPES` row whose type the generated `types.ts` no longer declares
  (`evals/client-surface-privacy.eval.mjs:263-266`). `HIDDEN_TYPES` (`:78-104`) lists `BattleWild`,
  `BattleAction`, `PvpAction` and `PvpDeadlineSchedule`: the row types of the three tables the
  Contract removes, and the enum only `battle_action.action` holds.
- Probe: a sandbox copy of `evals/` and `client/src/module_bindings/` (`/tmp/lpw-32-probe.PwMFSS`).
  Untouched it passes. With those four declarations and `player`'s `lastInputSeq` deleted from the
  bindings (what `just gen` emits for the consolidated module) it prints four failures:
  `[C liveness] hidden type '<T>' is not declared in types.ts` for each of the four. The removal
  was simulated by editing the copy, not by a real regen.
- No route avoids the file: keeping a dead type declared to satisfy the row contradicts lpw-32.1
  and the Contract's removal list.

**What the spec needs:** `evals/client-surface-privacy.eval.mjs` added to lpw-32's `touches:`.
The edit it allows: delete the four `HIDDEN_TYPES` rows, and re-label the `individuality_seed`
row's `source` from `battle_wild` to `battle_wild_unit` (the field stays defined through
`BattleWildUnit`, so that row's liveness holds either way).

**Optional, same amendment (not red, so I did not ask `mr-touches`; `scripts/` is not grantable):**
`scripts/verify-release-reducers.mjs:139` keeps `pvp_deadline_schedule: 'pvp_deadline_reaper'` in
`ALLOWED_SCHEDULES`, and `scripts/verify-release-reducers.test.mjs:381` its fixture row. The list
only admits, so `just module-definition` stays green; left alone it would admit a re-added reaper.

## Files the build will need beyond `touches:` (grantable; ask `mr-touches` at the compile error)

Predicted from a repo-wide search for every retired name, not yet measured by a compiler:

- `server-module/src/guards.rs:240` calls `movement::seed_intent(&ch, Some(&player))`.
- Test files that build a `Player { last_input_seq, .. }`, a `WorldAccess { password_salt, .. }`
  or a handle on a dropped table, and are not siblings of a declared file: `tactics_tests.rs`,
  `monster_mgmt_tests.rs`, `ranking_tests.rs`, `taming_tests.rs`, `load_dev_tests.rs`,
  `npc_tests.rs`, `guards_tests.rs`, `lifecycle_tests.rs`, `trading_tests.rs`, `raising_tests.rs`,
  `economy_tests.rs`, `trading_session_tests.rs`, `content_tests.rs`, `world_binding_tests.rs`,
  `account_checks_tests.rs` (all `server-module/src/`). `evolution_tests.rs` is a sibling.
- New red tests: `game-core/src/protocol_tests.rs`, `client/src/net/protocolCheck.test.ts`.
- `ARCHITECTURE.md` is in the doc set (9 stale mentions: lines 232, 258, 311, 376-377, 390-391,
  500, 630).

## Removal list (line numbers at fb5cea26)

- `schema.rs`: `Player.last_input_seq` (:69, doc :49-53); `BattleWild` (:584-597);
  `BattleAction` (:1227-1253); `WorldAccess.password_salt/password_hash` (:1939-1940, doc
  :1930-1933); manifest entries `battle_action` (:2161), `battle_wild` (:2323),
  `pvp_deadline_schedule` (:2330); the `battle_wild` doctrine wording at :1464 and :1477; the
  `world_access` basis text near :2399. `MoveIntent.last_input_seq` (:106) stays: it is the live guard.
- `pvp.rs`: `PvpDeadlineSchedule` (:117-135), `pvp_deadline_reaper` (:980-1042),
  `disarm_pvp_deadlines` (:500-517), the `battle_action` sweep in `settle_pvp_battle` (:325-332) and
  in `erase_pvp_rows` (:488-497), the module doc (:1-31), imports (:42-48), the comment at :942.
  `apply_pvp_forfeit`, `forfeit_on_disconnect`, `SideAWriteBack::Legacy1v1` and
  `pvp_forfeit_outcome` stay: the Contract does not list them and each keeps a caller.
- `battle.rs`: the three `battle_wild` deletes (:428, :621, :732), the `disarm_pvp_deadlines` call
  (:733), comments (:421-428, :555-563, :605-620, :695-712).
- `movement.rs`: `Player` literal (:255); `seed_intent(ch)` reading `acked_seq` alone (:306-318),
  its call at :611.
- `evolution.rs`: comments at :126-128 and :221-224 name the reaper path; the scheduler still
  reaches `apply_evolution` through the deletion cascade's forfeit.
- `privacy.rs`: `json_pvp_action_into` (:434), `json_battle_action` (:949-978),
  `battle_action_is_own` (:1357), `rows_battle_action` (:1716), its `EXPORTERS` row (:1515),
  `last_input_seq` in `json_player` (:986, :1001-1002), imports (:45-57), comment :1589.
- `access.rs`: `WorldAccess` literal (:241-242), docs (:35-36, :197).
- `game-core`: `PvpAction` and `pvp_deadline_forfeit_side` with their tests in `combat/pvp.rs`,
  the re-exports in `combat/mod.rs:48` and `lib.rs:46,49`; `PROTOCOL_VERSION` 6 -> 7,
  `MIN_CLIENT_PROTOCOL` 4 -> 7 (removing a `player` column breaks entries 4, 5 and 6).
- `native_host_tests.rs`: the three table describers (:1329-1330, :1365-1366, :1397-1398, and the
  list rows :1488, :1506, :1522).
- `evals/account-e2e.eval.mjs`: the transcription string (:145), the vacuity allowlist rows and
  cap 8 -> 5 (:174-208), the queries at :3016, :3027-3036, :3187.
- Client: `just gen` (`index.ts`, `types.ts`, `player_table.ts`); `wireContract.json` entry 7 by
  `WIRE_CONTRACT_UPDATE=1`, entries 4-6 may then be deleted; the `PvpAction` comment at
  `rowConvert.ts:68`.
- Docs: `docs/DECISIONS.md` "Schema changes are additive" (:1372) and "Battles run on one engine
  at a time…" (:1143); `docs/runbooks/playtest-ops.md` (:66-67 and the wipe step).

## Contracts decided (for the tester brief)

- Marker rule, exported from `evals/battle-schema-snapshot.eval.mjs` and imported by the type eval:
  `splitConsolidation(baseline) -> { marker, entries }` (`marker` is the top-level `consolidation`
  value when it is a slice-id string, else `null` and the key stays in `entries`, so the drift
  layer reports it); `mergeBaseViolations(prev, next, appendOnly)` returns `[]` only when `next`'s
  marker is non-null and differs from `prev`'s, else `appendOnly(prevEntries, nextEntries)`.
  Drift and zoning always run. `--write` writes no marker; `--write --consolidation <slice>` writes
  it as the first key. So the next `--write` removes it, as the Contract asks.
- The eval cannot know the running slice's id: "naming this slice" is checked as "differs from the
  merge-base copy's marker". A later slice that writes a new marker passes; that is the declared
  hatch and shows in its diff.
- `pub(crate) fn seed_intent(ch: &Character) -> MoveIntent`.

## Test design and draft ledger CHECKs

- lpw-32.1: new `server-module/src/schema_tests.rs` (declared from `schema.rs`), names ending
  `_lpw32_1`, reading `fixture().module_def()`: no table `battle_action`, `battle_wild` or
  `pvp_deadline_schedule`; no schedule naming `pvp_deadline_reaper`; `player` columns exactly
  `identity, entity_id, name, online, discriminator, lead_level`; `world_access` exactly `id, rule`;
  `battle_wild_unit` present. CHECK `cargo nextest run --locked -p monster-realm-module -E
  'test(/_lpw32_1$/)'`, EXPECT the exact-count Summary line (lpw-23's ledger shape).
- lpw-32.2: new `_lpw32_2` tests (the export holds no `battle_action` section; the exported
  `player` row has exactly its six fields), with the existing delete, export and claim suites
  passing unchanged for every table that remains, and the live `account-e2e` eval.
- lpw-32.3: self-teeth cases in both evals over `mergeBaseViolations` (drop with a new marker ->
  none; drop with the same marker, with no marker, with a non-string marker -> violations), on
  fixtures of two or more entries. CHECK: one `node --input-type=module -e` that applies the same
  cases to the real working baselines and prints one verdict line.
- lpw-32.4: `protocolCheck.test.ts` tests titled `… [lpw-32.4]` calling `checkProtocol` with the
  wasm pkg's real `protocol_version()` and `min_client_protocol()` for client protocols 1 to 6
  (`'update-game'`) and for the current one (`'ok'`); a `game-core` test that
  `MIN_CLIENT_PROTOCOL > 6`. CHECK: vitest JSON report counting those and the `[lpw-4.1]` tests.
- Legacy tests: after the implementation, hand a fresh tester the compile-error digest
  (memory `schema-slice-legacy-test-adjudication-round`). Tests of a removed function go with it,
  naming the function and the surviving test.

## Stale mentions the build cannot fix inside its set (file as notes at close)

`server-module/src/trading.rs:97` (comment names `pvp_deadline_reaper`);
`ops/observability/rules/recording.rules.yml:192,236,239` and
`ops/observability/grafana/provisioning/alerting/rules.yml:189`;
`sim-harness/src/bin/mr_load_driver.rs:4060,7894` (player-row fixtures with `last_input_seq`);
`game-core/src/taming/rules_tests.rs:889,1210,1212`; `docs/refactors/combat-carried-rules.md`.
`world_admission_attempt` has no writer since lpw-20 and is not on the Contract's list: left.

## Decisions taken in the plan (for review)

1. The slice ships whole: one declared break, one wipe. No criterion is deferred.
2. `MIN_CLIENT_PROTOCOL` rises to 7 = `PROTOCOL_VERSION`; `wireContract.json` gains entry 7 and
   drops entries 4 to 6 (the spec lets entries below the floor go; no server speaks them).
3. Only what the Contract lists is removed. The 1v1 forfeit path stays, with its live callers.
4. The marker is compared with the merge-base copy's marker, not with a slice id the eval cannot
   know. The two baselines carry their markers independently.
5. The evals are patched in place and their own `selfTeeth()` carry lpw-32.3 (the spec declares
   both files; the evals set is closed, so no new eval and no test file beside them).
6. `seed_intent` loses its `player` parameter, which forces a one-line edit in `guards.rs`.
7. Test edits are the tester's, in two rounds: the new criteria first (red on master's code), then
   the legacy tests from a compile-error digest once the implementation stands.
8. `just playtest-wipe` runs only if a playtest database exists on the local host and no session
   is live; otherwise the PR records it as the step the merge owes.
