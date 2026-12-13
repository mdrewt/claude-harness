Extraction 7 of `docs/refactors/client-platform.md` §4, an interface change: the own character's movement — the drawn map, the predictor and its intents, the reconcile, the zone switch, the frame loop's world step and the renderer and telemetry handles — leaves `client/src/main.ts` for `client/src/shell/movement.ts` behind five owner functions (spec: `structure.spec.md` §st-30, `type: refactor · tier: hard`).

Items: none

## What changed

- **`client/src/shell/movement.ts`** (new): the own character in its zone — the drawn map, the predictor and the intents it sends (with their sequence numbers and the reject path), the reconcile against each batch, the zone switch and the prediction reset, the inputs still owed, the frame loop's world step, and the renderer and telemetry handles.
  - It takes all 28 names the plan's row 7 lists, measured again at base 5fcb3dd6 (every one top-level in `main.ts` there: 15 `let`, 7 `const`, 6 `function`, as the spec measured). 12 are module-private (`applyMove`, `resolver`, `frameWindow`, `lastCamX`, `lastCamY`, `worldRevealed`, `zoneSyncFailureCount`, `zoneWarpsById`, `lastSentSeq`, `MOVE_REJECT_POLICY`, `moveRejectLimit`, `noteMoveRejection`); 16 are exported because `main.ts` reads them: `rawMap`, `predictor`, `renderer`, `telemetry`, `sawFractionalOwnMotion`, `moveSendCount`, `moveRejectCount`, `lastRendered` (live `export let`), `owed` (an object used through its own methods: `main.ts` goes on calling its `clear` on reconnect), `step`, `jump`, `resetPredictionState`, `switchZone`, `reconcileFromStore`, `sendIntent`, `zoneWarps`.
  - **Five owner functions**, one per write `main.ts` made: `adoptRenderer(r)` and `adoptTelemetry(t)` (the two mounts), `stepWorldFrame(now)` (the frame loop's world step — drain, held re-issue, resolve, latch, camera hold, draw, frame sample — verbatim; `now` is the frame's clock reading, as the other pumps take it), `revealWorldAfterScopeEdge(settled)` (the scope callback's `worldRevealed` assignment, verbatim) and `setRawMapZoneForTest(zoneId)` (the DEV snapshot's test-only setter body, verbatim; `snapshot` exposes it by name under the same key).
  - `resetPredictionState` calls the battle frame's `resetBattleFrame` and the session's `resetEmitLatches` as before; the move send order, the sequence numbers and the `lastSentSeq` floor, the reject policy (`{ minGapMs: 3_000, cap: 16 }`), the zone switch's validate-then-draw-then-commit order and the `chrome.status.zoneEntered` cue are byte-identical.
  - Imports: the wasm package (`apply_move`, `set_active_zone`, `zone_map`, all already stubbed by every `main.*` wasm mock), `convert/`, `net/`, `observability/`, `prediction/`, `render/` (types only from `render/world`), `ui/eventRing`, the i18n resolver, and the shell modules `battleFrame`, `config`, `feedback`, `frames`, `inputState`, `screenContext`, `session` — module-map row 11's column exactly. Its module scope builds the boot map, the predictor, the owed-input set, the render resolver and the frame window; it registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves no string at import (pinned by a test).
  - The move was made by a script that copies base line ranges (`/tmp/st-30-work/move.py`, then `biome check --write`; `pipeline.sh` reproduces both head files byte for byte). An independent normalizer (`normdiff.py`) that strips only the token `export ` finds the moved ranges differ from the module only at the three declared comment rewrites (base lines 505, 539, 2072: the telemetry and renderer mounts now name their owner functions, and the reconcile's "the batch listener below" names the one `main.ts` registers), and the three owner bodies equal the base ranges dedented by four spaces. Biome changed nothing in the module.
- **`client/src/main.ts`:** the 28 declarations gone; one import of the 21 names; `const worldRenderer = new WorldRenderer(); adoptRenderer(worldRenderer);` where `renderer = new WorldRenderer()` stood, and `worldRenderer.init(…)` / `installResizeHandler(worldRenderer, …)` (client-shell rule 3: an import does not narrow after a mount); `adoptTelemetry(t)` in the telemetry `.then`; `revealWorldAfterScopeEdge(settled)` in `onScopeSettled`; `setRawMapZoneForTest,` in `snapshot`; `stepWorldFrame(now)` at the world step's position in the frame loop. The two batch listeners (`reconcileStack`, then the `reconcileFromStore` belt) stay where they were; the belt's comment names `shell/movement.ts` for the internal catch. The 34 import specifiers only the moved code used are pruned. No assignment to a moved binding remains outside the module (TypeScript rejects one to an import).
- **`client/src/shell/movement.test.ts`** (new, written by the tester; 63 tests, no module mock, the real wasm package and real store, fakes entering only through the owner functions and `adoptConnection`, spies only on globals and on dependency statics):
  - the export roster (`Object.keys` and `expectTypeOf` on every contracted signature); importing the module registers no store, `window` or `document` listener and changes no part of the document, `<html>` and `<body>` attributes included; a fresh module's state;
  - the owner functions: both mounts; the DEV setter (the asked map without the switch; a missing zone refused with its named error and `cause`, the map kept); the scope reveal's three edges;
  - the world step: it drains before the held re-issue (the Step it issues stays undrained until the next frame); no re-issue under a frame or while an input is owed; the render call's entities, camera and `nowMs` (the frame clock passed in, never `performance.now()`); the drain on the passed clock; the fractional latch (own slide only); the camera follow and hold; one frame sample per completed window; the interp gap;
  - the zone switch: idempotence; draw-then-commit-then-report with one zone change; the rebuilt predictor floored to the highest seq sent; a throwing draw, a missing zone and a failed validation (`TileMap.fromRaw` spied) each keeping every state; the failure streak (three in a row report once; a commit resets it; a throwing cue never counts); the zone cue; the active zone through real `apply_move` walkability after a commit and after a throwing draw;
  - the reconcile: the ack floor (ack 7 → seq 8); the early return after a failed switch, and its positive control; the safe-integer bound; no player row; the reconcile and correction metrics;
  - the send: seq 1, 2, 3 as bigints in the SDK shape; `moveSendCount`; a frozen link and no connection; owed before the reducer call; the round trip; a throwing round-trip sink still a success; a queue-cap decline;
  - the reject path: release, drop and forced reconcile; an op of another epoch; the breadcrumb text; the 2999 / 3000 ms gap and the cap of 16 as literals; a forced reconcile that diverges re-issues the held direction; the dev-log fate line;
  - the prediction reset (the floor, the held stack, the latch, the camera at 0,0) and `zoneWarps` (per zone, cached, empty for a missing zone).
- **`client/src/ui/i18n/catalogParity.test.ts`** (PARITY-02, the spec's named pin, in st-27's shape): the resolver roster gains `shell/movement.ts`; `main.ts`'s pinned list loses `chrome.status.zoneEntered` **and `chrome.status.contentStale`** (see plan-delta); a pinned assertion that `shell/movement.ts` resolves exactly those two (the failure report through `t` bound as `i18nT`, the cue through `tf`) and nothing through a11yCopy; the union is taken over the new file too. Both union `toEqual` lists are byte-identical (ST30.2's CHECK compares them with the base).
- **`client/src/net/switchZoneAtomicity.test.ts`:** one comment line names `shell/movement.ts` (the spec's only permitted edit; ST30.1's CHECK pins numstat 1/1, comment-only).
- **Docs:**
  - `docs/refactors/client-platform.md`: §4 row 7 and item 7 are gone (rows 8–22 keep their numbers); §2.1 names `shell/movement.ts` as the holder of `owed`, `lastRendered`, `worldRevealed`, `zoneWarpsById` and `zoneWarps`; §2.3 row 10 reads "none: built"; items 12 and 15 say `rawMap` is `shell/movement.ts`'s and `snapshot` sets the zone through its `setRawMapZoneForTest`; §3.2 D12 names `shell/movement.ts` as the caller's home, and its outcome reads "not worth moving: eight lines, and the fix is a store-shaped overload in `convert/`, which no row of section 4 takes" (at base: "not worth moving until `shell/movement.ts` exists"; note n3).
  - `docs/refactors/client-shell.md`: module-map row 11 names both handles; the world step's Pumps row names `stepWorldFrame` and says it takes the frame's clock reading as a number; the four movement rows leave "Owner functions the extractions add"; the Owners definition counts an outside writer in the shell module that holds the caller (the `resetPredictionState: reset` rows); the ARCHITECTURE bullet of "Prose that names `main.ts`" drops `switchZone`.
  - `ARCHITECTURE.md` §Client: a passage on `shell/movement.ts` (what it owns, what `main.ts` reads and calls, the five owner functions, the inert module scope); `shell/movement.ts` reads the motion preference in the world step; the battle frame's reset is called by `shell/movement.ts`'s `resetPredictionState`; the connection section's `zoneWarps` and "draws no character until settled", the prediction section's `switchZone`, the resolver's walkability and the frame-loop sentence name `shell/movement.ts`.
  - No `docs/DECISIONS.md` edit: not in touches, no decision changed, and the owner-modules entry already prescribes this shape.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The 28 names are declared in `shell/movement.ts` and nowhere in `main.ts` | A declaration census at head: each of the 28 declared once at the top level of `movement.ts`, none in `main.ts` (grep `^(export )?(let\|const\|function) <name>\b`); the 16 exported ones appear in `main.ts` only as imports and uses. |
