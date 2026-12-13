# acs-10 — tester brief

You write the gating tests for slice `acs-10` of Monster Realm's account service: Steam's OpenID 2.0
sign-in as a browser sign-in step in front of our `oidc-provider` issuer. You do not implement the
feature. Everything you write goes under the slice worktree:

`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/acs-10`

(`WT` below; paths are relative to `WT/account-service/` unless they start with `/`). The package
exists with `node_modules` installed (`oidc-provider` 9.15.1, `jose` 6.2.18, `vitest` 4, TypeScript
7, Node 24.22.3; no new dependency may be added, and `fast-check` is not installed). You have no
shell: I run everything, prove each red, and report back. Write code that typechecks under the
package's `tsconfig.json` (strict, `noUnusedLocals`, `noUnusedParameters`, `erasableSyntaxOnly`,
`verbatimModuleSyntax`: use `import type` for types; relative imports carry `.ts`) and is clean
under biome (single quotes, semicolons, 100 columns, 2 spaces; in test files a non-null `!` is
allowed; write it formatted).

**The red state.** `src/interactions/steamOpenId.ts` does not exist; `router.ts` has no Steam step,
`pages.ts` no Steam link and no unavailable page, `startServer` wires no Steam step, and the stub
fakes no OpenID endpoint. `steamOpenId.test.ts` (new) may import `./steamOpenId.ts` statically: it
fails whole until the module lands. **An appended file must never import `./steamOpenId.ts`
statically** (a missing file fails every existing test of that file): build steps through
`signInStepFor` (it exists in `router.ts` today with two parameters, so a call with the third fails
on behaviour, test by test), or script a fake step. A named import that an existing module does not
export yet (`unavailablePage` from `pages.ts`) is fine: under vitest it is `undefined` until the
implementer lands it, and only the tests that use it fail.

Three testers run at once on disjoint files. **Your prompt says which you are (A, B or C); write
only the files your part lists.** Read the whole brief either way: the contracts are shared, and
B and C call the stub members A writes, exactly as the contract below spells them.

## Read first

- The spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-account-service.spec.md`,
  section `### acs-10` (its Contract and criteria acs-10.1 to acs-10.5), the defaults
  `decision-defaulted:steam-dev`, `subjects`, `token-lifetimes`, and "Risks / flags".
- The plan (the design these contracts come from):
  `/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-acs-10-plan.md`.
- What the slice is built from (do not edit any of these): `src/interactions/router.ts`,
  `src/interactions/pages.ts`, `src/provider.ts` (`createAccountProvider`, `registerClient`,
  `findAccount`), `src/server.ts` (`startServer`, `steamEntitlement`), `src/steam/ownership.ts`
  (`steamEntitlementSource`, `SteamEntitlement`, `SteamId`, `parseSteamId`, `steamSubject`),
  `src/denyList.ts`, `src/steam/webApi.ts` (`createSteamWebApi`, `SteamApiError`),
  `src/grants/steamTicket.ts`, `src/store/sqliteAdapter.ts`, `src/claims.ts`.
- `test-util/steamStub.ts`, whole, with its header comment. Every test that needs Steam uses it,
  and no test reaches Steam.
- The file you append to, whole, before you add to it; reuse its helpers and do not change an
  existing test or helper (add new helpers beside them).

## Doctrine (binding)

`/home/mdrewt/.claude/harness/standards/testing-tdd.md`. The parts that bind here:

- A test executes code. It never reads hand-written source, config, recipes or docs as text, never
  checks another check, never pins prose: do not assert the wording of a page, an error text or a
  log line. Assert structure (status numbers; headers; which page function's bytes a body equals;
  which parameters a URL has), equality or inequality between two outputs, the presence of a datum
  that must be there and the absence of a value that must not appear. Do not write tests whose
  subject is the stub itself.
- Deterministic: no fixed ports (listen on port 0), no dependence on test order, no sleeping for a
  result, injected or faked clocks (`vi.useFakeTimers({ toFake: ['Date'] })` moves the store, the
  step and the stub together). Temp files go under `mkdtempSync(join(tmpdir(), 'acs10-'))` and are
  removed in `afterEach`. Every server, store and stub opened is closed in `afterEach`.
- Test names lead with the behaviour they prove. **A gate id is the last token of the title of
  each test that carries a gate**, written exactly ` acs-10.N` (for example
  `test('a reply that names another endpoint ends the sign-in acs-10.2', …)`): the acceptance
  ledger selects passed tests whose full name ends with that token, and fails on any failed,
  skipped or todo test in the five files. Tests that carry no gate get no id. With `test.each`,
  put the id at the end of the title template.
- Tests earn their place by protecting something: who gets a code, that a reply which fails one
  check gets nothing, that nothing is sent to Steam that need not be, what ends a chain.
