# lpw-24 tester brief — gating tests for the world ticket flow and the per-tab token

You write FAILING tests from the EARS criteria below. You do not implement the feature and you do
not edit non-test files. Worktree (edit files there only, never the main checkout):
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-24`
You have no shell: the orchestrator runs everything and proves each test red on the skeleton.
The plan, for background: `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-lpw-24-plan.md`.

## Spec (source of truth)

- lpw-24.1 WHEN the client opens a `local` or `private` world that does not know its identity and
  the service answers, THE CLIENT SHALL call `check_account` with the ticket before `join_game`.
- lpw-24.2 WHEN the world knows its identity, THE CLIENT SHALL call `join_game` with no request to
  the account service and show the module's answer.
- lpw-24.3 WHEN the service cannot be reached for a world that does not know the identity, THE
  CLIENT SHALL say that a first visit needs the account service and offer to try again.
- lpw-24.4 WHEN the check answers not entitled, THE CLIENT SHALL show acs-7.2's not-owned message.
- lpw-24.5 WHEN `my_world_move` holds the caller's row, THE CLIENT SHALL say the character is
  playing on another client since that time and offer to sign in again, which runs lpw-24.1.
- lpw-24.6 WHILE the client runs in a browser toward a `local` or `private` target, THE CLIENT
  SHALL write neither the reconnect token nor a ticket to storage that outlives the tab, and SHALL
  remove a token an earlier build left there for that target.
- lpw-24.7 WHEN the desktop shell relaunches into a world it knows, THE CLIENT SHALL resume the
  identity with no ticket request.
- lpw-24.8 WHEN the client boots toward any target and opens no `local` or `private` world, THE
  CLIENT SHALL make zero requests to the account service for a world.

## Doctrine

- Behaviour tests only: call the exported functions or drive the real `connect()` / the booted
  `main.ts` through the existing harnesses. No test reads a source file's text, pins prose of a
  doc or comment, or tests another test. (Existing source-scan tests stay as they are; do not add
  to them.)
- Every NEW gating test title ENDS with its criterion tag in brackets, e.g. `… [lpw-24.3]`. One
  tag per title, the criterion the test mainly proves. A criterion id appears nowhere else: not in
  a comment, not in a describe title.
- Comments state what the code under test does now. No history words ("no longer", "used to",
  "the old", "was", "previously", "now" as a contrast), no slice ids in comments.
- `scripts/check-secrets.mjs` scans test files: never write `password|secret|api_key` followed by
  `:` or `=` and a quoted literal of 8+ characters. Name fixtures `ticket`, `idToken`, `tok`.
- An existing test that the contracts below make false is yours to change: rewrite it to the new
  behaviour (do not delete coverage, do not `.skip`). Say which ones you changed in your report.
- Spec'd values are written as literals in at least one test each: the ticket shape (43 base64url
  characters), the two module texts (`the account service gave no answer`, `this server checks no
  account`), `ownership required`, the 160-character bound, the 128-character fingerprint bound,
  the key prefix `mr.authToken.v1`.
- Keep it tight: prefer one precise test per behaviour over many near-duplicates. Each test must
  be able to fail: write the assertion a wrong implementation would break (a swapped order, a
  missing guard, a token written to the other storage area).
- TypeScript strict: the test files are typechecked by `tsc`. Use the exported types.
- Report at the end, briefly: files written/changed, the test titles per criterion tag, existing
  tests you changed and why, and (apart) any DEFECT or QUESTION about the contracts.

## Contracts (decided; the implementation will match these exactly)

Inert skeletons with these exact signatures are already in the worktree, so your imports compile.

### `client/src/net/shellDocument.ts`, `client/src/net/connectionConfig.ts`

```ts
export interface ShellDocument {
  readonly connection: { readonly uri: string; readonly db: string; readonly kind?: TargetKind;
                         readonly fingerprint?: string };
  readonly host?: 'desktop';
}
export interface ResolvedConnection {
  readonly uri: string; readonly db: string; readonly kind: TargetKind;
  readonly fingerprint: string | undefined;   // the document's connection.fingerprint
  readonly desktop: boolean;                  // the document's host === 'desktop'
}
```
`resolveConnectionConfig(doc, isDev)`:
- Top-level keys allowed: `connection`, `host`. `connection` keys allowed: `uri`, `db`, `kind`,
  `fingerprint`. Any other own key (symbol and non-enumerable included) is refused as today.
- `host`: an own property read once. Absent -> `desktop: false`. Exactly the string `'desktop'` ->
  `desktop: true`, with every kind. Anything else (another string, `'Desktop'`, `true`, `null`,
  `undefined` as an own property) throws `shell document: host must be "desktop"`.
- `connection.fingerprint`: an own property read once. Absent -> `undefined`. Must be a string
  (`shell document: connection.fingerprint must be a string`) matching `^[A-Za-z0-9_-]{1,128}$`,
  NOT trimmed (`shell document: connection.fingerprint must be 1 to 128 characters of A-Z, a-z,
  0-9, "-" or "_"`). Accepted with every kind.
- No message carries a value from the document.
- An absent document in a dev build resolves `{ uri: 'ws://127.0.0.1:3000', db: 'monster-realm',
  kind: 'test', fingerprint: undefined, desktop: false }`.
- `renderShellConfigScript` is unchanged (it serialises whatever document it is given).
`client/src/shell/config.ts` exports `WORLD_FINGERPRINT` and `DESKTOP_SHELL` beside `URI`, `DB`,
`TARGET_KIND`, from the same one resolution.

### `client/src/net/authToken.ts`

```ts
export function tokenPersistenceFor(kind: TargetKind, desktop: boolean): TokenPersistence;
export function forgetDeviceToken(host: TokenStorageHost | undefined, uri: string, db: string): void;
```
- `tokenPersistenceFor`: `'device'` exactly when `desktop === true` and `kind` is `'local'` or
  `'private'`; every other input, a run-time kind outside the type included, is `'tab'`.
- `forgetDeviceToken`: calls `removeItem` on `host.localStorage` for this target's reconnect-token
  key, `mr.authToken.v1|<encodeURIComponent(uri)>|<encodeURIComponent(db)>`, and nothing else: no
  other key (another target's token key, the `mr.authKind.v1|…` marker), never `sessionStorage`.
  Total: an absent host, an absent or throwing `localStorage` accessor, a missing or throwing
  `removeItem` all return quietly.
- `createAuthTokenGate`, the withhold rule and the kind marker are unchanged.

### `client/src/net/worldTicket.ts` (new)

Types exactly as in the skeleton file (read it): `TicketOutcome`, `TicketSource`, `WorldTarget`,
`TicketHost`, `IdTokenTicketSourceOptions`, `FirstContactOutcome`, `FirstContactDeps`, `WorldEntry`,
`WorldGateEvent`, `WorldGateState`, `WORLD_GATE_INITIAL`.

`worldNameFor({ kind, uri, db, fingerprint })` — the name of the server as a page in a browser
authenticated it; `undefined` = nothing authenticated it, and the client asks for no ticket:
- `local`: `spki:<fingerprint>/<db>` when a fingerprint is given AND the uri's host is loopback
  (`localhost`, any `127.x.y.z`, `[::1]`), `ws:` or `wss:`. Otherwise `undefined` (no fingerprint;
  a host that is not loopback).
- `private`: only over `wss:`. An address literal -> `ip:<address>:<port>/<db>`: IPv4 dotted as the
  URL parser spells it (`wss://0x7f.1/` is `ip:127.0.0.1:443/<db>`), IPv6 in brackets, lower case,
  compressed (`ip:[2001:db8::1]:8443/<db>`). Any other host -> `dns:<host>:<port>/<db>`: host as the
  URL parser spells it (lower case; a non-ASCII host as its `xn--` form), one trailing dot removed
  (`wss://Play.Example.TEST./` is `dns:play.example.test:443/<db>`; `wss://1.2.3.4./` is
  `ip:1.2.3.4:443/<db>`). The port is always written: the uri's, or `443`. A fingerprint changes
  nothing for `private` (a browser enforces no pin). Over `ws:` -> `undefined`, with or without a
  fingerprint.
