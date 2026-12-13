# acs-10 plan — the browser sign-in: Steam OpenID as the production sign-in step

Spec: `specs/monster-realm-v2/M-account-service.spec.md` §acs-10 (EARS acs-10.1 to acs-10.5).
Worktree: `projects/monster-realm/.claude/worktrees/acs-10`, branch `slice/acs-10`, base `origin/master` e3b77675.
Tier: hard (a security surface: a sign-in). Builds on acs-2 (#router, code + PKCE + refresh), acs-8
(#885: entitlement source, deny-list, dev flag, the Steam stub), acs-9 (#894: ticket grant, the
Steam client built at start) and wr261127-c (#898: `login.ts = checkedAt`, `passwordChangedAt`).
Spec defaults consumed: `subjects=steam-steamid64`, `token-lifetimes`, `account-store` (Steam reply
nonces in the SQLite file), `steam-dev=app-480-dev-flag-entitlement-default-not-entitled`.

## What is measured

- **Steam's `check_authentication` answer, live, 2026-11-27** (one POST of a made-up assertion to
  `https://steamcommunity.com/openid/login`, sandbox `/tmp/acs-10-probe.NVTEPg`): `200`,
  `Content-Type: text/plain;charset=utf-8`, body exactly
  `ns:http://specs.openid.net/auth/2.0\nis_valid:false\n` (51 bytes). A `checkid_setup` GET with
  `openid.return_to=http://localhost:4455/interaction/<uid>/steam?state=…` and
  `openid.realm=http://localhost:4455` is accepted (302 to Steam's own login form, our parameters
  kept). A positive assertion needs a person signed in at Steam: not measured (see Not verified).
- **A running server never offers a Steam step.** `signInStepFor` has one caller, `startServer`
  (`server.ts:77`, cbm callers + grep), which passes the method and the store's adapter; only
  `startServer` holds the profile's entitlement source (`steamEntitlement`) and the Steam origin a
  test moves (`options.steamBaseUrl`). `server.ts`, `server.test.ts` and `test-util/steamStub.ts`
  were widened on that proof (`mr-touches`, 2026-11-27). The stub fakes no OpenID endpoint (acs-8
  note n2, residual R-acs-8-NOTE20632A).
- **`docs/account-service.md` was REFUSED** (`mr-touches`: claimed by unmerged lpw-23). It states
  three things this slice makes false ("`steam` has no step in this build", "no `steam` sign-in
  step", "the browser's Steam sign-in is not in this build"). No gate needs the file, so the slice
  goes on without it; the corrections are a follow-up note with a residual row (Spec gaps, 1).
- **The provider's interaction cookie reaches a path under the step.** `_interaction` is set with
  `Path=/interaction/<uid>`, `HttpOnly`, `SameSite=Lax` (`oidc-provider` 9.15.1
  `lib/actions/authorization/interactions.js`, `lib/helpers/defaults.js` `cookies.short`), so a
  top-level GET from Steam back to `/interaction/<uid>/steam` carries it. `provider.ts` routes a
  path to the router by `interactionUid(path)` alone and hands the router the request; nothing in
  `provider.ts` has to change for a second path under the step.
- **Refresh order in the provider** (`lib/actions/grants/refresh_token.js`): the token is found,
  then `findAccount` is awaited, then `consumed` is tested and the token consumed. A step whose
  `account` rejects leaves the token unspent and the chain whole; one that answers "not entitled"
  has its chain revoked by `provider.ts` `findAccount`.
- **`findAccount` already reads an absent `passwordChangedAt` as `0`** (`account.passwordChangedAt
  ?? 0`) and refuses a token with no numeric `authTime` (`postdatesReset`).
- No existing test calls `signInStepFor`, `interactionUid` or `interactionPath` (grep): their
  shapes are free to change. Existing tests pass a bare `PasswordStep` as `signIn` and compare the
  form with `signInPage({ action })` byte for byte: both must keep working unedited.
- Baseline: `vitest run src/interactions src/server.test.ts src/provider.test.ts` on e3b77675:
  6 files, 329 tests, all passed, 8.5 s.

## Design

Functional core / imperative shell: one new module, three edited, the stub extended.

### The Steam round trip

1. `GET /interaction/<uid>` with a live sign-in:
   - a profile whose only step is Steam (`production`): `303` to Steam's login address;
   - a dev profile with Steam configured: the password form, with one link to the same address;
   - a dev profile without Steam: the password form alone, the same bytes as before this slice.
2. Steam's login address is `<endpoint>?` + `openid.ns=http://specs.openid.net/auth/2.0`,
   `openid.mode=checkid_setup`, `openid.return_to=<our callback>`, `openid.realm=<the issuer's
   origin>`, `openid.identity` and `openid.claimed_id` both
   `http://specs.openid.net/auth/2.0/identifier_select`. `endpoint` is
   `https://steamcommunity.com/openid/login` unless a test moves it. OpenID names no app id.
3. **Our callback** is `<origin>/interaction/<uid>/steam?state=<state>`: exactly that string is
   `return_to`. **The interaction's state** is `base64url(HMAC-SHA256(key, uid))`, `key` 32 random
   bytes made per router: it cannot be guessed from the uid, it is the same for every look at one
   sign-in (a reload or a second tab does not break the first), and a restart ends it together
   with the cookies. Nothing is stored for it.
4. Steam sends the browser to `GET /interaction/<uid>/steam?state=…&openid.…`. The router finds the
   live sign-in from the signed cookie (as for the form), and hands the query to the step with what
   it expects: `{ returnTo, state }` computed again from the uid.

### `src/interactions/steamOpenId.ts` (new)

```ts
export const STEAM_OPENID_ENDPOINT = 'https://steamcommunity.com/openid/login';
/** How far a reply's nonce time may be from this service's clock, and how long a nonce is remembered. */
export const STEAM_NONCE_WINDOW_SECONDS = 300;

export function steamOpenIdStep(options: {
  /** The service's own origin: the realm Steam shows the player. */
  readonly realm: string;
  /** The account store: a seen nonce is a record of it. */
  readonly adapter: (model: string) => Adapter;
  /** The profile's entitlement source (`steamEntitlementSource`). */
  readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
  /** Receives one line per exchange with Steam that failed. */
  readonly log: (line: string) => void;
  /**
   * Replaces Steam's OpenID address, for a test's Steam fake: a URL in its canonical form with no
   * user, query or fragment, `https:`, or `http:` whose parsed hostname is `localhost`,
   * `127.0.0.1` or `[::1]`. Anything else throws a `TypeError` when the step is built.
   */
  readonly endpoint?: string;
  /** Whole epoch seconds; default the system clock. */
  readonly now?: () => number;
  readonly timeoutMs?: number;   // default 5000
}): SteamStep;
```

`complete(reply, expected)` runs these checks in order; the first that fails ends it. Checks 1 to 8
read only the reply; nothing is sent to Steam for a reply that fails one.

1. **Shape.** No `openid.*` name appears twice. `openid.ns` is the OpenID 2.0 namespace.
   `openid.mode` is `id_res` (a `cancel` or `error` is refused).
2. **State.** The reply has exactly one `state`, equal to `expected.state` (constant-time).
3. **Endpoint.** `openid.op_endpoint` is exactly the endpoint this step sends players to.
4. **Return address.** `openid.return_to` is exactly `expected.returnTo`.
5. **Claimed id.** `openid.claimed_id` matches `^https://steamcommunity\.com/openid/id/(\d{17})$`
   (ASCII digits) and `openid.identity` is the same string. The capture is the SteamID.
6. **Signed fields.** `openid.signed` is a comma list with no name twice that holds at least
   `op_endpoint`, `claimed_id`, `identity`, `return_to`, `response_nonce` and `assoc_handle`; every
   name it lists is a parameter of the reply. `openid.sig` is present. (Steam's own list is
   `signed,op_endpoint,claimed_id,identity,return_to,response_nonce,assoc_handle`: it names
   `signed` itself and neither `ns` nor `mode`.)
7. **Nonce form and age.** `openid.response_nonce` is `YYYY-MM-DDTHH:MM:SSZ` followed by up to 235
   visible ASCII characters, its time a real UTC instant with `|now - time| <= 300`.
8. **Steam's word.** One `POST` to the endpoint, `application/x-www-form-urlencoded`: `openid.ns`,
   `openid.mode=check_authentication`, `openid.signed`, `openid.sig` and each field `signed` lists,
   with the value the reply carried and each name once (a list that names `signed`, `sig` or `ns`
   adds no second copy; `mode`, if listed, still goes as `check_authentication`). A parameter the
   list does not name is not sent. Never to an address the reply names. A timeout over the whole exchange, no redirect followed, at most
   64 KiB read, never retried. The answer is read as `key:value` lines: status `200` with exactly
   one `is_valid` line, `is_valid:true` → valid; `is_valid:false` → refused; anything else (a
   timeout, no connection, another status, a body with no or two `is_valid` lines, any other
   value) is Steam not answering → `unavailable`, with one log line
   (`account-service: steam openid check failed reason=<timeout|unreachable|status|malformed>[ status=<n>]`).
   No line and no error holds anything of the reply or of Steam's answer.
9. **Nonce seen once.** The nonce is recorded under the SHA-256 of its whole text (model
   `SteamNonce`) with the lifetime `time + 301 - now` seconds, so the record is still found in the
   last second check 7 admits the nonce (the store finds a record while `expires_at > now`). The
   step's `now` and the store's clock are one clock: a test that moves one moves both. A nonce already recorded, or being recorded by a parallel
   request, is refused. Recorded only after Steam vouched for the reply, so the records grow with
   real Steam sign-ins and nothing a caller makes up is stored. The store has no insert-if-absent
   and awaits sit between its read and write, so the step holds the nonces it is recording in a
   set: of N parallel completions of one reply exactly one passes (one instance by design).
10. **The decision.** `entitlement(steamId)`: entitled → `{ kind: 'signed-in', sub }` with `sub`
    from `steamSubject(parseSteamId(capture))`, the function the ticket grant uses; `denied` or `not-owned` → `not-owned`; `unavailable` → `unavailable`.
    A rejection of `entitlement` or of the store propagates.

`account(sub)`: a subject that is not `steam:<17 digits>` → `undefined`. Otherwise the entitlement
source decides: entitled → `{ sub, entitled: true }`; `denied` / `not-owned` → `{ sub, entitled:
false }` (the provider then refuses and revokes the chain); `unavailable` → **rejects** with the
decision's error, so an outage of Steam's is a `500` that revokes nothing (acs-8 note n5).

### `src/interactions/router.ts`

```ts
export type SteamSignInOutcome =
  | { readonly kind: 'signed-in'; readonly sub: string }
  | { readonly kind: 'not-owned' }
  | { readonly kind: 'refused' }
  | { readonly kind: 'unavailable' };

export interface SteamStep {
  readonly kind: 'steam';
  loginUrl(returnTo: string): string;
  complete(
    reply: URLSearchParams,
    expected: { readonly returnTo: string; readonly state: string },
  ): Promise<SteamSignInOutcome>;
  account(sub: string): Promise<Account | undefined>;
}

/** A dev profile with Steam configured: the password form, and the Steam step beside it. */
export interface PasswordAndSteamStep {
  readonly kind: 'password-and-steam';
  readonly password: PasswordStep;
  readonly steam: SteamStep;
  account(sub: string): Promise<Account | undefined>;
}

export type SignInStep = PasswordStep | SteamStep | PasswordAndSteamStep;

export function signInStepFor(
  config: Pick<Config, 'signIn' | 'issuer'>,
  adapter: (model: string) => Adapter,
  steam?: {
    readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
    readonly log: (line: string) => void;
    readonly endpoint?: string;
  },
): SignInStep | undefined;

export function steamCallbackPath(uid: string): string;   // `/interaction/<uid>/steam`
```

- `signInStepFor`: `dev-password` without `steam` → the password step; `dev-password` with
  `steam` → a `PasswordAndSteamStep` of the two, whose `account(sub)` gives a `steam:<17 digits>`
  subject (`steamIdOfSubject`) to the Steam step and every other to the password step; `steam`
  with `steam` → the Steam step; `steam` without → `undefined` (no step, nothing issued, as today).
- `interactionUid(path)` also answers the uid of `/interaction/<uid>/steam`, so `provider.ts`
  routes the callback here unchanged.
- **`GET /interaction/<uid>`**: as in "The Steam round trip", 1. A Steam-only step answers `POST`
  there with `405` (`allow: GET`).
- **`/interaction/<uid>/steam`**: without a Steam step `404`; a method other than `GET` `405`;
  no live sign-in → the ended page, `400`, and the step is not asked. A sign-in whose result is
  already stored (a reload after success) → `303` to the same resume address, the step not asked.
  Otherwise **one reply is decided per sign-in at a time**: the router keeps the decisions in
  flight by uid, claimed before the first `await` after the live sign-in is found; a request that
  arrives for a uid whose decision is in flight asks nothing and gets that decision's answer.
  The decision reads `checkedAt = floor(now / 1000)`, then `steam.complete(query, expected)`:

  | Outcome | Answer |
  |---|---|
  | `signed-in` | a Grant for `sub` and the client with scope `openid`; the login result `{ accountId: sub, remember: false, ts: checkedAt }`; `303` to the resume. From there acs-2's machinery: code, PKCE, refresh |
  | `not-owned` | `403`, the not-owned page; no grant; the sign-in stays open (as after a password's not-owned) |
  | `refused` | the sign-in is ended: its record is destroyed; `400`, the ended page |
  | `unavailable` | the sign-in is ended: its record is destroyed; `503`, the unavailable page |
  | the step rejects | `500` plain text with nothing of the error (the router's existing catch) |

  Ending the sign-in on `refused` and `unavailable`, with one decision in flight per sign-in, is
  what bounds calls to Steam: one sign-in started can cause at most one `check_authentication`
  that does not end in a valid reply, however many replies arrive together, and sign-ins started
  are capped (20,000 per ten minutes). A reply for an ended sign-in costs nothing. It also keeps a
  double load of one reply from ending a sign-in that succeeded: Steam says `is_valid:true` once,
  so without it the second load would be refused and destroy the record the first just completed.

### `src/interactions/pages.ts`

- `signInPage({ action, notice?, steam? })`: with `steam` (Steam's login address) the page also
  holds one link to it, HTML-escaped. Without it the bytes are what they are today.
- `unavailablePage()`: Steam could not be asked; go back to the game and sign in again later.
- `PAGE_HEADERS` unchanged: the policy has no `form-action` or `navigate-to`, so the link
  navigates; `referrer-policy: same-origin` sends Steam no referrer.

### `src/server.ts` (widened)

`startServer` builds the entitlement source once when Steam is configured and gives it to both the
ticket grant and `signInStepFor(config, store.adapter, { entitlement, log, endpoint })`, where
`endpoint` is `<options.steamBaseUrl>/openid/login` when a test moves the Steam origin and absent
otherwise. `/attest` and the world routes keep asking `signIn.account(sub)`, which now answers a
`steam:` subject from the entitlement source (closes residual R-acs-9-NOTEE1079A).

### `src/claims.ts`, `src/provider.ts`

No change: `accountClaims` supplies both claims for any subject, and `findAccount` asks whatever
step it is given.

### Decision: a password reset and a `steam:` subject

A Steam player has no password with this service, so nothing can be reset: the `Account` the Steam
step answers carries no `passwordChangedAt`, and `findAccount` reads its absence as never reset.
The router still stamps every Steam sign-in's `ts` with the second its reply's check began, so
every code and refresh token carries `authTime` and `findAccount`'s rule (a token with no
`authTime` is refused) holds for every subject with no special case. What ends a Steam player's
chain is the entitlement source at each issuance (ownership gone, or the deny-list) and the reuse
of a spent token. A password account's reset revocation is untouched: the password branch of the
router and `devPasswordStep` are not edited. Stated in the `Account` and `SteamStep` comments;
no `docs/DECISIONS.md` entry (nothing here constrains later work beyond what the code states).

### `test-util/steamStub.ts` (widened; the tester's)

The same listener also fakes Steam's OpenID endpoint at `/openid/login`:

```ts
export type SteamStubMethod = 'AuthenticateUserTicket' | 'CheckAppOwnership' | 'CheckAuthentication';
export interface SteamStubRequest {
  // … as today, plus:
  /** The request body as text; empty for a request with none. */
  readonly body: string;
}
export interface SteamStub {
  // … as today, plus:
  /** `<url>/openid/login`. */
  readonly openIdEndpoint: string;
  /**
   * The address Steam sends the browser to after `steamId` signed in for `loginUrl`, a
   * checkid_setup address of this stub: its return_to with a positive assertion appended, signed
   * by this stub. `change` replaces assertion fields (named without `openid.`) before signing, so
   * a changed reply is still one this stub answers `is_valid:true` for; the browser is still sent
   * to the request's own return_to. Throws for a `loginUrl` Steam would not accept.
   */
  openIdReply(loginUrl: string, steamId: string, change?: Readonly<Record<string, string>>): string;
  /** With `true`, an assertion is valid at its first check only, as at Steam. Default: every check. */
  refuseReplayedAssertions(on: boolean): void;
}
```

`POST /openid/login` with `openid.mode=check_authentication` answers as measured: `200`,
`text/plain;charset=utf-8`, `ns:http://specs.openid.net/auth/2.0\nis_valid:<true|false>\n`; `true`
exactly when no parameter is posted twice and `openid.sig` is this stub's signature over the
fields `openid.signed` lists as posted. An assertion's `signed` list is Steam's:
`signed,op_endpoint,claimed_id,identity,return_to,response_nonce,assoc_handle`.
`respondNext('CheckAuthentication', …)` queues a fault for the next such request.

## Not built, each with its reason (recorded as notes at close)

1. **`docs/account-service.md`** (refused, above): follow-up with a residual row.
2. **A budget on ownership checks** (production only; acs-8 note n5): a browser sign-in is about
   three `CheckAppOwnership` calls (the step's decision, then `findAccount` at the resume and at
   the code exchange), every refresh is one, and a player who is not entitled keeps the sign-in
   open and can go round through Steam again. One signed-in owner looping a refresh can spend the
   publisher key's daily allowance. A dev profile never asks Steam, and `production` cannot start
   in this build; the limit (per SteamID, or a short cache) is an operator trade-off for acs-11.
3. **Parallel refreshes of one token** (acs-2 note n5): with a real HTTP call inside `account`, two
   refreshes presented together can both pass the provider's `consumed` test. Production only; the
   fix is an atomic consume in the store or a re-read in `findAccount`, neither in this slice's
   files. Follow-up for acs-11.
4. **A limit per source address on Steam replies**: the router is given no source address (the
   provider's handler strips forwarding headers first), as for the password form
   (R-acs-2-NO-PER-ADDRESS-LIMIT). The per-sign-in bound above stands in.
5. **A cap on `check_authentication` calls in flight, or a global budget**: as for the ticket
   grant (acs-9 note n5), a global cap turns one caller's flood into every player's refusal; the
   operator's call.
6. **An error redirect to the game client when a sign-in ends** (`access_denied` through the
   provider): the client's sign-in screen has no branch for it, and the password step's not-owned
   answer is a page too.
7. **A state per attempt, held in its own cookie**: the code a planted sign-in would yield is
   refused by the game client's own `state` and PKCE verifier, and the password step is tied to
   its browser by the same one cookie.
8. **A live sign-in through Steam itself**: needs a person at a browser signed in at Steam.

## Tests (tester-owned)

- `test-util/steamStub.ts`: the OpenID fake above.
- `src/interactions/steamOpenId.test.ts` (new): `steamOpenIdStep` against the stub and fakes: each
  check alone, the order, the nonce window on both sides, parallel completions, `account`, the log.
- `src/interactions/pages.test.ts` (appended): the Steam link and the unavailable page.
- `src/interactions/router.test.ts` (appended): the router with a scripted Steam step: the redirect
  and its `return_to` / state, the callback's answers, what ends a sign-in, the 404/405 rows.
- `src/interactions/flow.integration.test.ts` (appended): the whole sign-in over HTTP with the
  stub: code, token, refresh, the entitlement re-read (dev flag, deny-list, production ownership),
  an outage at refresh, the same `sub` as the ticket grant, each failed check end to end.
- `src/server.test.ts` (appended): `startServer` on `local-dev` with and without
  `MR_STEAM_APP_ID`: the form alone, the form with the Steam link, a Steam sign-in decided by the
  admin flag alone, `/attest` or a world ticket for a `steam:` subject.

Gate ids are the trailing token of a test title (` acs-10.N`).

## Acceptance ledger

Each CHECK runs the five test files whole with the JSON reporter and prints one verdict line:
`acs-10.N:GREEN tagged=<n> files=5 tests=<p> of <t>`.

## Order of work

1. Plan review (reviewer + red-team on this file; `/simplify` pass); checkpoint.
2. Testers (opus), two at once on disjoint files; the orchestrator proves red.
3. Implement: `steamOpenId.ts`, `router.ts`, `pages.ts`, `server.ts`; targeted typecheck, vitest,
   biome.
4. Lens batch: reviewer, red-team (the OpenID verification), `/simplify`, verifier. No reducer or
   game-core is touched, so no reducer-security-auditor or desync-guard.
5. `just ci`, `mr-gates check`, notes, comment scan, PR.

## Plan review, 2026-11-27 (reviewer + red-team on this file; `/simplify` pass)

Taken:
- One decision in flight per sign-in, shared by replies that arrive together (reviewer MUST 1 and
  2, red-team 1): parallel made-up replies cost one call to Steam, and a double load cannot end a
  sign-in that succeeded.
- The nonce record lives `time + 301 - now` seconds, and the step and the store share one clock
  (reviewer 3, red-team 5).
- The reused-nonce path is named for the tests (reviewer 4): at the step, the same reply
  completed twice; end to end, a reply answered not-owned, the player then flagged entitled, and
  that reply (or a new one signed over the same nonce) presented again on the same sign-in.
- The forwarded parameters are a set, one value per name (red-team 3); the stub signs Steam's own
  `signed` list and answers `is_valid:false` to a duplicated parameter.
- The stub records a request's body, and `CheckAuthentication` joins its fault queue (reviewer 6).
- The subject comes from `steamSubject(parseSteamId(…))` (reviewer 8); the combined step is built
  inside `signInStepFor`, with no exported combinator (reviewer 9, `/simplify`); the `endpoint`
  override has its own parsed-hostname check (reviewer G, red-team 6).
- The capped read and the timeout test of `steam/webApi.ts` are reused, not copied (reviewer 5):
  the file is widened for two `export`s when the import fails to compile.
- "Not built" 2 covers the sign-in path too (reviewer 7).
- The red-team's twenty-one wrong-implementation shapes go into the tester brief.

Answered:
- acs-10.3's "revoke any chain" (reviewer Q13): a player refused at sign-in is issued nothing, and
  a chain that player holds from an earlier sign-in is revoked when it is next presented, since
  every issuance asks the entitlement source. The store has no index by subject, and acs-2.2 and
  acs-2.5 read the same way.
- A refund between Steam's reply and the resume (red-team 4): the resume starts a new sign-in
  under a new uid, which holds no stored result, so the next reply is decided afresh and ends
  not-owned. No loop. The unused Grant is inert, as after the password step's same race.

Not taken, each with its reason: "Not built" 5 (reviewer 1, second half), 6 (reviewer Q14) and 7
(red-team 2); a 303 to the resume on `GET /interaction/<uid>` after a stored result (reviewer 12:
a back-button nicety on a path that already works).