- **Numbers and names the spec or the contract states are written as literals in the tests**: the
  nonce window 300 seconds, the claimed-id form `https://steamcommunity.com/openid/id/<17 digits>`,
  the subject form `steam:<17 digits>`, `https://steamcommunity.com/openid/login`, the namespace
  `http://specs.openid.net/auth/2.0`, a code's 60 seconds, an ID token's 3600. Do not import
  `STEAM_NONCE_WINDOW_SECONDS` to compute a boundary: write 300.
- Write assertions that a wrong implementation fails, not only a missing one. The cheapest wrong
  implementations for this slice (from the plan's red-team); make sure a test of yours fails each
  that falls in your files:
  1. no single decision per sign-in: N parallel callbacks for one uid each ask the step (and each
     send a `check_authentication`);
  2. a refused duplicate destroying a sign-in that another reply completed;
  3. a nonce recorded before Steam was asked, or never freed when Steam gave no answer or the
     entitlement source threw (a valid reply is then burned by an outage);
  4. a nonce checked and recorded with awaits between and no guard: two parallel completions of
     one reply both sign in;
  5. the first (or last) of two `openid.claimed_id`, `openid.return_to`, `openid.sig` or `state`
     values read, instead of the duplicate refused;
  6. `return_to` compared with `startsWith` / `includes` / after dropping the query: a prefix, a
     trailing `&x=1`, another uid with the same state, another scheme, host or port must each fail;
  7. the claimed-id pattern unanchored or multiline: a trailing newline, 16 or 18 digits, fullwidth
     digits, `http://`, `www.`, a trailing slash, a prefix before `https`; or `identity` not
     compared with `claimed_id`;
  8. `op_endpoint` compared by host or suffix, or the `check_authentication` POST sent to the
     address the reply names (a reply naming a second listener must reach neither listener);
  9. checks of the reply itself run only after Steam was asked: every reply that fails a check of
     its own must leave the stub with zero `/openid/login` requests;
  10. Steam's answer read with `includes('is_valid:true')` or an unanchored pattern:
      `is_valid:true\nis_valid:false\n`, `is_valid:false\nis_valid:true\n`, `xis_valid:true\n`,
      `is_valid: true\n`, `is_valid:true\r\n`, `is_valid:TRUE\n`, a body with no `is_valid`, a
      missing `ns` line, an `ns` of another value must none of them sign anybody in;
  11. `is_valid:true` accepted from a status that is not 200, a redirect followed, a body read
      without a cap (70 KiB), a body that never ends, no answer at all: each is "Steam gave no
      answer", never a sign-in and never a plain refusal;
  12. a `signed` list missing one of the six required names accepted; a name listed in `signed`
      and absent from the reply accepted; a parameter outside `signed` forwarded to Steam;
      `openid.signed` posted twice; `mode` forwarded as `id_res`;
  13. the nonce time read with `Date.parse` (accepts `2026-02-30`, a missing `Z`, a lower-case
      `z`, an offset), or the window wrong by one on either side, or the record gone in the last
      second the nonce is still accepted, or two nonces with the same time treated as one;
  14. the state compared as the uid itself, or made from a key that changes per request (two looks
      at one sign-in must give one state), or equal across two sign-ins;
  15. `account()` answering `entitled: false` when Steam gave no answer (an outage would revoke
      every chain), or treating `steam:1` or `steam:<18 digits>` as a Steam subject;
  16. the `endpoint` override checked with `startsWith('http://localhost')`
      (`http://localhost.evil.test/openid/login` must be refused);
  17. the dev page built with an unescaped address; a Steam-only step answering a POST with 200;
  18. a dev profile's Steam sign-in asking Steam about ownership, or entitled by anything but the
      admin flag;
  19. a Steam sign-in whose tokens carry no `authTime`, or the resume's time instead of the second
      the reply was checked.
  One assertion per behaviour beats one long test whose first `expect` hides the rest.

### Two repository scanners read test files too

- `scripts/check-secrets.mjs` (in `just ci`) fails any line matching
  `/(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']/i`. So **never write a quoted literal of
  8 or more characters after a name ending in `password`, `secret`, `apikey` or `api_key`** on one
  line with `:` or `=` between them: `MR_STEAM_WEB_API_KEY: 'some-long-literal'` fails it. Use the <!-- gitleaks:allow -->
  stub's own key (`{ MR_STEAM_WEB_API_KEY: stub.key }`), a value from `randomBytes`, or a variable.
  Remote CI also runs gitleaks: a fake secret is `stub.key`, comes from `randomBytes`, or starts
  with `INTERNAL_SECRET_`.
- The comment scan flags a criterion id in a comment (ids belong only at the end of a test title),
  a slice id in a comment, and history words in comments: "no longer", "the old", "used to", "was",
  "previously", "now". Comments state what the code does, in the present tense.

## The criteria (verbatim from the spec)

- **acs-10.1:** WHEN an entitled Steam player completes the flow against the stub, THE SYSTEM SHALL return a code exchangeable for the same token shape as acs-2.1 with `sub` `steam:<steamid64>`.
- **acs-10.2:** WHEN Steam's reply fails any one of the checks in the contract (each tested alone: `is_valid:false`, another endpoint, another `return_to`, a mismatched state, a malformed claimed id, a reused nonce), THE SYSTEM SHALL end the sign-in with no code and no account.
- **acs-10.3:** WHEN the Steam player is not entitled, or a refresh finds them no longer entitled or on the deny-list, THE SYSTEM SHALL issue nothing and revoke any chain.
- **acs-10.4:** WHEN the same player signs in through the ticket grant and through the browser, THE SYSTEM SHALL issue tokens with the same `sub`.
- **acs-10.5:** WHEN a dev profile without Steam enabled serves the sign-in step, THE SYSTEM SHALL offer the password form alone; with Steam enabled it SHALL offer both, and a Steam sign-in there SHALL be entitled only by the dev flag.

How two of them read here: acs-10.3's "revoke any chain" is about the chain presented (a player
refused at sign-in is issued nothing; a refresh that finds the player not entitled or denied is
refused and every record of that sign-in's grant goes). acs-10.2's "no account": nothing is stored
for the player (no Grant, no code, no `SteamNonce` record for a reply Steam did not vouch for).

## Contracts

Everything below is what the implementer will build. Names, signatures and shapes are fixed.

### The Steam round trip

- **Our callback** for the sign-in `<uid>` is `<origin>/interaction/<uid>/steam?state=<state>`,
  where `<origin>` is the issuer's origin. That exact string is the `return_to` sent to Steam.
- **The interaction's state** is 43 base64url characters (an HMAC-SHA256 of the uid under a key the
  router makes when it is built). It is the same for every look at one sign-in, differs between two
  sign-ins, and is not the uid.
