# acs-9 plan — the desktop sign-in: a Steam ticket for an ID token

Spec: `specs/monster-realm-v2/M-account-service.spec.md` §acs-9 (EARS acs-9.1 to acs-9.3).
Worktree: `projects/monster-realm/.claude/worktrees/acs-9`, branch `slice/acs-9`, base `origin/master` ce7f0000.
Tier: hard (a security surface: a sign-in). Builds on acs-8 (#885) and acs-14 (#890).
Spec defaults consumed: `steam-ticket-identity=monster-realm-account`,
`rate-limits=ticket-30h-per-steamid-60m-per-ip`, `subjects=steam-steamid64`,
`token-lifetimes=id-1h`, `steam-dev=app-480-dev-flag-entitlement-default-not-entitled`.

## What is measured

- **`oidc-provider` 9.15.1, probed in a sandbox (`/tmp/acs-9-probe.zFItFj`).**
  `provider.registerGrantType(name, handler, ['steam_ticket'])` with the client supplied by the
  adapter (so the client is validated after the grant is registered):
  - a public client (`token_endpoint_auth_method: none`) is authenticated by `client_id` in the
    form body; the handler receives `ctx.oidc.params` holding only `grant_type`, `steam_ticket`
    and `client_id` (a sent `scope`, `nonce` or unknown parameter is removed first);
  - `new provider.IdToken({ sub, mr_ent }, { ctx })`, `token.scope = 'openid'`,
    `token.issue({ use: 'idtoken' })` signs with the provider's ES256 key and the payload is
    exactly `sub, mr_ent, aud, exp, iat, iss`: `ID_TOKEN_CLAIMS`. Nothing is written to the store;
  - a thrown `errors.InvalidGrant` answers `400 { error: 'invalid_grant', error_description }`,
    and its description is the class's own unless the instance's `error_description` is set;
  - a thrown `OIDCProviderError(429, 'rate_limited')` with `expose = true` answers `429` with that
    code, and a `retry-after` header set on `ctx` before the throw is kept;
  - any other thrown error answers `500 { error: 'server_error', error_description: 'oops! …' }`
    with nothing of the error in it;
  - a missing `steam_ticket` is the handler's to refuse; a duplicated one is refused by the
    provider (`invalid_request`) before the handler; an unknown `client_id` is `401 invalid_client`
    before the handler; `GET /token` is `404`; discovery lists the grant in
    `grant_types_supported`;
  - a request whose `Accept` prefers HTML gets the configured `renderError` text, same status.
- **A running server never offers the grant today.** `createAccountProvider` has one non-test
  caller, `startServer` (cbm callers + grep). Probe: a `local-dev` server started with
  `MR_STEAM_APP_ID=480` answers the grant `400 unsupported_grant_type` and discovery lists
  `authorization_code, refresh_token`. `server.ts`, `server.test.ts` and `docs/account-service.md`
  were widened on that proof (`mr-touches`, 2026-11-27).
- **The provider's handler deletes every forwarding header before the provider runs**
  (`provider.ts` handler), so inside a grant `ctx.ip` is the proxy's address. The source address
  has to be read from the request before that loop (acs-14 note n3).
- **The SteamID of a ticket is known only from Steam's answer.** `authenticateTicket` returns it;
  nothing in the request names it, and a caller-named or ticket-parsed SteamID would let anyone
  spend another player's window (acs-8 note n4: ask the entitlement source about the SteamID Steam
  returned, never one the caller sent).
- `docs/account-service.md` states "No sign-in step calls them in this build, so a running service
  never reaches Steam" and that a client has "the code and refresh grants": both become false.
- Baseline: `just account-test` on master ce7f0000 (measured before the tests are written).

## Design

Functional core / imperative shell, one new module and three small edits.

### `src/grants/steamTicket.ts` (new)

