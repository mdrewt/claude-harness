Extraction 11 of `docs/refactors/client-platform.md` §4: the world interaction leaves `client/src/main.ts` for `client/src/shell/interact.ts`, and the evolution notice banner's OK button becomes a `shell/views.ts` handle (spec: `structure.spec.md` §st-34, `type: refactor · tier: hard`). Two adaptations the spec did not foresee are listed under plan-delta for adjudication: the button handle is not a `ViewHandles` key, and `main.ts` keeps a bare wasm import.

Items: none

## What changed

- **`client/src/shell/interact.ts`** (new) holds what A does at the world base.
  - **The names.** All nineteen, re-measured at base 1d505bec as the spec says: 3 `let`, 3 `const` and 13 `function` at the top level of `main.ts`. `evolutionNoticeOk` was a fourth `let`.
  - **How the move was made.** A script copied the base line ranges in order: 462-491, 495-523, 538-708 and 745-754. It added `export` to the twelve names `main.ts` reads. The listener body (492-494) became `countInteractBatch`. A comparison finds the bodies identical to base except for those `export` keywords and that one listener.
  - **Exports.** 13 runtime names: `countInteractBatch`, `facedChip`, `hintChips`, `worldPort`, `interactVerb`, `sizeRowLabel`, `closeRowLabel`, `requestRowLabel`, `interactName`, `interactKeycap`, `interactChipText`, `ownPartyIds` and `eligibleChallengeIds`.
  - **Private.** `interactCandidatesFn`, `lastInteractErrorMessage`, `reportInteractError`, `interactBatch`, `interactMemo`, `worldCandidates` (reached through `worldPort.candidates`) and `runInteract` (`worldPort.run`).
  - **Imports.** Shell modules `config`, `views`, `inputState`, `feedback`, `session`, `screenContext`, `commandPort`, `notices`, `battleFrame`, `frames`, `movement` and `screens`, which is exactly module-map row 15's column. `runInteract` and `worldPort` still reach `dispatch` through the command port.
  - **Module scope** declares the memo, the batch count, the last reported failure, the port and the two party-id reads. It registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves no string.
- **`client/src/shell/views.ts`:**
  - `export let evolutionNoticeOk: HTMLButtonElement | undefined` sits beside `evolutionNoticeBanner`.
  - `mountViews` takes `Partial<ViewHandles> & { readonly evolutionNoticeOk?: HTMLButtonElement }` and mounts the button beside the banner.
  - `ViewHandles` keeps its 23 views (plan-delta 1).
- **`client/src/main.ts`:**
  - The nineteen declarations, the `evolutionNoticeOk` `let` and the inline listener are gone, and one import of the 13 names replaces them.
  - `store.onBatchApplied(countInteractBatch)` stands where the inline listener stood, still the first batch listener.
  - `evolutionNoticeOk = noticeMount.querySelector('button')` became `mountViews({ evolutionNoticeOk: noticeMount.querySelector('button') ?? undefined })` on the same line. Its one reader, `evolutionNoticeOk?.click()`, does nothing on `null` or `undefined`.
  - The wasm import keeps its slot as a bare import (plan-delta 2).
  - Outside the import block, head `main.ts` is byte-identical to the scripted removal plus these three call sites.
- **`client/src/shell/interact.test.ts`** (new, tester): 63 tests, no module mock.
  - **Harness.** A fresh registry with the real store, session, frames, views, battle frame and the real wasm rule. Fakes enter only through `mountViews`, `adoptConnection` and the port installs.
  - **What it covers:**
    - the export roster and types, and inertness at import;
    - the candidates, the memo and each part of its key (separators included), the predicted tile, the deduplicated error report and the own character leaving;
    - `facedChip`, and `hintChips` with each flag, the quick move and the battle hint;
    - every `run` arm, `challengeSizes`, and `notices` (dismiss ×3, view with held keys cleared);
    - every word in `en` and after a switch to `fr`;
    - `ownPartyIds` in store order, and `eligibleChallengeIds`.
- **`client/src/shell/views.test.ts`** (tester, inserts only, no line removed): three cases.
  - A boot mounts `evolutionNoticeOk` as `#evolution-notice-ok` inside `#evolution-notice`.
  - The same holds with no `#app`.
  - `mountViews` mounts it alone and keeps it when a later call omits it.
