# wr261204-g plan — the two encounter-path bugs

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-g (design §10 of
`encounter-countdown-remote-timeline-design.md`; feature, tier hard, data-integrity MED).
Base: `origin/master` 5d4a109c. Worktree `.claude/worktrees/wr261204-g`, branch `wr261204-g`.
`touches:` server-module/src/movement.rs, movement_tests.rs, tactics.rs, tactics_tests.rs. No widen planned.

## Measured at the base (5d4a109c; the spec measured at cad99234)

1. **g.1, the defect.** `movement.rs:780-809`: the tick routes a refused `start_wild_tactical` by
   comparing the `Err` text with two constants (`guards::REJECT_DELETION_GATED`, `:790`;
   `battle::NO_CONSCIOUS_MONSTER_REASON`, `:799`). Every other text reaches
   `WILD_START_ERR_LIMITER.check` (`:801`) and `log::error!` `wild_start_error` (`:803`).
   `tactics.rs:1818` `reject_if_monster_locked(ctx, player, mid)?` returns
   `guards::REJECT_MONSTER_IN_TRADE` (`guards.rs:337`, private; raised at `:376` for a confirmed
   session side and `:493` for an active offer in either role), so a trade-held party monster is
   logged as a fault and spends the limiter window. Line refs match the spec's.
2. **g.2, the defect.** `movement.rs:720-722`: the tick publishes the post-drain queue on the
   `character` row and writes `move_intent`, THEN runs the encounter block (`:724-810`). A start
   ends in `drop_queued_moves` (`tactics.rs:2000` → `movement.rs:484-496`), which writes only the
   private row. With two inputs queued (the cap), the public row keeps the second input until the
   next tick's `publish_standing`. An existing test pins that:
   `tactics_tests.rs:8319` `a_battle_started_by_the_zone_tick_empties_the_walkers_queue_and_the_next_tick_publishes_it_np_d_1`
   asserts `(after_first.move_queue, acked_seq) == ([Step(dir)], 9)` ("for one tick the public row
   shows what the triggering tick published"). The private queue is already empty after the tick
   today (the drop re-reads the stored row).
3. **Callers.** `start_wild_tactical` has ONE production caller, `movement_tick` (CodeGraph callers
   + grep; no dev reducer since bt-16). Direct test callers: `tactics_tests.rs` (9 call sites:
   `start`, `assert_start_refused`, `wild_gate_call`, `start_split`, the terminal-PvP test ×2, the
   np_d refused test, …) and `movement_tests.rs:2015`. `guards_tests.rs` and `trading_tests.rs`
   name it in comments only. So a changed return type stays inside `touches:`.
4. **The start reads one `character` field.** `tactics.rs:1796-1803` reads `zone_id` of the stored
   row; nothing else under `start_wild_tactical` reads or writes `character` (grep: the one hit),
   and `tactics_tests.rs:8238` already proves a direct start writes no `character` row. A non-warp
   step never changes the zone, so the start may run before the tick's `character` write.
5. **The PR's `mutation-diff` job** (`just mutate-diff origin/master monster-realm-module`, zero
   missed, `--in-diff`: only added or edited lines). cargo-mutants has no statement-deletion or
   literal operator; a `match` with no wildcard arm has no viable arm-deletion mutant. Predicted
   in-diff mutants: `start_wild_tactical -> Ok(0)` / `Ok(1)`; the pack guard line if rustfmt
   re-wraps it (`==`, `||`, `>` ×3, guard true/false), all killed by the existing
   `start_refuses_bad_packs…_bt8_2` and the pack-3 start; the new tick helper `-> true` /
   `-> false` and `delete !` on `stepped_onto_grass`. To be measured on the real diff before the PR.
6. **Log capture in tests.** `movement_tests.rs:2575-2606` (`MvLogSink`, `MV_LOGS`, `mv_lines`) and
   the limiter probe (prime at `t`, tick at `t+1`, ask at `t + 3_600_000`; `Some(n)` = `n` checks
   suppressed) are in place (`:2624`, the bt16 test). One logger per process: nextest only.

## Design

Functional core: unchanged (`game_core::stepped_onto_grass`, `resolve_encounter`, `apply_move`).
Shell: `tactics::start_wild_tactical` classes each refusal where it decides it;
`movement::movement_tick` decides the encounter before its one `character` write. No schema,
binding, content, wire or client change.

