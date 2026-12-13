# st-26 plan — client platform: the command port (refactor, hard)

Base: origin/master ae4291fc. Worktree: projects/monster-realm/.claude/worktrees/st-26, branch slice/st-26.

## Measured at base (ae4291fc)

- `dispatch` (main.ts:1940) and `applyStack` (main.ts:2329) are function declarations (hoisted).
- `installHintHost(...)` is at main.ts:518, at module scope. The first listener registration is
  `store.onBatchApplied` at main.ts:956; nothing registers above 518.
- The eight callers and their call sites (all in main.ts):
  closeTradeEditor 1391 (`dispatch({kind:'pop'})`), runInteract 1497 (`openTradeSession`),
  applyMenuStep 1766 (`claimSignIn`), showSignInGate 1817 (`applyStack(contextStack, popToBase(..))`),
  popOverBattleBeforeSwitch 3436 (`applyStack(contextStack, popPlayerFramesOverBattle(..))`),
  buildDeployPanel 3537 (`deployUnits`), buildResultsPanel 3599 (`pop`),
  tacticsShellDeps 3784-3786 (`submitQueue`, `cancelQueue`, `forfeit`).
- Other dispatch/applyStack callers stay direct (they go to commands.ts / input.ts / main later):
  dispatch itself, closeFrame, applyRouterEffect, openAccelPath, main().
- Types: `Command` (ui/screens/types.ts), `OutcomeLine` (ui/boxView.ts), `Stack` (ui/contextStack.ts).
  All three are ui/ modules: type-only imports, so commandPort.ts imports no shell module and
  nothing at run time.
- Text pins on main.ts (main.dispatch SO2-*, mainMenuScreen UIF15C.1, connection E1-MAIN-*,
  catalogParity roster, i18n scans) read none of the eight callers' call lines. The i18n scans walk
  the tree; an `Error` message is the same shape feedback.ts already throws.
- Reach sweep at base (each call removed in turn, main.* family 36 files / 989 tests, ~8 s):
  8 of 10 call sites KILLED (closeTradeEditor, runInteract, applyMenuStep, showSignInGate,
  popOverBattleBeforeSwitch, buildDeployPanel, onSubmitQueue, onForfeit). Two SURVIVE the main.*
  family AND the full client suite (261 files / 7321 tests): buildResultsPanel's onContinue pop
  and tacticsShellDeps.onCancelQueue. These are gaps that were already there; neither is a
  protected category (UI frame pop; an intent the server validates). By testing-tdd.md
  §Behavior-preserving changes, the type checker and the pass-through test prove them, and a
  follow-up note records the gap.

## Design (functional core: none; this is wiring)

`client/src/shell/commandPort.ts` (types only imported; registers nothing; no state but the
installed port):

```ts
import type { OutcomeLine } from '../ui/boxView';
import type { Stack } from '../ui/contextStack';
import type { Command } from '../ui/screens/types';

export interface CommandPort {
  readonly dispatch: (command: Command, line?: OutcomeLine) => Promise<void>;
  readonly applyStack: (prev: Stack, next: Stack) => void;
}
const commandPortMissing = (): never => { throw new Error('shell/commandPort: the command port is not installed'); };
let installed: CommandPort = { dispatch: commandPortMissing, applyStack: commandPortMissing };
export function installCommandPort(port: CommandPort): void { installed = port; }
export const commandPort: CommandPort = {
  dispatch: (command, line) => installed.dispatch(command, line),
  applyStack: (prev, next) => installed.applyStack(prev, next),
};
```

Why a stable forwarding object and not `export let commandPort`: a member read before the
install (a destructure or a stored reference, which the later moves could write at module scope)
still reaches the port installed later. The DECISIONS entry rules out a module-scope copy of a live
binding, and this shape makes such a copy harmless. Same throw-until-installed contract as the hint
host. No second-install guard (the hint host has none; main.ts installs once).

main.ts: one import (`commandPort`, `installCommandPort` from './shell/commandPort'); directly
after the `installHintHost(...)` line, `installCommandPort({ dispatch, applyStack });` with a
comment saying what it is. In the eight callers, `dispatch(` -> `commandPort.dispatch(` and
`applyStack(` -> `commandPort.applyStack(` at exactly the ten call sites above; nothing else in
main.ts changes. Same arguments, same `void`, same return use (onDeploy returns the promise).

Behaviour: the installed members ARE main.ts's `dispatch` and `applyStack`; the forwarder passes
the same arguments and returns the same value, and a synchronous throw stays synchronous. No
registration order changes (the install registers nothing). No asserted value changes.

## Tests (tester, opus; no shell)

New `client/src/shell/commandPort.test.ts` only. Fresh module per test (`vi.resetModules()` +
`await import('./commandPort')`), plain fake ports (no `vi.mock`, no module mock).
1. before install, `dispatch` and `applyStack` each throw synchronously an Error naming that the
   command port is not installed;
