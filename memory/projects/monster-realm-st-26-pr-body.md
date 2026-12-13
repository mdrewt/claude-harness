Extraction 3 of `docs/refactors/client-platform.md` §4, an interface change: a new port (spec: `structure.spec.md` §st-26, `type: refactor · tier: hard`).

## What changed

- **`client/src/shell/commandPort.ts`** (new):
  - The `CommandPort` interface: `dispatch(command, line?) => Promise<void>` and `applyStack(prev, next) => void`.
  - `export let commandPort`, whose two members throw `shell/commandPort: the command port is not installed` until it is installed.
  - `installCommandPort(port)`, which makes `commandPort` that object.
  - It follows the hint host's pattern (`shell/feedback.ts`). It has three type-only imports from `ui/`, so it imports no shell module and nothing at run time, registers no listener and writes nothing to the document.
- **`client/src/main.ts`:**
  - One import.
  - `installCommandPort({ dispatch, applyStack })`, directly after `installHintHost(...)` (line 522). The first listener registers at line 960. `dispatch` and `applyStack` are hoisted function declarations.
  - Ten call sites in the eight named callers now call `commandPort.dispatch(…)` / `commandPort.applyStack(…)`:
    - `closeTradeEditor`, `runInteract`, `applyMenuStep`, `buildDeployPanel`, `buildResultsPanel` and `tacticsShellDeps` (×3) call `dispatch`.
    - `popOverBattleBeforeSwitch` and `showSignInGate` call `applyStack`.
  - Every other caller of `dispatch` / `applyStack` is unchanged: `dispatch` itself, `closeFrame`, `applyRouterEffect`, `openAccelPath` and `main()`.
- **`client/src/shell/commandPort.test.ts`** (new, written by the tester; 6 tests):
  - The two members throw synchronously before the install, with the exact message.
  - The install makes `commandPort` the very object it was given.
  - `dispatch` forwards the same command and line once and returns its promise.
  - `dispatch` called with no line forwards `undefined`.
  - `applyStack` forwards `prev` then `next` once and returns `undefined`.
  - A synchronous throw of an installed member propagates synchronously as the same error.
  - Each test imports the module afresh. The fakes are plain `vi.fn` ports, with no module mock.
- **`docs/refactors/client-platform.md`:**
  - §4 row 3 and item 3 are gone; rows 4–22 keep their numbers.
  - Three passages are restated in current terms:
    - §2.1: the three cycles' callers reach `dispatch` and `applyStack` through the command port.
    - §2.2: the command port's eight callers call it from `main.ts`, so moving them changes no call to `dispatch` or `applyStack`.
    - §2.3: the ordering sentence that named extraction 3.
- **`docs/refactors/client-shell.md`:**
  - The Ports table's command-port row now reads "none: …", in the same form as the hint-host row.
  - The `installCommandPort` row is gone from "Owner functions the extractions add". That table lists only names that do not exist yet.
  - Rule 8: the battle views' handlers run commands through the command port, not "the handlers its port carries".
- **`ARCHITECTURE.md` §Client:**
  - Three ports are installed, and the command port is named with its callers.
  - The planned port is now described as the battle frame's own (the stack reads and the outcome edge).
- **`docs/DECISIONS.md`:** the entry "Code leaves `client/src/main.ts` into owner modules under `client/src/shell/`; `main.ts` stays the composition root" is rewritten in place. Its Decision paragraph gains one sentence: code the module map puts below the dispatcher reaches `dispatch` and `applyStack` through one such port, `shell/commandPort.ts`, which imports no shell module. Why and Rules out are byte-identical. The full list of ports stays in `ARCHITECTURE.md`, which the entry points to.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The eight callers reach `dispatch` and `applyStack` only through the port | **Census.** Every `dispatch(` / `applyStack(` call in `main.ts`, by enclosing function: the eight callers have only `commandPort.*` calls (8 dispatch, 2 applyStack), and every other site is direct. **Normalized diff.** Rename `commandPort.dispatch(` and `commandPort.applyStack(` back, rejoin the one wrapped `onCancelQueue` line, and drop the import, the install and its two comment lines: the result is byte-identical to `main.ts` at `ae4291fc`. So no argument, `void` or return use changed. The verifier and the reviewer each re-read all eight bodies. |
| `commandPort.ts` imports no shell module and registers nothing on `store`, `window` or `document` | Three `import type` lines from `ui/`, and no statement but declarations (verifier, reviewer). |
| The port is installed before the first listener | The install is at `main.ts:522`; the first `store.onBatchApplied(` is at `:960` and the first `addEventListener(` at `:2417` (verifier). |
| The DECISIONS entry names the port | `docs/DECISIONS.md:1502-1504`. |
| The plan line is gone | §4's table row and numbered item 3 (verifier). |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-26 seed:321475796db2636e