### g.1 — the class at the source (`tactics.rs`)

```rust
/// Why `start_wild_tactical` refused, classed where the refusal is decided.
#[derive(Debug, PartialEq, Eq)]
pub(crate) enum WildStartRefusal {
    /// A state ordinary play leaves a walker in: deletion requested, already in a battle, a party
    /// monster held by a trade, no conscious party monster. The caller starts nothing and logs nothing.
    Routine(String),
    /// Anything else: content or stored data the start cannot use. The caller logs it.
    Fault(String),
}

/// A bare reason raised with `?` is a fault; a routine class is stated at the site that decides it.
impl From<String> for WildStartRefusal { fn from(reason: String) -> Self { Self::Fault(reason) } }

pub(crate) fn start_wild_tactical(…) -> Result<u64, WildStartRefusal>
```

Class table (every reason text stays byte-identical; refusal ORDER unchanged):

| site (`tactics.rs`) | reason | class |
|---|---|---|
| `:1783` `require_subject_not_deleting` | `REJECT_DELETION_GATED` | Routine |
| `:1793` `is_in_ongoing_battle` | "already in an ongoing battle" | Routine |
| `:1818` `reject_if_monster_locked` | "monster is in an active trade" | Routine |
| `:1823` `conscious == 0` | `NO_CONSCIOUS_MONSTER_REASON` | Routine |
| every other `return Err` / `?` (no party, party size, duplicate, no character, content, not found, not owned, pack, map, spawn, species, kit, anchor) | unchanged | Fault |
| `:1985-1995` the pack-1 deploy dry run, after `undo_wild_start` | materialize's text | Fault |

"Already in a battle" is Routine per design §2.4's list; from the tick it is unreachable today
(`movement.rs:741` skips a battler before the roll). `:1883`'s `with_lead … "party has no
conscious monster"` literal is unreachable behind `:1823` and becomes a Fault by default (today
its text would have matched the routine constant); if it ever fires the anchor disagrees with the
party rows, which is a fault.

The tick's caller:

```rust
match start_wild_tactical(ctx, player_identity, encounter_seed, battle_seed, None) {
    Ok(_) => true,
    Err(WildStartRefusal::Routine(_)) => false,
    Err(WildStartRefusal::Fault(reason)) => {
        if let Some(suppressed) = WILD_START_ERR_LIMITER.check(now.0, ENCOUNTER_ERR_WINDOW_MS) {
            log::error!(…"wild_start_error"… json_escape(&reason) …);   // line format unchanged
        }
        false
    }
}
```

`movement.rs` drops its `NO_CONSCIOUS_MONSTER_REASON` import and the two string comparisons;
`guards::REJECT_MONSTER_IN_TRADE` stays private (no widen).

### g.2 — the encounter before the one write (`movement.rs`)

The encounter block (`:724-810`) moves, body otherwise unchanged, into

```rust
/// The grass-encounter trigger for one drained step from `prev` to `pos`: whether it started a
/// wild battle for the character's player. …
fn grass_step_starts_wild_battle(ctx, zone: u32, map: &TileMap, prev: TilePos, pos: TilePos,
                                 entity_id: u64, now: Millis) -> bool
```

(each `continue` becomes `return false`; same guards, same `ctx.random()` draw order: one roll,
then two seeds on a hit). The tick's non-warp path becomes:

```rust
if grass_step_starts_wild_battle(ctx, zone, map, prev, next.pos, entity_id, now) {
    // The start emptied the stored queue; this copy follows it, so the write below
    // does not put the dropped steps back.
    intent.queue.clear();
}
publish_intent(&mut row, &intent.queue, intent.last_input_seq);
ctx.db.character().entity_id().update(row);          // the ONE character write
ctx.db.move_intent().entity_id().update(intent);     // from the tick's own copy
```

`start_wild_tactical` keeps `drop_queued_moves` as its last step (a direct start still empties the
queue: `tactics_tests.rs:8238`, DECISIONS "Battle lifecycle and PvP"). Why not a second character
write after the start: the contract is one write per drained step (ARCHITECTURE "Movement"; the
later hint column rides the same write, design §2.11). Why a function, not a labelled block: the
block's eight early exits skip the writes that now follow it; a `bool` return keeps one exit shape.
The warp arm and `publish_standing` are untouched.

