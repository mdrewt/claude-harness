# lpw-42 plan — one character per account in a world, whatever the client

Spec: `specs/monster-realm-v2/M-local-play.spec.md` § lpw-42 (lines 865-884). Design SSOT: the game's
`docs/refactors/account-checks.md` §5.3 and §5.4. Builds on lpw-23 (`server-module/src/account_checks.rs`,
`store_redeem`) and lpw-41 (`Fixture::run_procedure`, `HttpQueue`).
Worktree: `projects/monster-realm/.claude/worktrees/lpw-42`, branch `slice/lpw-42`, base `7115d0e2`.

## 1. What is built

### 1.1 Schema (`account_checks.rs`, which alone declares and writes it)

```rust
/// An identity a character was moved away from, and when. PRIVATE.
#[spacetimedb::table(accessor = world_move)]
pub struct WorldMove { #[primary_key] pub identity: Identity, pub moved_at_ms: i64 }

#[spacetimedb::view(accessor = my_world_move, public)]
fn my_world_move(ctx: &ViewContext) -> Option<WorldMove>      // the sender's own row
```

`schema::DATA_LIFECYCLE_MANIFEST` gains `world_move`: `Erase`, `exportable: true`.
`PROTOCOL_VERSION` 7 -> 8 (`MIN_CLIENT_PROTOCOL` stays 7: a new view breaks no older client); bindings,
`wireContract.json` entry 8, both baselines regenerated.

### 1.2 The redeem transaction (`account_checks::store_redeem`)