- **Steam's login address** for a sign-in is `<endpoint>?` followed by exactly these six
  parameters: `openid.ns` = `http://specs.openid.net/auth/2.0`, `openid.mode` = `checkid_setup`,
  `openid.return_to` = our callback, `openid.realm` = the issuer's origin, `openid.identity` and
  `openid.claimed_id` both `http://specs.openid.net/auth/2.0/identifier_select`. `<endpoint>` is
  `https://steamcommunity.com/openid/login` unless a test moves it.
- **Steam's reply** is a `GET` of the callback with Steam's parameters appended:
  `…/interaction/<uid>/steam?state=<state>&openid.ns=…&openid.mode=id_res&openid.op_endpoint=…&openid.claimed_id=…&openid.identity=…&openid.return_to=…&openid.response_nonce=…&openid.assoc_handle=…&openid.signed=…&openid.sig=…`.

### `test-util/steamStub.ts` (tester A extends it; B and C call it)

Everything the file does today stays byte-compatible for its existing users. Added:

```ts
export type SteamStubMethod = 'AuthenticateUserTicket' | 'CheckAppOwnership' | 'CheckAuthentication';

export interface SteamStubRequest {
  // … as today, plus:
  /** The request body as text; empty for a request with none. */
  readonly body: string;
}

export interface SteamStub {
  // … as today, plus:
  /** `<url>/openid/login`: the fake of Steam's OpenID endpoint. */
  readonly openIdEndpoint: string;
  /**
   * The address Steam sends the browser to once `steamId` signed in for `loginUrl`, a
   * checkid_setup address of this stub: the request's return_to with a positive assertion
   * appended (`&` when return_to has a query, `?` when not), signed by this stub. `change`
   * replaces assertion fields, named without `openid.`, before signing, so a changed reply is
   * still one this stub answers `is_valid:true` for; the browser is still sent to the request's
   * own return_to. Throws for a `loginUrl` Steam would not accept.
   */
  openIdReply(loginUrl: string, steamId: string, change?: Readonly<Record<string, string>>): string;
  /** With `true`, an assertion is valid at its first check only, as at Steam. Default: at every check. */
  refuseReplayedAssertions(on: boolean): void;
}
```

- `openIdReply` accepts a `loginUrl` only when its origin and path are `openIdEndpoint`, each of
  the six parameters above appears exactly once, `openid.ns`, `openid.mode`, `openid.identity` and
  `openid.claimed_id` have the values above, `openid.realm` is a bare origin, and
  `openid.return_to` is a URL of that origin. Otherwise it throws.
