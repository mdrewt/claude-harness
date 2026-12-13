# Tester brief — wr261204-a: `grant_bait` refuses instead of clamping

You write the gating tests (TDD red phase). You do not implement. You have no shell: the
orchestrator compiles, runs and proves each test red, then reports back.

Worktree (write here, and only in this one file):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/wr261204-a`
File: `server-module/src/taming_tests.rs`. Do not edit `taming.rs` or any other file.

Read first: `server-module/src/taming.rs` (68 lines), `server-module/src/taming_tests.rs` (whole),
`server-module/src/dev_clock_tests.rs:80-141` (the reject-log sink precedent),
`server-module/src/inventory.rs:17-56` (`grant_item`), and the verification standard
`~/.claude/harness/standards/testing-tdd.md`.

## Criteria (EARS)

- **X1 (the spec's line).** WHEN `grant_bait` is called with `qty == 0` or `qty > 99`, THE SYSTEM
  SHALL refuse with `Err` through `log_reject` and write nothing. A `qty` of 1 or of 99 is granted
  unchanged (exactly that many), to the caller alone.
- **X2.** The bound is exactly "outside 1 to 99", tested in the build WITHOUT `dev_reducers`.
- **X3.** WHEN `grant_bait` is called with a quantity the caller's stack cannot hold whole under the
  stack cap (`game_core::MAX_ITEM_STACK`, 9999), THE SYSTEM SHALL refuse with `Err` through
  `log_reject` and write nothing. A grant that lands exactly on the cap is accepted.

Today's behaviour (the defect the tests must fail on): `taming.rs:61-62` does
`let capped = qty.min(99); grant_item(ctx, ctx.sender(), item_id, capped); Ok(())`. So 150 grants 99
and answers `Ok`; 0 grants nothing and answers `Ok`; a grant past the cap is cut at 9999 and
answers `Ok`.

## Contracts

The implementation will have exactly these names, signatures and texts.

```rust
// server-module/src/taming.rs
#[cfg(feature = "dev_reducers")]
#[spacetimedb::reducer]
pub fn grant_bait(ctx: &ReducerContext, item_id: u32, qty: u32) -> Result<(), String>;

