# lpw-42 tester brief — one character per account in a world, whatever the client

You write the failing tests (TDD red). You do NOT implement. You have no shell: the orchestrator
compiles and runs. Work ONLY in the worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-42`
(never the main checkout `projects/monster-realm/`). Edit only the test files your run names.

Read first: the spec `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`
lines 865-884 (lpw-42.1 to lpw-42.6) and the plan
`/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-lpw-42-plan.md` (sections 1 and 6).
Standards: `~/.claude/harness/standards/testing-tdd.md`.

A skeleton is committed: every name below exists and compiles, with inert bodies (`false`, `Ok(())`,
`None`, empty). Your tests must fail on the skeleton for the behaviour, not for a missing name.

## Contracts

### `server-module/src/account_checks.rs`

```rust
pub(crate) const REJECT_HANDLE_HELD: &str = "this account already plays here under another identity";
pub(crate) const REJECT_IDENTITY_HOLDS_ANOTHER: &str = "this identity already holds another account here";
pub(crate) const REJECT_CALLER_OWNS_CHARACTER: &str = "this identity already plays a character here";
pub(crate) const REJECT_MOVE_NOT_NOW: &str = "this character cannot change clients right now";
pub(crate) const REJECT_MOVE_FAILED: &str = "the character could not be moved";
pub(crate) const REJECT_CHARACTER_MOVED: &str =
    "this character is playing on another client; sign in again to play here";

