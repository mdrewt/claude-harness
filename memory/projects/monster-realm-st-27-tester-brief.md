# st-27 tester brief — `client/src/shell/notices.ts` (refactor, red seam)

You are the tester for refactor slice st-27 of the Monster Realm client. You have no shell: you cannot
compile or run. Write tests only; never write production code; never edit `client/src/main.ts` or any
`client/src/main.*.test.ts` or `client/test-util/*` file.

Worktree (write here, nowhere else):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-27/`

## What the slice does

Eight names leave `client/src/main.ts` for a new module `client/src/shell/notices.ts`:
`dismissedRequests`, `announcedRequests`, `answeredRequests`, `openedTradeSessions` (four Sets),
`noticeInput`, `livePending`, `requestLine`, `releaseAnswered`. Every mutation of the four sets becomes
an owner function the module exports; main.ts's callers call those. Behaviour, mutation order and
strings are unchanged. Read the current code in main.ts (base) to see exactly what moves:
640-662 (openedTradeSessions, resetTradeSessionState), 1370-1390 (openTradeEditor), 1517-1557 (the
request sets, noticeInput, livePending, requestLine), 1559-1585 (worldPort), 1930-1955 (releaseAnswered,
dispatch's optimistic adds), 4044-4085 (trade-session listener: the closed loop), 4105-4135
(incoming-request listener), 5084-5094 (onReady), 5170-5180 (onReconnect).

Rules you work under (`/home/mdrewt/.claude/harness/standards/testing-tdd.md` §Behavior-preserving
changes): the new test reaches the moved behaviour through its destination module and fails until the
move lands; no module mock (`vi.mock` / `vi.doMock`) anywhere in the new file; test edits to existing
files only where named below; never cut test bodies from one file into another.

## Contracts

Module `client/src/shell/notices.ts` (does not exist yet; your test imports it). Its imports:
`../ui/noticeModel` (`pendingRequests`, types `NoticeInput`, `RequestNotice`), `../ui/i18n/resolver`
(`tf`), `./session` (`identity`, `store`), `./views` (`errorOverlayView`, `evolutionNoticeBanner`).
Module scope builds four empty Sets and nothing else.

```ts
// module-private (NOT exported): const openedTradeSessions = new Set<bigint>(); const dismissedRequests = new Set<string>();
export const announcedRequests: ReadonlySet<string>;     // request keys already announced (a read-only view of a private Set)
export const answeredRequests: ReadonlySet<string>;      // request keys this client answered (a read-only view of a private Set)

export function markAnswered(key: string): void;                 // adds key to the answered set
export const releaseAnswered: (key: string) => () => void;       // returns a thunk; calling it deletes key from the answered set
export function dismissRequest(key: string): void;               // adds key to the private dismissed set
export function markAnnounced(key: string): void;                // adds key to the announced set
export function forgetRequests(): void;                          // clears dismissed, announced, answered (in that order); NOT openedTradeSessions
export function markSessionOpened(sessionId: bigint): void;      // adds sessionId to the private opened set
export function forgetOpenedSessions(): void;                    // clears the private opened set; nothing else
export function forgetClosedSession(sessionId: bigint): void;    // key = `session-${sessionId}`: openedTradeSessions.delete(sessionId), then delete key from dismissed, announced, answered