- The assertion's fields: `ns` the namespace; `mode` `id_res`; `op_endpoint` `openIdEndpoint`;
  `claimed_id` and `identity` both `https://steamcommunity.com/openid/id/<steamId>` (that literal
  host, whatever address the stub listens on); `return_to` the request's; `response_nonce` the
  current time (`new Date()`, so a faked clock moves it) as `YYYY-MM-DDTHH:MM:SSZ` followed by
  random base64 characters; `assoc_handle` a digit string; `signed` exactly
  `signed,op_endpoint,claimed_id,identity,return_to,response_nonce,assoc_handle` (Steam's own
  list: it names `signed` itself and neither `ns` nor `mode`); `sig` the base64 of an HMAC-SHA1,
  under a key made per stub, over `name:value\n` for each name `signed` lists, in order.
  `change` may name any field but `sig` (`ns`, `mode` and `signed` included); the signature is
  made after the changes, over what the changed `signed` lists.
- `POST /openid/login` (any other method: `405`). The body is read as
  `application/x-www-form-urlencoded` and recorded in `requests` (`path` `/openid/login`,
  `body` the text). A queued `CheckAuthentication` fault is played first. A body whose
  `openid.mode` is not `check_authentication`: `400`. Otherwise `200`,
  `Content-Type: text/plain;charset=utf-8`, body exactly
  `ns:http://specs.openid.net/auth/2.0\nis_valid:true\n` or `…is_valid:false\n` (the shape Steam
  answered live on 2026-11-27). `true` exactly when: no parameter name appears twice in the body;
  `openid.sig` is the signature this stub computes over the fields the posted `openid.signed`
  lists, with the posted values; and, with `refuseReplayedAssertions(true)`, this signature has
  not been answered `true` before.
- The header comment states the OpenID part beside the Web API part. `respondNext`'s kinds work
  for `CheckAuthentication` as for the other two (a `body` fault needs its `content-type` given:
  the default is JSON).

### `src/interactions/steamOpenId.ts` (new)

```ts
import type { Adapter } from 'oidc-provider';
import type { SteamEntitlement, SteamId } from '../steam/ownership.ts';
import type { SteamStep } from './router.ts';

export const STEAM_OPENID_ENDPOINT = 'https://steamcommunity.com/openid/login';
/** How far a reply's nonce time may be from this service's clock, and how long a nonce is remembered. */
export const STEAM_NONCE_WINDOW_SECONDS = 300;

export function steamOpenIdStep(options: {
  /** The service's own origin: the realm Steam shows the player. */
  readonly realm: string;
  /** The account store: a seen nonce is a record of it (model `SteamNonce`). */
  readonly adapter: (model: string) => Adapter;
  /** The profile's entitlement source (`steamEntitlementSource`). */
  readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
  /** Receives one line per exchange with Steam that failed. */
  readonly log: (line: string) => void;
  /** Replaces Steam's OpenID address, for a test's Steam fake. */
  readonly endpoint?: string;
  /** Whole epoch seconds; default the system clock. */
  readonly now?: () => number;
  /** For the one request to Steam, over the whole exchange; default 5000. */
  readonly timeoutMs?: number;
}): SteamStep;
```

- **`endpoint`** must be a URL in its canonical form with no user, password, query or fragment,
  whose scheme is `https:`, or `http:` with the parsed hostname `localhost`, `127.0.0.1` or
  `[::1]`. Anything else throws a `TypeError` when the step is built.
- **`loginUrl(returnTo)`**: Steam's login address as above, with `openid.return_to` = `returnTo`
  and `openid.realm` = `realm`. Pure.