/// Whether `qty` is outside the 1 to 99 that one `grant_bait` call accepts.
#[cfg(any(test, feature = "dev_reducers"))]
fn bait_qty_out_of_range(qty: u32) -> bool;   // private to `taming`
```

- `bait_qty_out_of_range` exists in every TEST build (with or without `dev_reducers`). It is private
  to `crate::taming`; the test file is the child module `taming::taming_tests`, so the file's top
  level reaches it as `super::bait_qty_out_of_range` (from inside `nh`:
  `crate::taming::bait_qty_out_of_range`). It answers `true` for 0 and for every `qty >= 100`,
  `false` for 1 through 99.
- `grant_bait` refuses in this order, first match wins:
  1. the caller is deletion-gated → `Err(crate::guards::REJECT_DELETION_GATED.to_string())` (unchanged)
  2. no `item_row` with that id → `Err("item not found")` (unchanged)
  3. the item's `recruit_bonus == 0` → `Err("not a bait item")` (unchanged)
  4. `qty == 0` or `qty > 99` → `Err("qty must be 1 to 99")` (new; one reason for both sides)
  5. the caller's stack of that item plus `qty` is over 9999 →
     `Err(game_core::TradeError::ItemStackCapExceeded { item_id }.to_string())`, which reads
     `receiver item stack for item <item_id> would exceed the maximum stack size` (new; the shop's
     rule, `game_core::check_item_headroom(held, qty, item_id)`: strict `>`, so held + qty == 9999 is
     accepted)
- Refusals 2 to 5 each call `crate::guards::log_reject("grant_bait", ctx.sender(), reason)` exactly
  once and write no row. `log_reject` emits one `log::warn!` record: target
  `monster_realm_module::guards`, text
  `{"evt":"reject","reducer":"grant_bait","sender":"<Identity as Display>","reason":"<reason>"}`.
- An accepted call writes the caller's `inventory` stack only (`grant_item(ctx, ctx.sender(), item_id,
  qty)`: an existing stack grows by exactly `qty`; a caller with no stack of the item gets one new row
  with `count == qty`), logs no reject line and answers `Ok(())`.

## Test roster and names

Names lead with the behaviour; the gate tag is the TRAILING token and the ledger selects on it with
`test(/_wr261204a_x1$/)` etc. Keep the tags exact. You may split or add tests; report the final
count per tag, because the ledger pins each count.

Every refusal test asserts all three of: the exact `Err`; the world snapshot unchanged; and the
drained reject lines EQUAL to one expected record, target and full text
(`vec![("monster_realm_module::guards".to_string(), line)]`, the line built with reducer
`grant_bait`, the CALLER's identity and the same reason the `Err` carries), as
`dev_clock_tests.rs:138-145` does. A count of lines is not enough: an implementation that logs a
different reducer name, sender or reason must fail.

- `_wr261204a_x1`, in `mod nh` (compiled only with `dev_reducers`):
  - a zero qty is refused: exact `Err`, the world snapshot unchanged, the one exact reject line;
  - a qty above 99 is refused the same way, at 100 (the boundary), 150 and `u32::MAX`;
  - a qty of 1 and a qty of 99 are each granted exactly, to the caller alone (another player's
    stack of the same item is unchanged), with no reject line. Cover both write paths if the host
    allows: a caller who already holds a stack, and a caller who holds none.
  - what `nh_grant_bait_is_self_scoped_and_capped` proved and is still true must survive: the grant
    is self-scoped, and a non-bait item is refused with the world unchanged. That test's first
    assertion (`grant_bait(BAIT, 150) == Ok(())` and `2 + 99`) encodes the defect: replace the test.
    Report `old test -> surviving test(s)`.
  - REQUIRED order case (3 before 4): a NON-bait item with qty 0 answers `not a bait item`, with
    its exact reject line.
- `_wr261204a_x2`, at the FILE'S TOP LEVEL (not in `nh`, no `cfg(feature)`): the predicate's answers
  as literal expectations: 0, 1, 99, 100 and values beyond (for example every value 1 through 99,
  then 100, 101, 150, 9999, `u32::MAX`). Write 0, 1, 99 and 100 as literals. Never compute the
  expectation with the rule's own expression. This test must compile and pass in a build that has
  no `dev_reducers`, so it may use nothing dev-gated, and it must add no dead code or unused import
  to either build.
- `_wr261204a_x3`, in `mod nh`. THE CALLER IS `b()`, never `a()`: the world already seeds A a BAIT
  stack of 2, and a second `w.stack(a(), BAIT, …)` adds a second row for A, of which the reducer
  reads the first (the 2). Seed B's stack with `w.stack(b(), BAIT, n)` and call with
  `fx.run_as(b(), …)`; leave A's stack of 2 in the world, so an implementation that sums every
  owner's rows fails the exact-fill case. One `w.stack(b(), BAIT, n)` per fixture.
  - B's stack is 9901 and B asks for 99 → refused with the cap reason, snapshot unchanged, the one
    exact reject line (sender B);
  - a grant that lands exactly on 9999 (for example 9900 + 99) is `Ok` and B's stack reads 9999;
  - a small grant well under the cap on a large stack (9950 + 1) is `Ok` and reads 9951: it kills a
    headroom check that asks about a constant instead of `qty`;
  - REQUIRED order case (4 before 5): B's stack is 9999 and B asks for 150 → the QTY reason, not
    the cap reason.

## Fixture facts (`mod nh` in the test file)

- `let fx = fixture(); let w = world(&fx);` registers `item_row` (BAIT = 9 with `recruit_bonus`
  1000, NOT_BAIT = 8 with 0), a writable `inventory` (unique `inv_id` with auto-increment, plus the
  `owner_identity` index the reducer reads) and seeds player A a BAIT stack of 2.
- `w.stack(owner, item_id, count)` seeds a stack (one per owner and item: its `inv_id` is derived
  from both, so seeding the same pair twice makes two rows). `w.count(owner, item_id)` sums an
  owner's rows. `w.snapshot()` is the whole world's bytes (battles, monsters, pubs, stacks, events).
- `fx.run_as(a(), |ctx| crate::taming::grant_bait(ctx, BAIT, qty))` calls the reducer as A. `a()` and
  `b()` are the two identities. No `account` table is registered in this world, so nobody is
  deletion-gated.
- The existing test proves an update of an existing stack works in this host. An insert of a new
  `inventory` row (a caller with no stack) is configured (auto-increment) but no test here has
  exercised it; if you use it, say so and the orchestrator will confirm it runs.
- **One `Fixture` alive at a time.** `fixture()` holds a process-wide lock until the `Fixture`
  drops, and shadowing `let fx` does not drop it: a second `fixture()` in the same scope hangs the
  test forever. One fixture per test function, or one per block scope / loop iteration.
- **The reject sink.** Follow `dev_clock_tests.rs:80-141`: a `static` `log::Log` sink installed once
  (`std::sync::Once`, `log::set_logger`), a `take_rejects()` that drains it and keeps the lines
  containing `"evt":"reject"`. Drain before the call, compare after. Never hold the sink's mutex
  guard across a reducer call. nextest runs each test in its own process, which is why one logger
  per process is enough; this suite is nextest-only.

## Rules the repo enforces on test code

- Forbidden shapes (`testing-tdd.md`): no test that reads a source file's text, pins prose or a
  comment, or checks another check. Every test here executes the reducer or the predicate.
- Numbers the criteria state (0, 1, 99, 100, 9999) appear as literals at least once; do not derive
  them from the code under test.
- Comments state what the test proves today. No slice, milestone, criterion or decision ids in
  comments (the tag lives only at the end of the test NAME), and no history wording ("no longer",
  "used to", "the old", "was", "previously", "now"). The doc comment on the replaced test must not
  say "capped". Lines already in the file are left as they are unless your change makes one false.
  One your change does make false: the file header, lines 3-6 ("Extracted verbatim … every
  assertion, fixture, and helper is unchanged"); reword it to say what the file holds.
- `just lint` is clippy `--all-targets --all-features -D warnings` plus `cargo fmt --check`: no
  `assert!` on a bare constant, no unused import or dead helper in ANY feature combination (default,
  `open_join`, `dev_reducers`, all features). Helpers only `nh` uses stay inside `nh`.
- Assertion messages say what was expected and why a failure matters, in a sentence or two.

## Report back

1. The tests you wrote, by name, with the count per tag.
2. `old test -> surviving test(s)` for every test you replaced or deleted.
3. Findings, apart from tests: **defects** (something in the contract or the code that is wrong)
   and **questions** (something the brief leaves open). Do not resolve them by weakening a test.
