Extraction 8 of `docs/refactors/client-platform.md` §4, an interface change: the account screens leave `client/src/main.ts` for `client/src/shell/account.ts`. That covers the session terminal's model, the claim prompt and the Sign In offer, Profile's open with its Name, Account and Privacy sections, the privacy model and its requests, the export transport's client end, and the frame loop's privacy step. `main.ts` reaches the module through four owner functions and two named batch listeners (spec: `structure.spec.md` §st-31, `type: refactor · tier: hard`).

Items: none

## What changed

- **`client/src/shell/account.ts`** (new) holds the session terminal's model, the claim prompt and the Account section's Sign In offer, Profile's open with its three sections, the privacy model and the three requests it sends, and the export assembly with its download.
  - **The names.** It takes all 20 names the plan's row 8 lists. Measured again at base 4abf558d, every one is top-level in `main.ts` there: 7 `let`, 2 `const`, 11 `function`, as the spec measured. It also takes the bodies of the two batch listeners: the export-assembly recompute and the Name-section repaint.
  - **Exports.** 8 of the moved names are exported because `main.ts` reads or calls them: `SIGN_IN_OFFER`, `sessionModelState` (read by the pad's `terminalPhase`), `applySession`, `renderClaim`, `applyClaim`, `applyPrivacy`, `downloadExportBundle`, `openProfile`. The other 12 are module-private.
  - **Owner functions.** `main.ts` writes `claimModelState`, `lastPrivacyCountdown`, `livePrivacyCountdown` and `exportAssembly` only through functions the module owns:
    - `cancelArmedDecline()` is the claim view's dismissed handler, verbatim.
    - `dropExportAssembly()` and `forgetPrivacyCountdown()` are `onReconnect`'s two resets.
    - `pumpPrivacyCountdown({ renderPrivacyCountdown })` is the frame loop's privacy step, verbatim. Its parameter object carries the countdown banner's paint, a local of `main()`, under the same name.
  - **Listeners.** The two listener bodies are named functions, `recomputeExportAssembly` and `repaintOwnName`. `main.ts` registers them (`store.onBatchApplied(recomputeExportAssembly); store.onBatchApplied(repaintOwnName);`) where the inline listeners stood, so the registration order is unchanged.
  - **Unchanged.** The claim code's storage delete, the single `conn?.join()` on the claim's join effect and every string the screens show are byte-identical.
  - **Imports.** Among shell modules it imports exactly `config`, `views`, `feedback`, `session` and `frames`, module-map row 12's column. It also imports `net/claimCode`, `platform/handoff` (`saveFile`), the `ui/` models it calls and the catalog resolver (`t as i18nT`, `tf`).
  - **Module scope.** It builds the sign-in offer (`signInOffer`, pure; it resolves no string) and the Profile frame's open registration (`frameOpenOf`, pure). It registers nothing, writes nothing to the document and resolves no string at import.
  - **How the move was made.** A script copied base line ranges (`/tmp/st-31-work/move.py`, then `biome check --write`). An independent normaliser (`normdiff.py`: whitespace-collapsed token streams, with `export ` and JSDoc continuation markers dropped) finds every moved range equal to its base range except at the four declared comment rewrites (plan-delta). It also finds the four owner bodies equal to their base lines, and head `main.ts` outside its imports equal to base except at the declared call sites.
- **`client/src/main.ts`:**
  - the 20 declarations and both inline listeners are gone, replaced by one import of the 14 names;
  - `claimRaised` stays where it stood, followed by the two registrations;
  - `onDismissed: () => cancelArmedDecline(),`;
  - `dropExportAssembly();` and `forgetPrivacyCountdown();` in `onReconnect`;
  - `pumpPrivacyCountdown({ renderPrivacyCountdown });` at the privacy step's place in the frame loop;
  - `claimView`, `privacyView` and `renameView` leave its views import: it names them only as `mountViews` keys.
- **`client/src/shell/account.test.ts`** (new, written by the tester): 50 tests, no module mock. They use the real store, views slot, frames, feedback, claim-code storage and `saveFile`. Fakes enter only through `mountViews` and `adoptConnection`; spies sit only on globals and on dependency instances. The file covers:
  - the export roster and `expectTypeOf` on every contracted signature;
  - the inertness test (`<html>` and `<body>` attributes included) and a fresh module's state;
  - the Sign In offer under each issuer and provider shape;
  - `renderClaim`'s own paint, the auto-open (painted once) and an unmounted Profile;
  - Profile's open: a claim in progress kept on Name, the prompt on Account and on the first open, the nudge mark, and Name not repainted on an open frame;
  - the Name repaint;
  - the dismissed handler, armed and unarmed;
  - each privacy send's reducer, rejection line and channel (a toast, never the world hint), and the model's rejected and permanently-deleted notices;
  - the privacy step: the banner each pump, the double-submit guard holding, grace → due re-pumping (the one phase change that moves no flag), the grace announcement edge, and the status-line memo;
  - both resets;
  - the export download: nothing saved unless complete, the file name as a literal, the bytes, another player's chunks left out, and a blocked save on the world hint with the artifact never logged;
  - the export-complete announcement edge;
  - both lines following the locale current at the report.
- **`client/src/main.accountWiring.test.ts`** (new, tester, the shared `main.*` boot shape): two `main.ts` call sites this slice creates were reached by no suite, at base or at head. A rename batch must repaint an open Name section and keep the draft (X2, which removing the `repaintOwnName` registration reds). A reconnect must release an export lock that a never-settling request holds (X6, which removing `forgetPrivacyCountdown()` reds). Both tests pass at base and at head, with positive controls.
- **`client/src/net/connection.test.ts`** (E1-MAIN, the spec's named pin): the source paths are the only edit, seven lines, and every title, expectation and message is byte-identical.
  - E1-MAIN-02 reads `shell/account.ts`, through a shadowing first line.
  - E1-MAIN-01's `code` and -03/-04's `raw` read `main.ts` and `shell/account.ts` both.
- **`client/src/ui/i18n/catalogParity.test.ts`** (PARITY-02, st-27/st-30's shape):
  - the resolver roster gains `shell/account.ts`;
  - `main.ts`'s pinned list loses `chrome.status.exportBlocked` and `privacy.export.complete`, the two keys the moved code resolves and nothing else in `main.ts` does;
  - a pinned assertion that `shell/account.ts` resolves exactly `literal t chrome.status.exportBlocked` and `literal tf privacy.export.complete`, and nothing through a11yCopy;
  - the union is taken over the new file too, and both union lists are byte-identical.
- **Docs:**
  - **`docs/refactors/client-platform.md`:**
    - §4 row 8 and item 8 are gone; rows 9–22 keep their numbers.
    - In §1, the host-access rows for `SIGN_IN_OFFER` (`VITE_MR_OIDC_PROVIDER_NAME`) and for `applyClaim`/`openProfile` (claim-code storage) name `shell/account.ts`. The `main.ts` row this diff rewrote now lists all it reads: `WORLD_TICKET_ISSUER`, `WORLD_ACCESS`, `VITE_MR_WORLD_TICKET_ISSUER`.
    - §2.1 names `shell/account.ts` as the holder of `SIGN_IN_OFFER` and `ownNameModel`.
    - §2.3 row 11 reads "none: built", and its hand-off sentence names `account.ts`'s export download.
  - **`docs/refactors/client-shell.md`:**
    - the Pumps row names `pumpPrivacyCountdown` and `renderPrivacyCountdown`;
    - the two account rows leave "Owner functions the extractions add";
    - Owners: `claimModelState` has no outside reader; `sessionModelState` and `sessionView` are read by `input` (the pad's `terminalPhase` and `pollTerminalPad`, which the map puts there; both were wrong at base); `claimView`, `privacyView` and `renameView` are read by `account` only;
    - Registration order 2 and 3 name the two functions;
    - the `connection.test.ts` row states the realised disposition.
  - **`ARCHITECTURE.md` §Client:** a passage on `shell/account.ts` covering what it owns, what `main.ts` reads, calls and registers in order, the four owner functions, and the inert module scope.
  - No `docs/DECISIONS.md` edit: it is not in touches, no decision changed, and the owner-modules entry already prescribes this shape.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The 20 names are declared in `shell/account.ts` and nowhere in `main.ts` | A declaration census at head (`grep -cE "^(export )?(let\|const\|function) <name>\b"`): each is declared once in `account.ts` and zero times in `main.ts`. The 8 exported ones appear in `main.ts` only as imports and uses. |
| Nothing outside the module assigns the four model states or `exportAssembly` | TypeScript rejects an assignment to an import, and only `sessionModelState` is exported. `grep -rnE "\b(claimModelState\|sessionModelState\|privacyModelState\|lastPrivacyCountdown\|livePrivacyCountdown\|exportAssembly)\s*(=[^=>]\|\+=)" client/src` outside the tests hits `shell/account.ts` only. |
| `main` writes `claimModelState`, `lastPrivacyCountdown`, `livePrivacyCountdown` and `exportAssembly` through functions the module owns | `cancelArmedDecline`, `forgetPrivacyCountdown`, `pumpPrivacyCountdown`, `dropExportAssembly` (the export recompute is `recomputeExportAssembly`). Each `main.ts` call site stands at the base code's position, and removing any one reds a suite (the reach sweep below). |
| The listeners still register from `main` in the same order | The two registrations stand where the inline listeners stood, in base order, between the interact counter and the sign-in gate's lowering. `normdiff.py` finds `main.ts` otherwise equal to base. No suite can tell a swap of the two (disjoint state) or a move of both later (red-team X4h); note n3. |
| `SIGN_IN_OFFER` lives in `shell/account.ts`, built by `signInOffer`, not in `shell/config.ts` | `account.ts` holds `export const SIGN_IN_OFFER = signInOffer(OIDC_ISSUER, …)`; `main.ts` imports it. |
| The storage delete, the single `conn?.join()` and every string unchanged | `applyClaim` is byte-identical. E1-MAIN-02 passes on `shell/account.ts`, unedited, and the PARITY-02 union is unchanged. |
| E1-MAIN's diff is its path lines only | ST31.2's CHECK rebuilds the head block from base by the seven prescribed line replacements and requires equality, with the rest of the file byte-identical. |
| Its plan line is gone | `client-platform.md` §4 starts at row 9 and item 9. |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-31 seed:1464e8fbf49cd25d

- **ST31.1**, one CHECK: `ST31.1-GREEN files 37/37 tests 991/991` (base 36/989, plus the new boot suite's 2). It checks:
  - tsc and biome are clean;
  - the merge-base is non-empty;
  - every existing `client/src/main.*.test.ts` and `client/test-util` is byte-identical, with nothing untracked there;
  - every changed or untracked file is within the nine touched paths, using `--no-renames` so a rename cannot hide a deletion;
  - the `main.*` family passes through vitest JSON.
- **ST31.2**: `ST31.2-GREEN files 268/268 tests 7527/7527 account 50/50 parity-02 passed e1-main 4/4 path-only union same content pinned` (base 266/7475). It checks:
  - the full client vitest JSON, with `account.test.ts` all passing;
  - the unique PARITY-02 title passing, and the four E1-MAIN tests passing;
  - E1-MAIN equal to the base block with exactly the seven prescribed source-read lines;
  - PARITY-02's structure: the base body's lines appear in order in the head (minus the two moved keys and the union messages), `...account.calls` sits in the union, there is no new `arrayContaining`/`expect.any`, and there are at least base + 2 `expect(`;
  - both union lists equal to base's;
  - the four new or edited test files at their reviewed sha256.

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-31-work`.

- **Red** (commit 1c11f306, the tests without the module), the other 1008 tests of the run green (all `main.*` suites, the new boot suite among them, and the rest of `catalogParity`):
  - `account.test.ts` fails with `Failed to resolve import "./account"`;
  - `connection.test.ts` errors at collection (E1-MAIN reads the missing file);
  - PARITY-02 fails on the roster.
- **Reach sweep at base** (`sweep.py` + `mutants.py`: 71 applicable mutants of the code that moves, run in base `main.ts` against `main.*` + `connection.test.ts`): 44 killed, 27 survived. The survivors were the tester's must-kill list.
  - C7 and O3 also die at base in `ui/screens/profileScreen.boot.test.ts`, and E7 in the parity scans, which this sweep did not run.
- **Head, `main.*` alone** (the same anchors): the same survivors as base, plus the new call sites X2, X3 and X6. The move kept every old check.
- **Final head sweep** (85 mutants against `account.test.ts` + `main.*`): 79 killed. They include:
  - the module-scope and wrong-implementation shapes: an attribute, child or listener added at import; a string resolved at import (Z5b);
  - the report channels swapped (X10, X11);
  - the nudge marked on every open (X14).

  The 6 survivors are equivalent, with no observable difference:
  - **K3, K10, K11** (and K4, whose head anchor biome re-wrapped): each permission flag is a function of the phase (`ui/privacyModel.ts:79-134`).
  - **P8:** `which` is read only as `=== 'cancel'` (`:327-345`).
  - **E6:** `artifact` is present iff the assembly is complete (`ui/exportAssembly.ts:63-64,131-148`); it is also a `tsc` error.
  - **X3** (the two registrations swapped): the listeners touch disjoint state.
- **The new boot suite at base:** N4 (no Name repaint) and H2 (no countdown forget) red it. At head, X2 and X6 red it.
- **The hardened CHECK:** in a scratch tree, the red-team's PARITY-02 cheats (deleting the live-tree DYNAMIC-KEY assertions; hand-adding the two keys in place of `...account.calls`) and an E1-MAIN line interleave each print RED on structure alone, independent of the content hash.

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | Design holds: exactly the 20 names and both bodies, order unchanged, every write owned, no TDZ or evaluation hazard. Two blockers in the brief, fixed before the tests: six "required" mutants were equivalent (K3, K4, K10, K11, P8, E6; K12 dies only on grace → due), and the E1-MAIN-01 recipe line was 101 columns. Adopted: the ring-record shape, the announcer spy, the `profileView` fake's `visible`, C7 through `renderClaim`'s own paint, the docs section, the characterization statement, and the stale-comment list (note n1). |
| Plan red-team | Gate holes fixed: ST31.2's file count (268); PARITY-02 structure checks (the hash was the only guard); `--no-renames`; the E1-MAIN block rebuilt from base instead of a line filter. New tests for X10/X11 (report channels) and X14 (the nudge). Evaluation order: `shell/config.ts`'s `WASM_READY_MS` is taken earlier (below; note n2). X4h (both registrations moved later) survives every suite and is held by the diff (note n3). |
| Code reviewer | No blocker. Fixed: the `main.ts` host-access row; four comment rewrites in the moved code (two slice ids, a history phrase, a false "pinned at exactly one" claim); the pump's doc comment and the two doc summaries now include the grace announcement; `main.ts`'s dismissed-handler comment points at `shell/account.ts`; `sessionStorage` cleared in the boot suite; the test file's header and its restore comment; the provider name in `ARCHITECTURE.md`; the `sessionView` reader; the client-platform hand-off sentence and reflow. Listed, not fixed (outside touches, or frozen by the gates): note n1. |
| `/simplify` (orchestrator) | No change. Each owner function exists because TypeScript rejects assigning an import and has one `main.ts` caller. Every export has a `main.ts` reader. `PrivacyStepPaint` is the client-shell parameter-object rule. No new pattern or dependency. |
| Verifier (orchestrator; the budget-warning flag barred a new fan-out) | Re-ran ST31.1 and ST31.2 to their EXPECT lines (`mr-gates check` 2/2). Also confirmed: scope ⊆ touches (`git diff --no-renames --name-status`), no existing `main.*` or `test-util` diff, no skip/only/todo/`it.fails` in the new files and no module mock in `account.test.ts`, the census, the assigner grep, and `normdiff.py` equal. `just ci` green. |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed, and no rule moved into TS. |

**Evaluation order (known, unasserted).** `./shell/account` sorts first among `main.ts`'s shell imports, so its dependencies evaluate earlier than at base. `shell/config.ts` now runs after 74 modules instead of 108, and its `WASM_READY_MS = performance.now()` is taken earlier. As a result, `mr_client_wasm_ready_ms` reports a smaller value, closer to the moment the top-level-awaited wasm import resolved. The suites stub the clock. This is the same class as st-30's frame-window seed (note n2). Nothing else in the reorder changes behaviour: there is no import cycle, `signInOffer` and `frameOpenOf` are pure, and no reordered module resolves a string or reads a port at module scope.

## CI (local)

`just ci` is **green at head 0dc79c9f**: one direct invocation, exit 0, 4.5 min (`/tmp/st-31-work/just-ci-1.log`).
- Lint, typecheck and clippy are clean.
- nextest: 3911, 1620, 3582 and 57 tests.
- Account: 2862/2862.
- Evals: 15/15 PASS.
- Client: 7527/7527 in 268 files.
- Observability: 9 checks, 0 failed.

Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- **A new boot suite.** `client/src/main.accountWiring.test.ts` (inside the `main.*.test.ts` touches glob; no existing `main.*` assertion edited) pins the two new `main.ts` call sites the head reach sweep left unpinned, as their base equivalents were. ST31.1 counts 37/991 and exempts that one file from the byte-identical check.
- **Declared comment rewrites in the moved code.** The slice ids `(uif-16b)` and `(so-2)` are dropped, as is the history phrase "(as the Account entry always did)". The false "(and is pinned at exactly one)" is dropped too: no pin counts the `deriveDeletionCountdown` call site, and the `main.wiring.test.ts` it meant no longer exists. The pump's new doc comment names the grace announcement. `normdiff.py` applies exactly these four.
- **The pump's parameter.** It is destructured under the `main()` local's name (`{ renderPrivacyCountdown }`), so the step's body is byte-identical.
- **The E1-MAIN recipe** is seven exact lines (template-literal joins, each under 100 columns). ST31.2 pins them.
- **Doc rows corrected beyond the move.** These are rows the diff touched, or rows describing the code it moved: the `main.ts` host-access row, the `sessionModelState`/`sessionView` readers (wrong at base), and the readers of `claimView`, `privacyView` and `renameView`.
- **Docs authorship.** The orchestrator wrote the docs, not `doc-keeper`: they are the plan tables' row changes and one ARCHITECTURE passage. The code reviewer fact-checked each sentence against the code.
- **The verifier lens** was run by the orchestrator: `/tmp/mr_warn_st-31` set mid-slice barred a new subagent fan-out.

## touches-delta:

none

## boyscout-delta:

none

## moved-tests:

- `client/src/ui/i18n/catalogParity.test.ts :: catalogParity (M24 S7, ADR-0263 §5.3) > m24s7/21r-b PARITY-02: I18N-27 — …` → the same test, re-pointed per the spec's named disposition:
  - the roster gains `shell/account.ts`;
  - `chrome.status.exportBlocked` and `privacy.export.complete` move from `main.ts`'s pinned list to a new pinned assertion on `shell/account.ts`;
  - the union is taken over the new file, and both union lists are byte-identical;
  - the title is unchanged.
- `client/src/net/connection.test.ts :: E1-MAIN main.ts routes the claim-flow join through conn.join() > E1-MAIN-01..04` → the same four tests, re-pointed per the spec: the source paths are the only edit. -02 reads `shell/account.ts`; -01, -03 and -04 read `main.ts` and `shell/account.ts` both. Titles, expectations and messages are byte-identical.

No other test was re-pointed, renamed, replaced or deleted. Every existing `client/src/main.*.test.ts` file and `client/test-util` is byte-identical to the merge-base (ST31.1's CHECK). `client/src/shell/account.test.ts` and `client/src/main.accountWiring.test.ts` are new.

## pins:

- **E1-MAIN** (`client/src/net/connection.test.ts`) and **PARITY-02** (`client/src/ui/i18n/catalogParity.test.ts`): dispositions per the spec, as above.
- **Other source readers:** no other file-reading test reads a moved name. I checked every `readFileSync` + `main.ts` reader under `client/src` and `evals/`. `main.dispatch.test.ts` so2 reads `shell/frames.ts`. `mainMenuScreen.test.ts` reads `main.ts` for `menuState`, with a length floor of 5000. The whole-tree string scans cover `shell/account.ts` without an edit.
- **Wasm stubs:** the module imports no wasm export, so the boot harness's stubs are untouched.

## comment-scan:

CLEAN. `mr-comment-scan` over the branch diff reports no finding at the head.

## not-verified:

- The evaluation-order shift of `WASM_READY_MS` (above) was counted by the red-team (74 vs 108 modules), not measured in ms; nothing asserts it.
- The two listeners' registration position is held by the diff (`normdiff.py`), not by a test: a swap of the two is equivalent, and moving both later (X4h) survives every suite (note n3).
- The equivalent mutants K3, K4, K10, K11, P8, E6 and X3 have no test, by construction.
- The comments outside touches that still name `main.ts` for the moved code are listed in note n1, not fixed.
- The remote-only gates (gitleaks, cargo-audit, the CI e2e shards) run on the PR. The spec has no e2e criterion, and `just e2e` was not run locally.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