- `official`, `test` -> `undefined`.
- A uri the URL parser refuses -> `undefined` (never a throw).

`createIdTokenTicketSource(host, { issuer, oidc })` — `host.fetch(url, init)` and
`host.location.assign(url)` are the only things it reaches; `oidc` is the injected OIDC client
(`renewOrExchange(): Promise<RenewalOutcome>` from `./credentialDecision`:
`{kind:'ok',token}` | `{kind:'no-session'}` | `{kind:'transient-error'}` | `{kind:'exchange-failed',reason}`;
`beginSignIn(): Promise<{kind:'ready',authorizationUrl} | {kind:'transient-error'}>`).
- `ticket(world)`:
  1. With no ID token held, `await oidc.renewOrExchange()`: `ok` -> hold `token` in memory;
     `transient-error` -> `{kind:'unreachable'}`; `no-session` or `exchange-failed` ->
     `{kind:'sign-in-needed'}`. Nothing is fetched in the last two cases.
  2. `POST` to `<issuer with one trailing slash removed>/ticket` with headers
     `authorization: Bearer <token>` and `content-type: application/json`, body
     `JSON.stringify({ world })`.
  3. `2xx` whose JSON body is an object with `ticket` a string of exactly 43 characters of
     `[A-Za-z0-9_-]` -> `{kind:'ticket', ticket}`.
  4. Status `401`: the held token is dropped and steps 1-3 run once more (so at most two posts and
     two `renewOrExchange` calls per `ticket()` call); a second `401` -> `{kind:'sign-in-needed'}`.
  5. Any other status, a body of any other shape, a `fetch`/`json()` that throws or rejects, a host
     with no `fetch` -> `{kind:'unreachable'}`.
  A later `ticket()` call reuses the held token: `renewOrExchange` is not called again while a
  token is held. The token is held in a closure only: the source writes nothing to any storage.
  Total: never rejects. The outcome object carries nothing but `kind` (and `ticket`).
