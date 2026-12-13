Extraction 5 of `docs/refactors/client-platform.md` §4, an interface change: the battle frame leaves `client/src/main.ts` for `client/src/shell/battleFrame.ts` behind a battle port and four owner functions (spec: `structure.spec.md` §st-28, `type: refactor · tier: hard`).

Items: none

## What changed

- **`client/src/shell/battleFrame.ts`** (new): the battle frame — the deploy panel, the tactical shell and the results panel, which one shows, the outcome latch, the tactics memos and the server-time estimate.
  - It takes all 44 names the plan's row 5 lists, measured again at base 5a2eac1f (every one top-level in `main.ts` there). 28 are module-private; 16 are exported because `main.ts` reads them: the three views, `resultsAwaitDrain`, `dismissedBattleId`, `battleSynced` (live `export let`), `serverClock` (an object used through its methods), `battleFrameShown`, `hideAllBattleViews`, `activeBattleView`, `tacticalOwnsStart`, `battleHint`, `refreshBattle`, `pumpStillThere`, `pumpClock`, `tradedIds`.
  - **The battle port** (`installBattlePort`, `BattlePort { stack, clearOutcomeEdge }`): the two upward reaches. `popOverBattleBeforeSwitch` and the results panel's Continue read the stack through `battlePort.stack()`; `holdResultsForPlayback` clears the outcome edge through `battlePort.clearOutcomeEdge()`. Until installed, each member throws `shell/battleFrame: the battle port is not installed` (the command port's pattern).
  - **Owner functions**, one per event: `mountBattleFrame(mount)` (the `battleMount` assignment in `main()`), `resetBattleFrame()` (`resetPredictionState`'s ten battle and tactics lines, verbatim and in order), `continueOutcome()` (`closeFrame`'s battle arm: the latch, then every battle view hides), and `feedServerClock()` (the body of the listener that feeds `serverClock`).
  - Imports: the wasm package namespace (with its comment), `net/`, `tactics/`, `ui/` modules, and the shell modules `commandPort`, `feedback`, `inputState`, `screenContext`, `session` — all above it in the module map. Its module scope registers nothing and writes nothing to the document (pinned by a test).
  - The move was made by a script that copies base line ranges (`/tmp/st-28-work/move.py`). A normalizer that strips only the token `export ` finds the moved base ranges differ from the module only at the declared rewrites: the wasm import path (one more `../`), the three `contextStack` reads, the two outcome-edge writes, `closeFrame`'s two arm lines re-indented into `continueOutcome`, and one re-pointed comment line (`/tmp/st-28-work/normdiff.py`).
