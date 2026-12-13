Extraction 10 of `docs/refactors/client-platform.md` §4: the main menu and the sign-in gate leave `client/src/main.ts` for `client/src/shell/menu.ts` (spec: `structure.spec.md` §st-33, `type: refactor · tier: routine`). The PR also carries three adaptations the spec did not foresee, listed under plan-delta; please adjudicate them, above all the menu host.

Items: none

## What changed

- **`client/src/shell/menu.ts`** (new) holds the menu's state and paint, its open, a step's effect, the frame each entry opens, the pointer click, the sign-in gate, and a world's own gate.
  - **The names.** It takes the spec's sixteen names. Re-measured at base a5cdc22e, all are top-level in `main.ts` (4 `let`, 1 `const`, 11 `function`), as the spec says. It also takes the world gate's five names (plan-delta 1).
  - **Exports.** `main.ts` imports 14 names: `menuState` (read only), `renderMenu`, `openMenu`, `profileSectionOf`, `applyMenuStep`, `handleMenuPointer`, `signInGateView`, `showSignInGate`, `applySignInGate`, `holdSignInGate`, `applyWorldGate`, `followRequestBadge`, `lowerGateOnJoin` and `installMenuHost`. The module also exports the `MenuHost` type. Everything else is module-private: `menuBadged`, `socialTabOf`, `openMenuTarget`, `signInGate`, `worldGate`, `saidGateLine`, `formatGateTime`, `gatesDown`, `lowerSignInGate`, `syncGateFrame`.
  - **Listeners.** The gate-lowering listener's body is `lowerGateOnJoin`, registered at its base position (4th batch listener). The notices listener's badge part (the compare, write and repaint) is `followRequestBadge(badged)`, called at its base position inside that listener's `try`. The announcement part stays in `main.ts`, as the spec says.
  - **Imports.** It imports `views`, `feedback`, `session`, `screenContext`, `commandPort`, `notices`, `frames`, `account` and `screens`: module-map row 14's column, less `config`, which it does not need.
  - **Module scope.** It builds the menu's and both gates' initial states. It registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves no string.
  - **How the move was made.** A script copied base line ranges, then `biome check --write`. A token comparison (`/tmp/st-33-work/normdiff.py`, comments stripped) finds the moved bodies equal to base `main.ts` 560-562 and 736-969 except for: `export`, the three host reads, the listener wrapper, and one trailing comma biome added when it rewrapped `formatGateTime`. It finds the badge body equal to base 2092-2095. It finds `main.ts` outside its imports equal to base except for the three declared call sites.
- **`client/src/main.ts`:**
  - the moved declarations, the inline listener and the badge block are gone, and one import of the 14 names replaces them;
  - `installMenuHost({ locale: LOCALE, worldAccess: WORLD_ACCESS !== undefined })` is installed beside `installHintHost`;
  - `store.onBatchApplied(lowerGateOnJoin)` sits where the inline listener stood;
  - `followRequestBadge(badged)` sits in the notices listener.
- **`client/src/shell/menu.test.ts`** (new, tester): 62 tests, no module mock.
  - It uses a fresh registry for each test, with the real store, frames, feedback, notices, session and commandPort. Fakes enter only through `mountViews`, `adoptConnection` and the three port installs.
  - It covers: the export roster and `expectTypeOf`; inertness at import (the `<html>`/`<body>` attributes, listener counts, no string resolved); a host read before the install throws; the menu's opens, paint, effects and announcement; the open targets; the pointer; the badge; both gates' transitions, lines and announcements; `fr` against `en` gate times; and `lowerGateOnJoin`.
