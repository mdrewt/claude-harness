# lpw-24 plan — the client gets a world its ticket; a browser keeps nothing past its session

Worktree: `projects/monster-realm/.claude/worktrees/lpw-24` (branch `slice/lpw-24`, base 7dc55f56).
Spec: `M-local-play.spec.md` §lpw-24. Design SSOT: game `docs/refactors/account-checks.md` §5.1, §5.4, §5.7.
Client only. No server, schema, bindings or game-core change.
Reviewed: reviewer + red-team on the plan (findings folded in below; see "Plan review").

## What exists (measured)

- Module (lpw-23/42/43, merged): procedure `check_account(ticket) -> Result<bool, String>`; views
  `my_world_account` (own `world_account` row) and `my_world_move` (own `world_move {identity, moved_at_ms}`);
  `join_game` answers `ownership required` to a caller that is not entitled and
  `this character is playing on another client; sign in again to play here` to one holding a `world_move` row.
  Bindings: `conn.procedures.checkAccount({ ticket })` resolves `{ ok: boolean } | { err: string }`;
  `conn.db.myWorldAccount`, `conn.db.myWorldMove`.
- Account service (acs-14): `POST <issuer>/ticket`, `Authorization: Bearer <ID token>`, JSON `{ world }` ->
  `200 { ticket }` (43 base64url chars); 401 invalid_token, 400/413/415, 429, 500. CORS `*`.
  An account gets 10 tickets a minute, across every world.
- Client today: `tokenPersistenceFor(kind)` keeps a `local`/`private` token in `localStorage`
  (lpw-2); `connect()` joins on every applied snapshot; an ownership refusal on a target with no
  sign-in offer is one status line (`notOwnedLine`). The menu frame has a gate mode fed a
  `SignInGateView` (`ui/claimModel.ts`), rows keyed `signIn` | `store`.
- The base subscription batch is 30 queries, pinned in `connection.runtime.test.ts`.

## Design

### 1. The shell document says what hosts the page
- Top level `host: 'desktop'` (optional; the only accepted value): the page runs in the desktop
  shell, which writes the document through its preload script (an own, non-writable property the
  page cannot replace). Absent = a browser (fail closed). Accepted with every kind: it describes
  the page's host and asks for nothing. A world's gate never writes it.
- `connection.fingerprint` (optional): the world's certificate-key fingerprint, 1..128 chars of
  `[A-Za-z0-9_-]`, not trimmed.
- `ResolvedConnection` gains `fingerprint: string | undefined` and `desktop: boolean`;
  `shell/config.ts` exports them as `WORLD_FINGERPRINT`, `DESKTOP_SHELL` (widened).

### 2. Reconnect token (lpw-24.6, lpw-24.7) — `net/authToken.ts`
- `tokenPersistenceFor(kind, desktop)`: `'device'` iff `desktop` and kind is `local` or `private`;
  every other input `'tab'`.
- `forgetDeviceToken(host, uri, db)`: `removeItem` of this target's reconnect-token key in
  `host.localStorage`; silent on a blocked area; no other key, never `sessionStorage`.
- `connect()` calls it once, before its first build, when kind is `local`/`private` and
  persistence is `'tab'`. Removed, not migrated.

### 3. The ticket and the world's name — `net/worldTicket.ts` (new; injected host, no ambient global)
- `worldNameFor({ kind, uri, db, fingerprint })`, for a page in a browser (fork (c)):
  - `local`: `spki:<fingerprint>/<db>` when the uri's host is loopback (`localhost`, `127.*`,
    `[::1]`) and the document carries a fingerprint (whoever started the world wrote it); else none.
  - `private`: over `wss:` only, the name the browser's certificate check authenticated:
    `ip:<address>:<port>/<db>` for an address literal (IPv6 in brackets, as the module parses it),
    else `dns:<host>:<port>/<db>`; host as the URL parser spells it (lower case, A-label), one
    trailing dot removed after the address test, port always written (443 by default). A
    fingerprint is not used: a browser enforces no pin. Over `ws:`: none.
  - `official`, `test`: none.
  - No name = nothing authenticated the server = the client asks for no ticket.
