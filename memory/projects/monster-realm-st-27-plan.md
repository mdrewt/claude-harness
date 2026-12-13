# st-27 plan — client platform: the request notices (refactor, hard)

Base: origin/master af826856. Worktree: projects/monster-realm/.claude/worktrees/st-27, branch slice/st-27.

## Measured at base (af826856)

- All eight names are top-level in `client/src/main.ts`: `openedTradeSessions` (const Set<bigint>, :647),
  `dismissedRequests` (:1521), `announcedRequests` (:1522), `answeredRequests` (:1525) (const Set<string>),
  `noticeInput` (function decl, :1527), `livePending` (function decl, :1544), `requestLine` (const arrow,
  :1550), `releaseAnswered` (const curried arrow, :1936). `dispatch` (:1944), `worldPort` (:1559),
  `openTradeEditor` (:1374), `resetTradeSessionState` (:657) and `main` are top level too. No
  `client/src/shell/notices.ts` exists.
- The 17 mutation sites of the four sets (all in main.ts):
  - `answeredRequests.add`: dispatch ×2 (cancelTradeSession `session-<id>`; accept/declineChallenge `challenge-<id>`), ahead of the switch.
  - `answeredRequests.delete`: `releaseAnswered`'s thunk; the trade-session listener's closed loop.
  - `dismissedRequests.add`: `worldPort.notices.dismiss` (per key of `dismissKeys(notice)`, or `[key]`).
  - `announcedRequests.add`: the incoming-request listener (per arrived key).
  - closed loop of the trade-session listener, per closed id, in this order: `openedTradeSessions.delete(id)`,
    `dismissedRequests.delete(key)`, `announcedRequests.delete(key)`, `answeredRequests.delete(key)`, key = `session-${id}`.
  - `onReady` and `onReconnect`: `dismissedRequests.clear(); announcedRequests.clear(); answeredRequests.clear();`
    (after `resetTradeSessionState()`, which clears `openedTradeSessions`).
  - `openTradeEditor`: `openedTradeSessions.add(sessionId)` when the view is visible.
  - `resetTradeSessionState`: `openedTradeSessions.clear()`, between `unbindTradeSession()` and `pendingTradeOpen = null`.
- Reads that stay in main.ts after the move: the incoming-request listener (`announcedRequests.has`,
  `answeredRequests.has`, `noticeInput`, `requestLine`), `worldPort` (`noticeInput`, `livePending`), the menu
  paint (`livePending`), `paintPrompt` (`livePending`, `requestLine`), the frame loop (`noticeInput`,
  `requestLine`), dispatch's three answer arms (`releaseAnswered`).
- `noticeInput` reads `store`, `identity` (shell/session.ts) and `errorOverlayView`, `evolutionNoticeBanner`
  (shell/views.ts): the module map's imports for notices (`views`, `session`). No moved body calls
  `dispatch`, so notices.ts imports nothing for it (not even the command port).
- `requestLine` resolves three literal keys through `tf` (`notice.request.challenge`, `.trades`, `.trade`):
  catalogParity's PARITY-02 is the named pin (roster + main.ts key list + per-file pin + union).
- Covering tests boot main.ts with mocks of the wasm pkg, `./net/connection`, `./observability/telemetry`,
  `./render/world` only; no test mocks a shell module, so notices.ts runs real under them.
- Text pins on main.ts read none of the moved names: main.dispatch SO2 (movementGate, worldBaseLive,
  overlayProbes/Handles, screenViews), mainMenuScreen UIF15C.1 (menuState), net/connection.test.ts
  (applyClaim, joinGame/reducers absence). `hardcodedStrings` SCAN_TARGETS and i18n-no-html-sink's roster
  name main.ts for presence only; notices.ts writes no DOM sink. No eval/script/e2e names the eight.
- Import-evaluation order: main.ts's `./shell/notices` import sorts between inputState and screenContext.
  It evaluates session.ts (and views.ts, already evaluated via feedback) before notices.ts's inert body;
  session.ts still evaluates before screenContext's body, as today. noticeModel/resolver module scopes are pure.
