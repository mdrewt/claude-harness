Extraction 14 of `docs/refactors/client-platform.md` §4: the input handling leaves `client/src/main.ts` for `client/src/shell/input.ts`, and `main()` mounts the world canvas, the pointer source and the world prompt's painter through three owner functions of that module (spec: `structure.spec.md` §st-37, `type: refactor · tier: hard`). Nothing a player can observe changes. Base `701a30f6`, head `558fbeb4`.

Items: none

## What changed

- **`client/src/shell/input.ts`** (new) holds the twenty-seven names the plan's row 14 lists, re-measured at base as the spec says (21 `const`, 4 `let`, 1 `type`, 1 `function`, all at the top level of `main.ts`), and the body of the keyup listener.
  - **How the move was made.** A script copied base `main.ts` lines 427-448 (`STOP_TYPING_TARGETS`, `stopTyping`), 482-891 (`routeCtx` to `handleKeyDown`), 908-914 (the keyup comment and body) and 921-1031 (`TerminalPhase` to `pollPad`), in that order. A diff of the moved block against those ranges shows nine added `export` keywords and the keyup wrapper, nothing else.
  - **The keyup body** is the named export `handleKeyUp`, with its three statements and its comment as they were.
  - **The interface: three owner functions**, one per mount point of `main()`:
    - `mountWorldCanvas(el: HTMLElement | null)` assigns `worldCanvasEl`;
    - `mountPointerSource(source: PointerSource)` assigns `pointerSource`;
    - `mountWorldPrompt(paint: () => void)` assigns `paintWorldPrompt`.
  - **Exports**, thirteen: `routeCtx`, `applyRouterEffect`, `controlsCapture`, `cancelControlsCapture`, `pointerPress`, `pointerTop`, `worldCanvasEl` (a live `export let`), `handleKeyDown`, `handleKeyUp`, `pollPad` and the three mounts. Each is read by `main.ts`. `pointerSource`, `paintWorldPrompt` and `padPhase` are not exported: nothing outside the module reads them, and `padPhase` is written only by `pollPad`.
  - **Imports.** The shell modules are exactly module-map row 18's column (`views`, `inputState`, `feedback`, `session`, `screenContext`, `battleFrame`, `frames`, `movement`, `account`, `screens`, `menu`, `interact`, `bugReport`, `commands`). All 80 imported names bind the module and export that base `main.ts` bound under the same name. `PointerSource` and `PointerTop` are type imports. It does not import the catalog resolver.
  - **Module scope** declares functions, one selector constant and four `let`s. It registers nothing on `store`, `window` or `document` and writes nothing to the document.
- **`client/src/main.ts`:**
  - The three ranges are gone, and one import of thirteen names from `./shell/input` sits after `./shell/frames`.
  - The keyup registration is `window.addEventListener('keyup', handleKeyUp);`, in the same position: after the two keydown filters, which stay inline, and before `blur`.
  - The three assignments are calls: `mountWorldCanvas(mount.querySelector('canvas'))`, `mountPointerSource(new PointerSource(…))` with the same arguments, and `mountWorldPrompt(paintPrompt)`.
  - 56 imported names that only the moved code used are dropped (biome's unused-import fix, checked by `tsc`).
  - Outside the import block, head `main.ts` equals base minus the ranges plus those four lines and one comment (see `boyscout-delta:`).
- **`client/src/shell/input.test.ts`** (new, tester): 63 tests, no module mock, a fresh module registry per test, cancelable key events dispatched from real elements under a mounted `#game-screen`, a stubbed `navigator.getGamepads`, a real `PointerSource`, and the session terminal raised through `adoptConnection`.
- **Docs:**
  - `docs/refactors/client-platform.md`: §4's row 14 and item 14 are gone, §2.3's row 17 reads "none: built", and §2.1 names `shell/input.ts` as the pad poll's owner.
  - `docs/refactors/client-shell.md`: the "Owner functions the extractions add" subsection is gone (its one row proposed `mountInput`); the Pumps table gains `pollPad`; registration-order item 8 names `handleKeyDown` and `handleKeyUp`; the UIF15C.1 pin row says what the scan no longer sees.
  - `ARCHITECTURE.md` §Client: a new `shell/input.ts` passage after `shell/commands.ts`'s, and eight sentences the move made false (the screen context's callers, the frames' readers, the movement, account, menu, interact and bug-report callers, and the command port's users).

## plan-delta:

