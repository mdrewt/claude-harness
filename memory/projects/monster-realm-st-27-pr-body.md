Extraction 4 of `docs/refactors/client-platform.md` §4, an interface change: owner functions over the request sets (spec: `structure.spec.md` §st-27, `type: refactor · tier: hard`).

## What changed

- **`client/src/shell/notices.ts`** (new): the trade and challenge requests waiting on this client.
  - It takes all eight names. `openedTradeSessions` and `dismissedRequests` are module-private Sets (no reader outside the module). `announcedRequests` and `answeredRequests` are exported as `ReadonlySet<string>` views over private Sets, because the incoming-request listener in `main.ts` reads `.has` on both. `noticeInput`, `livePending`, `requestLine` and `releaseAnswered` are exported.
  - Eight owner functions take over every mutation of the four sets, one per event:
    - `markAnswered(key)`: dispatch's optimistic answer.
    - `releaseAnswered(key)`: unchanged signature; its thunk deletes the key on a rejected answer.
    - `dismissRequest(key)`: B on a notice.
    - `markAnnounced(key)`: a newly waiting request.
    - `forgetRequests()`: a join or a reconnect clears dismissed, announced and answered, in that order.
    - `markSessionOpened(id)`: the trade editor opened.
    - `forgetOpenedSessions()`: the trade-session reset.
    - `forgetClosedSession(id)`: a closed session leaves opened, then `session-<id>` leaves dismissed, announced and answered, in the order the listener deleted them.
  - Imports: `../ui/noticeModel`, `../ui/i18n/resolver` (`tf`), `./session` (`identity`, `store`), `./views` (`errorOverlayView`, `evolutionNoticeBanner`). These are the module map's `views` and `session`. No moved body calls `dispatch`, so the module imports nothing for it, not even the command port.
  - Module scope builds four empty Sets and nothing else: it registers nothing on `store`, `window` or `document`, writes no DOM and resolves no string at import.
  - The bodies of `noticeInput`, `livePending` and `requestLine` moved byte for byte (plus `export`), as did the `openedTradeSessions` doc comment and declaration. `releaseAnswered` moved with `answeredRequests.delete` becoming `answered.delete`, the private handle.
- **`client/src/main.ts`:** one import, the declarations gone, and each mutation site calls its owner function at the same place:
  - `resetTradeSessionState` (:671), `openTradeEditor` (:1399, visibility guard unchanged), `worldPort.notices.dismiss` (:1552);
  - `dispatch`'s two optimistic adds (:1915, :1917, still after the battle refusal);
  - the trade-session listener's closed loop (:4033), the incoming-request listener (:4073);
  - `onReady` (:5050) and `onReconnect` (:5132).
  - `releaseAnswered`'s three call sites are unchanged.
  - `type NoticeInput` leaves the noticeModel import. Nothing else changes.
- **`client/src/shell/notices.test.ts`** (new, written by the tester; 25 tests, no module mock):
  - It pins the export contract at compile time: the exact export names, with both views exactly `ReadonlySet<string>` (`expectTypeOf`, checked by `tsc`).
  - Each owner function changes its own set and no other, against seeded sets, including prefix-colliding ids (`1`/`11`).
  - `releaseAnswered` acts only when its thunk runs.
  - `noticeInput` reads the live store rows, the identity and each view's `visible`, one flag at a time. Its `dismissed` is the dismissed keys, or their union with the answered keys, and never the announced keys.
  - `livePending` drops answered and opened requests and keeps dismissed and announced ones.
  - `requestLine`'s three lines in English and in French, as literals.
  - Each test imports the module afresh, with `./session`, `./views` and the resolver from the same registry.
- **`client/src/ui/i18n/catalogParity.test.ts`:** PARITY-02, the pin the spec names, edited by the tester as st-12 did for `shell/session.ts`:
  - The roster gains `shell/notices.ts`.
  - The three `notice.request.*` keys leave main.ts's key list, with a comment saying where they are.
  - A per-file pin: notices.ts resolves exactly `tf` `notice.request.{challenge,trade,trades}` as literals and nothing through a11yCopy.
  - The union gains `...notices.calls`, its comment and both messages name the file, and its written-out list is byte-identical.