- **`complete(reply, expected)`**: `reply` is the callback's whole query; `expected` is
  `{ returnTo, state }`. The checks run in this order and the first that fails ends it. Checks 1
  to 7 read only the reply: a reply that fails one sends **nothing** to Steam and stores nothing.
  1. No `openid.*` name appears twice. `openid.ns` is the namespace. `openid.mode` is `id_res`
     (`cancel`, `error`, anything else: refused).
  2. The reply has exactly one `state`, equal to `expected.state`.
  3. `openid.op_endpoint` is exactly the endpoint this step sends players to.
  4. `openid.return_to` is exactly `expected.returnTo`.
  5. `openid.claimed_id` matches `^https://steamcommunity\.com/openid/id/(\d{17})$` (ASCII digits,
     the whole string) and `openid.identity` is the same string. The capture is the SteamID.
  6. `openid.signed` is a comma list with no name twice that holds at least `op_endpoint`,
     `claimed_id`, `identity`, `return_to`, `response_nonce` and `assoc_handle`; every name it
     lists is a parameter of the reply; `openid.sig` is present and not empty.
  7. `openid.response_nonce` is `YYYY-MM-DDTHH:MM:SSZ` (a real UTC instant, an upper-case `T` and
     `Z`) followed by 0 to 235 visible ASCII characters, with `|now - time| <= 300`.
  8. One `POST` to the endpoint, `Content-Type: application/x-www-form-urlencoded`, whose body
     holds each of these names once: `openid.ns`, `openid.mode` = `check_authentication`,
     `openid.signed`, `openid.sig`, and `openid.<name>` for each name `signed` lists, with the
     value the reply carried (a listed `mode` still goes as `check_authentication`). No other
     parameter. Never retried, no redirect followed, at most 64 KiB of the answer read.
     The answer counts only with status `200` and a body in OpenID's key-value form (every line
     `key:value` ended by `\n`, no key twice) whose `ns` is the namespace and whose `is_valid` is
     `true` or `false`; other keys are ignored. `is_valid:true` → go on. `is_valid:false` →
     refused. **Anything else is Steam not answering → `{ kind: 'unavailable' }`**: a timeout, no
     connection, another status, a redirect, a body over the cap, a body that is not that form.
  9. The nonce is recorded once Steam said `is_valid:true`. A nonce already recorded, or being
     recorded by a completion running in parallel, is refused. The record lives until the nonce's
     time is more than 300 seconds old (so it is still found in the last second check 7 admits it).
  10. `entitlement(steamId)` with the captured SteamID: entitled → `{ kind: 'signed-in', sub:
      'steam:' + steamId }`; not entitled with reason `denied` or `not-owned` → `{ kind:
      'not-owned' }`; reason `unavailable` → `{ kind: 'unavailable' }`.
  Every failed check of 1 to 7, an `is_valid:false` and a nonce seen before answer
  `{ kind: 'refused' }`: the outcome does not say which. If `entitlement` or the store rejects,
  the returned promise rejects.
- **What is stored**: one `SteamNonce` record per reply Steam vouched for, whatever the entitlement
  source then says; none for a reply that failed a check or that Steam did not answer (so the same
  reply can still be completed after an outage). Do not pin the record's id.
- **`account(sub)`**: a `sub` that is not exactly `steam:<17 ASCII digits>` → `undefined`, and the
  entitlement source is not asked. Otherwise `entitlement(steamId)`: entitled → `{ sub, entitled:
  true }` with **no `passwordChangedAt` member**; `denied` or `not-owned` → `{ sub, entitled:
  false }`; `unavailable` → the promise **rejects** (never an answer). Asked afresh at every call.
- **Log** (`options.log`): one line per exchange with Steam that failed, naming the reason, one of
  `timeout`, `unreachable`, `status` (with the status number) or `malformed`. A refusal, a valid
  reply and an `is_valid:false` write no line. No line holds anything of the reply (its `sig`,
  nonce, claimed id, state, `return_to`) or of Steam's answer. A `log` that throws or returns a
  rejected promise changes no outcome.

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
  config: { readonly signIn: 'dev-password' | 'steam'; readonly issuer: string },
  adapter: (model: string) => Adapter,
  steam?: {
    readonly entitlement: (steamId: SteamId) => Promise<SteamEntitlement>;
    readonly log: (line: string) => void;
    readonly endpoint?: string;
  },
): SignInStep | undefined;
```

- `signInStepFor`: `dev-password` without `steam` → the dev password step (`kind: 'password'`);
  `dev-password` with `steam` → `kind: 'password-and-steam'`, whose `account(sub)` gives a
  `steam:<17 digits>` subject to the Steam step and every other subject to the password step;
  `steam` with `steam` → the Steam step (`kind: 'steam'`), its realm the issuer's origin; `steam`
  without → `undefined`.
- `createAccountProvider({ …, signIn })` takes any `SignInStep` (its signature is unchanged). A
  test that scripts a step passes an object of one of the three shapes.

**`/interaction/<uid>`** (the step's page), with a live sign-in (its cookies, its uid):

| The step | `GET` | `POST` |
|---|---|---|
| `password` | `200`, exactly `signInPage({ action })` | as today |
| `password-and-steam` | `200`, exactly `signInPage({ action, steam })`, `steam` = `step.steam.loginUrl(<our callback>)` | as today, decided by `step.password` |
| `steam` | `303`, `location` = `step.loginUrl(<our callback>)`, `cache-control: no-store` | `405`, `allow: GET`; the step is not asked |

Without a live sign-in: the ended page, `400`, as today, for every step.

**`/interaction/<uid>/steam`** (the callback):

| When | Answer |
|---|---|
| the step has no Steam step (`password`) | `404`; nothing is asked or written |
| a method other than `GET` | `405`, `allow: GET` |
| no live sign-in (no cookies, another sign-in's cookies, a changed cookie, an expired or ended sign-in) | `400`, the ended page; the step is not asked, nothing is written |
| the sign-in's result is already stored (a reload after `signed-in`) | `303` to the same resume address; the step is not asked, no second Grant |
| otherwise | one decision: `complete(reply, expected)` is called once with the request's query as `URLSearchParams` and `{ returnTo: <our callback>, state }`, then by outcome: |
| → `signed-in` | one Grant for `sub` and the client with scope `openid`; `303` to `<issuer>/auth/<uid>`; the resume then gives the client its code |
| → `not-owned` | `403`, exactly `notOwnedPage()`; no Grant; the sign-in stays open (a later reply on it is decided afresh) |
| → `refused` | the sign-in is **ended**: `400`, exactly `endedPage()`; its record is gone |
| → `unavailable` | the sign-in is **ended**: `503`, exactly `unavailablePage()`; its record is gone |
| → `complete` rejects | `500` `text/plain` with nothing of the error; no Grant |

- **Ended** means: a `GET` of `/interaction/<uid>` and any further callback for it answer the ended
  page (`400`) without asking the step, and the resume at `/auth/<uid>` gives no code (no redirect
  to the client that carries `code`).
- **One decision per sign-in at a time.** While a decision for a uid is in flight, another
  callback for that uid (the same reply or another) does not ask the step: it waits and gets the
  same answer (the same status, `location` and body). So N parallel loads of one reply call
  `complete` once, and a duplicate cannot end a sign-in the first one completed.
- **The sign-in's time.** The login result carries `ts`, the epoch second read when the decision
  began (before `complete` is called). It becomes `authTime` of the code and of every refresh
  token, and `auth_time` of an ID token whose request asked for it (`max_age` or `prompt=login`),
  however late the resume.
- Every page answer carries `PAGE_HEADERS`; every redirect and text answer `cache-control:
  no-store`.

### `src/interactions/pages.ts`

```ts
export function signInPage(options: {
  readonly action: string;
  readonly notice?: 'refused' | 'locked' | 'busy';
  /** Steam's login address: with it the page also offers the Steam sign-in. */
  readonly steam?: string;
}): string;
/** Shown when Steam gave no answer: the sign-in cannot be completed for the moment. */
export function unavailablePage(): string;
```

- Without `steam`, `signInPage` returns the bytes it returns today, for every `action` and
  `notice`.
- With `steam`, the page still holds the one form (same `action`, same two inputs) and also exactly
  one `<a` element whose `href`, HTML-unescaped, is `steam`; the address is escaped (`&` as
  `&amp;`, and `"`, `'`, `<`, `>` never raw inside it). Nothing else of the page depends on it.