One transaction, after the HTTP wait, reading every row it decides on again. `who` is the identity the
ticket is redeemed for (the caller, or the relay's `who`); `from` is another identity holding the
answered handle.

1. `redeem_gates` and the answered-name check, as built.
2. The handle is free, or `who` holds it: as built (lpw-23).
3. `from` holds it (in this order, each a refusal that aborts the transaction):
   - the answered `name` cannot carry a move -> `REJECT_HANDLE_HELD` (lpw-42.5). A name carries a move
     when it starts with `spki:` or `dns:`. An `ip:` name never does here; lpw-43 adds "confirmed".
     Pure seam: `fn name_carries_move(name: &str, ip_confirmed: bool) -> bool`, the three cases of
     lpw-42.5; the shell passes `false`.
   - `who` holds a row under another handle -> `REJECT_IDENTITY_HOLDS_ANOTHER` (as built).
   - `accounts::owns_character(tx, who)` -> `REJECT_CALLER_OWNS_CHARACTER`
     ("this identity already plays a character here", the design's text) (lpw-42.3).
   - `from` or `who` is in a battle or a trade, or `from`'s account is pending deletion ->
     `REJECT_MOVE_NOT_NOW` ("this character cannot change clients right now"). One reason for all
     three so the answer is no oracle on the other identity's state (lpw-42.3).
   - the owner-under-`Allowlist` list step, as built.
   - `accounts::move_character(tx, from, who)`; an `Err` (a broken monster twin) ->
     `REJECT_MOVE_FAILED`, transaction aborted.
   - the handle's row is updated in place: `identity: who`, the answer's `entitled`, `checked_at_ms: now`;
     `is_host` stays with the handle. `from`'s armed `recheck_schedule` row is deleted.
   - `world_move {identity: from, moved_at_ms: now}` is written (delete-then-insert).
4. On every success: `who`'s `world_move` row, if any, is deleted (lpw-42.2: the next check-in).

A handle whose holder owns no character is still re-pointed and still leaves a `world_move` row: that
client lost the account and must be told.

### 1.3 The move primitive (`accounts::move_character(ctx, from, to) -> Result<(), String>`)

Its own primitive, not `rekey_all`: it composes the owning modules' helpers so the source keeps nothing
`owns_character` counts. Precondition (checked by the caller): `to` owns no character, so no insert can
collide.

| Rows | How | Left at `from` |
| --- | --- | --- |
| `battle_challenge` naming `from` (either side) | `pvp::erase_pvp_rows(from)` | none |
| `monster`, `monster_pub` | `monster_mgmt::rekey_monsters` (fallible) | none |
| `pending_evolution_notice` | `evolution::rekey_evolution_notices` | none |
| `inventory` | `inventory::rekey_inventory` | none |
| `player_quest`, `player_dialogue_state`, `player_conversation` | `npc::rekey_npc_state` then `npc::erase_npc_state(from)` (the re-key leaves a marker row; the erase removes it and the transient conversation) | none |
| `heal_cooldown` | `raising::rekey_heal_cooldown` | none |
| `player_wallet` | `economy::rekey_wallet` then `economy::erase_wallet(from)` (the re-key zeroes in place) | none |
| `profile`, `leaderboard_top` | NEW `ranking::move_profile(from, to)`: the whole row (name, rating, wins, losses) re-keyed, membership rescanned | none |
| `player_formation` | `schema::rekey_formation` | none |
| `player_handle` | `onboarding::rekey_handle` | none |
| position and presence | NEW `movement::move_position(from, to)` (below) | none |
| `export_bundle` | `privacy::purge_export_bundles(from)` (a snapshot of the moved character; silent, a transaction body logs nothing) | none |

`movement::move_position(ctx, from, to)`: when `from` has a `player` row (it is in the game), the
character's live zone, tile and facing become `to`'s `last_position` row (`save_last_position(to, entity)`),
and `from`'s `character`, `move_intent` and `player` rows are deleted, `player` last. Otherwise `from`'s
saved `last_position` row is re-keyed. `to`'s next `join_game` starts there. `from`'s later
`on_disconnect` finds no `player` row and writes nothing of the character (lpw-42.4); `lib.rs` is unchanged.

`accounts::owns_character(ctx, id)` = a `player` row or `account_has_game_data`.
`accounts::in_battle_or_trade(ctx, id)` = `guards::is_in_ongoing_battle` or any `guards::offers_of` or any
`guards::sessions_of`.

Stays under `from`, by decision: its `world_move` row; finished battles and their rows (`battle`,
`battle_summary`, the tactical children until their 24 h sweep, and `playtest_event`, 7-day telemetry of
those battles, as the guest claim leaves it); what is about the identity's own connection and admission,
not the character (`player_session`, `world_admission`, `world_admission_attempt`, and the attestation-era
`world_binding` and `world_bind_nonce` that entitle nobody).

### 1.4 Deletion and export (lpw-42.6)

`account_checks::erase_world_account` also deletes the identity's `world_move` row (find, then delete:
the native host reads an unregistered table as empty and aborts on a write to one), so the cascade, the
claim, the unbind and the owner's drop all take it. Its answer stays "a `world_account` row went". `privacy.rs` gains the `world_move` exporter (`account_checks::move_of`).
`evals/account-e2e.eval.mjs`: transcription 65 -> 66 entries, one seeded `world_move` row for the subject.

## 2. plan-delta (each is one line in the PR body)

- Presence is not re-keyed: the live position is carried to the destination's `last_position` and the
  source's presence rows are deleted. Measured reason: `guards::authorize_move` refuses `seq <=
  move_intent.last_input_seq` (guards.rs), so a re-keyed live character would refuse the new client's
  inputs until its counter passed the old client's; a relay's `who` is not connected, so a re-keyed
  `player` row would be a character nobody's disconnect removes; and lpw-24.1 calls `join_game` after
  `check_account`, which a re-keyed `player` row answers "already joined". The design's "the `player` row
  included" is met as: no `player` row stays behind, and its handle, name source and position carry.
- `playtest_event` rows stay under the source (see 1.3). Spec note filed.
- A source whose account is pending deletion is refused (not in the EARS): the cascade keyed on that
  identity must still find the character.
- `ranking.rs` widened (mr-touches): `rekey_profile` tombstones the source row in place and carries no
  name, and no helper removes a `profile` row.
- The cost of one move is recorded as datastore row writes on the native test host. A procedure cannot
  reach a local account service (the host refuses loopback), so no wall-clock figure of a published
  module is available here.

## 3. What this slice does not do

- lpw-43: the confirmed `ip:` name (`name_carries_move` is the seam), `set_host_identity`.
- lpw-24: the client's reading of `my_world_move`.
- `store_recheck` is unchanged: a re-check carries no ticket, so it moves nothing (the two-rows-one-account
  state after a key rotation stays as lpw-23 note n2 (3) left it).
- Stale "called only from" doc lines in `npc.rs`, `economy.rs`, `pvp.rs`, and `lib.rs`'s module comment
  ("procedures write that module's tables and the host's allowlist") are outside `touches:`; filed as a note.

## 4. Tests (tester, opus; red on the skeleton)

Suffix `_lpw42_N`. Ledger CHECKs run `cargo nextest run --locked -p monster-realm-module -E 'test(/_lpw42_N$/)'`.

- `account_checks_tests.rs` (through `check_account_under` / `check_account_for_under`, HTTP stubbed):
  42.1 every character table moves and the source holds nothing `owns_character` counts, handle re-pointed,
  `world_move` written, finished battle rows untouched; 42.2 the move back and the row's deletion; 42.3 each
  refusal changes nothing (caller owns a character; either identity in a battle; either in a trade offer or
  session); 42.4 a connected source (live position carried, presence gone); 42.5 an `ip:` name moves
  nothing, `spki:` and `dns:` move; 42.6 `my_world_move` answers the sender's own row alone. The two
  lpw-23 tests that pinned "a held handle is refused" are revised to the new rule.
- `movement_tests.rs`: `move_position` live and saved. `ranking_tests.rs`: `move_profile`.
- `lifecycle_tests.rs`: 42.4 the source's `on_disconnect` after a move writes no `last_position`, `player`,
  `character` or `move_intent` row.
- `accounts_tests.rs`: `move_character` over a fully seeded source; the cascade and the claim erase
  `world_move`; manifest and exporter pins. `privacy_tests.rs`: the export carries `world_move`.
- `privacy_enforcement_tests.rs`: the procedure write roster; `world_move` private and `my_world_move`
  its one read path in the generated definition.
- One cost test pins the per-table write counts of a move of a full collection; `docs/local-play.md`
  records them.

## 5. Risks

- A pin outside `touches:` that counts call sites of `erase_wallet`, `erase_npc_state` or `erase_pvp_rows`.
  Measured at the first full run; a red one is a widen request or a re-plan.
- The native host aborts a test that reaches an unregistered table: every fixture that runs the cascade,
  the claim or a check registers `world_move` (all are in files of this slice).

## 6. Plan review (reviewer + red-team), closed here

Planned in:
- After a move the source could `join_game` again where a token or an open build entitles it, and be
  granted a second starter and kit (red-team CRITICAL-1, reviewer MED-2). `join_game` refuses a caller that
  holds a `world_move` row: `account_checks::require_not_moved(ctx, reducer)`,
  `REJECT_CHARACTER_MOVED` ("this character is playing on another client; sign in again to play here").
  The check is a read, placed in the reducer after `require_entitled`.
- `move_profile` deletes and re-inserts a `profile` row, which the code documents as never deleted:
  `docs/DECISIONS.md` gains the entry, and the `profile` doc and manifest basis in `schema.rs` and the
  module comment of `ranking.rs` are reworded (reviewer HIGH-1). It inserts `Profile { identity: to, ..row }`
  and never calls `get_or_init_profile` (reviewer LOW-8).
- The lpw-42.1 test is driven by `DATA_LIFECYCLE_MANIFEST`: every `Erase` and `Anonymize` table has a
  stated policy (moved, cleared, refused, stays with a reason), so a table added later fails until
  classified (reviewer MED-3).
- "Change nothing" in lpw-42.3 excludes `world_check_budget`, charged by the transaction before the
  request (reviewer LOW-5). The caller-in-a-battle case is seeded with no `player` or monster row, or it
  is refused as owning a character (reviewer LOW-12).
- The comments of `account_checks.rs` that lpw-42 makes false are rewritten (reviewer LOW-6).

Answered, not built:
- The owner's relay moves a character to the `who` it names (red-team HIGH-4). Kept: a browser's fresh
  identity in a `Password` or `Allowlist` world reaches the world only through the relay (design 5.1), so a
  relay that could not move would lock a returning player out. The owner already holds the database.
- `unbind_world_account`, `drop_world_binding` and the guest claim free a handle whose identity keeps its
  character, so a later check-in from a fresh identity starts a second character (red-team HIGH-2, HIGH-3).
  `world_binding.rs` is outside `touches:` and lpw-42.3 says a caller that owns a character is refused.
  Filed as a follow-up note.
- A per-handle cooldown against ping-pong moves (red-team MED-5), a `world_move` sweep (LOW-9), a
  deletion requested at a moved-away identity (MED-7): filed as notes; the cost is recorded in the docs.
- A partner standing beside the source can hold a trade session open against a move while the source's
  client is connected (red-team MED-6): lpw-42.3 says a trade refuses; the legacy offer flow is retired
  (`trading.rs` `LEGACY_TRADE_RETIRED`), so no new offer can pin. Noted.