Constants (each a spec'd number or name):

```ts
export const STEAM_TICKET_GRANT = 'urn:monster-realm:steam-ticket';   // provider.ts adds it to a client
// module-private: the parameter 'steam_ticket', the identity 'monster-realm-account',
// 30 per 3600 s per SteamID, 60 per 60 s per source address. Tests pin each as a literal.
```

**The core**, with every effect handed in:

```ts
export type TicketExchange =
  | { readonly kind: 'entitled'; readonly sub: string }      // steam:<steamid64>
  | { readonly kind: 'refused' }                             // Steam said no, or not entitled
  | { readonly kind: 'rate-limited'; readonly retryAfter: number }   // whole seconds, >= 1
  | { readonly kind: 'unavailable' };                        // Steam gave no answer

export interface SteamTicketExchangeOptions {
  readonly authenticateTicket: (ticket: string, identity: string) => Promise<TicketCheck>;
  readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
  /** Whole epoch seconds; default the system clock. */
  readonly now?: () => number;
}

export function createSteamTicketExchange(
  options: SteamTicketExchangeOptions,
): (ticket: string, address: string) => Promise<TicketExchange>;
```

One exchange, in this order; the first that answers ends it:

1. **The address window.** `addressLimitKey(address)` is taken from a limiter of 60 per 60 s
   (`createRateLimiter`, `maxKeys` 1,000,000). Refused: `rate-limited`. Every exchange counts,
   whatever its end, and an address hit is never given back.
2. **A ticket Steam has already authenticated.** The exchange keeps, per SHA-256 of the ticket's
   text in lower case, the SteamID Steam named for it (at most 100,000 entries, oldest dropped
   first; a ticket's owner never changes, so an entry is never wrong). When this ticket is known
   and its SteamID's window is full (`steamIdLimit.retryAfter(steamId) > 0`: a read, never a
   `take`): `rate-limited`, and Steam is not asked. The memo only ever refuses: a known ticket
   whose SteamID has room is still sent to Steam.
3. **`authenticateTicket(ticket, 'monster-realm-account')`.** `rejected` → `refused`; `failed` →
   `unavailable`; anything that is not `authenticated` with a SteamID → `unavailable`.
4. **The SteamID window.** The ticket's SteamID is remembered (step 2), then taken from a limiter
   of 30 per 3600 s (`maxKeys` 1,000,000): the only `take` of that limiter. Refused:
   `rate-limited`, and the entitlement source is not asked.
5. **`entitlement(steamId)`**, about the SteamID Steam returned. Entitled → `entitled` with
   `steamSubject(steamId)`; `denied` or `not-owned` → `refused`; `unavailable` → `unavailable`.

A SteamID's window counts the exchanges that were decided (issued or refused at step 5). One
that ends `unavailable` at step 5, or whose entitlement source throws, gives its SteamID hit back:
the player did nothing wrong, and thirty retries during an outage of Steam's would otherwise lock
them out for an hour after it ends. The address window still bounds those retries.
`retryAfter` in an answer is `max(1, limiter.retryAfter(key))`: a key refused for want of room has
no hit to wait out. A rejection of either function propagates (the shell answers 500).

**The shell**:

```ts
export interface SteamTicketGrantOptions extends SteamTicketExchangeOptions {
  /** A request's source address, or undefined when it cannot be known. */
  readonly sourceAddress: (req: IncomingMessage) => string | undefined;
  /** Receives one line per ID token issued and one per failure of the service. */
  readonly log: (line: string) => void;
}

export interface SteamTicketGrant {
  /** Reads and keeps the request's source address; called before its forwarding headers go. */
  noteSource(req: IncomingMessage): void;
  /** Registers the grant at the provider's token endpoint. */
  register(provider: Provider): void;
}

export function createSteamTicketGrant(options: SteamTicketGrantOptions): SteamTicketGrant;
```

The handler (`provider.registerGrantType(STEAM_TICKET_GRANT, handler, [STEAM_TICKET_PARAMETER])`):

| When | Answer |
|---|---|
| no `steam_ticket`, or an empty one | `400 invalid_request`; nothing counted, Steam not asked |
| the request's source address is unknown, or none was noted for it | `400 invalid_request`; nothing counted, Steam not asked (never `ctx.ip`: that is the proxy) |
| `entitled` | `200 { id_token, expires_in: ID_TOKEN_TTL_SECONDS }`, `cache-control: no-store`; no `access_token`, no `refresh_token`, no `token_type` |
| `refused` | `400 { error: 'invalid_grant', error_description: <one fixed text> }`, the same bytes whatever the cause |
| `rate-limited` | `429 { error: 'rate_limited', error_description: <fixed> }` + `retry-after: <seconds, at least 1>` |
| `unavailable` | `503 { error: 'temporarily_unavailable', error_description: <fixed> }` |
| the exchange, the signing or the log line throws | `500 server_error` (the provider's fixed body), one failure line logged, nothing issued |

The grant is registered before `provider.callback()` is taken. Any stored client may use it: the
desktop shell presents the game client's id, so the token's `aud` is the audience the module
already allows. A dev profile with `MR_STEAM_APP_ID=480` and no Web API key offers the grant and
answers every exchange `503` without sending anything (`authenticateTicket` answers
`failed`/`unconfigured`). A `log` that answers with a promise has its rejection caught.

The ID token is `new provider.IdToken(accountClaims({ sub, entitled: true }), { ctx })` with scope
`openid`: `iss`, `sub` `steam:<steamid64>`, `aud` the client id, `mr_ent: ['base-game']`, `iat`,
`exp` one hour on. It is logged (`account-service: steam-ticket sub=<sub> at=<ISO time>`) before
it is sent. A refusal logs nothing. No line holds a ticket, an address or an error's message
(failure line: `account-service: steam-ticket failed at=<ISO time> error=<error class>`).

### `src/provider.ts`

- `createAccountProvider` takes `steamTicket?: SteamTicketGrantOptions`. With it: the grant is
  registered after the provider is built; a stored client's `grant_types` gain
  `STEAM_TICKET_GRANT`; the handler calls `noteSource(req)` before it deletes the forwarding
  headers. Without it nothing changes.
- A client still exists only with a sign-in step (`signIn`), so `production`, which has no step in
  this build, issues nothing through the grant either.

### `src/server.ts` (widened)

- `startServer(env, log, options?: { readonly steamBaseUrl?: string })`. The third argument moves
  the Steam origin for a test's fake; no setting reaches it and the entry file passes none.
- Right after `loadConfig`: `config.steam === undefined ? undefined : createSteamWebApi({ config,
  env, log, baseUrl })`. A Steam key the client refuses (for example one with a space) refuses the
  start, naming the setting, before anything is written or listening.
- With a Steam client: `steamTicket` is `{ authenticateTicket, entitlement:
  steamEntitlementSource({ profile, denied: denyList(store.adapter).has, devFlag:
  steamAccounts(store.adapter).entitled, checkAppOwnership }), sourceAddress, log }`, where
  `sourceAddress` is the one `createSourceAddress(config.trustedProxies)` the world routes use.

### `src/claims.ts`, `src/rateLimit.ts`

No change needed: `accountClaims` already supplies the two claims, and the limiter, the source
address reader and `addressLimitKey` are used as they are.

### `docs/account-service.md` (widened)

A "Steam ticket sign-in" passage (request, answers, limits, what is logged, what it does not stop:
a captured ticket), the two statements above corrected, and the settings table's wording for a
malformed Web API key.

## Spec gaps (recorded with `mr-gates notes add` at close)

1. acs-9.3's "without calling Steam" cannot hold for a SteamID window when the ticket is one Steam
   has not been asked about: only `AuthenticateUserTicket` says whose ticket it is. Built: the
   address window before anything; a ticket Steam has authenticated refused with no call while
   its SteamID's window is full; a new ticket of a SteamID over its window costs one
   `AuthenticateUserTicket` and is refused before the entitlement source (so no
   `CheckAppOwnership`).
2. The contract does not say how a rate limit or a Steam outage answers: built as `429
   rate_limited` with `Retry-After` and `503 temporarily_unavailable`, neither `invalid_grant`,
   so acs-12.2 can tell "refused" from "try again".
3. A `steam:` subject's ID token is not yet entitled at `/attest`, `/ticket`'s check or
   `findAccount`: those ask the dev password step (acs-8 note n5; acs-10 routes `steam:` subjects
   to the entitlement source).
4. Still open from acs-8 notes n3/n4: the compose recipe passes no `MR_STEAM_*`; a captured ticket
   signs in for as long as it lives; `publisherbanned` is not read; `production` without
   `MR_STEAM_APP_ID` is not refused at start (it cannot start in this build).
5. Follow-up (security-privacy/MED): no global budget on Steam calls (see the plan review).

## Plan review, 2026-11-27 (reviewer + red-team on this file; `/simplify` pass)

Taken:
- Step 2 reads the SteamID window and never takes from it; `retryAfter` is clamped to 1 (reviewer).
- A step-5 `unavailable` or throw gives the SteamID hit back (reviewer SHOULD 1, red-team M2).
- No noted source answers 400, never `ctx.ip` (reviewer).
- A dev profile with 480 and no key: the grant answers 503; stated and tested (reviewer).
- Which client: any stored client, the shell uses the game client's id (reviewer, red-team L1).
- `expires_in` from `ID_TOKEN_TTL_SECONDS`; the grant registered before `callback()`; a promise
  from `log` watched; one shared source-address reader (reviewer nits).
- `/simplify`: the limit numbers, the identity and the parameter name are module-private; only
  `STEAM_TICKET_GRANT`, the two factories and their types are exported.
- The red-team's fourteen wrong-implementation shapes go into the tester brief.

Not taken, each with its reason:
- A global budget on Steam calls and a cap on calls in flight (red-team H1). Under the spec's 60 a
  minute one address can make 86,400 `AuthenticateUserTicket` calls a day with made-up tickets. A
  global cap moves that from "our key's allowance" to "every player refused at once", so which is
  better is the operator's call: recorded as a follow-up, not built.
- One Steam call shared by parallel exchanges of one ticket (red-team H2). The address window
  bounds calls per address whether they are parallel or not, and an attacker's made-up tickets are
  all different, so the map would bound nothing an attacker does.
- A coarser key when a limiter's key bound is full (red-team M1): acs-14's rule stands (a bound
  far above honest traffic, new keys refused past it).
- A `retry-after` on the 503 and a start-up warning when no trusted proxy is set: the start line
  is one line by an existing test, and the shell's retry is acs-12's.
- No `docs/DECISIONS.md` entry: nothing here constrains later work beyond what the spec's defaults
  and the module's own comments state.

## Tests (tester-owned; two files)

- `src/grants/steamTicket.test.ts` (new): the core against fakes with an injected clock; the grant
  over HTTP through `createAccountProvider({ …, steamTicket })` with `test-util/steamStub.ts`.
- `src/server.test.ts` (appended): the wiring through `startServer(env, log, { steamBaseUrl })`.

Gate ids are the trailing token of a test title (` acs-9.N`).

## Acceptance ledger

Each CHECK runs both files whole with the JSON reporter and prints one verdict line:
`acs-9.N:GREEN tagged=<n> files=2 tests=<p> of <t>`.

## Order of work

1. Plan review (reviewer + red-team on this file, `/simplify` pass); checkpoint.
2. Tester (opus): both files; orchestrator proves red.
3. Implement: `grants/steamTicket.ts`, `provider.ts`, `server.ts`; targeted `account-typecheck` +
   vitest; biome.
4. Lens batch: reviewer, red-team, `/simplify`, verifier (no reducers or game-core touched, so no
   reducer-security-auditor or desync-guard).
5. Docs (doc-keeper, `docs/account-service.md`), `just ci`, `mr-gates check`, notes, PR.