- **`client/src/main.ts`:** the declarations gone; one import of the 21 names; `installBattlePort({ stack: () => contextStack, clearOutcomeEdge: () => { outcomeShownAtMs = null; autoContinuedAtMs = null; } })` right after `installCommandPort`, before the first listener; `continueOutcome()` in `closeFrame`'s battle arm; `resetBattleFrame()` in `resetPredictionState` at the position of the lines it replaced; `mountBattleFrame(mount)` in `main()`; `store.onBatchApplied(feedServerClock)` by name at the listener's position (client-shell rule 4), still right after `store.onBatchApplied(() => refreshBattle())`. Imports only the moved code used are pruned. The mirrored-tables comment names `shell/battleFrame.ts` for the battle-frame helpers.
- **`client/src/shell/battleFrame.test.ts`** (new, written by the tester; 39 tests, no module mock, the real wasm rules):
  - the export roster (`Object.keys` and `expectTypeOf<keyof>`), the port and owner signatures;
  - importing the module registers no store, `window` or `document` listener and writes no DOM;
  - the mount (nothing builds before it; the views build inside the mounted element; a second mount wins);
  - the port (throws its own message before install; the switch applies the port's stack `toBe` and `popPlayerFramesOverBattle` of it; the first show applies nothing; read at the call, a re-install replaces it; Continue reads the stack at the click, both directions);
  - `feedServerClock` (fed only while `tacticsShown` is set, at `Date.now()`);
  - `continueOutcome` (keeps the latch for an absent or Ongoing battle, latches a terminal one, hides every view including the shell during a results wait, clears the wait);
  - `resetBattleFrame` line by line through behaviour (the shell reset and hidden, the transcript fed again from its first event, the Wild deadline announced again, a first sighting pre-dismissed again, the clock windows forgotten; a shown deploy or results panel left shown);
  - the results wait (`clearOutcomeEdge` once while the shell still plays the battle; never when nothing plays or the shell fed another battle);
  - `tradedIds`.
- **Docs:**
  - `docs/refactors/client-platform.md`: §4 row 5 and item 5 are gone (rows 6–22 keep their numbers); the boot-wiring e2e rule names rows 14 and 15; §2.1 names `shell/battleFrame.ts` as the holder of the battle playback and the port as the route of the edge write; §2.2 names the battle port and splits the command port's eight callers between `battleFrame.ts` and `main.ts`; §2.3 row 8 reads "none: built"; row 22's importers name `battleFrame.ts` and the DEV hook's `activeUnitOf` in `main.ts`.
  - `docs/refactors/client-shell.md`: module-map row 9 gains `inputState` (the shell's `keycap`); both Ports rows read "none: … took both" with the callers' homes; the mount sentence names `mountBattleFrame`; `dismissedBattleId`'s readers drop `commands` and `tacticsBattle`'s read `commands`, `input`, `devHooks`, `main`; the four battle-frame rows leave "Owner functions the extractions add".
  - `ARCHITECTURE.md` §Client: a passage on `shell/battleFrame.ts` (what it owns, what `main.ts` reads, the four owner functions, the port, that its module scope registers and writes nothing); the ports paragraph lists four installed ports; the motion-preference getter is handed over by `battleFrame.ts`.
  - No `docs/DECISIONS.md` edit: not in touches, and the owner-modules entry already prescribes this shape.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The 44 names are declared in `shell/battleFrame.ts` and nowhere in `main.ts` | A declaration census at head (reviewer); the 16 exported ones appear in `main.ts` only as imports and uses. |
| `main.ts` reaches the battle state only through the port | Read as: `main.ts` writes the battle state only through the owner functions, reads it through live imports (client-shell.md rule 1), and `battleFrame.ts` reaches up into `main.ts` only through the battle port. The compiler enforces the writes (an import cannot be assigned); the module's only upward references are `battlePort.stack()` (3) and `battlePort.clearOutcomeEdge()` (1). Recorded as spec note n3. |
| The listener that feeds `serverClock` registers in the same order | `store.onBatchApplied(feedServerClock)` is the next statement after `store.onBatchApplied(() => refreshBattle())` (the two comment lines between them stand as at base), where the inline listener stood; the module registers nothing (test). Registering it before `refreshBattle` fails two `main.dispatch` tests (red-team). |
| Its plan line is gone | `client-platform.md` §4 row 5 and item 5. |

## Acceptance

Acceptance: 3/3 met, 0 deferred, 0 unmet — st-28 seed:8e026b0abf783b0b

- **ST28.1**, run in one CHECK: tsc and biome are clean; the merge-base is non-empty and `git diff --exit-code <merge-base> -- 'client/src/main.*.test.ts' client/test-util` passes with no untracked file in either; the `main.*` family through vitest JSON: `ST28.1-GREEN files 36/36 tests 989/989`, the base's count with every file byte-identical.
- **ST28.2:** full client vitest JSON: `ST28.2-GREEN files 264/264 tests 7391/7391 battleFrame 39/39` (base: 263 / 7352).
- **ST28.3:** `just e2e`, self-contained (a dev_reducers module build, a sandboxed in-memory SpacetimeDB 2.16.1 on an off-port, the e2e tree unchanged against the merge-base): `ST28.3-GREEN clean true passed 288 failed 0 flaky 0 skipped 1` (12.6 min serial; base 14.1 min). The base ran the same CHECK to the same counts (the one skip is `recruit.spec.ts` R4, skipped at base too).

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-28-work`.

- **Red** (commit 80243877, the tests without the module): `Failed to resolve import "./battleFrame"`, `Test Files 1 failed (1)`.
- **Module mutants:** 34 of 36 killed by `battleFrame.test.ts` (`mutants.py`): nine of the ten reset lines dropped (the tenth is a survivor below); the latch with `null` for the previous id, without the latch, without the hide, hiding only the panels; a port default that returns, a stack cached at install, an install ignored; a module-scope `store.onBatchApplied`; a mount that also builds, one that never assigns, one with `??=`; `feedServerClock` never feeding, on `performance.now()`, on the latest battle instead of the shown one; the switch passing the popped stack as `prev`, never popping; Continue unconditional, never, or capturing the stack at build; the hold without `clearOutcomeEdge` or without the wait; `hideAllBattleViews` without `tacticsShown = null` or `resultsAwaitDrain = null`; the results switch keeping `tacticsShown`; `tradedIds` empty. Two survive and are equivalent (both the red-team and the tester confirmed): `reset()`/`hide()` swapped on the shell (the same state either way), and dropping `lastTacticsVM = null` (a reset hides the shell, and a hidden shell always repaints).
- **Reach sweep** (`reach.py`): each new `main.ts` site removed at head, and the same code removed at base, against the `main.*` family — the same tests fail, by name, per site: the port's stack read 1, the outcome-edge closure 0, `continueOutcome` 14, `resetBattleFrame` 2, `feedServerClock` 2, `mountBattleFrame` 65. The red-team's wrong implementations add three shapes no client test catches, at base as at head: the port's stack closure caching its first stack, `resetBattleFrame` on reconnect only (not on a zone switch), and an emptied edge closure (redundant while the last batch listener's `syncStack` re-nulls both latches during a wait). `battleFrame.test.ts` proves the module side of each through a spy port; the wiring is the normalized diff's token rewrite of a direct read. Not a protected category (battle-frame UI), so the refactor adds no characterization test; filed as R-st-28-NOTE25403B (note n2).

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | Adopted: the export count (21), the doc rows to change, the missing `hintBarModel` type import, registering `feedServerClock` by name, the real `tacticsShown !== null` condition, a wider reach sweep, a reading of the spec's "only through the port". |
| Plan red-team | No behaviour change in the plan. Adopted: a module-scope-inert test, an exact `export `-only normalizer, the reset lines and the port members in the sweep, the `continuedBattleId(latest, null)` mutant, the equivalence notes. |
| `/simplify` (plan and code) | No change: every export and owner function has a `main.ts` reader or writer; the port mirrors the command port; no test proposed for deletion. |
| Reviewer (code) | No blocker. Fixed: two "writes nothing to the document" claims (the module header and ARCHITECTURE now say its module scope registers and writes nothing), `tacticsBattle`'s readers cell, the ARCHITECTURE ports sentence and two wraps. The tester closed the two test gaps it named (Continue read at the click; `hideAllBattleViews`'s wait clear). |
| Red-team (code) | No behaviour change. Its wrong implementations that survive are the three pre-existing wiring gaps above (filed) and two unreachable ones (`continueOutcome` hiding before latching differs only if a view's `hide` throws; a second mount is never made). Evaluation order: see below. |
| Verifier | **PASS.** Re-ran ST28.1 and ST28.2 to their EXPECT lines; all six paths in touches; no `main.*`, `test-util`, `e2e` or playwright-config diff, no skip/only/todo/mock in the new test, the tester's second round adds 70 lines and removes none; `move.py` on base reproduces both head files byte for byte and `normdiff.py` reports exactly the declared rewrites; the 44 names declared once in `battleFrame.ts` and nowhere in `main.ts`; the comment-scan findings as answered below. Fixed from its report: the evaluation-order list and two counts in this body. |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed. |

**Evaluation order (known, unasserted):** `main.ts`'s sorted imports load `./shell/battleFrame` before `./shell/config`, so the 41 modules first reached through it now evaluate before `config.ts`: `tactics/*`, `ui/battleModel`, `ui/battlePolicy`, `ui/tradeSessionModel`, `shell/feedback` with `shell/views` and the `ui/` modules it loads, `shell/inputState` with `input/gamepadSource`, `render/motionPreference` and `render/art/*` (verifier, from the module graph). `shell/screenContext` and `shell/session` still follow `config` (session imports it). None of the 41 touches the DOM, adds a listener or reads another module's state at load. `WASM_READY_MS` (`performance.now()` at config's evaluation, the `mr_client_wasm_ready_ms` metric) now includes their module-scope time — a small upward shift, not measured, asserted by nothing (notes n3, n4).

## CI (local)

`just ci` is **green at head 5ab6f870**: one direct invocation, exit 0 (10:46–10:51).
- Lint, typecheck and clippy are clean.
- nextest: 3911, 1620, 3582 and 57 tests.
- Account: 2862/2862.
- Evals: 15/15 PASS.
- Client: 7391/7391.
- Observability: validated (9 checks, 0 failed).

Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- `feedServerClock` is registered by name (`store.onBatchApplied(feedServerClock)`), per client-shell rule 4 (plan review), not as an arrow.
- The export count is 21, not 20 (plan arithmetic).
- Docs written by the orchestrator, not `doc-keeper`: the edits are the plan tables' row changes; the reviewer fact-checked each sentence against the code.

## touches-delta:

none

## boyscout-delta:

none

## moved-tests:

none — no test was re-pointed, renamed, replaced or deleted; every `client/src/main.*.test.ts` file and `client/test-util` is byte-identical to the merge-base (ST28.1's CHECK). `client/src/shell/battleFrame.test.ts` is new.

## pins:

none — no test reads a moved name as source text; SO2 in `main.dispatch.test.ts` reads `movementGate`, `worldBaseLive` and the three mirrored tables, whose rows stay byte-identical.

## comment-scan:

`mr-comment-scan` flags 36 work-tracking ids on 34 distinct lines, every one in a comment moved verbatim from `main.ts` (where it stands at base) or on two lines re-pointed by this diff that keep their base token (`main.ts`'s mount comment `bt-12:`, the views note's `bt-17:`). The move is byte-for-byte; dropping the ids is beyond a refactor's declared rewrites and over the Boy Scout cap, so it is listed for the later slice that re-points those comments (note n1).

## not-verified:

- The head is one commit behind `origin/master` (127509e0, #912: `justfile`, `scripts/e2e-lint*`; none of this slice's files). `git merge-tree` is clean; `just ci` and the e2e ran on this branch's base, not on 127509e0.
- `WASM_READY_MS`'s shift from the evaluation-order change was not measured.
- The three boot-level wiring gaps (the port's live stack read, the zone-switch reset, the outcome-edge closure) are untested at base and head; filed as R-st-28-NOTE25403B.
- The remote-only gates (gitleaks, cargo-audit, the CI e2e shards) run on the PR.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