- **1. Three owner functions, not one `mountInput`.** `client-shell.md` proposed one function and said an extraction may choose another shape. The three assignments sit at three points of `main()` (the world mount, the pointer screen, after the prompt painter is built), and the spec orders "an owner function" for each.
- **2. Eight existing modules evaluate at a different position, and nothing can observe it.** Measured by transforming every file with the client's own esbuild, as vite and vitest do, and walking the surviving imports depth-first from `main.ts`. `ui/i18n/catalog.en`, `catalog.fr`, `resolver`, `ui/contextStack`, `input/glyphs`, `input/router` and `input/keyboardSource` evaluate later, because `main.ts` no longer imports them directly; `ui/careAction` evaluates earlier. None has a top-level statement that reads the document, storage, a media query, wasm or the locale, and `main.ts`'s locale block still runs after every import. `shell/input.ts` is the only new module.
- **3. The e2e spec comments were not re-pointed.** See Pins and notes.

## Pins and notes

The spec lists no pin. Four notes are filed for the supervisor (`mr-gates notes list --slice st-37`):

- **n1 (R-st-37-NOTE12B9E1): five lines still name `main.ts` for code now in `shell/input.ts`.** Four are `client/e2e` spec comments (`ui-help.spec.ts:96`, `movement-input.spec.ts:13-14`, `pad-battle.spec.ts:775-776`, `a11y.spec.ts:1269-1270`). The refactor standard says a comment the move makes false is corrected in the slice; ST37.3 says the suite passes "with every spec unedited". I took the criterion as binding, so `client/e2e` is byte-identical to base and ST37.3's CHECK holds it so. The fifth is `docs/e2e-flakes.md:53-54`, a doc that is outside `touches:` and is neither `ARCHITECTURE.md` nor `docs/DECISIONS.md`.
- **n2 (R-st-37-NOTEA7A2CB): the UIF15C.1 source scan lost sight of two reads.** `client/src/ui/screens/mainMenuScreen.test.ts:628` scans `main.ts` and `shell/menu.ts` for a level read off `menuState`. The two `menuState` reads the router and the accelerators make are now in `shell/input.ts`. The test passes unedited (`shell/menu.ts` satisfies its anti-vacuity and length floor), and `tsc` refuses the read it guards, because the state's type has no `level` field. The test file is outside `touches:`; the pin-table row in `client-shell.md` records the blind spot. The E1-MAIN scans (`net/connection.test.ts`) are unaffected: the moved code holds no `joinGame` and no `reducers[` index. For the merger to adjudicate, as st-36's note n2 was.
- **n3 (R-st-37-NOTECC9537): coverage gaps in the moved code that exist at base too** (Red run and mutants, below).
- **n4:** the record of the interface, three owners rows that disagreed with the imports at base, one load-sensitive test, and comments that were already stale at base.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The twenty-seven names are declared in `shell/input.ts` and nowhere in `main.ts` | Verifier's declaration census at head: each is declared once at column 0 of `shell/input.ts`, and `main.ts` holds no declaration of any. |
| Nothing outside the module assigns `pointerSource`, `paintWorldPrompt`, `worldCanvasEl` or `padPhase` | The only writes in `client/src` are `pollPad`'s (`padPhase`) and the three owner functions'. `worldCanvasEl` is an import in `main.ts`, which TypeScript does not let it assign. |
| `input.ts` registers nothing on `store`, `window` or `document` | No `addEventListener` or `onBatchApplied` in the file; `input.test.ts`'s inertness test spies both at import. The same 30 top-level registrations appear in the same order in base and head `main.ts`; only the keyup's argument changed. |
| Its plan line is gone | `client-platform.md` §4's table and list start at 15. |

## Acceptance

Acceptance: 3/3 met, 0 deferred, 0 unmet — st-37 seed:919ff0ff328e09ee

- **ST37.1**: `ST37.1-GREEN files 39/39 tests 998/998`. The CHECK runs `tsc` and biome, then the `main.*` family through vitest JSON, and holds the diff to this:
  - `client/test-util` is byte-identical to base;
  - the `main.*` diff is comment-only, one line for one line, on exactly the six re-pointed files;
  - every changed file is in `touches:` or in the comment-only list of 25, with nothing untracked or git-ignored beside them (a `client/.env*` file included);
  - each of the 31 comment-only files transforms to the same JavaScript at base and head (esbuild with comments and whitespace stripped), which catches what a line rule cannot: a template-literal line that starts with `//`, a code line that starts with `*`.
- **ST37.2**: `ST37.2-GREEN files 276/276 tests 7863/7863 input 63 parity 18 union same pins ok` (base: 275 files, 7800 tests). `catalogParity.test.ts` is byte-identical to base and all 18 of its tests pass. The literal catalog keys of head `main.ts` equal base's; `input.ts` resolves none and does not import the resolver. `input.test.ts` is pinned by sha256.
- **ST37.3**: `ST37.3-GREEN clean true shards 8/8 passed 288 failed 0 flaky 0 skipped 1`. `just e2e-shards` (the whole suite in 8 shards) against a private in-memory SpacetimeDB 2.16.1, with `client/e2e`, `client/playwright.config.ts` and the `justfile` byte-identical to base. The one skip is in an unedited spec.

