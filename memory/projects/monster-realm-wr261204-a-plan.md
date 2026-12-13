# wr261204-a plan — `grant_bait` refuses instead of clamping

Spec: `specs/monster-realm-v2/M-weekly-review-2026-12-04.spec.md` §wr261204-a (F1, security-privacy LOW, size S).
Base: `origin/master` cad99234. Worktree `.claude/worktrees/wr261204-a`, branch `slice/wr261204-a`.
`touches:` server-module/src/taming.rs, server-module/src/taming_tests.rs. No widen planned.

## Measured at the base

1. **The defect.** `taming.rs:61-62`: `let capped = qty.min(99); grant_item(ctx, ctx.sender(), item_id, capped); Ok(())`.
   150 becomes 99 and 0 is a silent no-op (`inventory.rs:26` returns on `qty == 0`), both `Ok`.
2. **e2e preflight (the spec's "first check").** `git grep -n -i "grant_bait\|grantBait"` over every
   tracked file: no caller in `client/e2e`, `client/src`, `scripts`, `justfile` or a workflow. The one
   client hit is a comment, `client/e2e/recruit.spec.ts:946` ("requires `__game().grantBait(itemId, qty)`
   — not yet exposed"). The bindings carry no `grant_bait` (they are generated without the feature).
   So no helper passes 0 or more than 99; the only callers are the two Rust tests in `taming_tests.rs`.
3. **The PR's `mutation-diff` job** (`just mutate-diff origin/master monster-realm-module`, zero missed,
   features `open_join` only) never compiles `grant_bait` (`cfg(feature = "dev_reducers")`).
   `cargo mutants --list --in-diff` on the spec's sketched shape (`if qty == 0 || qty > 99 {…}` inside
   the reducer) selects five operator mutants **in `grant_bait`** (`||`→`&&`, `==`→`!=`, `>`→`==`/`<`/`>=`).
   None can be killed in that build, so the job would be red. The only cure in that shape is five
   more rows in `.cargo/mutants.toml`, a gate's config: not the builder's to change, and `.cargo/` is
   never granted by `mr-touches`.
   With the bound in a helper compiled under `cfg(any(test, feature = "dev_reducers"))`, the same
   five mutants (plus `-> true` / `-> false`) land **in the helper**, which the default test build
   compiles, so ordinary tests kill them. The reducer's call site (`if bait_qty_out_of_range(qty)`)
   has no operator to mutate. The whole-body mutant `grant_bait -> Ok(())` is selected either way;
   `.cargo/mutants.toml` §8 says the deletion-gate census kills it (to be confirmed by a real run).
4. **A second clamp in the same reducer.** `grant_item` caps a stack at `MAX_ITEM_STACK` (9999) and
   drops the rest (`inventory.rs:39-40`, `:49`). Every other caller checks headroom first:
   `economy.rs:249` (`buy`), `npc.rs:196`/`:322` (`check_reward_headroom`), `onboarding.rs:53`
   (the same check; it skips the kit and logs instead of `Err`), `trading_session.rs:1279`
   (`check_headroom`, ahead of the apply loop's grant at `:223`). `grant_bait` does not, so a grant onto a stack of
   9901 or more returns `Ok` and grants less than asked, or nothing. `docs/DECISIONS.md` "Reject,
   don't clamp" rules out "destroying overflow at a cap". The fix is in `touches:` (one call of
   game-core's `check_item_headroom`, the shop's line), so it is planned in, not filed.

## Design

Functional core: `bait_qty_out_of_range` (new, pure, in `taming.rs`) and game-core's existing
`check_item_headroom`. Shell: `grant_bait`. No schema, binding, content or client change.

```rust
/// DEV/TEST: grant `qty` of a bait item to the CALLER only (self-scoped to `ctx.sender()`; no
/// arbitrary-recipient parameter). Refuses, each with `Err` through `log_reject` and no write: an
/// unknown item, a non-bait item, a `qty` outside 1 to 99, and a grant the caller's stack cannot
/// hold whole under `MAX_ITEM_STACK`.
#[cfg(feature = "dev_reducers")]
#[spacetimedb::reducer]
pub fn grant_bait(ctx: &ReducerContext, item_id: u32, qty: u32) -> Result<(), String> {
    let me = ctx.sender();
    crate::guards::require_not_deleting(ctx, "grant_bait")?;      // unchanged, first
    …item lookup → "item not found"                                // unchanged
    …recruit_bonus == 0 → "not a bait item"                        // unchanged
    if bait_qty_out_of_range(qty) {
        let e = "qty must be 1 to 99".to_string();
        log_reject("grant_bait", me, &e);
        return Err(e);
    }
    if let Err(cap) = check_item_headroom(item_count(ctx, me, item_id), qty, item_id) {
        let e = cap.to_string();
        log_reject("grant_bait", me, &e);
        return Err(e);
    }
    grant_item(ctx, me, item_id, qty);
    Ok(())
}

/// Whether `qty` is outside the 1 to 99 that one `grant_bait` call accepts.
#[cfg(any(test, feature = "dev_reducers"))]
fn bait_qty_out_of_range(qty: u32) -> bool {
    qty == 0 || qty > 99
}
```