- `unavailablePage()` takes nothing, is byte-identical on every call, differs from the form, the
  not-owned page and the ended page, and holds nothing about any account.
- `PAGE_HEADERS` is unchanged, and every inline style of the new and changed pages is still one
  its policy admits by hash.

### `src/server.ts` (`startServer`)

Signature unchanged: `startServer(env, log?, options?: { steamBaseUrl?: string })`.

- With `MR_STEAM_APP_ID` set on a dev profile (exactly `480`), the sign-in step is
  `password-and-steam`: the page is the form with the Steam link; the Steam step's endpoint is
  `<options.steamBaseUrl>/openid/login` when the option is given (so `stub.openIdEndpoint` with
  `{ steamBaseUrl: stub.url }`) and Steam's own otherwise; its entitlement source is the
  profile's, over the store's deny-list and dev flag, the same one the ticket grant uses (on a dev
  profile only the admin command's `set-entitlement steam:<id> entitled|not-entitled`,
  `deny steam:<id>` and `allow steam:<id>` decide, each read afresh at every issuance, and Steam is
  never asked about ownership). `MR_STEAM_WEB_API_KEY` is not needed for the browser sign-in.
- Without `MR_STEAM_APP_ID` nothing changes: the form alone (`signInPage({ action })`), and
  `/interaction/<uid>/steam` is `404`.
- `/attest` and the world routes answer a `steam:` subject from the same entitlement source.
- **Always pass `{ steamBaseUrl: stub.url }` when the env has `MR_STEAM_APP_ID`.** Never start a
  server that could reach Steam.

### What does not change

`src/provider.ts` and `src/claims.ts`. The ID token of a Steam sign-in has exactly the claims
`ID_TOKEN_CLAIMS` names (`iss`, `sub`, `aud`, `mr_ent`, `iat`, `exp`), `mr_ent` `['base-game']`,
`exp - iat` 3600, signed ES256 under `/jwks`; the code lives 60 seconds, exchanges once with its
PKCE verifier, and comes with a refresh token that rotates, exactly as a password sign-in's.

## Part A — `test-util/steamStub.ts`, `src/interactions/steamOpenId.test.ts` (new), `src/interactions/pages.test.ts` (appended)

