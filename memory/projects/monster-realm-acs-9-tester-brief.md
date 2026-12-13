# acs-9 — tester brief

You write the gating tests for slice `acs-9` of Monster Realm's account service: a grant
`urn:monster-realm:steam-ticket` at the provider's token endpoint that exchanges a Steam ticket for
an ID token, with a limit per SteamID and per source address. You do not implement the feature.
Everything you write goes under the slice worktree:

`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/acs-9`

(`WT` below; paths are relative to `WT/account-service/` unless they start with `/`). The package
exists with `node_modules` installed (`oidc-provider` 9.15.1, `jose` 6.2.18, `vitest` 4, TypeScript
7, Node 24.22.3; no new dependency may be added, and `fast-check` is not installed).
**`src/grants/steamTicket.ts` does not exist, `createAccountProvider` has no `steamTicket` option
and `startServer` ignores a third argument**, so the new test file fails at import and appended
tests fail on behaviour until the implementer lands it. That is the expected red state. You have no
shell: I run everything, prove each red, and report back. Write code that typechecks under the
package's `tsconfig.json` (strict, `noUnusedLocals`, `noUnusedParameters`, `erasableSyntaxOnly`,
`verbatimModuleSyntax`: use `import type` for types; relative imports carry `.ts`) and is clean
under biome (single quotes, semicolons, 100 columns, 2 spaces; in test files a non-null `!` is
allowed; write it formatted).

Two testers run at once on disjoint files. **Your prompt says which you are (A or B); write only
the file your part lists.** Read the whole brief either way: the contracts are shared.

## Read first

- The spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-account-service.spec.md`,
  section `### acs-9` (its Contract and criteria acs-9.1 to acs-9.3), and the defaults
  `decision-defaulted:rate-limits`, `steam-ticket-identity`, `steam-dev`, `subjects`,
  `token-lifetimes`, `entitlement-claim`.
- What the grant is built from (do not edit any of these): `src/steam/webApi.ts`
  (`createSteamWebApi`, `TicketCheck`), `src/steam/ownership.ts` (`steamEntitlementSource`,
  `SteamEntitlement`, `SteamId`, `parseSteamId`, `steamSubject`), `src/denyList.ts`,
  `src/rateLimit.ts` (`createSourceAddress`, `addressLimitKey`), `src/claims.ts`
  (`ID_TOKEN_CLAIMS`), `src/provider.ts` (`createAccountProvider`, `registerClient`),
  `test-util/steamStub.ts` (the Steam fake: read its header comment; every test that needs Steam
  uses it, and no test reaches Steam).
- Harness patterns to copy: `src/worldTicket.test.ts` (an in-process HTTP server around a handler,
  a fake clock, verifying an ID token with `jose`), `src/provider.test.ts` (requests with a chosen
  `Host` through `node:http`; `fetch` cannot set `Host`), `src/steam/webApi.test.ts` (building the
  Steam client against the stub).
- Tester B: `src/server.test.ts`, whole, before you append to it.

## Doctrine (binding)

`/home/mdrewt/.claude/harness/standards/testing-tdd.md`. The parts that bind here:

