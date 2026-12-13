# st-35 plan — the bug report leaves main.ts (extraction 12, routine move)

Base 9c14c24f (origin/master after st-34). Worktree `.claude/worktrees/st-35`, branch `st-35`.

## Re-measured at base
- `projectKeyStore` (main.ts:2091) and `downloadBugBundle` (main.ts:2108): two top-level `function`s,
  preceded by the comment `// Client-only bug bundle — NO network (works when the connection is the bug).`
- Callers: `dispatch`'s `reportProblem` arm (main.ts:551) and `onKeyDown`'s F9 accelerator (:1319). Both stay.
- Reads: `store`, `identity` (shell/session.ts), `rawMap` (shell/movement.ts), `eventRing`, `errorRing`,
  `reportError` (shell/feedback.ts), `BUILD_INFO` (net/buildInfo.ts), `i18nT` (ui/i18n/resolver),
  `buildBugBundle`, `serializeBugBundle`, `bugBundleFilename`, `KeyStoreSnapshot` (ui/bugBundle.ts).
  Writes no binding. Matches client-shell.md module-map row 16 (`feedback`, `session`, `movement`).
- No `shell/bugReport.ts` exists.

## The move
- `client/src/shell/bugReport.ts`: header comment + the comment line + the two bodies byte-identical,
  `export` on `downloadBugBundle` only (`projectKeyStore` stays private: only `downloadBugBundle` calls it).
- `main.ts`: delete the comment line + the two functions; delete the `./ui/bugBundle` import (no other use);
  drop `errorRing` from the `./shell/feedback` import (no other use); add
  `import { downloadBugBundle } from './shell/bugReport';` in sorted position. Nothing else changes.
- Registration order: the module registers nothing, so no order changes. Evaluation order: bugReport.ts
  imports only modules main.ts already imported earlier (feedback, movement, session, buildInfo, bugBundle,
  resolver), so no new import-time side effect.

## Tests (tester)
- `client/src/shell/bugReport.test.ts`: export roster, inertness, the happy-path download, the store
  projection, the console fallback + download-blocked report.
- `catalogParity.test.ts` PARITY-02 (the spec's named pin): roster gains `shell/bugReport.ts`;
  `chrome.status.bugBundleBlocked` leaves main.ts's list; a bugReport block pins it; union spread gains
  `...bugReport.calls`; union list byte-identical.

## Docs
- client-platform.md: §4 row 12 + item 12 gone; §2.3 row 15 → "none: built"; table rows naming
  `main.ts` (`downloadBugBundle`) at :61, D8 :339, F3 :468 → `shell/bugReport.ts`.
- client-shell.md :384 bullet (ARCHITECTURE.md names main.ts for `downloadBugBundle`) — drop the name.
- ARCHITECTURE.md :1155 and :1891 → `shell/bugReport.ts`; a short `shell/bugReport.ts` passage beside the
  other shell modules.
- touches-delta: `client/src/ui/bugBundle.ts:7` comment ("main.ts feeds it") → shell/bugReport.ts (comment-only).

## Might not meet / leave for later
- Defect F3 (anchor/URL left behind on a throw after createObjectURL, R-st-21-NOTED582FF): already filed,
  NOT fixed here (refactor rules). Tests do not pin it either way.