- `signIn()`: `await oidc.beginSignIn()`; `ready` -> `host.location.assign(authorizationUrl)` and
  resolves `true`; anything else, a missing `location.assign`, or a throw -> `false`. While one
  `signIn()` is pending a second call resolves `false` without calling `beginSignIn` again.

`firstContact({ tickets, world, check, live })` — total:
- `await tickets.ticket(world)`. Not a ticket -> that outcome (`sign-in-needed` / `unreachable`);
  `check` is not called.
- A ticket: if `live()` is false -> `{kind:'superseded'}`, `check` not called. Else
  `await check(ticket)` exactly once, with exactly that ticket. Then if `live()` is false ->
  `{kind:'superseded'}` whatever the answer.
- Answer `{ ok: true }` -> `entitled`; `{ ok: false }` -> `not-entitled`.
- Answer `{ err: 'the account service gave no answer' }` -> `unreachable`.
- Answer `{ err: 'this server checks no account' }` -> `no-check`.
- Any other `{ err: <string> }` -> `{kind:'refused', reason}` where `reason` is the text when it
  is 1 to 160 characters, each in U+0020..U+007E; otherwise `''`.
- `check` rejecting, or resolving any other shape (`undefined`, `{}`, `{ ok: 'yes' }`,
  `{ err: 7 }`) -> `{kind:'refused', reason: ''}`.

`worldEntryFor({ known, movedAtMs })`: `movedAtMs !== undefined` -> `{kind:'moved', movedAtMs}`
(whatever `known` is); else `known` -> `{kind:'join'}`; else `{kind:'first-contact'}`.

`worldGateStep(state, event)` — pure, total:
- `entitled` -> `{phase:'hidden'}` from every phase.
- `joined` -> `{phase:'hidden'}` from every phase except `moved`, which it leaves unchanged.
- `sign-in-needed` -> `{phase:'sign-in'}`; `unreachable` -> `{phase:'unreachable'}`;
  `not-entitled` -> `{phase:'not-owned'}`; `refused` -> `{phase:'refused', reason}`;
  `moved` -> `{phase:'moved', movedAtMs}`. The last of these events wins.

### `client/src/net/connection.ts`