- `TicketSource { ticket(world): Promise<TicketOutcome>; signIn(): Promise<boolean> }`, both total.
  `TicketOutcome = { kind: 'ticket', ticket } | { kind: 'sign-in-needed' } | { kind: 'unreachable' }`.
- `createIdTokenTicketSource(host, { issuer, oidc })`: the one source built here; `issuer` is the
  one value both the OIDC client and `<issuer>/ticket` come from. It holds the ID token in memory
  only. `ticket()`: no held token -> `oidc.renewOrExchange()` (`ok` holds it; `transient-error` ->
  unreachable; anything else -> sign-in-needed); then `POST`. `401` drops the held token and asks
  once more (two posts at most); any other non-2xx, a throw or a body that is not
  `{ ticket: 43 base64url }` -> unreachable. `signIn()`: `oidc.beginSignIn()` then
  `host.location.assign(url)`; one at a time. No outcome carries the token or a response body.
- `firstContact({ tickets, world, check, live })` (total): ticket; if `live()` is false, stop
  (`superseded`, `check` not called); else `check(ticket)` exactly once; if `live()` is false,
  `superseded`. `{ ok: true }` -> entitled; `{ ok: false }` -> not-entitled; `err` =
  `the account service gave no answer` -> unreachable; `err` = `this server checks no account` ->
  `no-check`; any other `err` -> refused, with the text kept only when it is 1..160 printable ASCII
  characters (else `''`); a rejection or an unknown shape -> refused `''`.
- `worldEntryFor({ known, movedAtMs })`: `moved` when a move row is held; `join` when the world
  knows the identity; else `first-contact`.
- `worldGateStep(state, event)`: the gate's pure reducer (phases hidden | sign-in | unreachable |
  not-owned | moved | refused). `entitled` hides from every phase; `joined` hides from every phase
  but `moved`.

### 4. `net/connection.ts`
- `ConnectionOptions`: `desktop?: boolean`; `world?: { name, tickets }` (present only when a
  ticket can be had); `onWorldGate?: (event) => void`. `Connection.checkIn()`.
- A `local`/`private` build subscribes `my_world_account` and `my_world_move` in the base batch
  (32 queries); `official`/`test` stay at 30 and read neither view.
- Join gate, `local`/`private` only, ahead of today's arms; both views read from this
  connection's cache, own identity only:
  - `moved` -> `onWorldGate({ kind: 'moved', movedAtMs })`, no join.
  - `first-contact`, `world` set: the page's first such snapshot runs first contact by itself;
    every later one reports `sign-in-needed` and waits for `checkIn()` (a host that drops links
    cannot spend the account's ticket limit). Outcomes: `entitled` -> report, then the one
    `attemptJoin`; `no-check` -> `attemptJoin` (the module answers); `superseded` -> nothing;
    anything else -> report, no join.
  - otherwise today's arms. A known identity joins with the source never asked.
- `attemptJoin`, `local`/`private` only: `ownership required` from a world that does not know the
  identity reports `unreachable` (a first visit needs the account service); from one that knows it,
  with `world` set, `not-entitled`. Neither latches `accountRequired`. Known identity and no
  `world`: today's `onOwnershipRefused`.
- A `my_world_move` insert on the current build reports `moved`, once per value.
- `checkIn()` (the player asked): first contact on the live link; `sign-in-needed` starts
  `tickets.signIn()`; `entitled`/`no-check` end in `attemptJoin`. A no-op while frozen, unbuilt,
  with no `world`, or with one in flight on this build (the marker is the build generation, so a
  drop frees it).
- The procedure is called on the raw connection: a ticket is a bearer credential for 60 s.

### 5. `shell/session.ts` + `main.ts` (UI)
- `buildWorldGateView(state, formatTime)` in `shell/session.ts` returns a `SignInGateView` (type
  import), so the menu frame's gate mode shows it unchanged: row `signIn` is the one action (Sign in
  / Try again / Sign in again) and runs `conn.checkIn()`; `store` only in `not-owned`, which reuses
  acs-7.2's `claim.gate.notOwned.*` and `claim.gate.store.*` strings. `worldStatusLine` for a build
  with no source (moved, unreachable): a status line, since nothing can be offered.