- main.* family at base: 36 files / 989 tests, ~8 s.
- **Reach sweep at base** (each site removed in turn; scripts + logs in /tmp/st-27-sweep.0jDvfB):
  KILLED by main.*: dispatch add session (3), dispatch add challenge (2), releaseAnswered delete (1),
  worldPort dismiss add (4), announce add (4), onReady dismissed clear (1), onReconnect dismissed clear (2),
  openTradeEditor add (1), reset opened clear (2).
  SURVIVE main.* AND the full client suite (262 files / 7327 tests): the closed loop's four deletes
  (opened, dismissed, announced, answered), onReady's announced and answered clears, onReconnect's
  announced and answered clears (8 sites). Pre-existing gaps; UI notice state, not a protected category.

## Design (functional core: none new; owner functions over shared sets)

`client/src/shell/notices.ts` (imports: `../ui/noticeModel` `pendingRequests` + types, `../ui/i18n/resolver`
`tf`, `./session` `identity`, `store`, `./views` `errorOverlayView`, `evolutionNoticeBanner`):

```ts
const opened = new Set<bigint>();
export const openedTradeSessions: ReadonlySet<bigint> = opened;      // doc comment moves verbatim
const dismissed = new Set<string>();
const announced = new Set<string>();
export const dismissedRequests: ReadonlySet<string> = dismissed;      // doc comment moves (id token dropped)
export const announcedRequests: ReadonlySet<string> = announced;
const answered = new Set<string>();
export const answeredRequests: ReadonlySet<string> = answered;        // doc comment moves verbatim

export function markAnswered(key: string): void { answered.add(key); }
export const releaseAnswered = (key: string) => (): void => { answered.delete(key); }; // doc moves (C5 token dropped)
export function dismissRequest(key: string): void { dismissed.add(key); }
export function markAnnounced(key: string): void { announced.add(key); }
export function forgetRequests(): void { dismissed.clear(); announced.clear(); answered.clear(); }
export function markSessionOpened(sessionId: bigint): void { opened.add(sessionId); }
export function forgetOpenedSessions(): void { opened.clear(); }
export function forgetClosedSession(sessionId: bigint): void {
  const key = `session-${sessionId}`;
  opened.delete(sessionId); dismissed.delete(key); announced.delete(key); answered.delete(key);
}
export function noticeInput(): NoticeInput { /* body byte-identical */ }
export function livePending(): readonly RequestNotice[] { /* body byte-identical */ }
export const requestLine = (n: RequestNotice): string => /* body byte-identical */;
```

Names: the plan file's proposals (`markAnswered`, `dismissRequest`, `markAnnounced`, `markSessionOpened`,
`forgetOpenedSessions`), with `forgetRequests` for the proposed `clearNoticeSets` (the three request sets, named
for the event "a new session forgets them"; `openedTradeSessions` is a notice set too and is not cleared there)
and `forgetClosedSession` for the closed loop's four deletes, which the proposals did not cover. One function
per event; each call site's mutation order is preserved exactly:

| main.ts site | becomes |
|---|---|
| dispatch, before the switch | `markAnswered(`session-${command.sessionId}`)`; `markAnswered(`challenge-${command.challengeId}`)` |
| dispatch's three answer arms | `releaseAnswered(...)` (imported, unchanged) |
| worldPort.notices.dismiss loop | `for (const k of …) dismissRequest(k);` |
| incoming-request listener | `for (const n of arrived) markAnnounced(n.key);` (reads `announcedRequests.has`, `answeredRequests.has` via import) |
| trade-session listener, closed loop | `for (const id of closed) forgetClosedSession(id);` |
| onReady, onReconnect | `forgetRequests();` in place of the three clears |
| openTradeEditor | `if (tradeSessionView?.visible === true) markSessionOpened(sessionId);` |
| resetTradeSessionState | `forgetOpenedSessions();` in place of the clear |

main.ts drops `type NoticeInput` from its noticeModel import (unused); keeps `pendingRequests`, `buildNotices`,
`dismissKeys`, `RequestNotice`, `tf`. Module scope of notices.ts: four `new Set()`, nothing else (registers
nothing, writes no DOM, resolves no string at import). Header comment states that.