Cost: a start with one input queued now writes `move_intent` twice (the drop finds the stored
pre-drain queue non-empty, then the tick writes its copy); before, once. Private table, battle
starts only.

### Comments and docs the diff makes false (fix, list under `touches-delta:`)

- `movement.rs`: `drop_queued_moves` doc ("The `character` row keeps the queue … until the next
  `movement_tick`": true only for a start outside the tick); `WILD_START_ERR_LIMITER` doc (its
  reason for a second limiter names the fainted-party burst, which no longer reaches it); the
  tick's routine-skip comments go with the code.
- `tactics.rs`: `start_wild_tactical` doc ("`movement_tick` logs a refusal").
- `battle.rs:139-144` (comment-only): "`movement_tick`'s limiter filter compares against the
  writer's actual Err text".
- `ARCHITECTURE.md:356-359`: "writing no public row; the next tick publishes the empty queue".
- `tactics_tests.rs:8046-8057` section header (tester).
- No `docs/DECISIONS.md` entry: a bug fix inside "Battle lifecycle and PvP" and "Movement intent is
  private; the tick publishes it", both still true as written (checked `:826-850`).

## Tests (tester, opus; the implementer never edits them)

Contracts and fixture facts: `monster-realm-wr261204-g-tester-brief.md`. A trailing tag marks a test
the ledger CHECK selects; each tagged test is red at the base behaviour.

g.1 (`_wr261204g_1`, 2 tests):
- `tactics_tests.rs` — a direct start refused for a trade-held party monster returns exactly
  `Routine("monster is in an active trade")` and writes nothing: an active offer the walker
  initiated, an offer naming the monster on the counterparty side, the walker's confirmed session
  side as opener and as partner; control: the same monster on an UNconfirmed session side starts
  the battle.
- `movement_tests.rs` — through `movement_tick`, a trade-held walker stepping onto always-firing
  grass gets the step and no battle row. Arm 0 runs with the process limiter never asked (a charged
  refusal would emit, so "no `wild_start_error` line" bites); the offer and confirmed-session arms
  run primed (`Some(0)` an hour later is the check; a line inside the window would be suppressed
  either way). Control per arm, same fixture: with the trade row removed the same step starts a
  battle. Then a writer fault raised on a `?` path (a party monster whose species the content
  lacks: `Fault("species 9999 not in content")`, measured) logs exactly one line carrying its
  reason and is counted once when repeated inside the window.

g.2 (`_wr261204g_2`, 2 tests):
- `movement_tests.rs` — a walker with `[Step onto grass, X]` queued (seq 9) and an always-firing
  table: after ONE tick (`fx.reset_writes()` first) the battle exists, the `character` row holds
  the grass tile, `move_queue == []`, `acked_seq == 9`, `writes_to("character") == 1`;
  `move_intent == {[], 9}`. The second tick leaves tile, queue and seq as they are (it writes the
  row once more: `action` goes `Walking` → `Idle`, measured); the third writes no `character` row.
  With a bystander in the zone (two plain steps queued), in BOTH seeding orders (the zone scan
  follows insertion order, measured): the bystander is drained by one, keeps and publishes the
  other, and the tick writes `character` twice.
- `tactics_tests.rs` — the np_d test at `:8319` rewritten from the spec and renamed: the triggering
  tick publishes the empty queue; the next tick leaves tile, queue and seq.

Untagged guards (green at the base; each watched failing once against a wrong implementation):
- `movement_tests.rs` — a refused start publishes and keeps the post-drain queue `[X]`, seq kept,
  one `character` write: Routine arms (trade-held, all fainted, deletion requested) and Fault arms
  (zero defense, late; missing species, early). Wrong implementations it stops: the tick clearing
  its copy on every grass step, or on a Routine or Fault refusal.

Existing call sites adapted to the type with every assertion kept: `assert_start_refused` takes the
whole expected `WildStartRefusal`, so `start_refuses_bad_packs…_bt8_2` and
`wild_start_refuses_an_escrowed…_bt17_2` pin each arm's class (in a battle, fainted, trade-held and
mid-grace Routine; the rest Fault) and bt8_2 gains a missing-species arm; the np_d refused test
pins fainted Routine and the late deploy refusal Fault; the terminal-PvP test pins in-a-battle
Routine; `wild_gate_call` projects the refusal to its text (it shares a `Result<u64, String>`
matrix with the PvP start); `{e}` becomes `{e:?}` (no `Display`).

