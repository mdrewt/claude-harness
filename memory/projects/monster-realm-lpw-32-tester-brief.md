# lpw-32 tester brief, round 1 — gating tests for the schema consolidation

You write FAILING tests from the EARS criteria below. You do not implement the feature. Worktree
(edit files there only, never the main checkout):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-32`
You have no shell: the orchestrator compiles and runs everything. When you finish, the LAST thing
you do is create the empty file `/tmp/lpw-32-tester.done`.

## Spec (source of truth)

`/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md` lines
1001-1017 (section lpw-32: the Contract bullet, lpw-32.1 to lpw-32.4, the DoD). Read it first.
Verification rules: `/home/mdrewt/.claude/harness/standards/testing-tdd.md`.

## The one rule that shapes this round

Nothing is implemented yet. **Every test you write in this round must COMPILE AND LOAD on the
code as it stands today, and FAIL today** because the retired tables, the reaper, the column and
the old protocol floor are still there. So a round-1 test never names a symbol the slice will
delete (`BattleAction`, `BattleWild`, `PvpDeadlineSchedule`, `pvp_deadline_reaper`,
`disarm_pvp_deadlines`, `PvpAction`, `pvp_deadline_forfeit_side`, `Player.last_input_seq`,
`WorldAccess.password_salt`, `WorldAccess.password_hash`) and never needs a symbol that does not
exist yet, with ONE exception stated under lpw-32.3. Names of tables and columns appear in your
tests as string literals only.

Do NOT edit or delete any existing test in this round, even one you can see will break once the
tables go (there are many). A second round handles those from the compiler's error list.

## Files you edit in this round (nothing else)

- `server-module/src/privacy_enforcement_tests.rs`: one new module appended at the end.
- `server-module/src/privacy_tests.rs`: two tests appended at the end.
- `evals/battle-schema-snapshot.eval.mjs` and `evals/spacetime-type-snapshot.eval.mjs`: new
  cases inside `selfTeeth()` (and the type eval's import line).
- `client/src/net/protocolCheck.test.ts`: one new `describe` appended.

## What the slice will do (so you know what "consolidated" means)

- Tables `battle_action`, `battle_wild` and `pvp_deadline_schedule` are dropped, with their
  lifecycle-manifest entries, the `battle_action` exporter and the cascade steps that swept them.
  `battle_wild_unit` stays.
- The scheduled reducer `pvp_deadline_reaper` and the helper `disarm_pvp_deadlines` are deleted.
- `player` loses `last_input_seq`: its columns become, in order, `identity`, `entity_id`, `name`,
  `online`, `discriminator`, `lead_level`. (`move_intent.last_input_seq` is a different column and
  stays.)
- `world_access` loses `password_salt` and `password_hash`: its columns become `id`, `rule`.
- `game_core::PROTOCOL_VERSION` rises from 6 to 7 and `game_core::MIN_CLIENT_PROTOCOL` from 4 to
  7. Protocol 6 is the last one built before the consolidation.
- The two schema gates in `evals/` gain a consolidation marker (contract under lpw-32.3).

## Contracts and tests, per criterion

### lpw-32.1 — the generated definition holds none of the retired items

A new module `mod consolidated_schema { ... }` appended at the END of
`server-module/src/privacy_enforcement_tests.rs` (no new file, no edit to `schema.rs`).

Read the definition the way existing tests do: `crate::native_host_tests::fixture().module_def()`
returns the generated `RawModuleDefV10`. Working examples to copy the idiom from:
`server-module/src/accounts_tests.rs:10360-10370` (table names from `def.tables()`),
`:10561-10581` (a table's column names in order, through `def.typespace()` and
`t.product_type_ref`), `server-module/src/privacy_enforcement_tests.rs:3346-3358` (the scheduled
functions from `def.schedules()`, each with `function_name`; look at the type for the table-name
field). Check the crate source if you need a field name: `vendor/spacetimedb/` and
`~/.cargo/registry/src/*/spacetimedb-lib-2.16.1/src/db/raw_def/v10.rs`.

The native definition does not list the module's reducers (it holds only the test host's own
trampoline). The reducers a client can call are read from the generated bindings by
`admission_roster::generated_reducers()` in the same file (`privacy_enforcement_tests.rs:2744`),
reachable from your module as `super::admission_roster::generated_reducers()`.

Tests, every name ending `_lpw32_1` (the ledger selects on that suffix):

1. The table list holds none of `battle_action`, `battle_wild`, `pvp_deadline_schedule`, and does
   hold `battle_wild_unit`, `battle`, `battle_challenge` and `move_intent` (the controls: a helper
   that returned an empty list would otherwise pass).
2. No scheduled table runs `pvp_deadline_reaper`, and no schedule sits on a table named
   `pvp_deadline_schedule`; control: `battle_challenge_reaper` is still scheduled. The generated
   bindings' reducer roster holds no `pvp_deadline_reaper` either (a reducer left behind without
   its schedule table would become client-callable and appear there); control: the roster holds
   `join_game`.
3. `player`'s columns are exactly the six above, in that order.
4. `world_access`'s columns are exactly `id`, `rule`, in that order.
5. The definition's named types (`def.types()` if the section exists; otherwise skip this test and
   say so in your report) hold none of `BattleAction`, `BattleWild`, `PvpDeadlineSchedule`,
   `PvpAction`; control: `BattleWildUnit` is there.

### lpw-32.2 — delete, export and claim behave as today for every table that remains

This is a preservation criterion: the existing deletion, export and claim suites carry it and must
stay untouched in this round. Add only the two export tests that are red today, appended to
`server-module/src/privacy_tests.rs`, names ending `_lpw32_2`. Model them on
`an_export_holds_the_callers_handle_and_no_other_identitys_ih1_8`
(`privacy_tests.rs:8902`), using its fixture `ih1_export_world`, `seed_player`, `chunks_of`,
`m22s4_manifest_exportable`, `m22s4_expected_payload` and the `m22s4_*` JSON builders:

1. Through the shipped `request_data_export`: the caller's bundle holds one chunk per exportable
   table of the manifest, and no chunk is named `battle_action`. (Today the export writes an empty
   `battle_action` chunk.)
2. Through the shipped `request_data_export`: the caller's `player` chunk is exactly the payload
   whose one row holds, in order, `identity`, `entity_id`, `name`, `online`, `discriminator`,
   `lead_level`. Build the expected row with `m22s4_obj` in the test itself; do NOT call
   `ih1_player_json` (round 2 changes it) and do not construct a `Player` literal (go through
   `seed_player`).

### lpw-32.3 — a later change without its own marker still fails the two append-only checks

The two gates are `evals/battle-schema-snapshot.eval.mjs` (tables) and
`evals/spacetime-type-snapshot.eval.mjs` (types). Read both in full first; they are short. Each
compares the working baseline with the baseline at the merge-base ("layer 2",
`appendOnlyViolations(prev, next)`). The implementation will add, EXPORTED from
`evals/battle-schema-snapshot.eval.mjs`:

```js
// The slices whose spec declares a consolidation, each by its exact id.
export const DECLARED_CONSOLIDATIONS = ['lpw-32'];

// A baseline file's top-level `consolidation` key. When its value is a string (any string):
// `marker` is that string and `entries` is the baseline without the key. Otherwise `marker` is
// null and `entries` is the baseline as given (a non-string value stays, and the drift layer
// reports it as a table or type the source does not have). Never mutates its argument.
export function splitConsolidation(baseline)            // -> { marker: string | null, entries: object }

// Layer 2 for a whole baseline file. `prevEntries` / `nextEntries` are the two files with a
// string marker removed. The rules, in this order:
//  - `next`'s marker is a string that is not in DECLARED_CONSOLIDATIONS (exact match: no case
//    folding, no trimming): one violation naming the marker, followed by
//    appendOnly(prevEntries, nextEntries). An undeclared marker never skips anything.
//  - `next`'s marker is declared and differs from `prev`'s marker (null included): [].
//  - `next`'s marker is declared and equals `prev`'s, and the entries of the two files differ in
//    any way: one violation saying a schema change after a consolidation removes the marker,
//    followed by appendOnly(prevEntries, nextEntries).
//  - otherwise: appendOnly(prevEntries, nextEntries).
export function mergeBaseViolations(prev, next, appendOnly)   // -> string[]

// Everything the table eval reports, as a pure function of its three inputs: the drift of
// `parsed` against the baseline's entries, the zoning violations of `parsed`, and layer 2. A
// `prev` of null (the merge-base baseline could not be read) is one failure whatever the marker.
export function snapshotFailures({ parsed, baseline, prev })  // -> string[]
```

and, EXPORTED from `evals/spacetime-type-snapshot.eval.mjs`:

```js
// The same for the type eval: drift of `parsed` against the baseline's entries, then layer 2;
// a `prev` of null is one failure whatever the marker.
export function typeSnapshotFailures({ parsed, baseline, prev })  // -> string[]
```

The type eval will import `mergeBaseViolations` and `splitConsolidation` from the table eval, as
it imports `prevBaseline` today. Each eval's default export will pass the real parsed source, the
real working baseline and the real merge-base baseline to its `…Failures` function, and pass only
when the list is empty.

These evals are tested by their own `selfTeeth()` function, which returns the names of the cases
that failed; an eval whose teeth fail reports `pass: false`. That is the grandfathered convention
for these two files (the evals set is closed: no new eval file, no test file beside them), so your
tests for this criterion are NEW CASES INSIDE EACH FILE'S `selfTeeth()`. This is the one place a
round-1 test may use names that do not exist yet: call the functions above as if they were in
scope. In the type eval, add `mergeBaseViolations` and `splitConsolidation` to its existing
import from `./battle-schema-snapshot.eval.mjs`. (Before the implementation the table eval throws
a ReferenceError and the type eval fails to load; that is the red run.) Do not change the
existing cases, the default exports or the `--write` block.

Fixtures: at least three entries that differ from one another, the broken entry neither the first
nor the last, every fixture deep-frozen (`Object.freeze` at each level) so a function that
mutates its input fails loudly. A "break" below means a change `appendOnlyViolations` rejects:
for tables a dropped table, a removed column, a reordered column, a changed column type, a
changed pk and a flipped `scheduled`; for types a removed type, a removed field and a reordered
variant. Cover each break kind at least once.

Cases for `mergeBaseViolations` in EACH eval, with that eval's own `appendOnlyViolations` as the
third argument:

- break, `prev` unmarked, `next` marked `lpw-32` -> no violations (the consolidation itself).
- break, `prev` marked `lpw-32`, `next` marked `lpw-32` -> violations (a later change that kept
  the marker it inherited: the criterion's main case).
- break, `prev` marked `lpw-32`, `next` unmarked -> violations (the next schema change removed
  the marker).
- break, both unmarked -> violations (the behaviour without any marker).
- break, `next` marked with a string that is not declared, each its own case: `LPW-32`,
  `lpw-32 ` (trailing space), ` lpw-32`, `lpw-33`, `x`, the empty string, and `lpw-32` spelled
  with a Cyrillic `l` look-alike (build it with `String.fromCodePoint`, never a pasted character)
  -> violations that include the break AND one that names the marker; the same with `prev`
  marked `lpw-32` and with `prev` unmarked.
- break, `next`'s `consolidation` is not a string, each its own case: `true`, `1`, `0`, `null`,
  `{}`, `['lpw-32']` -> the break's violations are reported.
- no break (a legal tail append with a default / a tail-appended variant) with: both unmarked;
  `prev` marked `lpw-32` and `next` unmarked (the state of every schema change after the
  consolidation: it must not read the merge-base marker as a dropped table or type); `prev`
  unmarked and `next` marked `lpw-32` -> no violations, and nothing in the result mentions
  `consolidation`.
- nothing changed at all, both marked `lpw-32` (the tree right after the consolidation merges)
  -> no violations.
- a legal tail append, both marked `lpw-32` (a later schema change that kept the inherited
  marker) -> exactly one violation, and it names the marker; the same pair with a break -> that
  violation plus the break's.
- for a pair that does not consolidate (`prev` marked `lpw-32`, `next` unmarked, with a break),
  the result equals what `appendOnlyViolations` returns for the same two files with the marker
  key deleted.

Cases for `splitConsolidation` (in the table eval only): a string marker comes back as `marker`
and is absent from `entries`, with every other key present and equal; with no key `marker` is
`null`; each non-string value gives `marker: null` and stays in `entries`; a frozen input does
not throw.

Cases for the wiring, `snapshotFailures` in the table eval and `typeSnapshotFailures` in the type
eval (fixtures for `parsed` in the shapes `parseTables` / `parseSpacetimeTypes` return):

- `prev` null -> at least one failure, with `baseline` unmarked and with it marked `lpw-32`.
- `parsed` equal to the baseline's entries, a break against `prev`, `baseline` marked `lpw-32`
  and `prev` unmarked -> no failures.
- the same with `prev` also marked `lpw-32` -> failures.
- a marked consolidation whose `parsed` differs from the baseline's entries (a column the
  baseline lacks; a type the baseline lacks) -> a drift failure: the marker skips layer 2 only.
- table eval only: a marked consolidation whose `parsed` holds a table with an unindexed
  `zone_id` -> a zoning failure.
- `baseline` marked `lpw-32`, `parsed` equal to its entries, `prev` equal to the baseline -> no
  failures, and no failure names `consolidation` (the marker key is not read as a table or type).

Name each case so a failure reads as what broke (the existing cases show the style).

### lpw-32.4 — a client built before the consolidation is told to update the game

`client/src/net/protocolCheck.test.ts`: a new `describe`, test titles ending ` [lpw-32.4]`.
Import the real numbers from the wasm pkg as `client/src/net/wireContract.test.ts` does
(`import * as clientWasm from '../../../client-wasm/pkg/client_wasm.js'`, then
`clientWasm.protocol_version()` and `clientWasm.min_client_protocol()`; look at how that file
prepares the pkg before first use and do the same):
- against the numbers this build's module publishes, `checkProtocol` answers `'update-game'`
  for every client protocol from 1 to 6, each asserted by its literal (6 is the last protocol
  built before the consolidation);
- a client at this build's own `protocol_version()` is `'ok'`;
- the published floor is at most the published protocol (so the row is one a client can be
  admitted by).

## Doctrine for every test here

- Assert concrete values. Lead test names with the behaviour; the criterion tag is only the
  trailing token described above.
- Forbidden shapes (testing-tdd.md): no test that reads a hand-written source file as text, no
  pinned prose, no test that proves another test runs. The module definition, the export bundle
  and the wasm pkg are generated artifacts or executed code, which is why the tests above read
  those.
- Comments say what the test proves now. The repo's comment scan rejects criterion ids in
  comments (ids are allowed only as the trailing token of a test name or title) and history words
  ("no longer", "the old", "used to", "was", "retired" as a story about the past). Describe the
  state the test demands, not the change.
- Rust must pass `cargo clippy --all-targets --all-features -D warnings`: no `assert!` on a bare
  const, no unused imports or helpers, no `drop()` of a borrow-only value; alias a complex tuple
  type instead of spelling it inline twice.
- TypeScript must pass biome and `tsc`; inside `fc.property` use block-body arrows.

## Report

List each test (file, name, criterion), say for each why it fails on today's code, and list
separately: DEFECTS (anything in the spec or contract that looks wrong or untestable) and
QUESTIONS. Say "not compiled, not run" for everything: you have no shell.