```ts
interface ConnectionOptions {
  readonly desktop?: boolean;                                     // absent/false: a browser
  readonly world?: { readonly name: string; readonly tickets: TicketSource };
  readonly onWorldGate?: (event: WorldGateEvent) => void;         // never receives 'joined'
}
interface Connection { checkIn(): void }
```
"World kind" below = `targetKind` `'local'` or `'private'`. For `official` and `test` nothing in
this section applies: `world` is ignored, neither view is subscribed, the source is never asked.

- Token storage: the gate is built with `tokenPersistenceFor(targetKind, desktop === true)`. For a
  world kind with `'tab'` persistence, `connect()` calls `forgetDeviceToken(globalThis, uri, db)`
  once, before its first build: a token an earlier build left in `localStorage` under this
  target's key is gone, is never handed to `withToken`, and the build's own token lands in
  `sessionStorage` only. With `desktop: true` the `localStorage` token is supplied and kept
  (lpw-2's behaviour, for the shell). `official`/`test`: `localStorage` is neither read, written
  nor cleared.
- Subscription: a world kind's base batch (the one `.subscribe([...])` list) holds
  `'SELECT * FROM my_world_account'` and `'SELECT * FROM my_world_move'` exactly once each, 32
  queries in all; `official`/`test` hold neither, 30 in all.
- Join gate (each applied snapshot of the base batch), world kinds only. The connection reads its
  own SDK cache: `conn.db.myWorldAccount.iter()` rows `{ identity, … }` and
  `conn.db.myWorldMove.iter()` rows `{ identity, movedAtMs: bigint }`; a row counts only when
  `row.identity.toHexString()` equals this connection's identity.
  - A move row -> `onWorldGate({ kind: 'moved', movedAtMs: Number(row.movedAtMs) })`; no
    `joinGame`; the source is not asked.
  - No move row, an account row -> today's join (`joinGame({ name })`); the source is not asked,
    `checkAccount` is not called, `onWorldGate` is not called.
  - Neither row, `world` set -> first contact: `world.tickets.ticket(world.name)`, then
    `conn.procedures.checkAccount({ ticket })` on the RAW connection (the dev logger's `onSend`
    sink never receives the ticket), then per outcome: `entitled` -> `onWorldGate({kind:'entitled'})`
    and then `joinGame` (the procedure settles before `joinGame` is called); `no-check` ->
    `joinGame`, no event; `superseded` -> nothing at all; `sign-in-needed`, `unreachable`,
    `not-entitled`, `refused` -> `onWorldGate(outcome)` and no `joinGame`.
    Only the FIRST such snapshot of a `connect()` call runs first contact by itself. Every later
    snapshot that finds neither row reports `onWorldGate({kind:'sign-in-needed'})` and asks the
    source nothing, until `checkIn()`.
  - Neither row, no `world` -> today's join.
  - `onReady` / `onReconnect`, the world scope and hydration behave as today in every arm.
- `joinGame` rejecting with exactly `ownership required`, world kinds: no account row in the cache
  -> `onWorldGate({kind:'unreachable'})`; an account row and `world` set ->
  `onWorldGate({kind:'not-entitled'})`. In both, `onOwnershipRefused` is not called and the next
  applied snapshot still runs the gate above (nothing is latched). An account row and no `world`
  -> `onOwnershipRefused` as today. `official`/`test`: as today.
- A `my_world_move` row inserted on the live connection (`conn.db.myWorldMove.onInsert`) for the
  own identity reports `moved` with its time. One move is reported once per build: the snapshot's
  own insert callback for a row the gate already reported does not report it again.
- `checkIn()`: runs first contact on the live connection as above, except that `sign-in-needed`
  also calls `world.tickets.signIn()` once (after reporting the event). The automatic path never
  calls `signIn()`. It does nothing when no connection is live or the link is frozen, when `world`
  is absent, when the kind is not a world kind, or while a first contact is in flight on this
  build (a second `checkIn()` asks the source nothing). A first contact whose connection dropped
  or was superseded reports nothing and joins nothing, and `checkIn()` works again on the rebuilt
  connection.

### `client/src/shell/session.ts`

```ts
export function buildWorldGateView(state: WorldGateState, formatTime: (ms: number) => string): SignInGateView | undefined;
export function worldStatusLine(state: WorldGateState, formatTime: (ms: number) => string): string | undefined;
```
`SignInGateView` is `ui/claimModel.ts`'s (title, `line: {kind:'info'|'error', text}`, `rows` of
`{key:'signIn'|'store', label, description}`, `stays`). Strings resolve through the i18n resolver
(`t`, `tf` from `ui/i18n/resolver`); compare against the resolver's output for the key, never a
hard-coded English sentence (the catalog test pins the English).