- A test executes code. It never reads hand-written source, config, recipes or docs as text, never
  checks another check, never pins prose: do not assert the wording of an `error_description` or
  of a log line. Assert structure (status numbers; which members a body has; a header's presence
  and form; an error's `setting`), equality or inequality between two outputs, the presence of a
  datum that must be there (a subject and a time in a log line) and the absence of a value that
  must not appear. The `error` member is asserted only where the spec names it (`invalid_grant`);
  for a `429` and a `503` assert the status and that `error` is not `invalid_grant`. Do not write
  tests whose subject is the stub itself.
- Deterministic: no fixed ports (listen on port 0), no dependence on test order, no sleeping for a
  result, injected clocks. Temp files go under `mkdtempSync(join(tmpdir(), 'acs9-'))` and are
  removed in `afterEach`. Every server, store and stub opened is closed in `afterEach`.
- Test names lead with the behaviour they prove. **A gate id is the last token of the title of
  each test that carries a gate**, written exactly ` acs-9.N` (for example
  `test('a ticket made for another identity gets the fixed refusal acs-9.2', …)`): the acceptance
  ledger selects passed tests whose full name ends with that token, and fails a file with any
  failed, skipped or todo test. **Each of the two files must carry all three gates** (at least one
  test per gate per file). Tests that carry no gate get no id. With `test.each`, put the id at the
  end of the title template.
- Tests earn their place by protecting something: who gets a token, that a refusal says nothing
  about its cause, that a limit falls on the right caller and stops calls to Steam, what reaches
  a log. No trivia.
- **Numbers the spec states are written as literals in the tests**: 30 exchanges per 3600 seconds
  per SteamID, 60 per 60 seconds per source address, a one-hour ID token (3600), the identity
  `monster-realm-account`, the grant name `urn:monster-realm:steam-ticket`, the parameter
  `steam_ticket`, the subject form `steam:<17 digits>`. The module exports none of the limit
  numbers on purpose.
- Write assertions that a wrong implementation fails, not only a missing one. For each rule ask
  what the cheapest wrong implementation is and make sure a test of yours fails on it. For this
  slice (from the plan's red-team):
  1. an address window keyed on the socket's address or `ctx.ip` when a trusted proxy forwards
     (every test arrives from loopback, so a naive suite passes), or one that believes
     `X-Forwarded-For` from an untrusted caller, or reads its first entry instead of its last;
  2. a SteamID window keyed on anything the caller sends (an extra `steamid` parameter, bytes
     inside the ticket) or taken before Steam has answered: a made-up ticket must never spend a
     real player's window;
  3. a SteamID window checked only after the entitlement source was asked, or one that counts
     only issued tokens (thirty refusals of a player who is not entitled also fill it);
  4. a remembered ticket keyed on its exact text (the same ticket in the other letter case must be
     recognised), or a remembered ticket that is trusted to issue without asking Steam again (if
     Steam now rejects it, nothing is issued);
  5. refusals that differ by cause: Steam rejected, another identity, no flag, a flag that says
     not entitled, on the deny-list with an entitled flag, a ticket that is not hex. Status, body
     bytes and the headers that describe the answer must be identical (`date` aside);
  6. a Steam failure or a limit answered as `invalid_grant`, or a `429` with no integer
     `retry-after` of at least 1;
  7. a Steam outage at the ownership check that spends the player's window (after thirty such
     failures the thirty-first exchange must still reach Steam and can be issued);
  8. the entitlement source asked about a SteamID other than the one Steam returned, or Steam
     asked with no identity or another identity (through the stub: a ticket issued for another
     identity must be refused, which fails when no identity is sent);
  9. a token with extra claims, `mr_ent` missing, an `aud` that is not the client id, a lifetime
     that is not one hour, or an answer that also carries `access_token`, `refresh_token` or
     `token_type`;
  10. a log line that carries the ticket (in either letter case), the Steam key, the source
      address or an error's message; a refusal that writes a line; a token handed out when its
      line could not be written;
  11. N parallel exchanges for one SteamID issuing more than 30;
  12. the grant offered when Steam is not configured, or the forwarding headers reaching the
      provider once the grant is configured (discovery must still name the issuer under a forged
      `X-Forwarded-Host` / `X-Forwarded-Proto`).
  One assertion per behaviour beats one long test whose first `expect` hides the rest.

### Two repository scanners read test files too

- `scripts/check-secrets.mjs` (in `just ci`) fails any line matching
  `/(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']/i`. So **never write a quoted literal of
  8 or more characters after a name ending in `password`, `secret`, `apikey` or `api_key`** on one
  line with `:` or `=` between them: `MR_STEAM_WEB_API_KEY: 'some-long-literal'` fails it. Use the <!-- gitleaks:allow -->
  stub's own key (`{ MR_STEAM_WEB_API_KEY: stub.key }`), a value from `randomBytes`, or a variable.
  Remote CI also runs gitleaks: a fake secret is `stub.key`, comes from `randomBytes`, or starts
  with `INTERNAL_SECRET_`.
- The comment scan flags a criterion id in a comment (ids belong only at the end of a test title)
  and history words in comments: "no longer", "the old", "used to", "was", "previously", "now".
  Comments state what the code does, in the present tense.

## The criteria (verbatim from the spec)

- **acs-9.1:** WHEN a ticket that Steam authenticates for an entitled player is exchanged, THE SYSTEM SHALL return an ID token whose claims are exactly those `claims.ts` names, with `sub` `steam:<steamid64>`.
- **acs-9.2:** WHEN the ticket is refused by Steam, was made for another identity string, or belongs to a player who is not entitled, THE SYSTEM SHALL return `invalid_grant` with one fixed description and issue nothing.
- **acs-9.3:** WHEN a SteamID or an IP exceeds its window, THE SYSTEM SHALL refuse further exchanges until the window passes, without calling Steam.

One thing acs-9.3 cannot mean, and the contract below says what is built instead: a ticket's
SteamID is known only from Steam's answer, so a ticket Steam has never been asked about costs one
`AuthenticateUserTicket` call before its SteamID's window can refuse it. Test what the contract
states; do not test that a never-seen ticket of a player over the window sends nothing.

## Contracts

Everything below is what the implementer will build. Names, signatures and shapes are fixed.

### `src/grants/steamTicket.ts` (new)

```ts
import type { IncomingMessage } from 'node:http';
import type Provider from 'oidc-provider';
import type { SteamEntitlement, SteamId } from '../steam/ownership.ts';
import type { TicketCheck } from '../steam/webApi.ts';

export const STEAM_TICKET_GRANT = 'urn:monster-realm:steam-ticket';

/** How one exchange ends. */
export type TicketExchange =
  | { readonly kind: 'entitled'; readonly sub: string }             // `steam:<steamid64>`
  | { readonly kind: 'refused' }                                    // Steam said no, or not entitled
  | { readonly kind: 'rate-limited'; readonly retryAfter: number }  // whole seconds, at least 1
  | { readonly kind: 'unavailable' };                               // Steam gave no answer

export interface SteamTicketExchangeOptions {
  /** `SteamWebApi['authenticateTicket']`. */
  readonly authenticateTicket: (ticket: string, identity: string) => Promise<TicketCheck>;
  /** The profile's entitlement source (`steamEntitlementSource(...)`). */
  readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
  /** Whole epoch seconds; default the system clock. The only clock the exchange reads. */
  readonly now?: () => number;
}

/** The decision of one exchange: no HTTP, every effect handed in. */
export function createSteamTicketExchange(
  options: SteamTicketExchangeOptions,
): (ticket: string, address: string) => Promise<TicketExchange>;

export interface SteamTicketGrantOptions extends SteamTicketExchangeOptions {
  /** A request's source address, or undefined when it cannot be known (`createSourceAddress`). */
  readonly sourceAddress: (req: IncomingMessage) => string | undefined;
  /** Receives one line per ID token issued and one per failure of the service. */
  readonly log: (line: string) => void;
}

export interface SteamTicketGrant {
  noteSource(req: IncomingMessage): void;
  register(provider: Provider): void;
}
export function createSteamTicketGrant(options: SteamTicketGrantOptions): SteamTicketGrant;
```

You test `createSteamTicketExchange` directly, and the grant over HTTP through
`createAccountProvider` (below). Do not call `createSteamTicketGrant`, `noteSource` or `register`
yourself: `createAccountProvider` does.

**`createSteamTicketExchange(options)(ticket, address)`.** `address` is a source address in its
canonical spelling (what `createSourceAddress` answers). One exchange runs these steps in order,
and the first that answers ends it:

1. **The address window: 60 exchanges within any 60 seconds per address key.** The key is
   `addressLimitKey(address)`: an IPv4 address itself, an IPv6 address's /64. Every exchange that
   reaches this step counts, whatever its end, and is never given back. Over the window:
   `{ kind: 'rate-limited', retryAfter }`, `authenticateTicket` and `entitlement` not called.
   A hit taken at `t` is live while `now() - t < 60`; `retryAfter` is the whole seconds until the
   oldest live hit dies, at least 1.
2. **A ticket Steam has already authenticated.** The exchange remembers which SteamID Steam named
   for a ticket (compared without regard to the letter case of its hex). When this ticket is
   remembered and that SteamID's window (step 4) is full: `rate-limited`, and neither function is
   called. A remembered ticket whose SteamID has room goes on to step 3 as any other ticket.
3. **`authenticateTicket(ticket, 'monster-realm-account')`**, called with the ticket exactly as
   given. `{ kind: 'rejected' }` → `{ kind: 'refused' }`. `{ kind: 'failed' }` →
   `{ kind: 'unavailable' }`. Neither counts against any SteamID.
4. **The SteamID window: 30 exchanges within any 3600 seconds per SteamID Steam returned**, from
   whatever address. Over the window: `rate-limited` (`retryAfter` as above, over 3600 seconds),
   and `entitlement` is not called.
5. **`entitlement(steamId)`**, with exactly the SteamID step 3 returned. `{ entitled: true }` →
   `{ kind: 'entitled', sub: 'steam:' + steamId }`. Not entitled with reason `denied` or
   `not-owned` → `refused`. Not entitled with reason `unavailable` → `unavailable`.

What a SteamID's window counts: the exchanges that step 5 decided (`entitled` or `refused`). An
exchange that ends `unavailable` at step 5, or whose `entitlement` rejects, does not count (its
hit is given back), so an outage never locks a player out. An exchange refused at step 4 does not
count either. If `authenticateTicket` or `entitlement` rejects, the returned promise rejects with
that error. Do not test either limiter's bound on the number of keys or the bound on remembered
tickets.

### `src/provider.ts`

```ts
export function createAccountProvider(options: {
  readonly issuer: string;
  readonly keys: SigningKeys;
  readonly adapter: (model: string) => Adapter;
  readonly signIn?: SignInStep;
  readonly maxPendingSignIns?: number;
  /** The Steam ticket grant. Without it the token endpoint knows no such grant. */
  readonly steamTicket?: SteamTicketGrantOptions;
}): AccountProvider;
```

A client exists only with a sign-in step, so every HTTP test passes a `signIn` (a fake
`PasswordStep` whose `attempt` refuses and whose `account` answers undefined is enough) and
registers a client (`registerClient(adapter, { clientId: 'monster-realm', redirectUri })`). Any
registered client may use the grant.

**The request**: `POST /token` under the issuer's `Host`, `Content-Type:
application/x-www-form-urlencoded`, body `grant_type=urn:monster-realm:steam-ticket`,
`client_id=<a registered client>`, `steam_ticket=<hex>`. No client secret (a public client), no
PKCE, no scope.

**The answers** (JSON unless the request's `Accept` prefers HTML; every answer carries
`cache-control: no-store`):

| When | Answer |
|---|---|
| the exchange ends `entitled` | `200`, body exactly `{ id_token, expires_in }` with `expires_in` 3600: no `access_token`, `refresh_token`, `token_type` or `scope` member |
| the exchange ends `refused` | `400`, `{ error: 'invalid_grant', error_description }`, the same bytes for every cause |
| the exchange ends `rate-limited` | `429`, an `error` that is not `invalid_grant`, and a `retry-after` header: the outcome's whole seconds, an integer of at least 1 |
| the exchange ends `unavailable` | `503`, an `error` that is not `invalid_grant` |
| no `steam_ticket` parameter, or an empty one | `400` with an `error` that is not `invalid_grant`; Steam is not asked (do not pin whether it counts against the address) |
| `steam_ticket` given twice | `400` (the provider's own refusal); Steam is not asked |
| the source address is unknown (`sourceAddress` answers undefined) | `400` with an `error` that is not `invalid_grant`; Steam is not asked, nothing is issued |
| an unknown `client_id` | `401` (the provider's own); Steam is not asked |
| `entitlement` or `authenticateTicket` rejects, or `log` throws while the token's line is written | `500`; no `id_token` in the body; nothing of the error's message in the body |
| the provider was built without `steamTicket` | `400` with `error` `unsupported_grant_type` |

- **The ID token** is signed with the provider's ES256 login key (it verifies under the key set at
  `/jwks`, header `alg` `ES256` and a `kid` of that set). Its claims are exactly `ID_TOKEN_CLAIMS`
  (`iss`, `sub`, `aud`, `mr_ent`, `iat`, `exp`): `iss` the issuer, `sub` `steam:<the SteamID Steam
  returned>`, `aud` the `client_id` that asked, `mr_ent` `['base-game']`, `exp - iat` 3600. No
  `nonce`, `auth_time`, `at_hash` or other member, whatever extra parameters the request carried.
  The token's `iat` comes from the provider's own clock (the real one), not from `now`.
- **Nothing else is issued or stored**: no refresh token, no access token, no grant record. A
  refused, limited or failed exchange issues nothing.
- **The source address** of an exchange is `steamTicket.sourceAddress(req)` read from the request
  as it arrived, before the handler removes the forwarding headers. With
  `createSourceAddress([{ address: '127.0.0.1', prefix: 32, family: 'ipv4' }])` a test chooses each
  request's source with `X-Forwarded-For` (its last entry counts); with `createSourceAddress([])`
  every test request has the source `127.0.0.1` whatever it sends.
- **Discovery** lists `urn:monster-realm:steam-ticket` in `grant_types_supported` exactly when
  `steamTicket` is given, and still names the issuer in every URL whatever forwarding header a
  request carries.
- **Log**, through `steamTicket.log`: one line per ID token issued, written before the answer is
  sent; it contains the token's `sub` and the exchange's time as `new Date(now() *
  1000).toISOString()`. One line per failure of the service (a `500`); it contains the error's
  class name (`error.name`) and nothing of its message. A refusal, a limit and an `unavailable`
  write no line here (the Steam client logs its own failures through the `log` it was built with:
  give `createSteamWebApi` a separate array in your HTTP tests). No line holds a ticket in either
  letter case, a Steam key or a source address. A `log` that returns a rejected promise must not
  crash the process or the test run (an unhandled rejection fails vitest).

### `src/server.ts` (`startServer`) — tester B

```ts
export async function startServer(
  env: Readonly<Record<string, string | undefined>>,
  log?: (line: string) => void,
  /** `steamBaseUrl` replaces the profile's Steam origin: for a test's Steam fake. */
  options?: { readonly steamBaseUrl?: string },
): Promise<RunningServer>;
```

- With `MR_STEAM_APP_ID` set (a dev profile takes exactly `480`), the running server offers the
  grant, wired as: the Steam client `createSteamWebApi({ config, env, log, baseUrl:
  options.steamBaseUrl })`; the entitlement source of the profile over the store's deny-list and
  dev flag (so on a dev profile the admin command's `set-entitlement steam:<id> entitled`, `deny
  steam:<id>` and `allow steam:<id>` decide, each read afresh at every exchange); the source
  address under `MR_ACCOUNT_TRUSTED_PROXY`; the server's `log`.
- Without `MR_STEAM_APP_ID` nothing changes: the grant answers `unsupported_grant_type` and
  discovery does not list it.
- With `MR_STEAM_APP_ID=480` and no `MR_STEAM_WEB_API_KEY` the server starts and offers the grant;
  every exchange answers `503` and nothing is sent to Steam.
- A `MR_STEAM_WEB_API_KEY` the Steam client refuses (for example one containing a space) refuses
  the start: `startServer` rejects with a `ConfigError` whose `setting` is
  `'MR_STEAM_WEB_API_KEY'` and whose message does not contain the value, before the data
  directory or any file is created and with nothing listening.
- **Always pass `{ steamBaseUrl: stub.url }` when the env has `MR_STEAM_APP_ID`**: without it the
  client's origin is Steam itself. Never start a server with a Steam key and no `steamBaseUrl`.
- The log (`log` argument): the one start line, one line with the `sub` per ID token issued, the
  Steam client's own line per failed exchange with Steam; never a ticket, the key or an address.

## Part A — `src/grants/steamTicket.test.ts` (new)

Gates: acs-9.1, acs-9.2, acs-9.3 (all three in this file).

- **The exchange** (`createSteamTicketExchange`) against fakes you write for `authenticateTicket`
  (records each `(ticket, identity)` call; answers from a table) and `entitlement` (records each
  SteamID; answers from a table), with a clock you advance: every step and its order, both
  windows with their literal numbers on both sides of the boundary (the 30th and the 31st, the
  60th and the 61st; one second before the window passes and at it), what counts and what does
  not, windows per key (another SteamID, another address, two IPv6 addresses in one /64 share and
  one in the next /64 does not, an IPv4 address beside them is its own), the remembered ticket
  (same case, other case, a ticket never seen, a remembered ticket Steam later rejects), parallel
  exchanges for one SteamID, `retryAfter` values, rejections propagating and not spending a
  SteamID's window.
- **The grant over HTTP**: `createAccountProvider` with `steamTicket` built from the real pieces:
  `startSteamStub()`, `createSteamWebApi({ config: { profile, steam: { appId } }, env, log,
  baseUrl: stub.url })`, `steamEntitlementSource` over `denyList(adapter)` /
  `steamAccounts(adapter)` and the client's `checkAppOwnership`, a store from
  `openAccountStore` (see `src/store/sqliteAdapter.ts`), `createSourceAddress` as above, an
  injected `now`. Cover every row of the answers table; the token (verify it with `jose` against
  `/jwks`); the refusals' identical bytes across all the causes; both windows through HTTP with
  the stub's `requests` counted before and after (`AuthenticateUserTicket` and `CheckAppOwnership`
  separately); a `production`-profile entitlement source (a stub started with another app id, the
  client built with `{ profile: 'production', steam: { appId } }` and `MR_STEAM_PUBLISHER_KEY:
  stub.key`) to show a player over the SteamID window is refused with no `CheckAppOwnership`
  request, that `setOwnership` decides, and that an ownership outage (`respondNext`) answers `503`
  without spending the window; the log rules; the source-address rules (trusted and untrusted
  `X-Forwarded-For`, a trusted proxy that sent none); discovery with and without the grant, and
  under forged forwarding headers; an `Origin` that is not the client's redirect origin gets no
  `access-control-allow-origin`.

## Part B — appended to `src/server.test.ts`

Gates: acs-9.1, acs-9.2, acs-9.3 (all three in this file). A new `describe` block at the end of
the file; reuse the file's helpers (`start` takes only two arguments: call `startServer` yourself
and push the result onto `servers`, or add a helper beside it). Do not change an existing test.

Through `startServer(env, log, { steamBaseUrl: stub.url })` on `local-dev` with a client made by
the admin command (`runAdmin(['set-client', …])`, as the file's sign-in test does):

- acs-9.1: a SteamID the admin command entitled exchanges a stub ticket for an ID token that
  verifies under the server's `/jwks`, with exactly the named claims and `sub` `steam:<id>`; the
  answer has no refresh or access token.
- acs-9.2: a SteamID with no flag, one flagged `not-entitled`, one entitled and then denied, a
  ticket issued for another identity, and a ticket Steam never issued all get one identical
  `invalid_grant` answer; `allow` after `deny` and `set-entitlement … entitled` after a refusal
  take effect at the next exchange.
- acs-9.3: with `MR_ACCOUNT_TRUSTED_PROXY` set to `127.0.0.1`, the 61st exchange from one
  forwarded address is `429` and the stub receives nothing for it, while another forwarded
  address is still answered; with no trusted proxy, changing `X-Forwarded-For` does not escape
  the window; the 31st exchange of one SteamID's ticket is `429` with nothing sent to Steam.
- The grant is offered only with `MR_STEAM_APP_ID`; `480` with no key answers `503` and sends
  nothing; a key with a space refuses the start as stated above.
- The log across a whole run (issued, refused, limited): the start line, one line with the `sub`
  per token, and no ticket, key or address in any line.

## What to hand back

1. The file, written into `WT`.
2. A short report: the tests added and the gate ids they carry; the cheapest wrong
   implementations you made sure fail; anything in the contracts that is ambiguous or that you
   think is wrong (**findings**, apart from the tests: a defect you believe the contract has, or a
   question); and anything you could not cover.
3. Do not weaken, delete or edit an existing test.