`mr-gates check` re-ran all three at `558fbeb4`, after `just ci`. `mr-gates verify` gives a CHECK 120 s, and ST37.3 takes about 5.5 minutes: the PR's e2e job is its remote counterpart.

## Red run and mutants

None of these was committed. My scripts and logs are in `/tmp/st-37-work.vzlMRH`; the red-team's sandboxes are `/tmp/st-37-rt.Cu0ome` (plan) and `/tmp/st-37-rt2.YBfBnV` (artifact).

- **Red** (`000dba2e`, the tests without the module): `input.test.ts` fails with `Failed to resolve import "./input"`.
- **My 32 single-branch mutants of `input.ts`:** `input.test.ts` alone kills 31. The tester's first round killed 26; I sent back the five whose tests passed with their branch deleted (the keydown's session gate, its outside-the-screen return, its chord return, the accelerators' sign-in gate check, and the keydown's opening sync), and the second round kills them. The 32nd, `pointerTop` ignoring an open world sheet, is killed by `main.notices.test.ts`.
- **The new `main.ts` call sites** (red-team, 28 mutants): 22 are killed by the `main.*` family (a null or dropped canvas mount, a dropped or wrongly built pointer source, a dropped painter mount, a dropped or misrouted keyup, a dropped `pollPad`). The other 6 are equivalent: the keyup registered at another position (it is the only `keyup` listener in the client), and the painter mounted one frame later (no press can precede the first frame).
- **The red-team's 341 mutants of `input.ts`:** 304 are killed by `input.test.ts` plus the `main.*` family. The same mutation applied to base `main.ts` survives the `main.*` family in all 37 other cases, so the move created no gap. Seven are equivalent. The rest are old gaps, filed as n3: the IME Escape block, the captured key's OS-repeat hold, the pointer path's two syncs, the returns after a consumed menu edge and after an accelerator, and smaller ones.
- **Not proven by any test, at base or head:** that `handleKeyUp` syncs before it routes. The new test proves the sync happens; moving it after the loop survives.
- **The CHECKs (red-team):** no cheat passed every clause. A code change behind a `//` inside a string, on a line starting with `*`, or in a template literal passes the two line filters and fails the esbuild clause. A second finding, a git-ignored `client/.env.test.local` that vitest would load, is closed by the `client/.env*` clause.

## Review lenses

| Lens | Outcome |
|---|---|
| plan reviewer | No blocker. Folded in: the e2e comment conflict named (n1), the UIF15C.1 row re-worded, the whole proposals subsection removed, three owners rows checked against the imports, and four more re-points. |
| plan red-team | No behaviour difference in a scripted head: `tsc` clean, `main.*` 39/998 at base and head, the registration sequence identical. It measured the evaluation order and supplied the tester's happy-dom traps (cancelable events, a real target, the pad stub, the session gate through `adoptConnection`). |
| reviewer | Approve with fixes: 0 blocker, 0 major, 8 minor, 5 nit, all wording. Fixed: the keydown order in `ARCHITECTURE.md` (F9 and F8 run before the typing keys); what `main.ts` reads `worldCanvasEl` for; who passes the screen host its context; the `ui/sessionView.ts` header, which named `main.ts` as the painter; a pin id that names no test; the Pumps row; a test title that claimed one more type than it checked; three stub lines left by rewraps. Left: one nit (the file list in `heldKeys.test.ts` names the modules of the three cases the sentence lists). |
| red-team | No base-vs-head behaviour difference: token diff of the moved block, all 80 import bindings, the evaluation order, `vite build` plus `verify-build-hooks` at base and head. Its findings are under Red run and mutants and in n2 and n3. |
| verifier | PASS on all seven items: the red run is a real seam; 15 changed test files are comment-only, one line for one line; `vi.mock` calls 287 at base and at head; no `.skip`/`.only`/`.todo` added; ST37.1 and ST37.2 green as stored and byte-identical to the ledger; scope IN-SCOPE; comment scan: no new wording. |
| /simplify | One change: `input.ts`'s header no longer lists the keydown's steps, which the handler's own comments and `ARCHITECTURE.md` already state. Three mounts is the smallest shape the spec allows; no new dependency or pattern needs a DECISIONS entry. |
| reducer-security-auditor, desync-guard | Not run: no reducer, schema, game-core or wasm-export code changed. |