Refusal order: deletion gate → item not found → not a bait item → qty out of range → stack cap.
The qty check stands where the clamp stood (the spec's "replace the clamp"). New imports are
dev-gated like the existing ones (`item_count`, `game_core::check_item_headroom`).

## Tests (tester, opus; the implementer never edits them)

All in `server-module/src/taming_tests.rs`. Contracts and fixture facts: the tester brief
(`monster-realm-wr261204-a-tester-brief.md`).

- X1, `nh` module (`dev_reducers`): qty 0 and qty 100 / 150 / `u32::MAX` are refused with the exact
  reason, the world snapshot is unchanged and exactly one structured reject line is logged; qty 1
  and qty 99 are granted exactly, to the caller alone, with no reject line. The old
  `nh_grant_bait_is_self_scoped_and_capped` is replaced (its "150 → 99" assertion is the defect).
- X2, file top level (default build, the mutation run's build): the bound predicate answers
  literal expectations at 0, 1, 99, 100 and beyond.
- X3, `nh` module: a grant that would pass 9999 is refused whole with the shop's reason and writes
  nothing; a grant that lands exactly on 9999 is accepted.

Red proof (orchestrator): X1 and X3 fail at the base on the real defect (150 answered `Ok`, 0
answered `Ok`, the over-cap grant answered `Ok`); X2 does not compile before the helper exists
(recorded as a build error, the expected red for a new function).

## Gates

Ledger `gates/wr261204-a.gates.md`: X1 (the spec's EARS), X2 (the bound in the default build),
X3 (the stack cap, plan-delta). Not ledger gates, reported in the PR body: `just ci`,
`just mutate-diff origin/master monster-realm-module` (minutes, over verify's 120 s per CHECK).

## plan-delta (for the PR body)

- Spec planned the `qty == 0 || qty > 99` test inside the reducer; built as the same expression in
  `bait_qty_out_of_range`, called from the reducer in the two-checks-above shape. Evidence: item 3.
- Spec named the qty clamp only; the reducer also refuses a grant past the stack cap. Evidence: item 4
  ("a defect the planned way would have had", spec-driven.md §Adapting the plan: with the spec's
  change alone `grant_bait` still answers `Ok` while the cap drops part of the grant).

## Might not meet / left for later

- Nothing in the spec's criterion is expected unmet.
- `mutate-diff` on the whole-body mutant: if the census does not kill it, that is a stop to surface
  (the cure would be outside `touches:`), not a silent exclusion.
- Not planned: `grant_item`'s own clamp (`inventory.rs`, outside `touches:`; with this slice every
  call site listed in item 4 has a headroom check ahead of it), and a shared reject-log sink for
  tests (about ten test files carry their own copy; sharing one needs `native_host_tests.rs`).

## Plan review (reviewer + red-team, 2026-12-04)

No blocker. Folded in: the reject line is compared in full in every refusal test; the two order
cases and a 9950 + 1 grant are required; X3's caller is B (A's seeded stack of 2 would shadow a
second seed); X2's EXPECT uses nextest's singular `1 test run`; `cargo fmt` after the edit places
the `game_core::check_item_headroom` import; the dev-gated import comment (`taming.rs:8-9`) lists
the new imports; the test file's "extracted verbatim" header is reworded by the tester.
Red-team measured on the planned shape in a scratch worktree: `just mutate-diff origin/master
monster-realm-module` → 8 mutants, 8 caught (the whole-body mutant by
`privacy_enforcement_tests::real_crate_matches_the_reducer_rosters_with_no_dev_tactical_start_bt16_1`);
clippy `-D warnings` clean under default, `open_join`, `dev_reducers`, `load_test_zones`, `official`,
`world`, `--all-features`; the host inserts a new `inventory` row and does not roll back on `Err`
(so the snapshot check sees a write followed by a refusal).