Gates in `steamOpenId.test.ts`: acs-10.2, acs-10.3 (through `account` and the `not-owned`
outcome), acs-10.4 (the subject is `steam:<steamid64>`, the form the ticket grant issues),
acs-10.5 (a dev-profile entitlement source: `steamEntitlementSource({ profile: 'local-dev', … })`
decides by the flag alone and the stub receives no `CheckAppOwnership`). Gate in `pages.test.ts`:
acs-10.5.

- **The stub** first, to the contract above, keeping every existing behaviour.
- **`steamOpenIdStep`** against the stub (`endpoint: stub.openIdEndpoint`), a store from
  `openAccountStore(':memory:')` or a temp file, a fake or real entitlement source, a clock you
  move (`vi.useFakeTimers({ toFake: ['Date'] })` moves the step's default clock, the store's and
  the stub's nonce together). Build a reply with
  `stub.openIdReply(step.loginUrl(returnTo), steamId, change?)` and pass
  `new URL(reply).searchParams` with `{ returnTo, state }` (choose `returnTo` as
  `<realm>/interaction/<some uid>/steam?state=<state>`).
  - `loginUrl`: the six parameters and nothing else; the default endpoint literal; the `endpoint`
    rule on both sides (accepted and refused forms).
  - A valid reply for an entitled player signs in as `steam:<id>`; the POST the stub received:
    its content type, each name once, exactly the names of the contract, `mode` as
    `check_authentication`, the values the reply carried (read `stub.requests[i].body`).
  - **Each check alone** (acs-10.2): for each of `is_valid:false` (a `sig` changed after signing,
    and a queued `is_valid:false` answer), another endpoint, another `return_to`, a mismatched
    state, a malformed claimed id, a reused nonce: a reply that is right in every other respect
    (use `change` so the stub still signs it) is `refused`, the entitlement source is not asked,
    and for the checks of the reply itself the stub received no `/openid/login` request and the
    store holds no `SteamNonce` record. Add the shapes of the wrong-implementation list that fall
    here (5 to 13): duplicates, `signed` games, the nonce forms and both window boundaries with
    the literal 300, the answer bodies and transport faults of 10 and 11.
  - A reused nonce, alone: the same reply completed twice; a second reply signed over the first
    one's nonce (`change: { response_nonce }`); N parallel completions of one reply (exactly one
    signs in); a replay in the last second the nonce is admitted. What spends a nonce: a reply
    Steam did not answer leaves no record, so the same reply completes once Steam answers; a
    reply Steam vouched for leaves one whatever the entitlement source then says or throws.
  - `not-owned` and `unavailable` outcomes from the entitlement source; a rejection propagating.
  - `account`: the four answers, the subject forms that are not Steam's, no `passwordChangedAt`,
    asked afresh each time.
  - The log: one line with the reason for each transport fault, none otherwise, nothing of the
    reply in any line.
- **`pages.test.ts`**: the contract's `signInPage` and `unavailablePage` rules.

## Part B — appended to `src/interactions/router.test.ts` and `src/server.test.ts`

Gates in `router.test.ts`: acs-10.1, acs-10.2, acs-10.3, acs-10.5. Gates in `server.test.ts`:
acs-10.1, acs-10.3, acs-10.4, acs-10.5.

- **`router.test.ts`**: the router through `createAccountProvider(...).handler` with scripted
  steps (as the file's `stubStep` scripts a password step): a `SteamStep` whose `loginUrl` records
  its argument and returns a fixed address built from it, whose `complete` records its arguments
  and answers from a script (including a promise the test settles, for the parallel rows) and
  whose `account` answers from a map; alone (`kind: 'steam'`) and inside a
  `password-and-steam` object beside the file's password stub. Cover every row of the two router
  tables; what `complete` is given (the query as sent, `returnTo` exactly
  `<issuer>/interaction/<uid>/steam?state=<state>`, the state's form and its rules: one per
  sign-in, another for another sign-in, not the uid); `signed-in` through the resume to a code
  for the scripted subject; **ended** in full for `refused` and `unavailable` (the page, the
  later GET, the later callback, the resume); `not-owned` leaving the sign-in open; the stored
  result's 303; one decision for N parallel callbacks (the step asked once, every answer the
  same); a duplicate that arrives after `signed-in` not ending the sign-in; `complete` rejecting;
  the password form's bytes unchanged for a `password` step and its POST still decided by the
  password step inside `password-and-steam`.