- **Docs:**
  - `docs/refactors/client-platform.md`:
    - §4 row 4 and item 4 are gone; rows 5–22 keep their numbers.
    - §2.1 names `shell/notices.ts` as the holder of `openedTradeSessions`.
    - §2.3's lead and row 7 are restated for a built extraction.
  - `docs/refactors/client-shell.md`:
    - The Shared-collections rows for the four sets now read "nothing: … are its writers".
    - The two notices rows are gone from "Owner functions the extractions add".
    - `evolutionNoticeBanner`'s readers gain `notices`.
  - `ARCHITECTURE.md` §Client: one passage on `shell/notices.ts`, covering what it owns, the read-only views, the owner function each `main.ts` caller uses, and that it registers nothing.
  - No `docs/DECISIONS.md` edit: it is not in touches, and the owner-modules entry already prescribes this shape.

## Spec's merge confirmations

| Item | How it was confirmed |
|---|---|
| The eight names are declared in `shell/notices.ts` and nowhere in `main.ts` | A census of declarations. `dismissedRequests` and `openedTradeSessions` do not appear in `main.ts` at all; the other six appear only as imports and uses (verifier). |
| No caller outside the module adds to or deletes from the four sets except through an owner function | A grep of `client/` for `.add(`/`.delete(`/`.clear(` on the four names finds only `shell/notices.ts` (and one test comment, `main.notices.test.ts:1553`). The compiler enforces it too: two sets are not exported and two are `ReadonlySet`, pinned by `notices.test.ts`'s type-level test. |
| **Normalized diff** (behaviour and mutation order) | Applying the 14 unique-anchor rewrites (`rewire.mjs`) to `main.ts` at `af826856` reproduces head `main.ts` byte for byte; the verifier reproduced it in its own sandbox and read all 14 for order. The moved bodies are byte-identical apart from `export` and the private handle. |
| `notices.ts` registers nothing on `store`, `window` or `document` | No `window`, `document`, `globalThis`, listener, timer or rAF; module scope is four imports, four `new Set()` and two aliases (verifier, reviewer). |
| Its plan line is gone | `client-platform.md` §4 row 4 and item 4 (verifier). |

## Acceptance

Acceptance: 2/2 met, 0 deferred, 0 unmet — st-27 seed:b4fceb1f5e7de2ef

- **ST27.1**, run in one CHECK:
  - tsc and biome are clean.
  - The merge-base is non-empty, and `git diff --exit-code <merge-base> -- 'client/src/main.*.test.ts' client/test-util` passes, with no untracked file in either.
  - `Test Files 36 passed (36)`, `Tests 989 passed (989)`: the base's count, every file byte-identical.
- **ST27.2:** full client vitest JSON: `ST27.2-GREEN files 263/263 tests 7352/7352 notices 25/25` (base: 262 / 7327).

## Red run and bite-proofs

None of these was committed. Scripts and logs are in `/tmp/st-27-sweep.0jDvfB`.

- **Red** (commit 8ff3a6ac, the tests without `notices.ts`):
  - `notices.test.ts` fails: `Failed to resolve import "./notices"`.
  - PARITY-02 fails on the roster: `shell/notices.ts` is expected and absent.
  - `Tests 1 failed | 17 passed (18)`. The verifier reproduced this from a `git archive` of 8ff3a6ac.
- **`notices.ts` mutants:** 30 of 30 killed by `notices.test.ts`. Each owner function was gutted in turn, and these wrong implementations were tried:
  - the pending flags swapped, the union never formed, and a union that writes into the dismissed set;
  - `livePending` unfiltered, and `livePending` filtering announced keys;
  - both `requestLine` branches inverted, and `requestLine` hard-coded in English with dead `tf` calls;
  - an eager `releaseAnswered`, and a `releaseAnswered` deleting by prefix;
  - `forgetClosedSession` deleting the wrong key, or deleting by key or id prefix;
  - `markAnswered` also dismissing, `forgetRequests` also clearing opened, and `opened` built from a fresh Set.

  The red-team separately killed an identity captured at import, and showed the type pins bite under `tsc`: exporting the opened set fails `keyof`, and a mutable `Set` fails the view type.