2. installed pass-through: the installed `dispatch` receives the same command and line (by
   identity; undefined when none passed) and the port returns its very promise; `applyStack`
   receives prev and next by identity, in order, and returns undefined; each member reaches only
   its own installed member;
3. a synchronous throw of an installed member propagates synchronously as the same error;
4. members read off `commandPort` before the install forward to the port installed later.
No existing test file is edited. client/test-util/mainBootHarness.ts is not edited.

Red: commandPort.test.ts fails (module missing) before commandPort.ts exists. Bite-proofs after
green, never committed: (a) main.ts installs a no-op port -> the covering suites red;
(b) the reach sweep re-run with each `commandPort.*` call removed -> the same 8 KILLED / 2 SURVIVED
as at base; (c) mutants of commandPort.ts (no throw default, async wrapper, dropped line, swapped
members, swapped prev/next, return dropped, snapshot of `installed` at import) -> each killed by
commandPort.test.ts.

## Docs (in touches)

- docs/refactors/client-platform.md: delete §4 table row 3 and numbered item 3; §2.2 last sentence
  and §2.3's ordering sentence to the current state (the port exists; the callers in main.ts call
  through it).
- docs/refactors/client-shell.md: Ports table, commandPort row's "today's upward references" ->
  the callers in main.ts call through the port; delete the `installCommandPort` row from "Owner
  functions the extractions add" (it exists now; the table holds proposals only).
- ARCHITECTURE.md (Client, the ports sentence ~1209-1213): three ports installed, naming
  `installCommandPort` / `shell/commandPort.ts`; the planned port is the battle port (the stack
  reads and the outcome edge), not "what the battle views need from dispatch".
- docs/DECISIONS.md "Code leaves client/src/main.ts into owner modules ...": the Decision
  paragraph's port sentence names the ports installed (hint host, pad fault sink, command port),
  rewritten in place; Why / Rules out byte-identical.
- Boy Scout (DECISIONS.md, 1 line): delete "No port is built yet." from "The client reaches its
  host through ports cut ..." (false since platform/handoff.ts landed; st-24 note n1).

## Ledger

ST26.1: typecheck + biome + `git diff --exit-code <merge-base> -- 'client/src/main.*.test.ts'
client/test-util` + the main.* family: 36 files / 989 tests.
ST26.2: full client vitest JSON: every file and test passed, commandPort.test.ts present with all
assertions passed.

## Might not meet / left for later

- Two unreached call sites (results Continue, cancel queue): a follow-up note (test-coverage, LOW),
  not tested here (refactor: no characterization outside a protected category; adding a test to an
  existing main.* file would make that file differ).
- st-24 notes n2/n3 (export mutants) and st-25 n1 (stale test comments): untouched, outside this
  slice's change.
- `just ci` account deployment.test.ts flake (st-24/st-25 notes): if it recurs, the per-recipe
  evidence and the serial run, reported not-green honestly.

## Plan review (reviewer a3fa87c4, red-team a79c3a6a) — deltas adopted

- Port shape -> `export let commandPort: CommandPort` (throwing members until installed) and
  `installCommandPort(port)` assigning it. This is the shape DECISIONS "Code leaves main.ts ..." prescribes
  (export let + owner function); the module-scope copy the forwarder guarded is ruled out by the
  same entry, and docs (client-shell.md:104 "one typed object with two members") match directly.
  Test 4 (destructure before install) dropped. Tester note: read `m.commandPort` off the namespace
  AFTER the install (a destructured import is a copy taken before it).
- DECISIONS rewrite names only this port (the full list stays in ARCHITECTURE.md "Client"). The
  other entry's "No port is built yet." Boy Scout deletion is kept (closes st-24 note n1).
- ST26.1 CHECK hardened: `b=$(git merge-base ...) && test -n "$b"`, plus no untracked file under
  client/test-util or main.*.test.ts.
- "Callers reach dispatch/applyStack only through the port", the args unchanged and the install
  placement are confirmed in the diff (spec: not a criterion; a source-text check is never a
  criterion). Two mechanical aids for the PR body: (1) a census of the remaining direct
  `dispatch(`/`applyStack(` call sites by enclosing function, compared with base minus the ten;
  (2) a normalized diff: main.ts with `commandPort.dispatch(`->`dispatch(` and
  `commandPort.applyStack(`->`applyStack(` and the import + install lines dropped is byte-identical
  to base.
- Exact error message pinned: `shell/commandPort: the command port is not installed`.
- §2.1 of client-platform.md gets "The command port (2.2) cuts all three." Rows 4-22 are not
  renumbered. client-shell.md:101 cell in the "none: …" form.
- PR: title `refactor(client): st-26 — the eight callers reach dispatch and applyStack through
  shell/commandPort.ts`; `moved-tests: none`.
- Follow-up note wording: "no client vitest test reaches" (e2e not swept).