export function noticeInput(): NoticeInput;
// returns { sessions: store.allTradeSessions(), opened: openedTradeSessions, challenges: store.allChallenges(),
//   players: store.allPlayers(), identity, errorPending: errorOverlayView?.visible ?? false,
//   evolutionPending: evolutionNoticeBanner?.visible ?? false,
//   dismissed: answeredRequests.size === 0 ? dismissedRequests : new Set([...dismissedRequests, ...answeredRequests]) }
export function livePending(): readonly RequestNotice[];
// pendingRequests(noticeInput()).filter((n) => !answeredRequests.has(n.key))
export const requestLine: (n: RequestNotice) => string;
// n.request !== 'trade' ? tf('notice.request.challenge', { name: n.fromName })
//   : n.count !== undefined ? tf('notice.request.trades', { count: n.count })
//   : tf('notice.request.trade', { name: n.fromName })
```

The module's export names are exactly: `announcedRequests`, `answeredRequests`, `markAnswered`,
`releaseAnswered`, `dismissRequest`, `markAnnounced`, `forgetRequests`, `markSessionOpened`,
`forgetOpenedSessions`, `forgetClosedSession`, `noticeInput`, `livePending`, `requestLine`.
The private `openedTradeSessions` and `dismissedRequests` are observable only through `noticeInput()`
(`opened`; `dismissed` — which equals the dismissed keys exactly while nothing is answered) and through
`livePending()` / `pendingRequests`.

Shapes (read the types in the files named):
- `NoticeInput`, `RequestNotice`, `pendingRequests`, `buildNotices`: `client/src/ui/noticeModel.ts`.
  A trade request is a session in `ownSessions(sessions, identity)` with `incomingUntouched(session,
  identity)` (`client/src/ui/tradeSessionModel.ts`: identity is the partner, not the opener, partner side
  unconfirmed and empty) whose id is not in `opened`; key `session-<id>`. A challenge request is the oldest
  `Pending` challenge whose `target` is identity (`client/src/ui/pvpModel.ts` `incomingChallenge`); key
  `challenge-<id>`. `fromName` is `taggedName(players, <identity>)` (`client/src/ui/playerTag.ts`).
- `StoreTradeSession`, `StoreTradeSessionOffer`, `StoreBattleChallenge`, `StorePlayer`: `client/src/net/store.ts`.
- The store from `./session` is the real `AuthoritativeStore`: rows via
  `store.reconcileTradeSessionsFromView(rows)`, `store.upsertChallenge(row)`, `store.upsertPlayer(row)`.
  Identity via `adoptIdentity(hex)` from `./session` (identity starts `''`).
- View handles via `mountViews({ errorOverlayView: {...}, evolutionNoticeBanner: {...} })` from `./views`
  (`client/src/shell/views.ts`), cast from plain objects carrying `visible` (they are only read for `visible`).
- `setLocale('en')` / the resolver: `client/src/ui/i18n/resolver.ts`. English catalog
  (`client/src/ui/i18n/catalog.en.ts`): `notice.request.trade` = `${name} wants to trade`,
  `notice.request.challenge` = `${name} challenges you to a battle`, `notice.request.trades` =
  `${count} trade requests`.

## File 1 (new): `client/src/shell/notices.test.ts`

Header: `// @vitest-environment happy-dom` (session.ts's import chain builds a LiveRegion at import), then a
comment saying what the suite checks (current behaviour; no slice ids, no history words — a comment
scanner flags `st-27`-style ids and "no longer"/"used to"; test NAMES are not scanned but must lead with the
behaviour).

Harness: a `fresh()` helper doing `vi.resetModules()` then `await import('./notices')`, and in the same
registry `await import('./session')` and `await import('./views')` (import all three after the reset, so
they share instances). No `vi.mock`, no `vi.doMock`, no spies on the module under test. Pattern to follow:
`client/src/shell/commandPort.test.ts` (fresh import per test) and `client/src/shell/config.test.ts`
(imports the real wasm pkg with no shell document).

Behaviours to cover (each test leads its name with the behaviour):
0. Type-level contract (checked by `tsc`, which covers test files): with `type M = typeof import('./notices')`,
   `expectTypeOf<M['announcedRequests']>().toEqualTypeOf<ReadonlySet<string>>()`, the same for
   `answeredRequests`, and `expectTypeOf<keyof M>().toEqualTypeOf<'announcedRequests' | 'answeredRequests' |
   … the 13 names above>()` (this pins that the opened and dismissed sets are not exported and that no
   mutable Set is). Put these in one `it` (expectTypeOf is a no-op at run time; say so in a comment).
1. A fresh module: nothing announced, nothing answered, nothing dismissed, nothing opened (observe the private
   two through `noticeInput().dismissed` / `.opened` sizes).
2. Each mark function adds exactly its key to exactly its set and leaves the other three as they were:
   `markAnswered`, `dismissRequest`, `markAnnounced`, `markSessionOpened`. Seed all four sets first (through the
   owner functions, with distinct keys per set) so "as they were" has something to lose. Observe opened through
   `noticeInput().opened`, dismissed through `noticeInput().dismissed` while nothing is answered (or through
   the union's members minus the answered keys).
3. `releaseAnswered(key)` returns a function; nothing changes until it is called; calling it removes only `key`
   from `answeredRequests` (another answered key stays; the other three sets are as they were).
4. `forgetRequests()` empties dismissed, announced and answered and leaves opened as it was (seeded non-empty).
   `forgetOpenedSessions()` empties opened and leaves the three request sets as they were (seeded non-empty).
5. `forgetClosedSession(7n)` removes `7n` from opened and `session-7` from dismissed, announced and answered,
   and keeps `8n`, `session-8` and `challenge-7` in every set they were in. Note: while `session-8` or
   `challenge-7` is answered, `noticeInput().dismissed` is the union — assert the dismissed set's members via a
   state where you can tell them apart (e.g. release the answered keys after the call, then read
   `noticeInput().dismissed`), so a mutant that deletes from the wrong set shows.
6. `noticeInput()`:
   - `sessions`, `challenges`, `players` are the store's current rows (deep-equal to `store.allTradeSessions()`
     etc. after you add rows; and empty arrays before), `identity` is the adopted identity (`''` before any
     adopt);
   - `errorPending` / `evolutionPending` are both `false` with no view mounted; then toggle ONE AT A TIME
     (error visible with evolution hidden, then evolution visible with error hidden, then both, then neither),
     mutating `visible` on the mounted stand-ins between calls, so a swap of the two reads fails;
   - while nothing is answered, `dismissed` holds exactly the dismissed keys;
   - once a key is answered, `dismissed` holds exactly dismissed ∪ answered (assert the exact sorted member
     list), and after `releaseAnswered(<that key>)()` `noticeInput().dismissed` holds exactly the dismissed keys
     again (the union did not write into the dismissed set);
   - `opened` holds exactly the sessions marked opened.
   Do NOT assert object identity (`toBe`) of these sets: identity is not behaviour.