- **Reach sweep.** Each `main.ts` site was removed in turn: 17 set-mutation sites at the base, then the 9 owner-function call sites after the change.
  - **Base, the `main.*` family:** these sites are KILLED:
    - dispatch's session add (3) and challenge add (2);
    - `releaseAnswered`'s delete (1) and the dismiss add (4);
    - the announce add (4);
    - `onReady`'s and `onReconnect`'s dismissed clears (1 and 2);
    - the editor's opened add (1) and the reset's opened clear (2).
  - **Base, reached by no test:** 8 sites survive both the `main.*` family and the full client suite (262 files / 7327 tests):
    - the closed loop's four deletes;
    - the announced and answered clears on join and on reconnect.
  - **After the change:** every call site fails exactly the same tests as its base site, by name. `forgetClosedSession` survives, as its four base deletes did.
  - **Owner-internal removals:** of the 13, the `main.*` family misses the same six behaviours as at base, and `notices.test.ts` kills all 13.
  - **Two mutated shapes also survive the `main.*` family** (red-team): the `markAnswered` lines moved above the battle refusal, and `markSessionOpened` without its visibility guard. The normalized diff shows both kept.
  - None of these is a protected category (UI notice state). By `testing-tdd.md` §Behavior-preserving changes, the owner functions are proved by `notices.test.ts` and the wiring by the type checker and the normalized diff. The gap predates this slice and is filed as a follow-up: R-st-27-NOTEF726EF (note n1).

## Review lenses

| Lens | Result |
|---|---|
| Plan reviewer | No blockers. Adopted: export only the two sets `main.ts` reads; corrected post-change sweep expectations; the normalized diff as the wiring proof; no identity asserts; the flags toggled one at a time; the catalogParity prose; keep `C5:`. |
| Plan red-team | Behaviour HOLDS (evaluation order, captured `livePending`, set identity, TDZ). Adopted: the type-level `ReadonlySet` pin and two more unreached wiring shapes. |
| `/simplify` | No change. One owner function per event; read-only views only where `main.ts` reads; no new dependency or pattern. The runtime `Object.keys` check overlaps the `keyof` pin and is kept so the contract also shows in the vitest gate. |
| Reviewer (code) | No blockers. Fixed: three owner-function comments (`markAnswered`, `markAnnounced`, the header), the ARCHITECTURE sentence on what `noticeInput` reads, `client-platform.md` §2.3 wording and a reflow. The tester closed two gaps the reviewer found: an announced key seeded on the union and `livePending` paths. |
| Red-team (code) | No defect in the shipped code. The tester closed two gaps the red-team found: a French `requestLine` case, and prefix-colliding ids for `forgetClosedSession` and `releaseAnswered`. Concurrency: the file is not `--sequence.concurrent`-safe (6 fail), as with other fresh-registry suites; nothing enables it. Stable under 5 shuffled seeds. |
| Verifier | **PASS.** Both CHECKs re-run green. No test weakened, skipped or mocked, and the union list is unchanged. All 7 paths are in touches. The merge confirmations hold, the normalized diff and the red run reproduce, and the comment scan is CLEAN. Its two nits are fixed (line widths). |
| reducer-security-auditor, desync-guard | N/A: nothing under `server-module/`, `game-core/` or `client-wasm/` changed. |

## CI (local)

`just ci` is **green at the final head 12df0a43**: one invocation, exit 0.
- Lint, typecheck and clippy are clean.
- nextest: 3911, 1620, 3582 and 57 tests.
- Account: 2862/2862.
- Evals: 15/15 PASS.
- Client: 7352/7352.
- Observability: validated.

