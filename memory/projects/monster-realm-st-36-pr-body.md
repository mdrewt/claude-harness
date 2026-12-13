Extraction 13 of `docs/refactors/client-platform.md` §4: running one command leaves `client/src/main.ts` for `client/src/shell/commands.ts`, and `main()`'s reconnect path clears the care in flight through the module's owner function `clearCareInFlight` (spec: `structure.spec.md` §st-36, `type: refactor · tier: hard`). One spec claim was false at base and is answered under the notes: the DECISIONS entry names no file, so `docs/DECISIONS.md` is unchanged.

The branch also carries a lockfile-only bump of `curve25519-dalek` to 5.1.0, which the red `SCA (cargo audit)` step needed, and the fixes from an audit of this PR. Each has its own section below.

Items: none

## Lockfile bump (c6250177)

- **Why.** The `rust` job failed at `SCA (cargo audit)` only: RUSTSEC-2026-0620 on `curve25519-dalek` 5.0.0, which `ed25519-dalek` 3.0.0 pulls into the server module. The advisory is external; `master`'s `Cargo.lock` carries the same entry.
- **What.** `cargo update -p curve25519-dalek --precise 5.1.0`, as its own commit `fix(deps): bump curve25519-dalek to 5.1.0 for RUSTSEC-2026-0620`. The diff is that one lock entry's `version` and `checksum`. No `Cargo.toml` changed, and no audit ignore was added.
- **Checked locally.** `cargo audit --file Cargo.lock` with cargo-audit 0.22.2 (CI's version, installed into a scratch directory): exit 1 on base's lockfile with that one vulnerability, exit 0 on the bumped one. The four warnings (`chrono`, `humantime`, `anyhow`, `rustix`) are unchanged and allowed. `just lint typecheck test security` exit 0, and the server module builds for `wasm32-unknown-unknown` (`just module-definition`).
- **Remote.** The `rust` job is green at c6250177 and at ba7030ce, where the whole run is green (run 46310401586: all twelve jobs).

## Audit of this PR (2026-11-29)

The operator asked for it at 98d8fc08. Scripts and logs are in `/tmp/st-36-audit.tHjR2e`.

| Asked | Result | How it was measured |
|---|---|---|
| All thirteen names moved | Holds | A TypeScript-parser comparison of base `main.ts` (72e43d3d) with head. Each name is declared once at the top level of `shell/commands.ts` and nowhere in `main.ts`. Each declaration's code tokens and its leading comment equal base's; `dispatch` and `applyStack` gained `export` and nothing else changed. The module's one other top-level declaration is `clearCareInFlight`. |
| Nothing outside the module touches `careInFlight` | Holds | The identifier is on five lines of `shell/commands.ts` (the declaration, `dispatch`'s `has`, `set` and `get`/`delete`, and the `clear` in `clearCareInFlight`) and in one row of `client-shell.md`, nowhere else in the tree. It is not exported. |
| Check order, feedback line, refusal and closed frame unchanged | Holds | The bodies are token-identical (row 1). Each of the 62 names `commands.ts` imports binds the module and the export that base `main.ts` bound under that name. Outside its import block, head `main.ts` equals base minus the thirteen declarations, token for token, except `careInFlight.clear()` → `clearCareInFlight()`. `main.ts` gained three imports (the module's exports) and dropped 42 names, every one of which `commands.ts` imports. Evaluation order: finding 1. |
| DECISIONS "Four message channels": a pointer-only edit | Nothing to point | The entry (`docs/DECISIONS.md:1695-1722`) names no file: its last line sends the reader to `ARCHITECTURE.md`. `docs/DECISIONS.md` is byte-identical to base. The sentence that named `main.ts` for the senders is `ARCHITECTURE.md`'s Feedback channels passage, which names `shell/commands.ts` (plan-delta 1, note n1). |
| catalogParity: the roster gains the module, the keys move, the union is unchanged | Holds | The diff adds `shell/commands.ts` to the roster, removes exactly the spec's 11 key lines from `main.ts`'s list, pins those 11 on the new module and adds `...commands.calls` to the union spread; the fixed union list is byte-identical. ST36.2's CHECK ran green again on the final head. |
| Plan line removed | Holds | `client-platform.md` §4's table and list start at 14, and §2.3 row 16 reads "none: built". |
| No assertion edited | Holds | The same parser comparison over the 32 existing client files the branch changes beside `main.ts` and the named pin (5 `main.*` suites among them): every code token equals base's, so each change is to a comment. The comparison was bite-tested: a changed token and an appended statement fail it, and a changed comment passes. |
| No mock added | Holds | `vi.mock`/`vi.doMock` calls in the `main.*` family, `client/test-util` and `catalogParity.test.ts`: 195 at base, 195 at head. `commands.test.ts` has none, and `mainBootHarness.ts` is byte-identical. |

Findings, and what was done with each:

1. **This PR's evaluation-order claim was wrong** (plan-delta 2, corrected below). No code changed: the difference it missed cannot be observed.
2. **Four comments still named `main.ts` for code that is `shell/commands.ts`'s.** Fixed in ba7030ce, comment-only:
   - `client/src/ui/feedbackPolicy.ts:161`: `SinkKind`'s doc said "a sink in main.ts". Since the move `main.ts` holds no sink of that type; the shell modules do.
   - `client/src/ui/renameView.test.ts:853` and `client/e2e/pvp-side-b.spec.ts:207`: the `setProfileName` call site, the second through a `main.ts:2182-2186` pointer.
   - `client/src/main.dispatch.test.ts:9027`: "the ids main.ts commits" are the ids `dispatch`'s `challenge` arm commits.

   The three test-file lines are the tester's edits. Each is one line for one line, and the parser comparison finds no code token changed.
3. **Note n3 called `main.dispatch.test.ts:9027` an assertion message.** It is a comment, which finding 2 re-pointed; note n4 corrects the record. The two real messages n3 names stand unedited.
4. **`mr-touches scope` reports the branch OUT-OF-SCOPE for one file, `client/src/ui/dialogueModel.ts`.** Its whole diff is line 17, a code line whose trailing comment changed, and the tool judges whole lines. The code before the comment is byte-identical (319 of 319 code tokens equal base's). It is left as it is, because the alternative is a comment the move made false; note n5 tells the merger, whose audit will ask for a read of that one line.
5. **The red-team's open mutant is equivalent.** Mutant b1-86 makes `closeFrame`'s battle arm also call `hideFrame('battleView')`. `continueOutcome()` ends in `hideAllBattleViews()` (`shell/battleFrame.ts:219-222`), and `hideFrame` of that id runs the same `hideAllBattleViews()` only while a battle view still shows (`shell/frames.ts:72-82`, `:239-246`); every view's hide is idempotent (`shell/battleFrame.ts:144-149`). So the extra call does nothing. It leaves `not-verified:`.
6. **The verifier row's file count was one short** (23; the list under `touches-delta:` had 24). That section has the current count.

Read and left as they are:
- `client/src/ui/i18n/catalog.test.ts:820` (`// main.ts:2801`). The block above it says each value was transcribed from the literal at the cited line before the catalog existed, so the line cites where the text came from, not where the call lives. I had the tester re-point it, then restored it when the tester's report quoted that block.
- The two absence scans (Pins, note n2). The claim join's runtime behaviour is pinned through the booted app (`main.dispatch.test.ts`, the "claim:" case: one `joinGame` on a permitted join, none under the veto, none on a frozen link), so the disposition stands.
- The two assertion messages and the describe titles that name `main.ts` (note n3; the tester raised `main.dispatch.test.ts:9030`): titles and messages are code tokens, which ST36.1 keeps.

## What changed

- **`client/src/shell/commands.ts`** (new) runs one command.
  - **The names.** All thirteen, re-measured at base 72e43d3d as the spec says: six `const` (`DONE`, `careInFlight`, `actionFeedback`, `SHOP_BUY`, `SHOP_SELL`, `RENAME`), one `interface` (`ActionKinds`) and six `function` (`dispatch`, `refusedShopQty`, `refusedInBattle`, `applyStack`, `closeFrame`, `endedLine`), all at the top level of `main.ts`.
  - **How the move was made.** A script copied base lines 466-911 (the screen-adapter seam comment and the twelve names) and 947-960 (`endedLine`) in order, and added `export` to `dispatch` and `applyStack`. A diff against base finds the bodies identical apart from those two keywords. `STOP_TYPING_TARGETS`, `stopTyping` (row 14's) and `protocolMismatchLine` (which stays, client-platform.md §2.1) sat between the two ranges and stay in `main.ts`.
  - **The interface.** `export function clearCareInFlight(): void { careInFlight.clear(); }`, the module's one owner function. `onReconnect` calls it on the line where it called `careInFlight.clear()`, with the comment kept. `careInFlight` is not exported: `dispatch`'s `has`/`set`/`delete` and the clear are its only uses, all in the module.
  - **Exports.** Three runtime names: `dispatch`, `applyStack` and `clearCareInFlight`. Everything else is private.
  - **Imports.** Shell modules `account`, `battleFrame`, `bugReport`, `config`, `feedback`, `frames`, `interact`, `menu`, `notices`, `screens`, `session` and `views`, which is exactly module-map row 17's column. Also `spacetimedb`'s `Identity`, `tactics/draft`, `tactics/strings` and the `ui/` models, with `import type` for `OutcomeLine`, `SinkKind`, `Command`, `Stack`, `UpperFrame`, `CareOutcome` and `ConversationEndReason`, and the resolver as `{ t as i18nT, tf }` so the bodies keep their spelling. It does not import `commandPort`: it is the dispatcher.
  - **Module scope** declares the settled promise, the in-flight map and the three outcome sinks. It registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves no string.
- **`client/src/main.ts`:**
  - The two ranges are gone. One import of `{ applyStack, clearCareInFlight, dispatch }` from `./shell/commands` sits after `./shell/commandPort`, and the 42 imported names that only the moved code used are dropped (biome's `noUnusedImports` fix, checked by tsc).
  - `installCommandPort({ dispatch, applyStack })` is unchanged; the two are imports now.
  - Outside the import block, head `main.ts` is byte-identical to the scripted removal plus the one call site.
- **`client/src/shell/commands.test.ts`** (new, tester): 85 tests, no module mock, a fresh registry per test, real store/session/frames/battleFrame/views/feedback state, a recording live link, and the command port installed with the module's own two functions.
  - the export roster and signatures, and inertness at import;
  - `clearCareInFlight`: a never-settling care holds its monster's slot, the clear frees every slot, a stale care's late settle does not free the newer care's slot, a settled care releases its own;
  - `dispatch`: the battle refusal (toast and announcement, with a battle-safe control), the shop quantity refusal (0, -1, 1.5, NaN, 2³², buy and sell, with a valid control), the shop item/count lines and their rejection and frozen-link arms, rename, the care line vs the toast, party full, the conversation-ended lines and their dismiss, the synchronous arms, and the answered requests;
  - `applyStack`/`closeFrame`: top-first close, the text entry, the dialogue's dismiss, the battle's `continueOutcome`, the default hide, then the sync;
  - round 2, from the red-team's survivors: a care whose outcome line throws still frees its slot, a frozen-link care with no line on the toast, `cancelQueue`'s too-late notice and its control, `openMenu`'s and `toggleHelp`'s own overlay verdicts and the help close's sync, `deployUnits`' empty picks, `submitQueue`'s release and its reported throw, `openTradeSession`'s race with and without a bare world, `setTradeOffer`'s item quantities, and `cancelChallenge` marking nothing answered.
- **`client/src/ui/i18n/catalogParity.test.ts`** (tester, the spec's named pin, PARITY-02):
  - the resolver roster gains `shell/commands.ts`;
  - exactly the spec's 11 key lines leave `main.ts`'s list, and a `shell/commands.ts` block pins those 11;
  - the union spread gains `...commands.calls`; the fixed union list is byte-identical;
  - comment lines were only added.
- **Docs:**
  - **`docs/refactors/client-platform.md`:** §4 row 13 and item 13 are gone; §2.3 row 16 reads "none: built".
  - **`docs/refactors/client-shell.md`:** the shared-collections row for `careInFlight` names its writers (`dispatch` and `clearCareInFlight`); the proposals table loses the `commands.ts` row; the "Prose that … follows the symbol" list loses the DECISIONS bullet (false at base, note n1) and `dispatch`/`applyStack` from the ARCHITECTURE bullet.
  - **`ARCHITECTURE.md` §Client:** a new `shell/commands.ts` passage after `shell/bugReport.ts`'s. Nine passages that the move made false now name `shell/commands.ts`: the notices' callers and `dispatch`'s answer marks, the battle frame's `closeFrame`, the account drivers and the offer, the screens' shop-open read, opens and awaited-Trade writes, the menu's dispatcher calls, the interact party ids, the bug report's `reportProblem` arm, the UI paragraph's `dispatch`/`applyStack`, and the feedback channels' outcome kinds.
  - **`docs/DECISIONS.md`: unchanged** (note n1).

## plan-delta:

- **1. No DECISIONS edit.** "Four message channels, chosen by one policy table" (`docs/DECISIONS.md:1695-1722`) names no file at base. The sentence that named `main.ts` for the senders is `ARCHITECTURE.md`'s Feedback channels passage, which now says `shell/commands.ts` (note n1). The merge confirmation "the DECISIONS entry changed only its file name" is answered by that: it has no file name, and it did not change.
- **2. One existing module evaluates earlier, and nothing can observe it** (corrected by the audit; this item said the order of all existing modules was identical). Measured by transforming every file with the client's own esbuild, as vite and vitest do, and walking the imports that survive depth-first from `main.ts`: 279 modules at base, 280 at head. `shell/commands.ts` is the new one, 274th. `ui/careAction.ts` evaluates 260th where it was 273rd, because `commands.ts` imports it ahead of `main.ts`'s own import of it; every other module keeps its place relative to the rest. `careAction.ts` has no top-level statement but its two imports, two type declarations and one function, and both imports (`ui/i18n/resolver`, 8th; `ui/statusModel`, 111th) run before either position. The plan's guess that several `ui/`/`tactics/` modules would run earlier was wrong: all but this one already ran through `interact`, `menu` and `screens`.

## Pins

The spec lists none. Two whole-file absence scans read `main.ts` by path and lose sight of the moved code, but neither one's subject moves, so the disposition is none (note n2, for the merger):
- `client/src/net/connection.test.ts` E1-MAIN-01/03/04: no `joinGame` token and no `reducers[` index in `main.ts` + `shell/account.ts`. The subject is the claim-flow join in `applyClaim`, which `client-shell.md`'s "Tests and docs that follow the code" table already records ("Follows `account.ts` … none"). Head `commands.ts` holds neither token. Earlier extractions already took reducer sends out of the scan's sight with no edit: `session.ts`, `movement.ts`, `screens.ts`, `interact.ts`. The follow-up R-st-36-NOTE834E74 widens the scan to every shell module that calls a reducer.
- `client/src/ui/screens/mainMenuScreen.test.ts` UIF15C.1: no `menuState.level`, `MenuLevel` or `menuOptions` in `main.ts` + `shell/menu.ts`. The moved code reads no `menuState`.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The thirteen names are declared in `shell/commands.ts` and nowhere in `main.ts` | Declaration census at head: each is declared once in `shell/commands.ts` (the moved block, lines 53-513) and zero times in `main.ts`; the verifier diffed the block against base 466-911 + 947-960 (two `export`s only). |
| Nothing outside the module reads or writes `careInFlight` | It is not exported; a grep finds it only in `shell/commands.ts`. |
| `commands.ts` registers nothing on `store`, `window` or `document` | `commands.test.ts`'s inertness test counts `onBatchApplied` and wraps `addEventListener` on both, after importing the dependencies first. |
| The DECISIONS entry changed only its file name | It names no file at base and is unchanged (plan-delta 1). |
| Its plan line is gone | `client-platform.md` §4's table and list start at row 14. |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-36 seed:f6e381a9a0f78073

- **ST36.1**: `ST36.1-GREEN files 39/39 tests 998/998`. It checks:
  - tsc and biome are clean; `client/test-util` and `docs/DECISIONS.md` are byte-identical to the merge-base;
  - the `main.*` diff is comment-only, line for line, on exactly the five re-pointed files (`controls`, `feedbackCore`, `feedbackI18n`, `partyFull`, `dispatch`), with nothing untracked or git-ignored under `client/src` or `client/test-util`;
  - every changed file is in touches or in the comment-only list (`--no-renames`), and every hunk of the comment-only files keeps its code lines, in order, with only comments changed (a trailing comment counts);
  - `Cargo.lock` differs from the merge-base by exactly the `curve25519-dalek` entry's `version` and `checksum` lines;
  - the `main.*` family passes through vitest JSON (base: 39/998).
- **ST36.2**: `ST36.2-GREEN files 275/275 tests 7800/7800 commands 85 parity 18 union same parity-removals moved-only pins ok` (base 274/7715). It checks:
  - the full client vitest JSON passes, with `commands.test.ts` (≥ 85) and `catalogParity.test.ts` all passing, PARITY-02 included;
  - **union same**, three ways: the literal keys of base `main.ts` equal those of head `main.ts` plus `commands.ts`, and `commands.ts` holds exactly the 11; the test's base `main.ts` list equals head's `main.ts` list plus the `commands.ts` block (6 + 11); the fixed union list is byte-identical, and the spread takes `...commands.calls`;
  - **parity-removals moved-only**: the `catalogParity` diff removes exactly the 11 moved key lines;
  - **pins ok**: the two test files are at their reviewed sha256.

Both gates ran again on ba7030ce after the audit's commits. ST36.1's CHECK changed with them: it lists `Cargo.lock`, the fifth `main.*` file and the three new comment-only files, and holds the lockfile to the one entry. The changed CHECK was bite-tested: a second lockfile entry, a changed assertion in `main.dispatch.test.ts`, a changed token in `feedbackPolicy.ts` and a statement appended to each of the three new files all fail it.

## Red run and mutants

None of these was committed. Scripts and logs are in `/tmp/st-36-work.4ksvDI`; the red-team's scratch is `/tmp/st-36-rt.ITVgun`.

- **Red** (94626022, the tests without the module): `commands.test.ts` fails with `Failed to resolve import "./commands"`; PARITY-02 fails on the roster.
- **The one new `main.ts` call site:** without `clearCareInFlight()`, `main.controls.test.ts` reds QF9-3-BOOT-CARE-GUARD-STALE-SETTLE and QF9-3-BOOT-CARE-GUARD-CLEARED-ON-RECONNECT (2 of 998). Its position inside `onReconnect` is not pinned by any test (not-verified).
- **`commands.ts` against `commands.test.ts`:**
  - My own mutants, 16 of 16 killed: a no-op `clearCareInFlight`, the token check dropped, the qty check bypassed, no sync, a bottom-first close, an `endedLine` swap, then `.then` for `.finally`, empty picks sent, the too-late route dropped, `worldIsBare` dropped, the offer qty forced to 1, `cancelChallenge` marked answered, the release try/catch dropped, the frozen-link care's kind swapped to a hint kind, `openMenu` asking How to Play's verdict, and the help close through `hideFrame` with no sync.
  - The red-team's 151: about 125 were killed by the first round or by the `main.*` family. The round-2 tests target the real survivors.
  - **Equivalent:** the toast-kind label swaps (`route` only tells a hint kind from the rest); `announceNow` before `paintToast`; the dropped array copies; the dropped text-entry early return (`hideFrame(undefined)` is a no-op); `sessionWith`'s argument order (symmetric for two parties); `toggleHelp` asking the menu's verdict (both tiers are guard-only).
- **The CHECKs (red-team):** a reordered code line in a comment-only file passed ST36.1's first draft, which compared code lines as a sorted multiset. The CHECK now compares each hunk's code lines in order. It was bite-tested on a code change, a code change behind a trailing comment, a line moved across hunks and a reorder within a hunk: all four fail it. A removed key line or a union edit is caught by ST36.2.

## Review lenses

| Lens | Outcome |
|---|---|
| plan reviewer | No blocker. M1 (the two absence scans) became the Pins section and note n2; M2 (comments the move made false) widened the re-point list; minors folded in (the `careInFlight` row wording, `Identity`, the PARITY-02 shape). |
| plan red-team | No behaviour difference: evaluation order, live bindings, the command port install, the `main.*` mocks (all spread `importOriginal` or stub views `commands.ts` does not value-import) and the e2e/build scripts hold. It named the two absence scans and the tester-brief vacuity rules (a live recording link, positive controls, real stack states). |
| reviewer | No blocker, no code defect. Fixed: the `shell/screens.ts` header (`main.ts` calls no screens open) and the `ARCHITECTURE.md` battle-frame lead-in (`shell/commands.ts` calls `continueOutcome`); three more test comments re-pointed (the tester's); over-claims in the `interact`/`menu` headers; wraps; "an arm that calls a reducer itself"; the text entry in the close list. Left: two stale `main.ts` assertion messages (`ui/reachability.test.ts:2679`, `main.feedbackCore.test.ts:729`), because ST36.1 keeps assertions unedited. |
| red-team | No base-vs-head behaviour difference (import order, live bindings, the DEV hooks, `vite build` + `verify-build-hooks`). Its test gaps and the CHECK hole are closed (above). |
| /simplify | No change: `clearCareInFlight` is the smallest owner shape, the imports are minimal, and nothing needs a DECISIONS entry. |
| verifier | PASS: no assertion, title or literal changed in an existing test outside the named pin; no `.skip`/`.only`/`.todo`/`vi.mock` added; scope holds (23 comment-only files outside touches, by its count; there were 24); the move is verbatim; the red run is confirmed at 94626022; the CHECKs are honest. |
| audit (the section above) | The eight things asked hold. Six findings: four stale comments fixed, one PR claim and one note corrected, one open mutant shown equivalent, one scope-tool verdict reported. |
| /simplify on the lockfile commit | No change: two lines of one existing transitive dependency, no new dependency or pattern. |
| reducer-security-auditor, desync-guard | Not run: no reducer, schema, game-core or wasm-export code changed. |

The reviewer, red-team and verifier ran at 98d8fc08 and were not run again: what the branch gained since is two lockfile lines and four comment lines, each checked mechanically (the parser comparison, the CHECKs, `cargo audit`).

## Gate

`just ci` is green in one run at ba7030ce, the head, with a clean tree: exit 0, 211 s (`/tmp/st-36-audit.tHjR2e/just-ci-1.log`). It ran warm: `just lint typecheck test security` and `just wasm account-typecheck client-typecheck module-definition` had run first. In that run: nextest 3911, 1620, 3582 and 57 passed; the account service 2862 of 2862; the client 7800 of 7800 in 275 files; 15 evals passed, `account-e2e` and `bindings-drift` among them; `verify-build-hooks` and the observability validation passed.

It was also green at 98d8fc08, before the audit: exit 0, 7m08s (`/tmp/st-36-work.4ksvDI/just-ci-1.log`).

## moved-tests:

none: no existing test was re-pointed, renamed, replaced or deleted.

## touches-delta:

Comment-only edits outside `touches:`, 27 files, each a comment the move made false (by `standards/spec-driven.md` §Refactor slices, corrected in the slice):
- production (20): `client/src/shell/{account,bugReport,interact,menu,screens}.ts`, `client/src/tactics/tacticsBattle.ts`, `client/src/ui/{careAction,dialogueModel,feedbackPolicy,helpView,overlayRegistry,pvpView,renameView,shopModel,statusModel,tradeView}.ts`, `client/src/ui/screens/types.ts`, `client/src/ui/i18n/{catalog.en,catalog.fr,messageIds}.ts`;
- tests (7, the tester's): `client/src/ui/{shopModel,careAction,dialogueModel,boxView,renameView}.test.ts`, `client/src/ui/i18n/catalog.test.ts`, `client/e2e/pvp-side-b.spec.ts`.

The audit added three of them: `feedbackPolicy.ts`, `renameView.test.ts` and `pvp-side-b.spec.ts`. Its fourth comment is in `client/src/main.dispatch.test.ts`, which `touches:` covers.

ST36.1's CHECK proves every changed line in those files is a comment, or a code line whose code before `//` is unchanged (`dialogueModel.ts:17`). `mr-touches scope` lists 26 of the 27 as comment-only and `dialogueModel.ts` as outside the set, for that line (audit finding 4).

`Cargo.lock` is in the `touches:` this run was launched with; the ledger's own `Touches:` header was seeded before it was added.

## boyscout-delta:

none.

## comment-scan:

`mr-comment-scan` flags 19 lines:
- `client/src/shell/commands.ts:66,88,91,129,135,136,284,330,364,371,382,384,461` [id] (`uif-4b`, `qf-2`, `ctl-13`, `uif-14b`, `uif-4`, `qf-9`, `bt-15`, `bt-11`, `bt-12`, `qf-6`), and `:461` "no longer" and `:475` "retired" [history]: moved verbatim from base `main.ts`. The move keeps the bodies and their comments byte-identical, so they stand.
- `client/src/ui/i18n/catalog.en.ts:1532`, `catalog.fr.ts:1562` [history] "no longer": the quoted server refusal string (`"no longer in same zone"`) on a call-site line the move re-pointed.
- `client/src/ui/renameView.test.ts:853` [id] `RT-RN-08`: the id of the test the comment sits in (its `describe` title starts with it), kept from the line the audit re-pointed.

## Notes filed

- n1: the spec's DECISIONS claim (plan-delta 1).
- n2: the two absence scans' disposition, with follow-up R-st-36-NOTE834E74.
- n3: left unedited by the refactor rules: the stale `main.ts` assertion messages (`ui/reachability.test.ts:2679`, `main.feedbackCore.test.ts:729`) and pre-existing `main.ts:NNNN` line pointers in the catalogs (`catalog.en.ts:542/546/564` and the fr twins). It also names `main.dispatch.test.ts:9027`, wrongly (n4).
- n4: the correction to n3: `main.dispatch.test.ts:9027` is a comment, and the audit re-pointed it.
- n5: for the merger's scope read: `mr-touches scope` and `client/src/ui/dialogueModel.ts` (audit finding 4).

## not-verified:

- Nothing is open on remote CI: run 46310401586 at ba7030ce passed all twelve jobs (`rust` with gitleaks and cargo-audit, `eval`, `client`, `account-service`, `observability`, `mutation-diff`, the five e2e shards and `e2e`). The run at c6250177 was cancelled by the next push while its shard 5 ran; `rust` and shards 1 to 4 had passed there.
- The e2e suite was not run locally. §4 asks for it only for rows that move boot wiring or a DEV hook (14, 15); this row moves neither. The audit's one e2e change is a comment in `pvp-side-b.spec.ts`.
- `clearCareInFlight()`'s position inside `onReconnect` is not pinned by any test, only its presence. The call sits where `careInFlight.clear()` sat: `main.ts` outside its imports is token-identical to base but for that call.
- The reviewer, red-team and verifier were not run again on the audit's six changed lines (Review lenses).

🤖 Generated with [Claude Code](https://claude.com/claude-code)