| Nothing outside the module assigns `rawMap`, `lastSentSeq` or the move counters | TypeScript rejects an assignment to an import (`lastSentSeq` is not even exported); `grep -rnE "\b(rawMap\|lastSentSeq\|moveSendCount\|moveRejectCount)\s*(=[^=]\|\+=\|\+\+)" client/src --include=*.ts` hits `shell/movement.ts` only (outside its tests). |
| `movement.ts` registers nothing on `store`, `window` or `document` | `movement.test.ts`'s inertness test (spies `store.onBatchApplied` and wraps `addEventListener` on both targets around a fresh import); the module-scope listener mutant is killed by it. |
| `main` mounts renderer and telemetry, writes the camera hold, the motion latch, `frameWindow`, `lastRendered` in the frame loop and sets `worldRevealed` from the scope callback through functions the module owns; `snapshot` sets `rawMap` through one | `adoptRenderer`, `adoptTelemetry`, `stepWorldFrame(now)`, `revealWorldAfterScopeEdge(settled)`, `setRawMapZoneForTest` — each `main.ts` call site at the base code's position (reach sweep below). |
| `owed` keeps its methods; `main` still calls its `clear` on reconnect | `owed.clear()` stands in `onReconnect` as at base; removing it fails `main.*` (reach sweep H7). |
| `resetPredictionState` calls the battle frame's reset through that port as today | `resetBattleFrame()` stands in `resetPredictionState` (moved verbatim); removing it fails 2 `main.*` tests at head as at base (P7). |
| Send order, sequence numbers, reject policy, validate-then-commit, the `zoneEntered` line unchanged | The normalizer: the bodies are byte-identical; `movement.test.ts` pins each (mutants S*, R*, Z* killed). |
| Its plan line is gone | `client-platform.md` §4 starts at row 8 and item 8. |