Earlier, at 04f30d0d, the first run stopped at `account-test` on `deployment.test.ts` acs-4.2 (2861/2862, discovery ECONNREFUSED on the Docker-published port, the signature recorded since st-20). The second run on the same head exited 0. Nothing under `account-service/` or `ops/` changed; logged on R-lpw-39-NOTE8318F6 (note n3).

Remote CI additionally runs gitleaks, cargo-audit and the e2e job.

## plan-delta:

- **`forgetRequests`** for the proposed `clearNoticeSets`. It clears the three request sets; `openedTradeSessions` is a notice set too and is cleared by `forgetOpenedSessions`.
- **`forgetClosedSession`** added: the closed-session loop's four deletes, which the proposals did not cover.
- **`openedTradeSessions` and `dismissedRequests` are module-private:** only the two sets `main.ts` reads are exported, as `ReadonlySet` views (plan review).
- **Docs written by the orchestrator, not `doc-keeper`:** the edits are the plan's exact table and row changes. The reviewer, the red-team and the verifier fact-checked them against the code.

## touches-delta:

none

## boyscout-delta:

- `client/src/shell/notices.ts:16-17` — the moved doc comment of the dismissed and announced sets drops its work-tracking token `(ctl-13)`; the wording is otherwise verbatim. `C5:` in `releaseAnswered`'s doc stays, because it pairs with dispatch's comment and the `main.dispatch` C5 test.

## moved-tests:

- `client/src/ui/i18n/catalogParity.test.ts :: m24s7/21r-b PARITY-02: I18N-27 — import-binding resolution + the resolver roster + the main.ts and shell/feedback.ts keys per binding -> client/src/ui/i18n/catalogParity.test.ts :: m24s7/21r-b PARITY-02: I18N-27 — import-binding resolution + the resolver roster + the main.ts and shell/feedback.ts keys per binding`. It is re-pointed: the three `notice.request.*` keys are pinned on `shell/notices.ts`, and the union is unchanged.

No other test was re-pointed, renamed, replaced or deleted. `client/src/shell/notices.test.ts` is new.

## pins:

- **PARITY-02** (named by the spec): re-pointed as above.
- **Text pins on `main.ts`** read none of the moved names: `main.dispatch` SO2, `mainMenuScreen` UIF15C.1 and `net/connection.test.ts`.
- **Whole-tree scans:** `hardcodedStrings` and `i18n-no-html-sink` cover the new file without an edit. It has no DOM sink, and both rosters name `main.ts` for presence only.
- No eval, script, e2e spec or coverage key names the eight.

## comment-scan:

`mr-comment-scan`: COMMENT-SCAN CLEAN.

**Comments outside touches that name `main.ts` for this behaviour** (`client-shell.md` asks an extraction to list them). Each is still true or frozen by a test, so none is edited here (note n2):
- `ui/screens/worldScreen.ts:89-90`: "main.ts also keeps the answered key out of `pending`". `main.ts` marks the answer and hands the screen `livePending()`.
- The catalog `@desc` pointers `main.ts (#notice-banner)` (`catalog.en.ts:110,113`, `catalog.fr.ts:116,119`): `main.ts` still paints the banner.
- `main.notices.test.ts:1553`: names `openedTradeSessions.clear()`, which is now inside `forgetOpenedSessions()`. ST27.1 keeps that file byte-identical.

## Spec notes filed (`mr-gates notes`)

- **n1:** the request-set wiring no client vitest test reaches (8 base sites, plus the refusal order and the editor guard). Follow-up R-st-27-NOTEF726EF (gameplay/LOW).
- **n2:** the three out-of-touches comments above.
- **n3:** the `deployment.test.ts` flake evidence (R-lpw-39-NOTE8318F6).

Items: none

## not-verified:

- The e2e suite was not run locally. This slice moves no boot wiring or DEV hook, and remote CI's e2e job runs it.
- The reach sweep covered the client vitest suites only, not e2e. So "no test reaches" means no vitest test.
- That the tester wrote the tests is not checkable from git: every commit has the same author, and only the commit messages say so.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