- **`server.test.ts`**: a new `describe` at the end, through `startServer(env, log,
  { steamBaseUrl: stub.url })` on `local-dev` with a client made by the admin command (as the
  file's Steam ticket block does). Without `MR_STEAM_APP_ID`: the form alone and the callback
  `404`. With `480`: the form with one link to Steam's login address at the stub, whose
  `openid.return_to` is the callback and `openid.realm` the issuer's origin; a SteamID the admin
  command entitled signs in through the browser round trip (`stub.openIdReply(<the link's
  address>, id)`, then the resume, then the code exchange) to an ID token that verifies under
  `/jwks` with `sub` `steam:<id>`; the same SteamID's ticket (`MR_STEAM_WEB_API_KEY: stub.key`,
  `stub.issueTicket(id, 'monster-realm-account')`) gets an ID token with the same `sub`
  (acs-10.4); a SteamID with no flag gets the not-owned page and no code even when
  `stub.setOwnership` says it owns the game, and the stub receives no `CheckAppOwnership`
  request across the whole run (acs-10.5); `set-entitlement … not-entitled` or `deny` after a
  sign-in makes the next refresh fail and the one after it fail too (acs-10.3). If the file's
  helpers make it a few lines, a world ticket or an attestation for the `steam:` token.

## Part C — appended to `src/interactions/flow.integration.test.ts`

Gates: all five. The whole sign-in over HTTP with the real pieces: the SQLite store, the stub, a
step from `signInStepFor(config, store.adapter, { entitlement, log, endpoint:
stub.openIdEndpoint })` with a real `steamEntitlementSource` over `denyList(store.adapter)` /
`steamAccounts(store.adapter)`, and for the `production` rows a client from `createSteamWebApi({
config: { profile: 'production', steam: { appId } }, env: { MR_STEAM_PUBLISHER_KEY: stub.key },
log, baseUrl: stub.url })` against a stub started with another app id (as
`src/grants/steamTicket.test.ts` does). The file's `world()` takes a `step` wrapper only: add a
helper beside it for a world with a Steam step, and the ticket grant where a test needs it.

- **acs-10.1**: a Steam-only step (`signIn: 'steam'`): `/auth` → the step's `303` to the stub's
  login address (assert its six parameters, `return_to` and `realm` exactly) →
  `stub.openIdReply(...)` → the callback's `303` to the resume → the code → the exchange: an ID
  token verified with `jose` against `/jwks` with exactly `ID_TOKEN_CLAIMS`, `sub`
  `steam:<id>`, `aud` the client, `mr_ent` `['base-game']`, `exp - iat` 3600, and a refresh token;
  the code's single use and 60 seconds; a refresh rotating; the stored records under their
  digests as for a password sign-in if the file's helper applies.
- **acs-10.2**, end to end, each alone: `is_valid:false`, another endpoint, another `return_to`,
  a mismatched state (the browser's `state` changed while the signed `return_to` is right),
  a malformed claimed id, a reused nonce (the path that isolates it: a reply answered
  not-owned, the player then flagged entitled, and that reply, or a new reply signed over the same
  nonce, presented again on the same sign-in). After each: no code by any continuation (the
  callback again, the step's page, the resume), no Grant row, and for the first five no
  `SteamNonce` row.
- **acs-10.3**: a player with no flag, a flag set `not-entitled`, and a denied player with an
  entitled flag each get the not-owned page, the same bytes, and nothing stored for a grant;
  after a sign-in, removing the flag and, separately, denying the player make the next refresh
  fail with every record of that grant gone, and restoring the flag or allowing the player
  revives no token of it; the same at the code exchange; on a `production` step the same when
  `stub.setOwnership` turns to not owned, to a borrowed licence (`ownersteamid` another player's),
  to a site licence; an ownership outage at a refresh (`respondNext('CheckAppOwnership', …)`) is a
  server error that revokes nothing, and the same refresh token works once Steam answers.
- **acs-10.4**: one provider with the Steam step and the ticket grant: the same SteamID through
  each gets ID tokens with one `sub`.
- **acs-10.5**: a `dev-password` step without `steam`: the form alone, the same bytes as
  `signInPage({ action })`, and the callback `404`; with `steam`: the form with the link, the
  password sign-in still working beside it, a Steam sign-in entitled by the flag alone (an owned
  licence at the stub changes nothing, and no `CheckAppOwnership` request is sent), and both
  kinds of account read from their own source at a refresh (a `dev:` subject from the password
  step, a `steam:` subject from the entitlement source).
- **The sign-in's time**: with `max_age` in the authorization request, the ID token's `auth_time`
  is the second the reply was checked, with the resume some seconds later; a Steam player's
  refresh works across a password reset of some dev account (a `steam:` subject has no password
  and reads as never reset).
- **A player who stops being entitled between Steam's reply and the resume** gets a new sign-in
  step and no code.

## What to hand back

1. The files, written into `WT`.
2. A short report: the tests added and the gate ids they carry; the wrong implementations you made
   sure fail; anything in the contracts that is ambiguous or that you think is wrong (**findings**,
   apart from the tests: a defect you believe the contract has, or a question); and anything you
   could not cover.
3. Do not weaken, delete or edit an existing test.