Comments: moved doc comments verbatim except two work-tracking tokens dropped (`(ctl-13)`, `C5:`), so
mr-comment-scan stays clean (boyscout-delta). The listener comments and dispatch's "the add stays
optimistic … (`releaseAnswered`, C5)" stay in main.ts unchanged (still true).

## Tests (tester, opus; no shell)

New `client/src/shell/notices.test.ts` (happy-dom; fresh registry per test: `vi.resetModules()` then dynamic
imports of `./notices`, `./session`, `./views` from that registry; NO `vi.mock`/`vi.doMock`; views mounted via
`mountViews` with plain objects carrying `visible`; store rows via the real `store`
(`reconcileTradeSessionsFromView`, `upsertChallenge`, `upsertPlayer`); identity via `adoptIdentity`):
1. each owner function's effect on its set(s) and on nothing else (the other three sets untouched);
2. `releaseAnswered(key)` returns a thunk that deletes only `key`, only when called; idempotent;
3. `forgetClosedSession(id)` removes id + `session-<id>` from all four, keeps other ids/keys
   (`session-<other>`, `challenge-<id>`);
4. `forgetRequests` clears the three request sets, keeps `openedTradeSessions`; `forgetOpenedSessions` the reverse;
5. `noticeInput()`: store rows, identity, `errorPending`/`evolutionPending` from mounted views (false unmounted),
   `opened` IS `openedTradeSessions`, `dismissed` IS `dismissedRequests` while nothing is answered, else a new set
   equal to the union that leaves `dismissedRequests` unchanged;
6. `livePending()`: the store's waiting requests minus answered keys (a dismissed one stays; an opened session is not one);
7. `requestLine`: the three shapes, against literal English catalog text (`<name> challenges you to a battle`,
   `<n> trade requests`, `<name> wants to trade`) under `setLocale('en')`.
Each literal spec'd number/string is pinned as a literal (memory: pin spec'd numbers as literals).

Edit to `client/src/ui/i18n/catalogParity.test.ts` PARITY-02 (the named pin; the st-12 pattern): roster gains
`'shell/notices.ts'`; the three `notice.request.*` keys leave main.ts's list (with one comment line saying where
they are); a per-file pin: notices.ts resolves exactly `literal tf notice.request.{challenge,trade,trades}` and
nothing through a11yCopy; the union function gains `...notices.calls` and its written-out list is unchanged.

No main.*.test.ts and no test-util file is edited.

Red: notices.test.ts fails (module missing) and PARITY-02 fails (notices.ts missing from the census) before
notices.ts exists. Bite-proofs after green, never committed: (a) notices.ts mutants (each owner function
emptied, wrong set, swapped order where observable, `releaseAnswered` eager, `noticeInput` dismissed
always-new/always-same, livePending unfiltered, requestLine key swap) -> each killed by notices.test.ts;
(b) the reach sweep re-run on the new call sites -> the same 9 KILLED / 8 SURVIVED as at base, same counts;
(c) main.ts wired to a no-op owner (e.g. `forgetRequests` not called) -> same as (b).

## Docs (in touches)