The lens fixes after the reviewer, red-team and verifier ran (`3a14acc8` → `558fbeb4`) change comments, docs and two test-file lines; no line of non-test code changed, and all three gates and `just ci` ran again on the result.

## Gate

`just ci` is green at `558fbeb4`, the head, with a clean tree: exit 0 in 4 min 0 s, warm (`/tmp/st-37-work.vzlMRH/just-ci-2.log`). In that run: nextest 3911, 1620, 3582 and 57 passed; the account service 2862 of 2862; the client 7863 of 7863 in 276 files; 15 evals passed; `verify-build-hooks` and the observability validation (9 checks) passed.

The run before it failed at `account-test` in 23 s: `spawnSync docker ENOENT` in `account-service/src/deployment.test.ts`, because Docker Desktop's backend was down on this host. I started Docker Desktop and re-ran the whole gate; nothing in the tree changed between the two runs.

## touches-delta:

Comment-only edits in 25 files outside `touches:`, each a comment that named `main.ts` for code this slice moved (`mr-touches scope`: IN-SCOPE, 37 changed, 0 outside, 25 comment-only):

- production (16): `client/src/input/glyphs.ts`, `client/src/shell/account.ts`, `bugReport.ts`, `commands.ts`, `inputState.ts`, `interact.ts`, `menu.ts`, `movement.ts`, `client/src/ui/boxView.ts`, `controlsView.ts`, `focusTrap.ts`, `renameView.ts`, `sessionView.ts`, `client/src/ui/screens/battleScreen.ts`, `index.ts`, `mainMenuScreen.ts`;
- tests, the tester's edits (9): `client/src/prediction/heldKeys.test.ts`, `movementSim.test.ts`, `client/src/tactics/deployPanel.test.ts`, `client/src/ui/boxView.test.ts`, `menuView.test.ts`, `overlayRegistry.test.ts`, `renameView.test.ts`, `client/src/ui/screens/battleScreen.test.ts`, `index.test.ts`.

Inside `touches:`, six `main.*` suites carry comment re-points only: `main.remap`, `main.a11yFocus`, `main.dispatch`, `main.exportTransport`, `main.privacyWiring`, `main.accel`.

## boyscout-delta:

- `client/src/main.ts:1043-1044` — the comment above the canvas mount said the renderer file "is out of this slice's touches:"; it now says only what the code does (the canvas is found through the mount).
- `docs/refactors/client-shell.md`, three owners rows — `conn` gains `menu` as a reader, `bindings` loses `interact`, `controlsView` gains `main`: each disagreed with the imports at base.

## moved-tests:

none

## comment-scan:

`COMMENT-SCAN FLAGGED 16`, none of it wording this slice wrote:

- 10 are lines moved verbatim from `main.ts` into `shell/input.ts` (`input.ts:122, 132, 166, 175, 201, 291, 293, 484, 503, 515`): nine carry an id the line carried in `main.ts`, and `:503`'s "before this key routes" describes order, not history.
- 6 are ids that were already on a line this slice re-pointed or re-wrapped: `main.dispatch.test.ts:181` (qf-2), `ui/controlsView.ts:34` (uif-4b), `ui/screens/battleScreen.ts:12` (bt-11), `ui/screens/index.ts:65-67` (ctl-6c, ctl-13, ctl-8i).

## Decisions

- Three owner functions named for what they mount (`mountWorldCanvas`, `mountPointerSource`, `mountWorldPrompt`); the plan's single `mountInput` was a proposal.
- `main()` still builds the `PointerSource`, so `pointerTop`, `pointerPress` and `controlsCapture` are exports; the module builds nothing at boot.
- The criterion "every spec unedited" outranks the comment re-point rule for `client/e2e` (n1).
- No `docs/DECISIONS.md` entry: the governing decision ("Code leaves `client/src/main.ts` into owner modules under `client/src/shell/`") already covers the move.

## Risks

- **ST37.2 runs the whole client suite**, and `src/ui/profileView.test.ts` "UIF16B.3 the opening anchor…" timed out once in six full parallel runs on this host (2.4 s alone at base, green alone three times). It imports nothing this slice changed.
- **The UIF15C.1 scan's blind spot** (n2) stands until its follow-up widens the scan.
- **The old coverage gaps** (n3) are unchanged by the move and still open.

## not-verified:

- The four `client/e2e` comments and `docs/e2e-flakes.md:53-54` still name `main.ts` (n1).
- That `handleKeyUp` syncs before it routes is pinned by no test, at base or head.
- The 30 old-gap mutants of n3 were not given tests.
- `gitleaks`, `cargo audit` and the remote e2e matrix run only in the PR's CI.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