- **`client/src/main.menuWiring.test.ts`** (new, tester, the same boot shape and four boot mocks as `main.worldAccount.test.ts`, as st-31's and st-32's wiring suites have). No `main.*` suite pinned that `main.ts` hands the boot locale to the host: a mutant passing `locale: 'en'` survived, as base's `Intl.DateTimeFormat('en', …)` did. This suite boots under `?locale=fr` and checks the gate's moved time is French, with an `en` control. It passes at base and at head.
- **`client/src/ui/screens/mainMenuScreen.test.ts`** (UIF15C.1, the spec's named pin): only the source read changed. It now reads `main.ts` and `shell/menu.ts` joined with a newline. The title, every `expect` and every message are byte-identical.
- **`client/src/ui/i18n/catalogParity.test.ts`:** unchanged. `shell/menu.ts` imports no resolver, so the roster does not gain it, and the union is unchanged (PARITY-02 passes).
- **Docs:**
  - **`docs/refactors/client-platform.md`:**
    - §4 row 10 and item 10 are gone; rows 11-22 keep their numbers.
    - §2.1 names `shell/menu.ts` as the sign-in gate's holder and notes the world gate, which came after that measurement.
    - §2.2 names `shell/menu.ts` for `applyMenuStep`/`showSignInGate`'s port calls.
    - §2.3 row 13 reads "none: built".
  - **`docs/refactors/client-shell.md`:**
    - module-map row 14;
    - a Ports row for the menu host, and the command-port row's callers;
    - an Owners row for `worldGate`;
    - Registration order 4 and 12;
    - the `mainMenuScreen.test.ts` row states the realised disposition.
  - **`ARCHITECTURE.md` §Client:**
    - a `shell/menu.ts` passage;
    - "Five ports";
    - the sign-in gate passage names `applySignInGate` and `holdSignInGate` in `shell/menu.ts`.
  - No `docs/DECISIONS.md` edit: it is not in touches. The owner-modules entry already allows "a typed port `main.ts` installs, which throws until installed".

## plan-delta:

- **The spec planned to move sixteen names; the build also moves the world gate's five** (`worldGate`, `formatGateTime`, `gatesDown`, `syncGateFrame`, `applyWorldGate`).
  - **Why:** lpw-24 (#907) added them after row 10's measurement base 192b8b3d. The moved code reads `worldGate` (`applyMenuStep`, `signInGateView`, `showSignInGate`, the listener body) and calls the other four. `shell/menu.ts` cannot import `main.ts`.
  - **Why it is still a move:** they have the same shape as `signInGate`/`applySignInGate`, which the spec moves. There is one writer (`applyWorldGate`), and `main()` passes it to `connect` as `onWorldGate`, as it passes `applySignInGate` to `onAccountRequired`/`onOwnershipRefused`. After the move, `main.ts` neither reads nor writes `worldGate`.
- **The spec planned "no owner function added"; the build adds one port, `installMenuHost`.**
  - **Why:** `LOCALE` (the boot locale block `main.ts` keeps) and `WORLD_ACCESS` (built at `main.ts`'s import, with the OIDC return-leg side effect) are read by `formatGateTime`, `signInGateView` and `applyMenuStep`. The other ways to reach them were rejected:
    - a parameter would change five call sites;
    - moving `WORLD_ACCESS` into `shell/config.ts` falls outside touches and moves an import side effect;
    - `currentLocale()` follows `setLocale`, so it is not the boot value.
  - **The host:** it carries two immutable values, `locale` and `worldAccess: boolean`, the latter the one fact the menu reads. Its shape follows the hint host. Body edits: `WORLD_ACCESS !== undefined` → `host().worldAccess`; `WORLD_ACCESS === undefined ? undefined : X` → `host().worldAccess ? X : undefined`; `LOCALE` → `host().locale`.
  - **Not routine:** by `client-platform.md` §4's definition, installing a port is interface-shaped. The spec's tier and its "no owner function" line should be amended, or the slice re-tiered (note n2).
- **The two listener bodies are named exports** (`lowerGateOnJoin`, `followRequestBadge`), as `client-shell.md` rule 4 and st-31/st-32 do for listener bodies.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The sixteen names are declared in `shell/menu.ts` and nowhere in `main.ts` | Declaration census at head (`grep -E "^(export )?(let\|const\|function) <name>\b"`): each is declared once in `shell/menu.ts` and zero times in `main.ts`. Ten of them reach `main.ts`, only as imports. |
| Nothing outside the module assigns `menuState`, `menuBadged`, `signInGate` or `saidGateLine` | TypeScript rejects an assignment to an import, and only `menuState` of the four is exported. `grep -rnE "\b(menuState\|menuBadged\|signInGate\|saidGateLine\|worldGate)\s*=[^=>]" client/src --include=*.ts` outside tests hits `shell/menu.ts` only. |
| `menu.ts` registers nothing on `store`, `window` or `document` | `menu.test.ts`'s inertness test counts `store.onBatchApplied` and wraps `addEventListener` on both. |
| Both listeners still register from `main` in the same order | `lowerGateOnJoin` registers 4th, as its inline base did, and `followRequestBadge` runs inside the 12th listener's `try`. `normdiff.py` finds `main.ts` otherwise equal to base. Removing either fails `main.*` (sweep X1, X2). |
| Its plan line is gone | `client-platform.md` §4 starts at row 11 and item 11. |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-33 seed:1959758f194e179c

- **ST33.1**: `ST33.1-GREEN files 39/39 tests 998/998` (base 38/996, plus the wiring suite's 2). It checks:
  - tsc and biome are clean;
  - every existing `main.*` suite and `test-util` is byte-identical to the merge-base, with nothing untracked or git-ignored under `client/src` or `client/test-util`;
  - every changed file is within the touched paths (`--no-renames`);
  - the `main.*` family passes through vitest JSON.
- **ST33.2**: `ST33.2-GREEN files 272/272 tests 7634/7634 menu 62/62 uif15c1 passed path-only union same content pinned` (base 270/7570). It checks:
  - the full client vitest JSON, with `menu.test.ts` all passing;
  - UIF15C.1's `main.ts` test passing;
  - the `mainMenuScreen.test.ts` diff is exactly the prescribed source-read swap: the rest of the file is byte-identical and the block is equal once those lines are removed;
  - `catalogParity.test.ts` is byte-identical to base with PARITY-02 and the whole file passing;
  - the three new or edited test files are at their reviewed sha256.

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-33-work` and `/tmp/st-33-rt`.

- **Red** (b55683cf, the tests without the module): `menu.test.ts` fails with `Failed to resolve import "./menu"`, and UIF15C.1 fails with ENOENT on `shell/menu.ts`. The other 35 tests of those files are green.
- **The new `main.ts` call sites against `main.*`:**
  - killed: X1 (no `lowerGateOnJoin` registration, 4 red), X2 (no `followRequestBadge`, 1), X3 and X4 (`worldAccess` forced true or false, 2 and 11), X5b (`locale: 'fr'`, 2);
  - X5 (`locale: 'en'`) survived, as base's B5 did: the suites boot in `en`. `main.menuWiring.test.ts` now kills it.
  - At base, B1 and B2 die the same way.
- **Head sweep of `menu.ts` against `menu.test.ts`:**
  - the red-team's six survivors, now killed by the round-2 tests: `showgate-noview-swap`, `lower-battle`, `hold-always-B`, `join-world-first`, `openMenu-render-order`, and the dropped `signInGate.phase === 'hidden'` check;
  - the red-team's earlier 63-mutant run left 3 equivalent: `battle-any`, `join-nocheck-world`, `store-nonoopener`.
- **Still unpinned, near-equivalent:**
  - `followRequestBadge(!badged)` in `main.ts`: the stored flag inverts, so an open menu gets one extra, idempotent repaint on the first batch. Every real flip still repaints.
  - `pointer-covered-only-hidden`: `menuPlace()` is `'absent'` only with the view hidden, so no click can reach that path (tester's analysis).
- **The CHECKs bite:**
  - an edited UIF15C.1 `expect` → `ST33.2-RED … edited … content changed`;
  - an edited `main.*` assertion, a file outside touches, or a weakened outside test → CHECK1 exit 1;
  - one appended line in `catalogParity.test.ts` → `union changed`.
  - The red-team's git-ignored test-file padding is now refused by CHECK1.
  - Behaviour mutants in `menu.ts` are caught by the tests, not by the CHECK's structure checks.

## Review lenses

| Lens | Outcome |
|---|---|
| reviewer | No blocker. M1 (my §2.1 edit put five post-measurement names under a "41" count) is fixed: the names are back out of that list, in a sentence of their own. M2 (the slice is interface-shaped by the repo's own definitions) is recorded in plan-delta and note n2. m2/m5/m6 doc and comment nits are fixed, apart from the comments moved verbatim. m1/m3 (stale comments outside touches; UIF15C.1's anti-vacuity already met by `main.ts` alone) are filed as note n3. m7 (client-shell rule 6's wording against every port install) is pre-existing and left. |
| red-team | No behaviour difference found: evaluation order, a host read before install, the ternary swap, live bindings and registration order all held. The six test gaps and the boot-locale wiring gap are closed (above). Gate holes: ignored-directory padding is closed. The CHECK1/CHECK2 asymmetry stays: they are run together. |
| /simplify, reducer-security-auditor, desync-guard | Not run. `/simplify` is replaced by the plan's minimality argument: the move adds the host (two fields) and two named listener bodies, nothing else. No reducer, schema or game-core code changed, so the auditor and desync-guard have no surface. |
| verifier | The orchestrator ran it: `mr-gates check` 2/2. Scope ⊆ touches (`git diff --no-renames --name-only`). No existing `main.*` or `test-util` diff. `normdiff.py` equal. No `.skip`/`.only`/`.todo` in the new files. |

## Gate

`just ci` is **not green as one run**. It went red twice at `account-test`, on the account-service `deployment.test.ts` Docker discovery flake (`discovery did not answer 200 within 60 s: connect ECONNREFUSED`; R-lpw-39-NOTE8318F6). It is the same failure st-20, st-24 and st-26 reported. This diff touches nothing under `account-service/` or `ops/`. Per recipe:

| Recipe(s) | Result |
|---|---|
| `lint`, `typecheck`, `account-typecheck` | green in both full runs |
| `account-test` | red 3 of 3 on the flake (twice in `just ci`, once alone) |
| account-service, run serially (`npx vitest run --no-file-parallelism`) | green, 2862/2862 |
| `just test module-definition eval security wasm client-typecheck client-test client-verify-build observability-validate` | one invocation, exit 0 |

Logs: `/tmp/st-33-work/just-ci-{1,2}.log`, `acct-1.log`, `acct-serial.log`, `just-rest.log`. Note n4.

## moved-tests:

none: no test was re-pointed, renamed, replaced or deleted. UIF15C.1 keeps its file and title; only its source path widens.

## touches-delta:

none: every changed file is in `touches:` (`client/src/main.menuWiring.test.ts` is under `client/src/main.*.test.ts`).

## boyscout-delta:

- `client/src/main.ts` (the removed "--- the main menu" header): it headed the interact chips once the menu left.
- `client/src/shell/menu.ts` `lowerGateOnJoin` doc and its `main.ts` registration comment: "the gate goes down" → "both gates go down", since the listener lowers both.

## comment-scan:

- `client/src/shell/menu.ts:141,142,149` [id] `uif-15b`, `uif-16b`, `uif-6`: moved verbatim from `main.ts`, which carried them at base; the move keeps comments byte-identical.
- `client/src/shell/menu.test.ts:586` [history] "keeps the old state": the comment names a mutant (an `applyMenuStep` that does not take the new state), not code history.

## Notes filed

n1 (the measurement that found the world-gate dependency), n2 (the adaptations for adjudication), n3 (stale comments outside touches; UIF15C.1's anti-vacuity), n4 (the account-test flake on this run).

## not-verified:

- A single green `just ci` run: blocked by the account-service flake above.
- Remote CI (gitleaks, cargo-audit, the e2e job). The e2e suite was not run locally: the spec moves no boot wiring or DEV hook.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