#[spacetimedb::table(accessor = world_move)]           // PRIVATE
pub struct WorldMove { #[primary_key] pub identity: Identity, pub moved_at_ms: i64 }

#[spacetimedb::view(accessor = my_world_move, public)]  // the sender's own row
fn my_world_move(ctx: &ViewContext) -> Option<WorldMove>
// its VIEWS id for `Fixture::call_view`: `crate::native_host_tests::VIEW_MY_WORLD_MOVE` (= 20)

fn name_carries_move(name: &str, ip_confirmed: bool) -> bool   // private: reach it with `super::`
pub(crate) fn move_of(ctx: &ReducerContext, identity: Identity) -> Option<WorldMove>
pub(crate) fn require_not_moved(ctx: &ReducerContext, reducer: &str) -> Result<(), String>
pub(crate) fn erase_world_account(ctx: &ReducerContext, identity: Identity) -> bool
pub(crate) fn check_account_under(ctx: &mut ProcedureContext, profile: &BuildProfile, ticket: &str) -> Result<bool, String>
pub(crate) fn check_account_for_under(ctx: &mut ProcedureContext, profile: &BuildProfile, who: Identity, ticket: &str) -> Result<bool, String>
```

`name_carries_move(name, ip_confirmed)`: `true` when `name` starts with `spki:` or `dns:`; when it
starts with `ip:` exactly `ip_confirmed`; `false` for anything else (empty, `spki` with no colon,
`SPKI:`, a leading space). The shell passes `ip_confirmed = false`: no `ip:` name is confirmed here.

`require_not_moved`: `Err(REJECT_CHARACTER_MOVED.to_string())` when `ctx.sender()` holds a
`world_move` row, else `Ok(())`. Reads only; writes nothing.

`erase_world_account(identity)`: as built, and it now also deletes `identity`'s `world_move` row.
Its answer is unchanged: whether a `world_account` row went. Callers: the deletion cascade
(`accounts::account_deletion_reaper`), the guest claim (for the retired guest), the unbind, the owner's drop.

**The redeem transaction** (`check_account` and the owner's `check_account_for`, after the HTTP answer;
`who` is the identity the ticket is redeemed for, `from` another identity that holds the answered handle;
"now" is the procedure's timestamp). Everything below is decided from the rows as they are in this
transaction, after the wait:

1. The gates and the answered-name check as built (`REJECT_NOT_ADMITTED`, `REJECT_NOT_WORLD_OWNER`, the
   deletion gate for `who`, `REJECT_TICKET_REFUSED` for a name the world does not hold).
2. The handle is free, or `who` holds it: as built.
3. `from` holds it. Refusals, in this order, each an `Err` of the named constant that leaves every table
   as it was (the transaction aborts). `world_check_budget` is the one exception in every case: the
   transaction BEFORE the request charged it and committed.
   1. `!name_carries_move(answer.name, false)` -> `REJECT_HANDLE_HELD` (lpw-42.5).
   2. `who` holds a `world_account` row (under another handle) -> `REJECT_IDENTITY_HOLDS_ANOTHER`.
   3. `accounts::owns_character(who)` -> `REJECT_CALLER_OWNS_CHARACTER` (lpw-42.3).
   4. `accounts::in_battle_or_trade(from)` or `accounts::in_battle_or_trade(who)` or
      `accounts::is_pending_deletion(from)` -> `REJECT_MOVE_NOT_NOW` (lpw-42.3).
   5. (the owner under `Allowlist` with a full list: `REJECT_TOO_MANY_ALLOWLIST_ACCOUNTS`, as built.)
   6. `accounts::move_character(from, who)` answers `Err` -> `REJECT_MOVE_FAILED`.
   Otherwise the move runs and:
   - the handle's `world_account` row becomes `{ handle, identity: who, entitled: <answer>, checked_at_ms: now, is_host: <unchanged> }`;
   - `from`'s `recheck_schedule` row, if armed, is deleted;
   - `world_move { identity: from, moved_at_ms: now }` is stored (replacing any row `from` held).
   A holder that owns no character is re-pointed the same way and gets the same `world_move` row.
4. On every `Ok`: `who`'s own `world_move` row, if any, is deleted (lpw-42.2). A refusal deletes nothing.

The procedure's `Ok(bool)` is the answer's `entitled`, as built.

### `server-module/src/accounts.rs`

```rust
pub(crate) fn owns_character(ctx: &ReducerContext, identity: Identity) -> bool
pub(crate) fn in_battle_or_trade(ctx: &ReducerContext, identity: Identity) -> bool
pub(crate) fn move_character(ctx: &ReducerContext, from: Identity, to: Identity) -> Result<(), String>
```

`owns_character`: `identity` has a `player` row, or `accounts::account_has_game_data(identity)` (any of:
a `monster`, a `pending_evolution_notice` row, an `inventory` row, a `player_wallet` row, a `profile` row,
a `player_quest` or `player_dialogue_state` row, a `heal_cooldown` row, a `player_formation` row, a
`last_position` row, a `player_handle` row).

`in_battle_or_trade`: `guards::is_in_ongoing_battle(identity)` (an `Ongoing` `battle` row as
`player_identity`, or as `opponent_identity` when that is not `crate::WILD_IDENTITY`), or any `trade_offer`
row naming it as `initiator` or `counterparty`, or any `trade_session` row naming it as `opener` or
`partner`. A finished battle does not count.

`move_character(from, to)` — precondition `!owns_character(to)`. Afterwards (plan 1.3):

| Table | At `to` | At `from` |
| --- | --- | --- |
| `monster`, `monster_pub` | every row of `from`, `owner_identity` re-keyed, nothing else changed | none |
| `pending_evolution_notice` | `from`'s row, entries unchanged | none |
| `inventory` | every stack | none |
| `player_quest` | every row | none |
| `player_dialogue_state` | `from`'s row whole (flags, done quests) | none (no marker row) |
| `player_conversation` | none | none (the transient row is deleted) |
| `heal_cooldown` | `from`'s row | none |
| `player_wallet` | a row holding `from`'s balance (a zero balance creates no row) | none |
| `profile` | `from`'s whole row: name, rating, wins, losses | none |
| `leaderboard_top` | rescanned: `to` is a member exactly when its profile ranks in the top; `from` is not | |
| `player_formation` | `from`'s row | none |
| `player_handle` | `from`'s row, discriminator unchanged | none |
| position | `last_position` row (see `move_position`) | no `last_position`, `player`, `character`, `move_intent` row |
| `battle_challenge` naming `from` on either side | none | none (deleted, their reaper schedule rows too) |
| `export_bundle` of `from` | none | none (purged) |

Untouched by the move, staying under `from`: `battle`, `battle_summary` and the per-battle tactical
tables (finished battles are history), `playtest_event`, `player_session`, `world_admission`,
`world_admission_attempt`, `world_binding`, `world_bind_nonce`, `account`. `move_character` itself does
not write `world_account`, `world_move` or `recheck_schedule` (the redeem transaction does).

### `server-module/src/movement.rs`

```rust
pub(crate) fn move_position(ctx: &ReducerContext, from: Identity, to: Identity)
```

- `from` has a `player` row (it is in the game): `to` gets a `last_position` row holding that character's
  current `zone_id`, `tile_x`, `tile_y`, `facing`; `from`'s `character`, `move_intent` and `player` rows are
  deleted (the `player` row last) and `from` holds no `last_position` row.
- otherwise: `from`'s `last_position` row, if any, is re-keyed to `to` unchanged; nothing else is written.
- `from` with neither: no write.

`join_game` (the reducer): after the admission and entitlement checks it calls
`account_checks::require_not_moved(ctx, "join_game")`, so a caller holding a `world_move` row gets
`Err(REJECT_CHARACTER_MOVED)` and nothing is written, on every build profile. `join_with_kit` is unchanged.

`lib.rs::on_disconnect` is unchanged: a source whose `player` row the move deleted disconnects and
writes no `last_position`, `player`, `character` or `move_intent` row (lpw-42.4).

### `server-module/src/ranking.rs`

```rust
pub(crate) fn move_profile(ctx: &ReducerContext, from: Identity, to: Identity)
```

`from`'s `profile` row is deleted and inserted as `Profile { identity: to, ..row }` (name included, no
live-name lookup), then the leaderboard membership is rescanned once. No row at `from`: no write.

### `server-module/src/privacy.rs`, `schema.rs`

- `DATA_LIFECYCLE_MANIFEST` has `world_move`: `DeletionPolicy::Erase`, `exportable: true`.
- The export carries the caller's own `world_move` row as one chunk table `world_move`, rows
  `{"identity":"<hex as the other exporters render an identity>","moved_at_ms":<i64>}`, and no other
  identity's row. `EXPORTERS` now has 22 entries (one more than before).
- The generated module definition has 73 tables and 21 views; `my_world_move` is public and
  caller-scoped; `world_move` is private.

## The native test host (read these before writing a fixture)

`server-module/src/native_host_tests.rs`: `fixture()`, `Fixture::table / table_keyed / table_composite`
(lines 195-270), the `Handle` builders `.unique() .writable() .scannable() .auto_inc(..)` (990-1045),
`Handle::seed / remove / rows`, `Fixture::run_as_at`, `run_as_conn_at`, `run_procedure`, `call_view`,
`writes_to`, `reset_writes`, `HttpQueue`, `HttpAnswer`. A READ of an unregistered table yields no rows; a
WRITE or DELETE through an unregistered index aborts the test ("unmodelled"), so a fixture must register,
with the index each helper uses, every table a path under test writes. Models to copy from:
`server-module/src/accounts_tests.rs` `mod acct_nh` (line 5172): its `W` and `world(fx)` (5279-5500)
register nearly every table the move reaches, and `eo1_world`, `sr11_join_tables`, `as_conn`, `signed_in`
show a join and a guest claim end to end; `server-module/src/account_checks_tests.rs` lines 1-590 is the
procedure harness (`check_as`, `relay_as`, `alice_checks`, `ticket_answer`, `footprint`).

## Rules

- Test names end `_lpw42_N` (N = 1..6, the criterion). One behaviour per test; a `/// kills:` line names
  the wrong implementations it catches.
- Pin spec'd values as literals (the refusal texts, `moved_at_ms`, row contents), not by re-deriving them
  with the code under test.
- No test of doc prose, config text or source text. No test that passes on the skeleton.
- "Changes nothing" = every registered table's rows byte-equal before and after AND `fx.writes_to(table) == 0`
  for each, except `world_check_budget`.
- A fixture literal must not look like a credential: no `secret: "…"` / `token: "…"` / `key: "…"` strings of
  8+ characters (the repo's secret scanner reads test files).
- Comments state what the test proves, never history ("was", "now", "previously", slice ids in prose).
- Existing tests you revise: keep each one's intent where the rule still holds; where lpw-42 replaces the
  rule, rewrite the test to the rule above and say so in your report.
- Report at the end, apart from the tests: **defects** (the contract contradicts the spec or itself),
  **questions**, and for each test file the list of tests added or revised with the criterion each serves
  and the exact count of tests per `_lpw42_N` suffix.