7. `livePending()`: with identity adopted and the store holding one incoming untouched trade session from a
   known player and one Pending challenge targeting identity (plus decoys: a session the identity opened, a
   challenge targeting someone else), it returns exactly those two requests (keys `session-<id>`,
   `challenge-<id>`, in `pendingRequests`' order — give them different `createdAtMs` so the order is fixed);
   after `markAnswered('session-<id>')` only the challenge remains; after `dismissRequest('challenge-<id>')` the
   challenge is STILL returned (dismissal does not take a request out of `livePending`); after
   `markSessionOpened(<id>)` with the session's answer released, the session is not returned.
8. `requestLine` under `setLocale('en')` (import the resolver in the SAME fresh registry as `./notices`): a
   challenge notice reads `<fromName> challenges you to a battle`; a trade notice with `count: 3` reads
   `3 trade requests`; a trade notice without `count` reads `<fromName> wants to trade`. Write the expected
   strings as literals (not computed through `tf`). Build the notices as plain `RequestNotice` objects.

View stand-ins: `{ visible: false } as unknown as ErrorOverlayView` (and `EvolutionNoticeBanner`) — a stand-in
object handed to `mountViews`, not a module mock. No slice ids (like `st-27`, `ctl-13`) in any comment you
write in either file (a comment scanner flags them); no `ST27` tag in test names (the ledger selects by file).

Mind the shared host: each test creates its own fresh registry; no timers; nothing global left set
(unmount nothing is needed since the registry resets, but restore any locale or global you touch).

## File 2 (edit — the named pin): `client/src/ui/i18n/catalogParity.test.ts`

Only the test `m24s7/21r-b PARITY-02: I18N-27 — import-binding resolution + the resolver roster + the
main.ts and shell/feedback.ts keys per binding` (~lines 805-1065). `requestLine` (three literal `tf` keys)
leaves main.ts for shell/notices.ts. Follow exactly how slice st-12 moved `chrome.status.disconnected` to
shell/session.ts (see the session-related parts of this same test: the roster comment line, the
`census.find` + throw, the "is not in this list" comment, the per-file pin, the union):
- roster: add `'shell/notices.ts'` in sorted position (after `'main.ts'`, before `'shell/session.ts'`),
  with a one-line comment saying what it resolves (the request line);
- `const notices = census.find((f) => f.file === 'shell/notices.ts')` with the same throw-if-missing guard;
- main.ts's literal-key list: remove `'notice.request.challenge'`, `'notice.request.trade'`,
  `'notice.request.trades'` (with their trailing comments), and add one comment line above the list in
  the style of the `chrome.status.disconnected` line saying those three are shell/notices.ts's, pinned
  on that file below;
- a per-file pin: shell/notices.ts resolves exactly the three keys through the i18n resolver's `tf`, as
  literals (same sorted `kind orig literal` set form as the shell/session.ts pin:
  `'literal tf notice.request.challenge'`, `'literal tf notice.request.trade'`,
  `'literal tf notice.request.trades'`), and makes no a11y-bound call;
- the union (`unionOfLiteralKeys`, one function used for both bindings):
  `[...main.calls, ...feedback.calls, ...session.calls, ...notices.calls]`; its written-out expected i18n list
  and the a11y list stay byte-identical; update the union's comment ("the three files" -> four, naming
  shell/notices.ts) and BOTH union assertion messages (the i18n one and the a11y one) to name
  shell/notices.ts as well.
Change nothing else in this file. Do not renumber or rename the test.

## Report back

1. The files written, with test counts per file.
2. For each notices.test.ts test: the wrong implementation of notices.ts it kills (one line each).
3. Findings, separately: any **defect** you notice in the planned contract, any **question** about it.