| phase | title | line | rows |
|---|---|---|---|
| `hidden` | — (`undefined`) | | |
| `sign-in` | `claim.gate.signIn.title` | info `world.gate.signIn.body` | `signIn`: `world.gate.signIn.row` / `claim.gate.signIn.desc` |
| `unreachable` | `world.gate.check.title` | error `world.gate.unreachable.body` | `signIn`: `world.gate.retry.row` / `world.gate.retry.desc` |
| `refused` | `world.gate.check.title` | error `world.gate.failed.body` when `reason === ''`, else `tf('world.gate.refused.body', { reason })` | `signIn`: `world.gate.retry.row` / `world.gate.retry.desc` |
| `not-owned` | `claim.gate.notOwned.title` | error `claim.gate.notOwned.body` | `signIn`: `world.gate.again.row` / `world.gate.again.desc`; then `store`: `claim.gate.store.title` / `claim.gate.store.desc` |
| `moved` | `world.gate.moved.title` | info `tf('world.gate.moved.body', { time: formatTime(movedAtMs) })` | `signIn`: `world.gate.again.row` / `world.gate.again.desc` |

`stays` is `claim.gate.stays` in every phase. `worldStatusLine`: `moved` -> the moved body text
(same `tf` call); `unreachable` -> `world.gate.unreachable.body`; every other phase -> `undefined`.

### Catalog (`ui/i18n/messageIds.ts`, `catalog.en.ts`, `catalog.fr.ts`): 12 new keys

Plain (10), en / fr:
- `world.gate.check.title`: `Account check` / `Vérification du compte`
- `world.gate.signIn.body`: `This world checks that your account owns the game. Sign in to play.` / `Ce monde vérifie que votre compte possède le jeu. Connectez-vous pour jouer.`
- `world.gate.signIn.row`: `Sign in` / `Se connecter`
- `world.gate.unreachable.body`: `A first visit to this world needs the account service, and it cannot be reached.` / `Une première visite dans ce monde nécessite le service de comptes, qui est injoignable.`
- `world.gate.retry.row`: `Try again` / `Réessayer`
- `world.gate.retry.desc`: `Asks the account service again.` / `Interroge à nouveau le service de comptes.`
- `world.gate.again.row`: `Sign in again` / `Se reconnecter`
- `world.gate.again.desc`: `Checks your account again so you can play on this client.` / `Vérifie à nouveau votre compte pour jouer sur ce client.`
- `world.gate.moved.title`: `Playing on another client` / `En jeu sur un autre client`
- `world.gate.failed.body`: `The account check failed.` / `La vérification du compte a échoué.`

Parameterised (2), en / fr:
- `world.gate.moved.body` `{ time: string }`: `This character has been playing on another client since ${time}.` / `Ce personnage joue sur un autre client depuis ${time}.`
- `world.gate.refused.body` `{ reason: string }`: `The account check failed. The world answered: ${reason}` / `La vérification du compte a échoué. Le monde a répondu : ${reason}`

Resolved in `shell/session.ts` (a file `catalogParity.test.ts` pins): after this slice
`shell/session.ts` resolves, as literal keys, `chrome.status.disconnected` (through `tf`) plus the
keys of the table above: through `t`: `claim.gate.signIn.title`, `claim.gate.signIn.desc`,
`claim.gate.notOwned.title`, `claim.gate.notOwned.body`, `claim.gate.store.title`,
`claim.gate.store.desc`, `claim.gate.stays`, and the 10 plain `world.gate.*` keys; through `tf`:
`world.gate.moved.body`, `world.gate.refused.body`. `main.ts` adds no i18n key of its own.

### `client/src/main.ts` (the booted page)