- **ST26.1**, run in one CHECK:
  - tsc and biome are clean.
  - The merge-base is non-empty, and `git diff --exit-code <merge-base> -- 'client/src/main.*.test.ts' client/test-util` passes.
  - Neither path has an untracked file.
  - The `main.*` suites pass: `Test Files 36 passed (36)`, `Tests 989 passed (989)`. That is the base's count, with every file byte-identical.
- **ST26.2:** full client vitest JSON: `ST26.2-GREEN files 262/262 tests 7327/7327 commandPort 6/6`.

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-26-sweep.ECBO5N`.

- **Red:** before `commandPort.ts` existed, all 6 tests failed: `Cannot find module '/src/shell/commandPort'`.
- **`commandPort.ts` mutants:** 11 of 11 killed. Each wrapper mutant also fails a behavioural test, not only the identity test.

| Wrong implementation | Tests failing (of 6) |
|---|---|
| default members do nothing | 1 (throw before install) |
| default `dispatch` is `async` (a rejection, not a throw) | 1 |
| the hint host's message | 1 |
| install does nothing | 5 |
| install drops `line` | 2 |
| install swaps the members | 5 |
| install swaps `prev` / `next` | 2 |
| install wraps `dispatch` in `async` | 3 |
| install drops `dispatch`'s returned promise | 2 |
| install swallows `applyStack`'s throw | 2 |
| install forwards `dispatch` twice | 3 |

- **The `main.ts` install** (against the 36 `main.*` suites):
  - A no-op port (`dispatch: () => Promise.resolve()`, `applyStack: () => {}`) reds 31 tests.
  - No install at all reds 63, nearly all with "the command port is not installed". The verifier reproduced the 63 in its own scratch copy.
- **Reach sweep.** Each of the ten call sites was removed in turn, at the base and again after the change. The result is the same both times, with identical failing-test counts per site.
  - 8 of 10 are killed by the `main.*` family:
    - `closeTradeEditor` 1
    - `runInteract` 13
    - `applyMenuStep` 3
    - `showSignInGate` 1
    - `popOverBattleBeforeSwitch` 4
    - `buildDeployPanel` 6
    - `onSubmitQueue` 3
    - `onForfeit` 1
  - Two survive the `main.*` family and the full client suite (262 files / 7327 tests): `buildResultsPanel`'s Continue `pop` and `tacticsShellDeps`' `onCancelQueue`.
  - Those two gaps predate this slice, and neither is in a protected category. By `testing-tdd.md` §Behavior-preserving changes, the type checker and the pass-through tests prove them. Filed as follow-up R-st-26-NOTEAFB8A0 (note n1).

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | No blockers. Two changes adopted: `export let` over a forwarding object (the shape the DECISIONS entry prescribes; a module-scope copy is already ruled out there), and naming only this port in DECISIONS. A fail-open ledger guard (empty merge-base, untracked files) was hardened. PR-body items were added. |
| Plan red-team | Behaviour HOLDS (evaluation order, module identity, `this`, sync throw). It flagged that a call left direct, a ninth site converted, a lossy install or a moved install line are invisible to tests. They are answered by the census, the normalized diff and the install-placement read above, which the spec makes merge confirmations, not criteria. |
| `/simplify` | No change. The port is the one abstraction, and the spec and the DECISIONS entry name it. The identity test was kept: it states the installed-object contract the later modules read through. |
| Reviewer | No blockers. Fixed: the §2.2 sentence (wrong antecedent; it called interface rows "moves"), the install comment's "beside it", a "read it at the call" clause in `commandPort.ts`'s header, the test header (fixed by the tester) and rule 8 in `client-shell.md`. Not fixed here: the entry's Why opens with a reason that rests on the test scaffolding. The spec scoped the edit to naming the port, and the suggested deletion would change the recorded rationale. Filed as follow-up R-st-26-NOTE55ECFA (note n2). |
| Red-team | Runtime HOLDS: install order, hoisting, `this`, live binding, no `import.meta.hot`, DEV hooks. No eval, script, e2e spec or coverage roster pins the changed lines. It flagged `client-platform.md`'s "cuts all three" / "removes the cycles" as ahead of the code; both are restated as current fact. |
| Verifier | **PASS.** Both CHECKs re-run green. No existing test changed; the new test has no `.skip`, `.only`, `.todo`, `vi.mock` or `vi.doMock`. All 7 paths are in touches. Every merge confirmation holds. Comment scan CLEAN. |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed. |

## CI (local)

**`just ci` is not green as a single invocation, for the environmental reason recorded since st-20.**

- **The red:** 3 of 3 full runs stopped at `account-test`, on `account-service/src/deployment.test.ts` acs-4.2, with 2861/2862 green each time.
  - 2 runs failed on "discovery is served through Caddy …" and 1 on "the database and the keys survive a restart without -v …".
  - The failure is discovery ECONNREFUSED on the Docker-published port for 60 s.
  - Nothing under `account-service/` or `ops/` changed.
- **The account suite:** `just account-test` alone passed 2862/2862 at the first try.
- **Every other `ci` recipe** ran in one invocation and exited 0: `just lint typecheck account-typecheck test module-definition eval security wasm client-typecheck client-test client-verify-build observability-validate`.
  - 15/15 evals PASS.
  - Client tests: 262 files / 7327 tests.
  - Observability: 9/9 checks.
- **Logged:** on residual R-lpw-39-NOTE8318F6 (note n4).

Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- **Port shape:** `export let commandPort` plus `installCommandPort`, not the planned stable forwarding object. This came from the plan review; the reason is above.
- **DECISIONS:** names only this port; `ARCHITECTURE.md` keeps the full list.
- **Docs beyond the row deletion** (each a line this diff made false):
  - `client-platform.md` §2.1, §2.2 and §2.3.
  - `client-shell.md`'s Ports row, owner-function row and rule 8.
  - `ARCHITECTURE.md`'s ports sentence.

## touches-delta:

none

## boyscout-delta:

- `docs/DECISIONS.md:2003` deletes "No port is built yet." from "The client reaches its host through ports cut where a second host needs one; a shell supplies them through one page global".
  - This diff did not make the sentence false. It was already false at the base: `client/src/platform/handoff.ts` exists and `main.ts:85` imports it.
  - It is a one-sentence stale-statement fix in a touched file, and it answers st-24's note n1 (st-26 note n3).

## moved-tests:

none. No existing test was re-pointed, renamed, replaced or deleted. `client/src/shell/commandPort.test.ts` is new.

## pins:

None found.
- The `main.ts` text pins read none of the ten changed lines: `main.dispatch.test.ts` SO2-5/SO2-6, `ui/screens/mainMenuScreen.test.ts` UIF15C.1 and `net/connection.test.ts` E1-MAIN-*.
- The whole-tree i18n scans pass over the new file, whose only string is an `Error` message, the same shape `feedback.ts` throws.
- No eval under `evals/` or script under `scripts/` names `client/src/shell` or the hint host.

## comment-scan:

`mr-comment-scan`: COMMENT-SCAN CLEAN.

## Spec notes filed (`mr-gates notes`)

- **n1:** the two call sites no client vitest test reaches (results Continue, cancel queue). Follow-up R-st-26-NOTEAFB8A0 (gameplay/LOW).
- **n2:** the owner-modules entry's Why still opens with a reason that rests on the test scaffolding. Follow-up R-st-26-NOTE55ECFA (loop-ops/LOW).
- **n3:** the Boy Scout deletion answers st-24's note n1.
- **n4:** the `deployment.test.ts` flake evidence (R-lpw-39-NOTE8318F6).

Items: none

## not-verified:

- A single green `just ci` invocation (see CI above).
- The e2e suite was not run locally. This slice moves no boot wiring or DEV hook, and remote CI's e2e job runs it.
- The reach sweep covered the client vitest suites only, not e2e. So "no test reaches" for the two gaps means no vitest test.
- That the tester wrote the test is not checkable from git: every commit has the same author, and only the commit messages say so.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