## Acceptance

Acceptance: 3/3 met, 0 deferred, 0 unmet — st-30 seed:33715359f9921ac6

- **ST30.1**, one CHECK: tsc and biome clean; the merge-base non-empty; `client/src/main.*.test.ts` and `client/test-util` byte-identical with nothing untracked; every changed or untracked file within the eight touched paths; `switchZoneAtomicity.test.ts` numstat 1/1 and comment-only; the `main.*` family through vitest JSON: `ST30.1-GREEN files 36/36 tests 989/989` (the base's count).
- **ST30.2:** full client vitest JSON, `movement.test.ts` all passing, the unique PARITY-02 title passing, `'shell/movement.ts',` once in the file, no fewer `expect(` than base, one union anchor each, both union lists equal to the merge-base's, and both edited test files at their reviewed sha256: `ST30.2-GREEN files 266/266 tests 7475/7475 movement 63/63 parity-02 passed union same content pinned` (base 265 / 7412).
- **ST30.3:** `just e2e`, self-contained (a dev_reducers module build, a sandboxed in-memory SpacetimeDB 2.16.1 on an off-port, the e2e tree, playwright config and justfile unchanged against the merge-base): `ST30.3-GREEN clean true passed 288 failed 0 flaky 0 skipped 1` (13.5 min). The base ran the same CHECK to the same counts.

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-30-work`.

- **Red** (commit e185a5d7, the tests without the module): `movement.test.ts` fails `Failed to resolve import "./movement"`; PARITY-02 fails on the roster (`shell/movement.ts` absent); the other 1012 tests of the run (the `main.*` family, `switchZoneAtomicity`, the rest of `catalogParity`) pass.
- **Reach sweep at base** (`sweep.py`, `mutants_base.py`; 73 mutants of the code that moves, run in `main.ts` at 5fcb3dd6 against `main.*` + `switchZoneAtomicity`): 39 killed. The survivors were the brief's must-kill list for the new test file — among them the zone switch's prediction reset, its validate-then-commit order and idempotence, the ack floor, the early return after a failed switch, the safe-integer bound, the reject policy (gap, cap, breadcrumb, counter), the camera hold and the frame sample. The plan red-team found the base F1 and F11 mutants invalid (a deleted declaration and a syntax error); both were rewritten for head.
- **Module mutants at head** (`mutants_head.py`: the base set re-anchored, F1 as the real drain reorder, F11 with valid syntax, plus 14 owner-function and module-scope mutants, then the round-4 pair): 87 + 2 run against `movement.test.ts`; with `main.*` and `switchZoneAtomicity` added, every one is killed except two: **P2** (`resetPredictionState` without `resolver.reset()` — survives at base too; the tester found no small fixture where forgetting a remote's draw state changes what is drawn) and **F9** (dropping `frameWindow = obsTick.state`, equivalent: `frameTick` mutates its state in place and returns the same object). Six survivors of the file alone (P6, P7, C6, F13, F15, O12) are killed by the `main.*` suites.
- **Reach sweep at head** (`mutants_mainhead.py`, each new `main.ts` site removed, against `main.*`): `adoptRenderer` 37 failing tests, `adoptTelemetry` 1, `revealWorldAfterScopeEdge` 3, `stepWorldFrame` 66, the reconcile listener 52, `owed.clear()` 1, `resetPredictionState` in `onReconnect` 6 — and the DEV setter's `snapshot` key 0 (it is read only by `client/e2e/zoneSync.spec.ts`, as at base, where removing the setter's assignment also failed no client test; the e2e covers it).
- **Red-team, code** (its scratch `/tmp/st30-rt.sZMDfd`): about 125 further wrong implementations; of the 35 that survive the client suites, the 25 re-run at base survive there too — pre-existing gaps the move carried over unchanged, listed in note n4 and filed as **R-st-30-NOTE7794C5** (netcode-determinism, LOW). The one it found in the seq floor (a second reset) is pinned by round 4.

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | One blocker, fixed before the tests: ST30.2's matcher hit both titles holding `PARITY-02:`. Adopted: the brief's line ranges, the hint host in the test harness (without it a failure-report test passes vacuously) with a positive control, the clock stub before the import, F9 equivalent, the required/optional split, D12 in client-platform §3.2, the `contentStale` reading (Q5: the move forces it; the spec's disposition, applied to the key its count missed). |
| Plan red-team | No behaviour change in the plan. Adopted: the drain-order test (the base F1 mutant was invalid), `TileMap.fromRaw` spied for Z2, real-wasm walkability for `set_active_zone`, `vi.stubEnv` for the fate line, six more must-kill shapes (X1, X2, X3, X6, X11, X15), the CHECK floors and scope guards, the frame-window seed timing note. |
| `/simplify` (code) | No change: each owner function exists because TypeScript rejects assigning an import and has one `main.ts` caller; every export has a `main.ts` reader; no unused test helper (biome); no new pattern or dependency needing a DECISIONS entry. |
| Reviewer (code) | No blocker, no behaviour change. Fixed: the telemetry mount comment (`startClientTelemetry` never rejects and may resolve the no-op), the DEV setter's doc (it draws nothing), ARCHITECTURE's battle-frame list lead-in, "the moved functions" named, `lastRendered` and `owed.clear()` in ARCHITECTURE, "resolves the characters to draw", a ragged reflow, client-shell row 11 and the Owners definition, D12's outcome; the tester renamed the setter test, dropped script ids from comments and named the spies. Reported, not fixed (moved verbatim): note n3. |
| Red-team (code) | No behaviour change: every moved body is byte-identical (ordered, comment-stripped, indent-normalised), including argument order. Gate holes fixed: ST30.2 could print GREEN over a weakened PARITY-02 or a gutted movement test (now pins both files' sha256), and ST30.1's comment-only filter skipped added lines starting with `+`/`-`. Coverage gaps: see above. At 1a3d111a (62 tests) `movement.test.ts` was green under five `--sequence.shuffle` runs and failed 34/62 under `--sequence.concurrent` (file-level clock and fixture state; the project does not run concurrent mode); not re-measured at the head's 63. |
| Verifier | **PASS** at f68f91e4. Re-ran ST30.1 and ST30.2 to their EXPECT lines; scope ⊆ touches, no `main.*`, `test-util`, `e2e`, playwright-config or justfile diff, `switchZoneAtomicity` one comment line; the PARITY-02 diff is the disposition only and 7412 → 7475 is exactly the 63 new tests; no skip/only/todo/mock in the new file; `pipeline.sh` on base reproduces both head files byte for byte and `normdiff.py` reports exactly the three comment rewrites with the owner bodies identical; all 48 names the module imports are bound in base `main.ts` to the same original from the same module; the 28-name census. Fixed from its report: three counts in this body. |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed; no rule moved into TS (the moved code calls the same wasm exports). |

**Evaluation order (known, unasserted):** `movement.ts`'s module scope (`zone_map(ZONE_ID)`, the predictor, the owed-input set, the render resolver, `createFrameWindow(performance.now())`) now runs while `main.ts`'s imports evaluate, before `main.ts`'s body (the locale block, the port installs). Thirteen modules first reached through it evaluate later than at base (`convert`, `zoneSyncGuard`, `frameWindow`, `interpConfig`, `render/config`, `interpolation`, `interpGap`, `heldKeys`, `owedInputs`, `predictor`, `render/map`, `slideClock`, `renderResolver`); none has a load-time effect beyond constants (red-team, static import graph). The frame window is seeded a few milliseconds earlier; a first tick near its 1000 ms edge could emit a one-frame sample. A throwing boot `zone_map` now stops the page before the `<html lang|dir>` writes rather than after (a dead page either way).

## CI (local)

`just ci` is **green at head f68f91e4**: one direct invocation, exit 0 (`/tmp/st-30-work/just-ci-2.log`).
- Lint, typecheck and clippy are clean.
- nextest: 3911, 1620, 3582 and 57 tests.
- Account: 2862/2862.
- Evals: 15/15 PASS.
- Client: 7475/7475.
- Observability: validated (9 checks, 0 failed).

An earlier run at 1a3d111a was green too (9.5 min). Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- **Two catalog keys move, not one.** The spec names `chrome.status.zoneEntered` ("switchZone's one literal `tf` call"); `switchZone` also resolves `i18nT('chrome.status.contentStale')` for its failure report, and no other `main.ts` code resolves it (base `main.ts:2051`, `:2064`). PARITY-02's `main.ts` list therefore loses both and `shell/movement.ts`'s pinned list holds both; the union is unchanged — the spec's disposition applied to the key its count missed, in st-27's shape (note n2).
- The world step's pump takes the frame's clock reading as a number (`stepWorldFrame(now)`); client-shell's Pumps row said "nothing" for its input.
- `snapshot` exposes `setRawMapZoneForTest` by name under the same key (the setter does not use `this`; `zoneSync.spec.ts` calls it as a method); `onScopeSettled` keeps its arrow, now calling `revealWorldAfterScopeEdge(settled)`.
- client-platform §3.2 D12's outcome is rewritten (its precondition, "until `shell/movement.ts` exists", is met; whether to section the `convert/` overload is left to the supervisor, note n3).
- ST30.2 also pins the two edited test files' content hashes (red-team: a weakened PARITY-02 printed GREEN without it).
- Docs written by the orchestrator, not `doc-keeper`: they are the plan tables' row changes and one ARCHITECTURE passage; the reviewer fact-checked each sentence against the code.

## touches-delta:

none

## boyscout-delta:

none

## moved-tests:

- `client/src/ui/i18n/catalogParity.test.ts :: catalogParity (M24 S7, ADR-0263 §5.3) > m24s7/21r-b PARITY-02: I18N-27 — …` → the same test (re-pointed per the spec's named disposition: the roster gains `shell/movement.ts`; `chrome.status.contentStale` and `chrome.status.zoneEntered` move from `main.ts`'s pinned list to a new pinned assertion on `shell/movement.ts`; the union is taken over the new file; both union lists byte-identical; title unchanged).

No other test was re-pointed, renamed, replaced or deleted. Every `client/src/main.*.test.ts` file and `client/test-util` is byte-identical to the merge-base (ST30.1's CHECK); `client/src/net/switchZoneAtomicity.test.ts` changes one comment line. `client/src/shell/movement.test.ts` is new.

## pins:

- PARITY-02 (`client/src/ui/i18n/catalogParity.test.ts`): disposition per the spec, as above, with the second key (plan-delta).
- `client/src/net/switchZoneAtomicity.test.ts`: reads no source; its line-24 comment names `shell/movement.ts` (the spec's only permitted edit). Its line 369 assertion message (`main.ts:768`) and its lines 238-240 (a `main.wiring.test.ts` tooth that no longer exists) stay as they are (note n1).
- No source scan reads a moved name (every file-reading test under `client/src` checked); the whole-tree scans cover `shell/movement.ts` without an edit; the boot harness's wasm stubs already carry the three exports the module imports.

## comment-scan:

`mr-comment-scan` reports 17 findings on 15 lines of `client/src/shell/movement.ts`: work-tracking ids (`M8.6b`, `M12.5c` ×2, `M13.5e` ×2, `RT-SZ-01`, `qf-15`, `M8.8e` ×2, `ctl-2`, `wap-4`) and history words ("the old", "previously", "no longer"), every one in a comment moved verbatim from `main.ts`, where it stands at base. No flagged id or word is on a line this diff wrote, and the test file has none. The move is byte-for-byte; rewriting those comments is beyond a refactor's declared rewrites.

## not-verified:

- The two mutants that survive every client test: P2 (`resetPredictionState` without `resolver.reset()`; survives at base too) and F9 (equivalent). The red-team's ~35 further survivors, all pre-existing at base where re-run, are R-st-30-NOTE7794C5.
- The DEV `snapshot`'s `setRawMapZoneForTest` key is reached only by `client/e2e/zoneSync.spec.ts` (as at base); covered by ST30.3, not by a client test.
- The frame window's earlier seed (evaluation order) was not measured; asserted by nothing.
- `--sequence.concurrent` was not re-measured on the head's 63-test file.
- The remote-only gates (gitleaks, cargo-audit, the CI e2e shards) run on the PR.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
