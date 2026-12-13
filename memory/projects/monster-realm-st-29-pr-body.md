Extraction 6 of `docs/refactors/client-platform.md` §4, an interface change: the context stack and the frames on it leave `client/src/main.ts` for `client/src/shell/frames.ts`, with four owner functions taking over the writes `main.ts` made (spec: `structure.spec.md` §st-29, `type: refactor · tier: hard`).

Items: none

## What changed

- **`client/src/shell/frames.ts`** (new): the context stack and what sits on it — the one player open (`openFrame`), the syncs (`syncStack`, `reconcileStack`), the three mirrored-frame tables, the screen host, the overlay and movement gates, the outcome edge, and the focus a close leaves.
  - It takes all 36 names the plan's row 6 lists, measured again at base cef336f8 (every one top-level in `main.ts` there; `contextStack` a `let`). 11 are module-private (`overlayProbes`, `overlayHandles`, `screenViews`, `frameOpens`, `runStackCommands`, `autoContinuedAtMs`, `shownPlayerFrames`, `syncedTop`, `judgeCloseFocus`, `lastCareTickAtMs`, `CARE_READINESS_TICK_MS`); 25 are exported because `main.ts` reads them (`contextStack`, `outcomeShownAtMs`, `closeLeftFocusAdrift` as live `export let`; `screenHost` used through its methods; `FrameOpen` a type).
  - `movementGate` and `worldBaseLive` are exported by name (`export { movementGate, worldBaseLive };`), so each keeps the column-0 `function` header SO2-5 reads; the three tables stay private `const`s with their SO2-6 headers.
  - **Owner functions**, one per write `main.ts` made: `sweepForReconnect()` (the `onReconnect` sweep's six lines, verbatim), `takeResultsAutoContinue(now)` (the frame loop's results auto-advance: it marks the edge taken and returns true; `main()` then dispatches the pop, the order at base), `pumpCareReadiness(now)` (the frame loop's care-readiness tick, verbatim), and `clearOutcomeEdge()` (the battle port closure's two nulls). `now` is the frame's clock reading, passed as a number.
  - Imports: the shell modules `battleFrame`, `feedback`, `inputState`, `screenContext`, `session`, `views` — module-map row 10's column exactly — and `tactics/presentation`, `ui/battleModel`, `ui/battlePolicy`, `ui/contextStack`, `ui/overlayRegistry`, `ui/screens/index`, `ui/screens/types` and three view types. No wasm import of its own and no catalog resolver: the catalogParity roster and the boot harness's wasm stubs are unchanged. Its module scope builds the tables, the open registry and the screen host and registers nothing (pinned by a test).
  - The move was made by a script that copies base line ranges (`/tmp/st-29-work.z7vOou/move.py`, `imports2.py`, then `biome check --write`; `pipeline.sh` reproduces both head files). A normalizer that strips only the token `export ` (and joins a header biome wrapped) finds the moved ranges differ from the module only at the two declared comment rewrites (`normdiff.py`): the tables' comment drops "main.ts is coverage-excluded" (frames.ts is measured), and the care tick's comment names "`main.ts`'s last batch listener" for "the per-batch observe above". Biome re-wrapped `socialPanelView`'s header, which `export ` pushed past 100 columns.
- **`client/src/main.ts`:** the declarations gone; one import of the 29 names; `installBattlePort({ stack: () => contextStack, clearOutcomeEdge })`; `sweepForReconnect()` at the sweep's position in `onReconnect` (its so-1 comment stays above the call); `if (takeResultsAutoContinue(now)) void dispatch({ kind: 'pop' });` and `pumpCareReadiness(now);` at their positions in the frame loop. Imports only the moved code used are pruned. No assignment to `contextStack` remains outside `frames.ts` (TypeScript rejects one to an import).
- **`client/src/main.dispatch.test.ts`:** SO2's one path line reads `shell/frames.ts` instead of `main.ts`; every expectation and message is byte-identical (ST29.1's CHECK pins the one-line diff).
- **`client/src/shell/frames.test.ts`** (new, written by the tester; 21 tests, no module mock, the real wasm package through `shell/battleFrame.ts`):
  - the export roster (`Object.keys` and `expectTypeOf<keyof>`), the owner signatures, the two gates' own function names;
  - importing the module registers no store, `window` or `document` listener and writes no DOM;
  - a fresh module's state (the bare world stack, no outcome edge, no adrift close);
  - `clearOutcomeEdge`: each null separately, and through a real battle port while the results wait for a playing tactical shell;
  - `takeResultsAutoContinue`: no edge, 2999 then 3000 on one edge, once per edge, the panel hidden, a new edge after a frame over the outcome closes;
  - `sweepForReconnect`: a closing frame popped and hidden once, with the swept stack already assigned when its hide runs; a frame over a battle; the sync before the sweep (a dialogue shown since the last sync is kept, never hidden); kept frames; `resetRepeat` once on a shrink, never without one;
  - `pumpCareReadiness`: 999 / 1000 / 1999 / 2000 with the box open, the box covered by another frame, and a missed tick at 1500 that does not move the clock. Every `now` differs from the stubbed `performance.now`.