Red proof (orchestrator): the test crate cannot compile at the base (new type), so the red run
uses a contract skeleton that carries the BASE behaviour through the new types: the enum, the
signature, Routine only for the two reasons the tick skips today (deletion gate, no conscious
monster), the tick's one changed statement matching on the class with its writes where they are.
Evidence the skeleton is the base behaviour: its diff (type plumbing only) and every existing
suite green on it before the tester's edits (measured in the scratch tree with the full change:
1625 of 1626, the one red being the np_d pin). Expected red at the skeleton: the two g.1 tests,
the two g.2 tests, and the adapted existing arms that now state the in-a-battle and trade-held
class. The skeleton is then completed, never reverted.

## Gates

Ledger `gates/wr261204-g.gates.md`: g.1 and g.2, each
`cargo nextest run -p monster-realm-module --features open_join --run-ignored all -E 'test(/_wr261204g_N$/)' 2>&1`
with `EXPECT: /Summary \[[^\]]*\] +2 tests run: 2 passed, [0-9]+ skipped/`.
Not ledger gates, reported in the PR body: `just ci`; `just mutate-diff origin/master
monster-realm-module` (minutes; over verify's 120 s per CHECK).

## plan-delta (for the PR body)

- None against the spec's contract. Chosen where the spec is silent: the class is an enum on
  `start_wild_tactical`'s `Err` (design §2.4 calls it `Refusal` and splits a preflight out in
  `wr261204-l`; this slice adds the class only), and "already in a battle" is Routine per that
  section's list.

## Might not meet / left for later

- Nothing in g.1 or g.2 is expected unmet.
- Not in this slice by the spec's own scope: a start made by a reducer (PvP, practice:
  `tactics.rs:2218`) still leaves the public queue as last published until the next tick.
  `wr261204-j` (already specced, same files) replaces the drop with the lock allowance, which keeps
  the queue; no follow-up row is needed.
- If `mutate-diff` shows a survivor on a moved line whose behaviour is protected, the tester adds
  the test; a survivor that only a gate-config row could clear is a stop to surface.

## Plan review (reviewer + red-team, 2026-12-04)

No design break. Red-team built the planned change in a scratch tree (`/tmp/wr261204-g-rt.A4U7VY`):
existing suite 1625 of 1626, the one red being the np_d pin of the defect; `cargo mutants
--in-diff` on that diff: 21 mutants of the real diff (plus 2 from a scratch slip in
`start_pvp_tactical`), all caught, 1 unviable (`From::from -> Default::default()`), 0 missed.
Folded in:
- The second tick DOES write `character` (`action` `Walking` → `Idle`): the tests assert tile,
  queue and seq unchanged, and no write on the THIRD tick.
- `writes_to` counts calls per table, so the one-write assertion runs with no bystander; the
  bystander arm expects 2 and runs in both seeding orders (a sticky per-tick flag is the wrong
  implementation it stops).
- Wrong implementations the existing suite accepts, and the test that stops each: a second
  `character` write after the start (the one-write count); string classing in the tick with the
  enum always `Fault` (the direct-call class value); `From<String>` defaulting to Routine (the
  `?`-path fault arm: missing species, never the deploy refusal alone); a Routine refusal reported
  as a start (the refused-start guard with two inputs queued).
- In a primed arm "no log line" proves nothing (a charged fault is suppressed too): one arm runs
  unprimed and first.
- Comments also made false: `movement.rs:776-777` and `:737-740` (they move into the helper),
  `movement_tests.rs:2608-2622` (the bt16 test's kill list names the deleted comparisons; tester).
- A comment at the tick's `move_intent` write states that it replaces the stored row, so anything a
  start inside the tick changes there must be mirrored on the tick's copy first.
- The six explicit `return Err(…)` sites in `start_wild_tactical` take `WildStartRefusal::Fault(…)`;
  `start_pvp_tactical`'s look-alike lines are not touched.
- `battle.rs` and `ARCHITECTURE.md` edits are comment/doc lines the diff makes false: allowed by the
  run's scope rule without a widen, listed under `touches-delta:`.
- The class table is not repeated in a new test: the adapted bt8_2 already holds it.