- **`client/src/ui/i18n/catalogParity.test.ts`** (tester, the spec's named pin, PARITY-02):
  - the resolver roster gains `shell/interact.ts`;
  - 14 key lines leave `main.ts`'s list;
  - a `shell/interact.ts` block pins its 15 keys;
  - the union's spread gains `...interact.calls`, and the fixed union list is byte-identical;
  - comment lines were only added.
- **Docs:**
  - **`docs/refactors/client-platform.md`:** §4 row 11 and item 11 are gone; §2.1 lists `shell/views.ts` as `evolutionNoticeOk`'s holder; §2.2 says `runInteract` calls the port from `shell/interact.ts`; §2.3 row 14 reads "none: built".
  - **`docs/refactors/client-shell.md`:** module-map row 2 now names the OK button; the command-port row names `interact.ts`; Registration order 1 names `countInteractBatch`.
  - **`ARCHITECTURE.md` §Client:** a new `shell/interact.ts` passage, and the views sentence names the OK button. Three passages that the move made false now name `shell/interact.ts`: the heal open, the world port's request dismiss, and the world port's opens and awaited-Trade read.
  - No `docs/DECISIONS.md` edit: it is not in touches. The owner-modules entry already covers a handle `main()` mounts.

## plan-delta:

- **1. The OK button is a `shell/views.ts` handle, not a `ViewHandles` key.**
  - **Why:** `views.test.ts` types its `ROSTER` as `Record<keyof ViewHandles, …>` and asserts 23/20/22/21/3 handles. A new key would red typecheck, or those counts once the roster gained the row. That is an assertion edit the refactor rules forbid.
  - **The shape:** `mountViews`' parameter widens to `Partial<ViewHandles> & { readonly evolutionNoticeOk?: HTMLButtonElement }`. The plan's exported `MountHandles` interface was dropped under `/simplify`, because nothing outside `views.ts` used it.
  - **Fit with the spec:** it is mounted through `mountViews` beside `evolutionNoticeBanner`, as the spec asks. The spec's measured line ("`ViewHandles` … has no button handle") still holds (note n2).
- **2. `main.ts` keeps a bare `import '../../client-wasm/pkg/client_wasm.js'` in its second slot.**
  - **Why:** its one named import, `interact_candidates_coded`, moved with the code. Without the bare import, the wasm instantiation, which is awaited at the package's top level, would first be reached through `shell/config.ts`. That happens after the `input/`, `net/`, `observability/` and `render/` modules evaluate, so the `WASM_READY_MS` mark would move.
  - **Found by:** the plan reviewer.
- **3. The spec's catalog list is wrong on one key.**
  - `interact.choose` is also resolved by `main()`'s `paintPrompt` (base `main.ts:3014`, the picker's accessible name). So `main.ts`'s list keeps it, and loses 14 keys, not 15. `shell/interact.ts` pins 15.
  - `interact.confirm.challenge` stays with `interact.entry`.
  - PARITY-02's union spread needed `...interact.calls`, an added line the spec did not name. The union list itself is unchanged (note n1).
- **4. The listener body is the named export `countInteractBatch`,** as rule 4 of `client-shell.md` asks for listener bodies, registered at its base slot.
- **5. Module evaluation order.** `interact.ts` loads `movement`, `notices`, `screenContext` and `screens` while `main.ts` imports `shell/interact`, earlier than `menu.ts` loaded them. The reviewer and the red-team checked each: none has an import-time side effect that another module observes.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The nineteen names are declared in `shell/interact.ts` and nowhere in `main.ts` | Declaration census at head (verifier): each is declared once in `shell/interact.ts` (lines 45-289) and zero times in `main.ts`. |
| `evolutionNoticeOk` is declared nowhere in `main.ts` and is read through `shell/views.ts` | Declared at `shell/views.ts:97`; `interact.ts` imports it from `./views`; `main.ts:2442` mounts it. |
| Nothing outside the module assigns `interactBatch`, `interactMemo` or `lastInteractErrorMessage` | None is exported, and TypeScript rejects an assignment to an import. Grep finds them only in `shell/interact.ts`. |
| `interact.ts` registers nothing on `store`, `window` or `document` | `interact.test.ts`'s inertness test counts `onBatchApplied` calls and wraps `addEventListener` on both. |
| The listener still registers from `main` in the same order | `countInteractBatch` is the first `onBatchApplied` (`main.ts:455`). Moving it last reds `main.screensWiring.test.ts`. |
| Its plan line is gone | `client-platform.md` §4 starts at row 12 and item 12. |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-34 seed:b1f07be5db49c976

- **ST34.1**: `ST34.1-GREEN files 39/39 tests 998/998`. It checks:
  - tsc and biome are clean;
  - every `main.*` suite and `client/test-util` is byte-identical to the merge-base, with nothing untracked or git-ignored under `client/src` or `client/test-util`;
  - every changed file is within touches (`--no-renames`);
  - the `main.*` family passes through vitest JSON (base: 39/998).
- **ST34.2**: `ST34.2-GREEN files 273/273 tests 7700/7700 interact 63 views 10 parity 18 union same views additive parity-removals moved-only pins ok` (base 272/7634). It checks:
  - the full client vitest JSON passes, with `interact.test.ts` (≥ 60), `views.test.ts` (≥ 10) and `catalogParity.test.ts` all passing, PARITY-02 included;
  - **union same**, in three ways:
    - the literal keys in base `main.ts` equal those of head `main.ts` plus `interact.ts`;
    - the test's base `main.ts` list equals the union of head's `main.ts` and `interact.ts` lists (15 + 14);
    - the fixed union list is byte-identical;
  - **views additive**: the `views.test.ts` diff removes zero lines;
  - **parity-removals moved-only**: the `catalogParity` diff removes exactly the 14 moved key lines;
  - **pins ok**: the three test files are at their reviewed sha256.