- **Docs:**
  - `docs/refactors/client-platform.md`: §4 row 6 and item 6 are gone (rows 7–22 keep their numbers); §2.1 names `shell/frames.ts` as the holder of `worldIsBare` and the port's `clearOutcomeEdge` as the `frames.ts` owner function; §2.3 row 9 reads "none: built".
  - `docs/refactors/client-shell.md`: the battle port row names `frames.ts`'s `clearOutcomeEdge`; the Pumps prose and the two frames pump rows say the pump takes the frame's clock reading as a number; the `outcomeShownAtMs` and `autoContinuedAtMs` Owners rows gain the battle port's clear; the two frames rows leave "Owner functions the extractions add"; the two SO2 rows leave "What reads `main.ts`"; the DECISIONS bullet leaves "Prose that names `main.ts`".
  - `ARCHITECTURE.md` §Client: a passage on `shell/frames.ts` (what it owns, what `main.ts` reads, the three owner functions `main.ts` calls, the clear `main.ts` installs for the battle port, the inert module scope); the battle frame's port passage names `shell/frames.ts` as the owner of what it carries; `openFrame`, `movementGate()` and the three tables are named in `shell/frames.ts`; `screenCtx` is passed by `main.ts` and `shell/frames.ts`.
  - `docs/DECISIONS.md` "Context stack ownership", rewritten in place: `client/src/shell/frames.ts` owns the stack (only it assigns it; every other module only reads it), the open path is that module's `openFrame`, and the rules-out list names its three tables and an assignment to the stack outside it. At base the entry named no file (st-19 had dropped "the three main.ts tables"), so the home was added rather than swapped (note n2).

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The 36 names live in `shell/frames.ts` and nowhere in `main.ts` | Each declared exactly once in `frames.ts`, none in head `main.ts` (verifier's census). |
| `main` sweeps the stack on reconnect and writes `autoContinuedAtMs` / `lastCareTickAtMs` in the frame loop through owner functions | `sweepForReconnect()`, `takeResultsAutoContinue(now)`, `pumpCareReadiness(now)` at the base code's positions (`main.ts:4123`, `:4395`, `:4408`). |
| The battle frame clears `outcomeShownAtMs` / `autoContinuedAtMs` through its port | `installBattlePort({ stack: () => contextStack, clearOutcomeEdge })` (`main.ts:522`); `holdResultsForPlayback` calls `battlePort.clearOutcomeEdge()` (`battleFrame.ts:554`). |
| Nothing outside `frames.ts` assigns `contextStack` | `grep -rn "contextStack\s*=[^=>]" client/src` hits `frames.ts` only (lines 190, 287, 336, 434); TypeScript rejects an assignment to an import. |
| SO2: the path line is the only edit | ST29.1's CHECK: `git diff --numstat` of `client/src/main.*.test.ts` is exactly `1 1 client/src/main.dispatch.test.ts`, and the two lines are the exact old and new path lines. |
| "Context stack ownership" names `shell/frames.ts` | Three mentions, rewritten in place. |
| The plan's row-6 line is gone | `client-platform.md` §4 starts at row 7 and item 7. |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-29 seed:74064f7dba0e64a6

- **ST29.1**, run in one CHECK: tsc and biome clean; the merge-base is non-empty; `client/test-util` unchanged with nothing untracked; the only changed `main.*` test file is `main.dispatch.test.ts`, numstat 1/1, and its two diff lines are exactly the old and new SO2 path line; the `main.*` family through vitest JSON: `ST29.1-GREEN files 36/36 tests 989/989` (the base's count).
- **ST29.2:** full client vitest JSON: `ST29.2-GREEN files 265/265 tests 7412/7412 frames 21/21` (base 264 / 7391).

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-29-work.z7vOou`.

- **Red** (commit f97e506f, the tests without the module): `frames.test.ts` fails `Failed to resolve import "./frames"`; SO2-5 and SO2-6 fail `ENOENT ... client/src/shell/frames.ts`; the other 119 `main.dispatch` tests pass.
- **Module mutants:** 27 of 27 killed by `frames.test.ts` (`mutants.py`): `clearOutcomeEdge` without either null or empty; the auto-advance without its latch, always false, without its guard, with cap 2999, ignoring the panel, latching every call, reading `performance.now()` for `now`; the sweep without its sync, without `resetRepeat`, with it unconditional, without the assignment, with the commands before it, without the commands; the care tick at 999 or 1001, with `>`, stamping outside the `if` or from `performance.now()`, never stamping, without the box condition, without the observe, only when the box is on top; an aliased gate export; a module-scope `store.onBatchApplied`.
- **Reach sweep** (`reach.py`): each new `main.ts` site removed at head, and the same code removed at base, against the `main.*` family. The same tests fail, by name, per site: `sweepForReconnect` 16 (main.reconnectStack 14, main.controls 2), `takeResultsAutoContinue` 3 (main.dispatch), `pumpCareReadiness` 3 (main.controls), the port's `clearOutcomeEdge` emptied 0. That last shape fails no client test at base either (7391/7391): the last batch listener's `syncStack` re-nulls both latches while the results wait. It is the gap R-st-28-NOTE25403B (3) records (note n6). `frames.test.ts` proves the function, including through a real battle port; the `main.ts` wiring (passing it by name) rests on the normalized diff.

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | No blocker. Adopted: the doc edits (client-platform, client-shell, ARCHITECTURE), the hint host installed in the tests, the pumps' prose, the missing Owners writer, the covered-box care test, three more stale comments (note n3), a corrected evaluation-order account, the `moved-tests:` rows. |
| Plan red-team | No behaviour change. Adopted: the killing cases for each owner function's surviving mutants (the stack recorded at hide, `now` apart from the stubbed clock, 2999/3000, 999/1000, a missed tick), the gates' `.name` check; the port wiring gap recorded (note n6). |
| `/simplify` | No change: each owner function has one `main.ts` caller and exists because TypeScript rejects assigning an import; the export list is forced by SO2's frozen headers; `clearOutcomeEdge` repeating `syncStack`'s two nulls would mean editing a verbatim-moved body; the test fixtures copied from `battleFrame.test.ts` could only be shared by editing a file outside touches; no test is redundant (each kills a measured mutant). |
| Reviewer (code) | No blocker. Fixed: the `frames.ts` header (it said `main.ts` calls `clearOutcomeEdge`; `battleFrame` calls it through the port) and the `clearOutcomeEdge` doc (the edge restarts at the first sync with no results waiting); ARCHITECTURE's owner list and care-tick sentence; DECISIONS' "only reads it"; client-shell's Owners rows; four wraps; the test file's header (the tester's). Kept: the gates' `.name` test (it kills the aliased-export mutant). |
| Red-team (code) | No behaviour change. Move fidelity checked independently against `git diff -U0`; tsc and biome clean; live bindings read the same as at base. Mutants on the moved non-owner bodies found four gaps that survive at base as at head (note n4). |
| Verifier | **PASS.** Re-ran both CHECKs to their EXPECT lines; scope ⊆ touches; no test weakened; `pipeline.sh` on base reproduces both head files byte for byte and `normdiff.py` reports exactly the two comment rewrites; the 36 names declared once in `frames.ts`; 27/27 mutants killed; the reach sweep reproduced. |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed. |

**Evaluation order (known, unasserted):** `main.ts`'s sorted imports load `./shell/frames` right after `./shell/feedback`, so the modules first reached through it evaluate earlier than at base: `ui/screens/*` with the adapters, `ui/overlayRegistry`, `ui/contextStack` (`battleFrame` imports it type-only), `ui/dialogueContent`, `ui/dialogueModel`, `ui/questLogModel`, `ui/noticeModel` (red-team, from esbuild bundles of both trees: 317 → 318 modules). `shell/session`, `shell/config` (`WASM_READY_MS`) and `shell/inputState` keep their relative positions. None of the moved-up modules touches the DOM, `window`, storage or `matchMedia`, or resolves a string, at load. `new ScreenHost(...)` now runs at `frames.ts`'s import; its constructor only stores its arguments.

## CI (local)

The full `just ci` was **not green in one invocation**. All three direct runs (12:42, 12:44, 12:52) stopped at `account-test` on the Docker port-forward flake in `account-service/src/deployment.test.ts`, 2861/2862 each time (acs-4.2 twice, acs-4.3 once). The signature each time was `discovery did not answer 200 within 60 s: connect ECONNREFUSED`. Nothing under `account-service/` or `ops/` changed. Per recipe at head 584640bc:
- **`just account-test` alone:** 2862/2862 (12:46).
- **Every other `ci` recipe, in one invocation:** exit 0 (12:47–12:52).
  - lint, typecheck and account-typecheck are clean.
  - test: nextest 3911, 1620, 3582 and 57 tests, plus the doc tests and node `--test` doors.
  - module-definition passes.
  - Evals: 15/15 PASS.
  - security and wasm pass.
  - Client: typecheck clean, 7412/7412.
  - client-verify-build passes.
  - observability-validate: 9 checks, 0 failed.

Recorded on R-lpw-39-NOTE8318F6 (notes n5, n7).

Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- The pumps take the frame's clock reading as a plain `now: number` (as `pumpStillThere` and `pumpClock` do); client-shell.md's Pumps prose and rows say so, where they had said "one parameter object" and "nothing".
- `clearOutcomeEdge` is a fourth owner function the design's table never listed: the battle port's clear must assign `frames.ts` bindings, and TypeScript rejects an assignment to an import.
- `movementGate` and `worldBaseLive` are exported by name, not with inline `export` as client-shell.md's SO2 row proposed: the spec froze SO2 but its path, and SO2-5 matches `function movementGate(` at column 0 (note n4 records the switch for when SO2 is next edited).
- Biome re-wrapped `socialPanelView`'s header once `export ` pushed it past 100 columns.
- Docs written by the orchestrator, not `doc-keeper`; the reviewer fact-checked each sentence against the code.

## touches-delta:

none

## boyscout-delta:

none

## moved-tests:

- `client/src/main.dispatch.test.ts :: main.ts source shape (so-2) > SO2-5-GATE-PURE: …` → `client/src/main.dispatch.test.ts :: main.ts source shape (so-2) > SO2-5-GATE-PURE: …` (re-pointed: its source path reads `client/src/shell/frames.ts`; title, needles and messages unchanged)
- `client/src/main.dispatch.test.ts :: main.ts source shape (so-2) > SO2-6-SHAPE: …` → `client/src/main.dispatch.test.ts :: main.ts source shape (so-2) > SO2-6-SHAPE: …` (re-pointed the same way, through the shared `so2MainLines`)

No other test was re-pointed, renamed, replaced or deleted. `client/src/shell/frames.test.ts` is new.

## pins:

- SO2-5 and SO2-6 (`client/src/main.dispatch.test.ts`, `so2MainLines`): disposition per the spec, re-pointed at `client/src/shell/frames.ts` with every expectation and message byte-identical. They still say `main.ts` in their describe title, section comment and one failure message, which the spec freezes (note n3).
- No other test reads a moved name as source text. `mainMenuScreen.test.ts` reads `main.ts` for `menuState`, which stays; the whole-tree scans cover `frames.ts` without an edit; `frames.ts` resolves no catalog string, so catalogParity's roster is unchanged.

## comment-scan:

`mr-comment-scan` flags 16 work-tracking ids (`so-2` ×6, `bt-12` ×2, `ctl-10a` ×2, `ctl-5`, `ctl-13`, `ts-6b`, `bt-17`, `rb-19`, `qf-3`), every one in a comment moved verbatim from `main.ts`, where it stands at base. No flagged id is in a line this diff wrote. The move is byte-for-byte, and dropping the ids is beyond a refactor's declared rewrites.

## not-verified:

- A single green full `just ci` invocation: see CI above (account-test flake, 3 of 3; every recipe green on its own).
- e2e was not run: row 6 moves no boot wiring or DEV hook (client-platform.md runs the full end-to-end suite for rows 14 and 15). The remote e2e job runs on the PR.
- The `main.ts` wiring of the battle port's `clearOutcomeEdge` is reached by no client test, at base or at head (R-st-28-NOTE25403B, note n6).
- `just coverage` was not run: about 450 lines leave the coverage-excluded `main.ts` for `frames.ts`. Coverage is a report with no threshold.
- The remote-only gates (gitleaks, cargo-audit, the CI e2e shards) run on the PR.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