- Reads `URI`, `DB`, `TARGET_KIND`, `WORLD_FINGERPRINT`, `DESKTOP_SHELL` from `shell/config`.
- Passes `connect()` `desktop: DESKTOP_SHELL` for every kind, and `signIn` exactly as today
  (`'off'` toward `local` and `private`).
- `world` is passed to `connect()` only when ALL hold: kind is `local` or `private`; the page is
  not the desktop shell; the build value `import.meta.env.VITE_MR_WORLD_TICKET_ISSUER` is a
  non-empty string; `worldNameFor({ kind, uri, db, fingerprint })` gives a name. Then
  `world.name` is that name and `world.tickets` is `createIdTokenTicketSource(globalThis,
  { issuer, oidc })` over `createOidcClient(globalThis, { issuer, clientId:
  VITE_MR_OIDC_CLIENT_ID ?? '', redirectUri: VITE_MR_OIDC_REDIRECT_URI ?? '', uri, db })`, whose
  `consumeReturnLeg()` is called once at boot. Otherwise `world` is `undefined` and no OIDC client
  is built for the world.
- Booting makes no request to the account service whatever the kind: with the build value set,
  a page URL carrying `code` and `state`, and a stored flow, a `local` page fetches nothing until
  the connection asks its source for a ticket; an `official` or `test` page never builds the
  world source.
- `onWorldGate(event)`: steps `worldGateStep`. With a source (`world` passed), the menu frame
  shows `buildWorldGateView(state, formatTime)` in its gate mode, exactly as the sign-in gate is
  shown (after the first applied snapshot; shown again at the tail of `onReconnect`); A on the
  `signIn` row calls `conn.checkIn()` (and starts no claim sign-in); the `store` row opens the
  store as today. With no source, a state whose `worldStatusLine` is defined is one status line
  (the `connect-failure` kind, as `notOwnedLine` is today) and no frame opens.
  `formatTime(ms)` is `new Intl.DateTimeFormat(<the page's negotiated locale>, { dateStyle:
  'medium', timeStyle: 'short' }).format(new Date(ms))`.
- The own player row arriving in the store steps `{kind:'joined'}`: the gate goes down, except in
  phase `moved`.
- The sign-in gate of `official`/`test` targets (`onAccountRequired`, `onOwnershipRefused`) is
  unchanged.

## Contract amendments after the review lenses (these override the text above)

1. `connection.ts`, later snapshots: once the page's automatic first contact has run, a snapshot
   that finds neither row reports the event a first contact LAST raised
   (`sign-in-needed`, `unreachable`, `not-entitled` or `refused` with its reason), and
   `{kind:'sign-in-needed'}` when none has raised one or the last contact was `entitled`. It still
   asks the source nothing.
2. `connection.ts`, `checkIn()` answered `sign-in-needed`: the event is reported, then
   `tickets.signIn()` is awaited. If it resolves `false` and the connection is still live,
   `onWorldGate({kind:'unreachable'})` follows. The contact counts as in flight until `signIn()`
   has settled: a second `checkIn()` before that asks the source nothing.
3. `connection.ts`, world kinds never withhold a later join: after `ownership required` with a
   known identity and no `world` (`onOwnershipRefused`), and after it with an unknown identity and
   no `world` (`unreachable`), the next applied snapshot (drop, rebuild) calls `joinGame` again.
   `official`/`test`: the refusal still withholds every later anonymous join, as today.
4. `worldTicket.ts`, `TicketHost` gains `setTimeout?: unknown`. With `host.setTimeout` a function,
   `ticket()` registers one timer of exactly 15000 ms per call and resolves
   `{kind:'unreachable'}` when it fires before the request (renewal included) has settled; an
   answer that settles first wins. With no `setTimeout` on the host, `ticket()` waits for the
   request. The `fetch` init is exactly `{ method, headers, body }`: no other key.
5. `worldTicket.ts`, `worldNameFor` for `local`: only a `ws:` or `wss:` uri names anything
   (`https://localhost/` with a fingerprint is `undefined`), and loopback means the host IS
   `localhost`, `[::1]` or a dotted IPv4 address starting `127.` (`wss://127.evil.example/` with a
   fingerprint is `undefined`).