- `main.ts`: kind `local`/`private`, not the desktop shell, `VITE_MR_WORLD_TICKET_ISSUER` set (new
  build value, empty by default) and a name from `worldNameFor` make `world = { name, tickets }`
  over an OIDC client of that issuer (`VITE_MR_OIDC_CLIENT_ID`, `VITE_MR_OIDC_REDIRECT_URI`),
  whose return leg is consumed once at boot (no request). `connect` keeps `signIn: 'off'`: no
  account token reaches the host. `signInGateView()` prefers the world gate.
- 15 new catalog keys `world.gate.*` (en, fr, messageIds, rosters).

### Why a build value of its own
A page may hold an ID token only when we serve it from an origin the account service registers as a
sign-in redirect. No page we serve in production targets a private world; the desktop shell gets its
ticket in the main process (acs-12) and a gate-served page by code redemption (R-lpw-19-BUILD). So
the page-held source is an opt-in of the build, not a consequence of naming the login issuer. A
build that sets nothing has no source: it joins as today and shows the module's answer.

## Plan review (reviewer + red-team), each closed in the design above
- A fingerprint in a browser document authenticates nothing -> `spki:` only for `local` on loopback.
- `this server checks no account` must not block a join -> `no-check` joins.
- Stale results and a first contact stuck on a dropped link -> `live()` after each await; the
  in-flight marker is the build generation.
- Reconnects spending tickets -> one automatic first contact per page load.
- Two issuer values could send the ID token to a host that is not its issuer -> one value.
- The page-held source inside the shell -> none when `host: 'desktop'`.
- The marker was a per-kind request -> a top-level statement about the host, accepted with every kind.
- Host-chosen refusal text -> printable ASCII, 160 characters at most, shown as text.
- lpw-1.1/lpw-1.4 ("zero OIDC requests toward local or private") hold unless the build opts in,
  and then only during a first contact: lpw-15's contract amends them; DECISIONS.md is rewritten.

## Not in this slice (filed as notes at close)
- The shell-bridge source (acs-12) and the code-redemption source (R-lpw-19-BUILD).
- `spki:` for a pinned `private` target: the shell enforces the pin (lpw-18), so the shell names it.
- A re-check that turns `my_world_account.entitled` false mid-session shows nothing until the
  next join (lpw-36 refuses the reducers).
- Tokens earlier builds left under other targets' keys stay in `localStorage` (the criterion
  names this target's).
- `net/store.ts`, `net/oidc.ts`: no change needed.
- The full path against a live account service runs only against `hosted-dev`: dev recipe in the
  PR body.

## Tests (tester, opus; three runs)
A. `net/worldTicket.test.ts` (new), `net/authToken.test.ts`, `net/connectionConfig.test.ts`,
   `net/shellDocument.test.ts`, `shell/config.test.ts`.
B. `net/connection.runtime.test.ts`.
C. `main.worldAccount.test.ts` (new), `main.targetKindGate.test.ts`, `shell/session.test.ts`,
   `ui/i18n/catalog.test.ts`, `ui/i18n/catalogParity.test.ts`, `e2e/local-identity.spec.ts`.
Every gating test title ends with its criterion tag `[lpw-24.N]`.

## Gate
`just ci` green; `mr-gates check --slice lpw-24`; the e2e spec run once locally (remote CI runs it).