- docs/refactors/client-platform.md: delete §4 table row 4 and numbered item 4 (rows 5–22 keep numbers);
  §2.1 "41 of them have an owner" sentence: `shell/notices.ts` holds `openedTradeSessions` (out of the trade
  editor's parenthetical, as st-25 did for the sign-in constants); §2.3 row 7's Section 4 cell -> "none: the
  module exists".
- docs/refactors/client-shell.md: Shared collections rows for the four sets -> "nothing: … are its writers"
  (the navHeldCodes form), naming the owner functions; delete the two notices.ts rows from "Owner functions the
  extractions add"; `evolutionNoticeBanner` row's readers gain `notices` (noticeInput reads it now).
- ARCHITECTURE.md §Client: one passage on `shell/notices.ts` after screenContext's: what it owns, read-only
  sets, the owner functions main.ts calls, registers nothing.
- No DECISIONS.md edit (not in touches; the owner-module entry already prescribes owner functions).

## Ledger

ST27.1: typecheck + biome + merge-base non-empty + `git diff --exit-code <mb> -- 'client/src/main.*.test.ts'
client/test-util` + no untracked there + `npm --prefix client run test -- src/main.` -> 36 files / 989 tests.
ST27.2: full client vitest JSON: success, every file and test passed, none pending/todo, notices.test.ts
present once with all assertions passed (>0), fresh report.

## Might not meet / left for later

- The 8 sites no client vitest test reaches (closed-session deletes, announced/answered clears on join and
  reconnect): follow-up note (gameplay/LOW), not characterized here (not a protected category; adding a
  test to a main.* file would edit it). notices.test.ts proves the owner functions; type checker + the
  diff prove the wiring.
- `just ci` account deployment.test.ts flake (st-20..26 notes): if it recurs, per-recipe evidence + the
  account suite alone, reported not-green honestly.
- e2e not run locally (no boot wiring or DEV hook moves; remote CI runs it).

## Plan review (reviewer, red-team) — deltas adopted

- Exports: only `announcedRequests` and `answeredRequests` are exported (as `ReadonlySet<string>` views over
  private `announced` / `answered`), because the incoming-request listener reads `.has` on both.
  `openedTradeSessions` and `dismissedRequests` are module-private `const` Sets (no outside reader after the
  move), so the compiler, not a convention, keeps writers inside the module. noticeInput / livePending /
  requestLine bodies stay byte-identical (they read the four names).
- Type-level pin (red-team 1): notices.test.ts pins with `expectTypeOf` that the two exported sets are exactly
  `ReadonlySet<string>` and that the module's export names are exactly the contract's list; `tsc` covers test
  files (client tsconfig includes src), so ST27.1's typecheck enforces it.
- Tests: identity (`toBe`) checks on noticeInput's sets dropped (they only kill equivalent mutants); content
  checks kept, incl. "the union leaves dismissed unchanged" (observed through noticeInput after the answer is
  released). errorPending / evolutionPending toggled one at a time. `setLocale` from the same fresh registry.
  "Idempotent" release check dropped. View stand-ins `as unknown as ErrorOverlayView` etc.
- Comments: drop only `(ctl-13)` (matches the scanner's slice regex); keep `C5:` verbatim (pairs with
  main.ts's dispatch comment and the main.dispatch C5 test title).
- PARITY-02: the union's comment and BOTH union assertion messages (i18n and a11y) name shell/notices.ts; one
  union function (`unionOfLiteralKeys`) gains `...notices.calls`.
- Sweep expectations after the change (corrected): (b1) main.ts call sites, 9 sites (markAnswered ×2,
  dismissRequest, markAnnounced, forgetClosedSession, forgetRequests ×2, markSessionOpened,
  forgetOpenedSessions): expect forgetClosedSession SURVIVED and the other 8 KILLED (forgetRequests on
  onReady / onReconnect at least the base dismissed-clear counts). (b2) owner-internal: each mutation
  statement inside notices.ts removed in turn (13): main.* misses the same 8 behaviours as at base and
  notices.test.ts kills all 13. Bite-proof (c) dropped (subset of b).
- Wiring proof for what no test reaches (reviewer 2, red-team 2): a normalized diff in the PR body — main.ts
  with each owner call rewritten back into its set operations, the moved declarations restored and the
  notices import dropped, byte-identical to af826856 — plus a census that no `.add(`/`.delete(`/`.clear(` of
  the four set names remains in main.ts. Two more unreached wiring shapes join the follow-up note: the
  `markAnswered` lines' position after the battle refusal, and the visibility guard on `markSessionOpened`
  (10 shapes in all).
- Out-of-touches comments that name main.ts for this behaviour: `ui/screens/worldScreen.ts:89-90` ("main.ts
  also keeps the answered key out of `pending`") and the catalog `@desc` pointers (`main.ts (#notice-banner)`)
  stay true (main.ts marks the answer and hands the screen `livePending()`; main.ts paints the banner); answered
  in the PR body plus a spec note, no edit. `main.notices.test.ts:1553`'s comment names
  `openedTradeSessions.clear()`, now inside `forgetOpenedSessions`: PR body (file stays byte-identical).
- Docs: client-platform.md §2.3 lead "Each of the twelve is carried into section 4" -> "carried into section 4
  or built".
- plan-delta rows: `clearNoticeSets` -> `forgetRequests`; `forgetClosedSession` added; two sets unexported.