## Red run and mutants

None of these was committed. Scripts and logs are in `/tmp/st-34-work`, and the red-team's scratch tree is `/tmp/st-34-rt.b3TTPz`.

- **Red** (fef8be7b, the tests without the module):
  - `interact.test.ts` fails with `Failed to resolve import "./interact"`;
  - the three runtime views cases fail on `undefined`;
  - PARITY-02 fails on the roster.
- **The new `main.ts` call sites, against `main.*` plus `views.test.ts`:** all killed.
  - X1, no `countInteractBatch` registration: 30 failures.
  - X2, no button mount: `main.notices` and `views`.
  - X3, the registration moved last: `main.screensWiring`.
- **`interact.ts` against `interact.test.ts` plus `main.*`:** the red-team ran 91 mutants and 7 survived. The round-2 tests now kill the 5 real ones: the memo key without separators, a stale memo once the own character is gone, `{ quickMove: false }`, `null` for `battleHint()`, and `view` without `held.clear()`. I re-ran each and each fails.
  - Two are equivalent (the tester's analysis): dropping the `return` after `dismiss('error')` or `dismiss('evolution')` falls through to `dismissRequest`, whose set only filters `session-*`/`challenge-*` request notices.
  - Untestable without a wasm mock: `interactCandidatesFn`'s catch arm, and `reportInteractError`'s unstringifiable fallback (`normalizeError` never throws).
- **The CHECKs (red-team):**
  - **Held:** the file-set filter, the `main.*`/`test-util` diff check, the untracked and ignored file checks, the three pins, the `-U0` removal check and the counts held against its cheats.
  - **Fixed:** the stale-JSON path. The JSON file is now removed after each run.

## Review lenses

| Lens | Outcome |
|---|---|
| plan reviewer | No blocker. M1 (the wasm import order) became plan-delta 2. M2 (the union spread) was already added by the tester. Minors were folded in: comment accuracy in `views.ts`, the `client-platform.md` §2.1 line, and the out-of-touches comments (note n3). |
| /simplify | S1 applied: the `MountHandles` interface had no consumer, so it was inlined. S2: the redundant compile-check views case was deleted by the tester, and the verifier adjudicated it (below). |
| reviewer | No blocker. The major (three stale `ARCHITECTURE.md` passages naming `main.ts`) is fixed. Minors fixed: the dispatcher's direction, the "once per message" wording, the module-scope lists, the test title, the `npc()` zone and the unsorted `ownPartyIds`. Left by the refactor rules: PARITY-02's union messages still say "seven files", and the `interact.choose` inline comment (note n3). |
| red-team | No base-vs-head behaviour difference found: the button `null`/`undefined`, the registration slot, evaluation order, and the wasm `sideEffects` in the bundle. The test gaps are closed (above). |
| verifier | PASS. It re-ran both CHECKs, found scope ⊆ touches, every existing test byte-identical outside the named pin and the insert-only views file, and no `.skip`/`.only`/`.todo`/`vi.mock` added. It confirmed the compile-check deletion: the survivors are `ROSTER`'s `Record<keyof ViewHandles, …>` with the 23-counts, and the `mountViews({ evolutionNoticeOk })` case. |
| reducer-security-auditor, desync-guard | Not run: no reducer, schema, game-core or wasm-export code changed. |

## Gate

`just ci` is green in one run at 1232b946's tree: exit 0, 7m06s (`/tmp/st-34-work/just-ci-1.log`).

## moved-tests:

none: no existing test was re-pointed, renamed, replaced or deleted. The one deleted case was added and then removed within this branch.

## touches-delta:

none: every changed file is in `touches:`.

## boyscout-delta:

- `ARCHITECTURE.md`, the `shell/screenContext.ts` passage: `bindMonstersTab` is named as `shell/menu.ts`'s, where it has been since st-33. It sat in the sentence this diff rewrote for `bindHealLocation`.
- `ARCHITECTURE.md`, the `shell/screens.ts` passage: `main.ts` calls the opens from the commands only, and `shell/menu.ts` calls them from the menu. The old sentence also named "the menu" and "the view handlers" for `main.ts`; it is the one this diff rewrote for the world port.

## comment-scan:

- `client/src/shell/interact.ts:69,115,134,141,147,152,188,197,242,249,254,287` [id] `ctl-10a`, `ctl-10b`, `ctl-13`, `uif-12`, `bt-12`, `bt-15`: moved verbatim from base `main.ts`, which carried them. The move keeps the bodies and their comments byte-identical. No new comment is flagged.

## Notes filed

- n1: the spec's catalog key error.
- n2: plan-deltas 1, 2 and 4, for adjudication.
- n3: comments outside touches that name `main.ts` for moved code (`worldScreen.test.ts:275`, `interactModel.test.ts:22`, `pvpModel.test.ts:33`), and PARITY-02's union messages.

## not-verified:

- Remote CI: gitleaks, cargo-audit and the e2e job.
- The e2e suite was not run locally. §4 asks for it only for rows that move boot wiring or a DEV hook (14, 15). This row moves neither.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
