# acs-8 plan — Steam checks and the ownership rule

Spec: `specs/monster-realm-v2/M-account-service.spec.md` §acs-8 (EARS acs-8.1 to acs-8.6).
Worktree: `projects/monster-realm/.claude/worktrees/acs-8`, branch `slice/acs-8`, base `origin/master` 26e1e085.
Tier: hard (a security surface: the publisher key, who is entitled). Design SSOT: game
`docs/DECISIONS.md` "Every player must own the game on Steam, for now", "The account service is our
own small OIDC issuer; Steam is the only player sign-in"; spec defaults
`decision-defaulted:ownership`, `decision-defaulted:steam-dev`, `decision-defaulted:subjects`.

## What is measured

- **Valve's partner documentation, read 2026-11-26** (`partner.steamgames.com/doc/webapi/ISteamUserAuth`,
  `/ISteamUser`, `/doc/webapi_overview`, `/webapi_overview/auth`, `/webapi_overview/responses`):
  - `GET https://partner.steam-api.com/ISteamUserAuth/AuthenticateUserTicket/v1/`, parameters `key`
    (publisher key), `appid`, `ticket` (the binary ticket as hex), `identity` ("only tickets created
    with that parameter will successfully authenticate"). "Also available for games servers via the
    https://api.steampowered.com/ domain using a Web API user authentication key. These requests are
    rate limited." Returns "the user's 64-bit SteamID if the user's ticket is valid". **No response
    or error JSON is documented.**
  - `GET https://partner.steam-api.com/ISteamUser/CheckAppOwnership/v4/`, parameters `key`
    (publisher key that owns the app), `steamid`, `appid`. Documented response fields: `ownsapp`
    (bool), `permanent` (bool; "Not true for ownership via Family Sharing, free weekends or PC Café
    program"), `timestamp` (string), `timeexpires` (string, v4), `ownersteamid` (uint64; "the true
    owner if user is accessing this app via Family Sharing. Otherwise will be the same steamID
    passed in"), `sitelicense` (bool, v2), `usercanceled` (bool, v3). **No envelope or example is
    documented.**
  - The key "can be provided either as a standard parameter or by setting the 'x-webapi-key'
    request header value". Status codes: 400 missing parameters; 401/403 "Access is denied.
    Retrying will not help"; 429 rate limited; 500 "please try again"; 503 "wait and try again
    later". On the partner host a 403 "will incur strict rate limits for the connecting IP".
- **A live run under App ID 480, 2026-11-26**, from this machine: a ticket from
  `GetAuthTicketForWebApi("monster-realm-account")` (steamworks.js 0.4.0 as app 480 against the
  Steam client on the operator's Windows host; 468 hex characters), the operator's ordinary Web API
  key from `~/.config/monster-realm/steam-dev.env`, host `api.steampowered.com`:
  - key in `x-webapi-key`, right identity: `200 application/json`,
    `{"response":{"params":{"result":"OK","steamid":"<17 digits>","ownersteamid":"<17 digits>","vacbanned":false,"publisherbanned":false}}}`;
  - the same with the key as the `key` parameter: the same answer;
  - another identity: `200`, `{"response":{"error":{"errorcode":105,"errordesc":"Identity parameter did not match"}}}`;
  - **no `identity` parameter: `200`, authenticated** (an identity-less check accepts a ticket made
    for any identity);
  - a junk hex ticket and a non-hex ticket: `200`, `{"response":{"error":{"errorcode":3,"errordesc":"Invalid parameter"}}}`;
  - another `appid`: `200`, error `102` "Ticket for other app";
  - no key: `400 text/html`;
  - the same ticket a second time: authenticated again (a ticket is not single-use).
- **The compose recipe passes settings by name** (`ops/auth/docker-compose.yml` lists each
  `MR_ACCOUNT_*`), so no `MR_STEAM_*` setting reaches a container today; `ops/auth/` is outside
  this slice.
- **`server.ts` is outside this slice**: nothing here is wired into a running server. acs-9
  (`provider.ts`) and acs-10 (`router.ts`) do that. `server.test.ts` already holds
  "local-dev with a Steam publisher key" (start refused naming the setting), which stays true.
- **Existing pins the criteria change** (`src/config.test.ts`): "production does not read Steam
  settings in this slice" (its claim stops being true); the row `MR_STEAM_WEB_API_KEY` of
  "%s refuses a Steam key setting %s" (still refused when set alone, under the new rule (d) below).
- Baseline: `just account-test`, 14 files, 878 passed and 7 skipped, about 8 s, on Node 24.22.3
  with Docker Desktop up (down, `deployment.test.ts` fails 4 on `spawnSync docker ENOENT`).

## Design

Functional core / imperative shell. The core is `steam/ownership.ts`: the licence rule and the
per-profile decision, with every effect handed in as a function. The shell is `steam/webApi.ts`
(the only code that talks to Steam and the only reader of a Steam key) and two record stores over
the account store's adapter (`denyList.ts`, the dev flag). `config.ts` says whether Steam is
configured and as which app; it never reads a key's value.

1. **Config.** `Config` gains the optional member `steam: { appId }`: present means the Steam
   sign-ins are offered. `signIn` keeps its meaning (the profile's own method), so a dev profile
   with Steam configured has `signIn: 'dev-password'` and `steam: { appId: 480 }`: the password
   form with the Steam sign-ins beside it. acs-9's grant and acs-10's page read that member; the
   page itself is acs-10.5's (its touches hold `router.ts` and `pages.ts`).
   - Dev profiles take `MR_STEAM_APP_ID` only as exactly `480` and may take `MR_STEAM_WEB_API_KEY`
     with it; they refuse `MR_STEAM_PUBLISHER_KEY`.
   - `production` takes `MR_STEAM_APP_ID` (any app id but 480) and `MR_STEAM_PUBLISHER_KEY`, and
     refuses `MR_STEAM_WEB_API_KEY`. Neither is required by `loadConfig`: the profile cannot start
     in this build whatever it is given, and the Steam client refuses to be built without them (2).
     The key is the setting's value, as the dev key is; a file reference is not built.
   - A name beginning `MR_STEAM_` that is not one of the three is refused, as a misspelt
     `MR_ACCOUNT_` name is: a misspelt setting never falls back to "Steam is off".
2. **The Web API client** (`createSteamWebApi`). One client per process, bound to the profile's
   host and key: `api.steampowered.com` with the ordinary key on a dev profile,
   `partner.steam-api.com` with the publisher key on `production`.
   - The key travels in the `x-webapi-key` header, never in the request target, so no URL holds it.
   - Every call is one request with a timeout that covers the whole exchange, never retried: a 4xx
     would not change, and a failure of Steam's is the player's to retry by signing in again.
   - A redirect is not followed (a followed redirect would carry the key header to another host).
   - `authenticateTicket` always sends `identity` and refuses to be called without one: the live
     run shows Steam accepts any ticket when the parameter is absent, and App ID 480 is shared by
     every developer. Every value that reaches a request target is of a closed alphabet (a number,
     hex, digits, the identity's own) and is still written through `URLSearchParams`, so no value
     can add, cut or repeat a parameter.
   - Answers are parsed into small closed types and everything else is a failure. No text Steam
     sent is kept: an error carries a fixed message, a reason and at most the status number.
   - An ownership answer is read unevenly on purpose. "Owns it" needs the whole documented shape.
     "Does not own it" needs only `ownsapp: false`: the envelope is undocumented and first met live
     at acs-11, and a real "no" read as a failure would never revoke a refunded player's chain.
   - `checkAppOwnership` sends nothing on a dev profile: an ordinary key would be answered 403,
     and it "is never called outside production".
   - One log line per failed exchange (the call, the reason, the status number). A rejected ticket
     and a success log nothing, so a caller cannot write lines at will.
3. **The rule** `entitled(ownership, steamId)`: true only for `ownsapp`, `permanent`, not
   `sitelicense`, and `ownersteamid` equal to the player's. `timestamp`, `timeexpires` and
   `usercanceled` are not read.
4. **The decision** (`steamEntitlementSource`): the deny-list first, in every profile; then on a
   dev profile the admin flag alone, and on `production` Steam's answer under the rule. Its answer
   keeps three "no"s apart (`denied`, `not-owned`, `unavailable`), because the provider revokes
   the refresh chain of an account that is not entitled (acs-2 note 5): acs-10 must not revoke on
   an outage. All three are not entitled.
5. **Records.** The deny-list and the dev flag are records of the account store, as dev accounts
   and clients are (models `SteamDeny` and `SteamAccount`, id the SteamID, no expiry), both in
   `denyList.ts`: what we keep about a SteamID. The existing adapter is enough, so
   `sqliteAdapter.ts` does not change.
6. **SteamIDs are parsed once.** `SteamId` is a branded string made only by `parseSteamId` (17
   digits); every function below takes one, so no store is keyed by, and no request sent with,
   text that was not checked.
7. **The admin command**: `set-entitlement steam:<steamid64> entitled|not-entitled` writes the
   flag, and `deny steam:<steamid64>` / `allow steam:<steamid64>` write the deny-list, so the list
   has a writer. The command still refuses `production` (acs-2.6), where a ban matters most: that
   profile has no admin path at all, a note for acs-11.
8. **The stub** (`test-util/steamStub.ts`, the tester's): one HTTP listener faking both API methods
   with the shapes of the live run. Steam's OpenID endpoint is not faked here: it has no consumer
   until acs-10, which knows what its checks need (a fake that refused a replayed assertion itself
   would hide a missing nonce check there).

## Contracts

Paths are relative to `account-service/`. Names, signatures and data shapes here are fixed; the
tester calls exactly these.

### `src/config.ts` (existing; additions)

```ts
export const STEAM_DEV_APP_ID = 480;
export interface SteamConfig { readonly appId: number }
export interface Config { /* existing members */ readonly steam?: SteamConfig }
```

`steam` is absent (the object has no such key) unless `MR_STEAM_APP_ID` is set. A `ConfigError`'s
`setting` is the name as written; its message names the setting and never holds any setting's
value. Empty or `undefined` is unset, as today.

| # | Env | Result |
|---|---|---|
| a | any set name whose trimmed, upper-cased form begins `MR_STEAM_` and which, **as written**, is not exactly `MR_STEAM_APP_ID`, `MR_STEAM_WEB_API_KEY` or `MR_STEAM_PUBLISHER_KEY` (every profile; checked where unknown `MR_ACCOUNT_` names are, before the profile). So `mr_steam_publisher_key`, ` MR_STEAM_APP_ID`, `MR_STEAM_PUBLISHER_KEY_FILE`, `MR_STEAM_APPID` and a name with U+017F for its `S` are all refused | refused, naming it as written |
| b | dev profile, `MR_STEAM_PUBLISHER_KEY` set (whatever else is set) | refused, `MR_STEAM_PUBLISHER_KEY` |
| c | dev profile, `MR_STEAM_APP_ID` set to anything but exactly `480` (`0480`, ` 480`, `480 `, `481`, `4.8e2`, `0x1e0`, the game's id) | refused, `MR_STEAM_APP_ID` |
| d | dev profile, `MR_STEAM_WEB_API_KEY` set and `MR_STEAM_APP_ID` unset | refused, `MR_STEAM_WEB_API_KEY` |
| e | `production`, `MR_STEAM_WEB_API_KEY` set | refused, `MR_STEAM_WEB_API_KEY` |
| f | `production`, `MR_STEAM_APP_ID` set and not a decimal number `1` to `4294967295` written with no sign, space or leading zero, or set to `480` (Valve's development app is never the game) | refused, `MR_STEAM_APP_ID` |
| g | dev profile, `MR_STEAM_APP_ID=480`, with or without `MR_STEAM_WEB_API_KEY` | loads; `steam` equals `{ appId: 480 }`; `signIn` is `'dev-password'`; every other member as without the Steam settings |
| h | dev profile, no Steam setting | loads; no `steam` member (today's result exactly) |
| i | `production`, `MR_STEAM_APP_ID=<n>` valid, with or without `MR_STEAM_PUBLISHER_KEY` | loads; `steam` equals `{ appId: n }` |
| j | `production`, no `MR_STEAM_APP_ID` (with or without `MR_STEAM_PUBLISHER_KEY`) | loads; no `steam` member |

Order when several refusals apply: unknown names first (a, with unknown `MR_ACCOUNT_` names; when
several are set any one of them is named), then the profile, then the profile's rules in table
order (b before c before d; e before f). A dev profile's Steam rules are checked where today's
Steam-key rule is (before `MR_ACCOUNT_ISSUER`'s); `production`'s after `MR_ACCOUNT_KEY_FILE`'s and
before the data directory's. `loadConfig` never returns, logs or throws a key's value, and
`Config` holds no key.

`startServer(env)` (unchanged file `src/server.ts`) starts under (g) exactly as under (h), and its
`RunningServer.config.steam` is `{ appId: 480 }`.

### `src/steam/ownership.ts` (new; no runtime import)

```ts
import type { Profile } from '../config.ts';

/** A SteamID64 as Steam writes it: 17 decimal digits. Made only by `parseSteamId`. */
export type SteamId = string & { readonly __brand: 'SteamId' };
/** The value as a SteamId when it is a string of exactly 17 ASCII digits; otherwise undefined. */
export function parseSteamId(value: unknown): SteamId | undefined;
/** `steam:<steamid64>`, the subject of a Steam player. */
export function steamSubject(steamId: SteamId): string;
/** The SteamID of exactly `steam:<17 digits>`; undefined for anything else. */
export function steamIdOfSubject(sub: string): SteamId | undefined;

/** The four members of Steam's ownership answer the rule reads. */
export interface AppOwnership {
  readonly ownsapp: boolean;
  readonly permanent: boolean;
  readonly sitelicense: boolean;
  readonly ownersteamid: string;
}
/** True only for an owned, permanent, non-site licence whose holder is `steamId`. */
export function entitled(ownership: AppOwnership, steamId: SteamId): boolean;

export type OwnershipCheck =
  | { readonly kind: 'answered'; readonly ownership: AppOwnership }
  | { readonly kind: 'failed'; readonly error: Error };

export type SteamEntitlement =
  | { readonly entitled: true }
  | { readonly entitled: false; readonly reason: 'denied' | 'not-owned' }
  | { readonly entitled: false; readonly reason: 'unavailable'; readonly error: Error };

export function steamEntitlementSource(options: {
  readonly profile: Profile;
  readonly denied: (steamId: SteamId) => Promise<boolean>;
  readonly devFlag: (steamId: SteamId) => Promise<boolean>;
  readonly checkAppOwnership: (steamId: SteamId) => Promise<OwnershipCheck>;
}): (steamId: SteamId) => Promise<SteamEntitlement>;
```

- `entitled`: a member that is not the boolean `true`/`false` it should be never counts in the
  player's favour (`ownsapp: 1`, `permanent: 'true'`, `sitelicense: undefined` give false);
  `ownersteamid` is compared as an exact string; a `steamId` that is not 17 digits at run time
  (`'0'`, `''`) is never entitled, whatever the answer holds.
- `steamEntitlementSource`, in this order:
  1. `denied(steamId)` true: `{ entitled: false, reason: 'denied' }`; neither other function is
     called.
  2. `profile` is `local-dev` or `hosted-dev`: `devFlag(steamId)` decides (`{ entitled: true }` or
     `reason: 'not-owned'`); `checkAppOwnership` is never called.
  3. `production`: `checkAppOwnership(steamId)`; `failed` gives `reason: 'unavailable'` with that
     same `error` object; `answered` gives `entitled(ownership, steamId)` (`{ entitled: true }` or
     `reason: 'not-owned'`); `devFlag` is never called.
  A rejection of `denied`, `devFlag` or `checkAppOwnership` (our own store failing) rejects the
  decision: it never comes back as entitled. A `profile` that is none of the three (`undefined`,
  `'production '`, `'staging'`) makes `steamEntitlementSource` throw `TypeError` when it is
  called: an unknown profile never falls into the dev branch.

### `src/steam/webApi.ts` (new)

```ts
export const STEAM_PUBLIC_API = 'https://api.steampowered.com';
export const STEAM_PARTNER_API = 'https://partner.steam-api.com';
export const STEAM_API_TIMEOUT_MS = 5_000;
export const MAX_TICKET_BYTES = 2_560;
export const MAX_STEAM_ANSWER_BYTES = 65_536;

export type SteamFailure = 'timeout' | 'unreachable' | 'status' | 'malformed' | 'unconfigured';

/** A failure to get an answer from Steam. It holds nothing Steam sent but the status number. */
export class SteamApiError extends Error {
  readonly reason: SteamFailure;
  /** The HTTP status, when `reason` is `status`. */
  readonly status?: number;
}

export type TicketCheck =
  | { readonly kind: 'authenticated'; readonly steamId: SteamId }
  /** Steam answered that this ticket does not authenticate, or the ticket is not hex. */
  | { readonly kind: 'rejected' }
  | { readonly kind: 'failed'; readonly error: SteamApiError };

export interface SteamWebApi {
  authenticateTicket(ticket: string, identity: string): Promise<TicketCheck>;
  checkAppOwnership(steamId: SteamId): Promise<OwnershipCheck>; // `failed` carries a SteamApiError
}

export function createSteamWebApi(options: {
  readonly config: Pick<Config, 'profile' | 'steam'>;
  /** The key is read from here, by this function and nothing else. */
  readonly env: Readonly<Record<string, string | undefined>>;
  readonly log: (line: string) => void;
  /** Replaces the profile's Steam origin: a bare `http:` or `https:` origin. Tests name the stub. */
  readonly baseUrl?: string;
  readonly timeoutMs?: number;
}): SteamWebApi;
```

**Construction.** Throws `ConfigError` (message without any value) when: `config.steam` is absent
(`setting` `MR_STEAM_APP_ID`); the profile is `production` and `env.MR_STEAM_PUBLISHER_KEY` is
unset or empty (`MR_STEAM_PUBLISHER_KEY`); the profile's key is set but is not 1 to 256 characters
of visible ASCII (`0x21` to `0x7E`) (that key's setting). `production` reads only
`MR_STEAM_PUBLISHER_KEY`; a dev profile reads only `MR_STEAM_WEB_API_KEY`, which is optional. A
key is read only as an own property of `env` (a polluted prototype supplies none), as `loadConfig`
reads settings. Throws `TypeError` for a `baseUrl` that is not exactly a bare origin
(`new URL(baseUrl).origin === baseUrl`) that is `https:`, or `http:` on `127.0.0.1`, `localhost`
or `[::1]`; and for a `timeoutMs` that is not an integer from 1 to 2147483647. The returned
object, and anything `JSON.stringify` or `util.inspect` shows of it, holds no key.

**Requests.** Default origin: `STEAM_PARTNER_API` on `production`, `STEAM_PUBLIC_API` otherwise.

| Call | Request |
|---|---|
| `authenticateTicket(ticket, identity)` | `GET <origin>/ISteamUserAuth/AuthenticateUserTicket/v1/?appid=<config.steam.appId>&ticket=<ticket as given>&identity=<identity>` |
| `checkAppOwnership(steamId)` | `GET <origin>/ISteamUser/CheckAppOwnership/v4/?appid=<config.steam.appId>&steamid=<steamId>` |

Both carry the key in the header `x-webapi-key` and nowhere else: the request target has no `key`
parameter and no key text. Each parameter appears exactly once, written through
`URLSearchParams`. Exactly one request per call, whatever the answer (no retry; 4xx, 5xx, timeout
alike). A redirect answer (3xx) is not followed: nothing is sent to its `Location`. The body of an
answer that is not `200` is not read.

In both tables the first row that matches, in table order, decides.

**`authenticateTicket`.**

| Case | Result | Request sent | Log lines |
|---|---|---|---|
| `identity` is not 1 to 128 characters of `A-Z a-z 0-9 . _ : -` (so empty, a space, `&`, `#`, `%`, `+`, `=` and `?` are all refused) | the promise rejects with `TypeError` | none | 0 |
| `ticket` is not 1 to `MAX_TICKET_BYTES` bytes written as hex pairs (either case); empty, odd length, non-hex, too long | `{ kind: 'rejected' }` | none | 0 |
| dev profile with no `MR_STEAM_WEB_API_KEY` | `failed`, `reason: 'unconfigured'` | none | 0 |
| `200`, JSON `response.params.result === 'OK'`, `response.params.steamid` 17 digits, no `response.error` | `{ kind: 'authenticated', steamId }` | 1 | 0 |
| `200`, JSON object `response` with an `error` member (any errorcode: 3, 101, 102, 105 …), even beside `params` | `{ kind: 'rejected' }` (nothing of Steam's `errordesc` kept) | 1 | 0 |
| `200` with a body that is not JSON, not that shape, a `steamid` that is not 17 digits (a JSON number included), `result` not `OK`, or longer than `MAX_STEAM_ANSWER_BYTES` | `failed`, `reason: 'malformed'` | 1 | 1 |
| any status but `200` (400, 401, 403, 404, 429, 500, 503, a 3xx) whatever its body | `failed`, `reason: 'status'`, `status` the number | 1 | 1 |
| no complete answer within `timeoutMs` (default `STEAM_API_TIMEOUT_MS`): no headers, or `200` headers and a body under the cap that never ends | `failed`, `reason: 'timeout'` | 1 | 1 |
| the connection fails (refused, reset, closed before an answer, or closed part-way through a `200` body) | `failed`, `reason: 'unreachable'` | 1 attempt | 1 |

The cap counts the body's bytes as decoded and stops reading at it, whatever `Content-Length` says.

**`checkAppOwnership`.**

| Case | Result | Request sent | Log lines |
|---|---|---|---|
| `steamId` is not 17 digits at run time (a cast, a JS caller) | the promise rejects with `TypeError` | none | 0 |
| dev profile (with or without a key) | `failed`, `reason: 'unconfigured'` | none | 0 |
| `200`, JSON `appownership` object with a `result` member that is not the string `OK` | `failed`, `reason: 'malformed'` | 1 | 1 |
| `200`, JSON `appownership` object whose `ownsapp` is the boolean `false`, whatever else it holds or lacks | `{ kind: 'answered', ownership: { ownsapp: false, permanent: false, sitelicense: false, ownersteamid: '0' } }` | 1 | 0 |
| `200`, JSON `appownership` object whose `ownsapp` is the boolean `true`, with boolean `permanent` and `sitelicense` and `ownersteamid` a string of 1 to 20 digits | `{ kind: 'answered', ownership }` where `ownership` has exactly those four members, as sent | 1 | 0 |
| `200` with any other body (not JSON, no `appownership` object, `ownsapp` not a boolean, an owner's answer with a member missing or of another type, `ownersteamid` a JSON number, too long) | `failed`, `reason: 'malformed'` | 1 | 1 |
| status, timeout, connection failure | as for `authenticateTicket` | 1 | 1 |

**Errors and logs.** A `SteamApiError` holds no text Steam sent: not in `message`, `stack`,
`cause` (it has none), any own property, `String(error)`, `JSON.stringify(error)` or
`util.inspect(error, { depth: null, showHidden: true })`; that covers the body, the status text
and the headers. Its `message` is fixed per `reason` (two errors of one reason have equal
messages). Neither call ever rejects for anything Steam
does (only the `TypeError` above). `log` gets exactly one line for each `failed` result whose
reason is `timeout`, `unreachable`, `status` or `malformed`, holding the call's name
(`AuthenticateUserTicket` or `CheckAppOwnership`), the reason and, for `status`, the status number;
no line holds the key, the ticket (in either letter case, or percent-encoded), the request target,
or anything Steam sent other than the status number. A `log` that throws changes no result. The
module writes to no other channel (`console.*`, `process.stdout`, `process.stderr`).

### `src/denyList.ts` (new)

```ts
export interface DenyList {
  add(steamId: SteamId): Promise<void>;
  remove(steamId: SteamId): Promise<void>;
  has(steamId: SteamId): Promise<boolean>;
}
export function denyList(adapter: (model: string) => Adapter): DenyList;

/** The dev profiles' entitlement flag on `steam:<steamid64>`. Only the admin command writes it. */
export interface SteamAccounts {
  setEntitled(steamId: SteamId, entitled: boolean): Promise<void>;
  /** The flag; false when the account has none. */
  entitled(steamId: SteamId): Promise<boolean>;
}
export function steamAccounts(adapter: (model: string) => Adapter): SteamAccounts;
```

- `denyList`: `add` is idempotent; `remove` of an absent id resolves; `has` matches the id exactly
  and is false for an id never added or removed since; an entry survives a close and reopen of a
  file-backed store and `purgeExpired()`.
- `steamAccounts`: `setEntitled(id, true)` then `entitled(id)` is true; `setEntitled(id, false)`
  then false; an id never set is false; a stored record whose flag is not the boolean `true` is
  false; ids are independent and matched exactly; the flag survives a close and reopen of a
  file-backed store and `purgeExpired()`.
- The two never read each other's records: a flagged id is not denied, and denying or allowing an
  id leaves its flag as it was.

### `src/admin/cli.ts` (existing; one command widened, two added)

- `set-entitlement <email | steam:<steamid64>> entitled|not-entitled`. A target that begins
  `steam:` is a Steam account: it writes the flag (creating it; a Steam account needs no sign-in
  first) and prints exactly the lines `sub=steam:<steamid64>` and `entitled=true|false` on stdout,
  exit 0.
- `deny steam:<steamid64>` puts the account on the deny-list and prints exactly `sub=steam:<id>`
  and `denied=true`; `allow steam:<steamid64>` takes it off and prints `sub=steam:<id>` and
  `denied=false`. Each takes exactly one argument and no flag (anything else is a usage error,
  exit 2). Both are idempotent, exit 0.
- A Steam target that is not exactly `steam:<17 digits>` (16 or 18 digits, letters, nothing after
  the colon, for `deny`/`allow` also a bare id or an email): exit 1, one line on stderr, nothing on
  stdout, and nothing read or written: no data directory and no database file is created.
- They work on both dev profiles whether or not `MR_STEAM_APP_ID` is set; a refused configuration
  (table rows a to d) exits 1 naming the setting, as any `ConfigError` does. The order of checks:
  a usage error (exit 2), then `production` (exit 1, as today), then a malformed Steam target,
  then the configuration.
- Every other command and every email target behave as today (`create-account steam:…` is refused
  as an invalid email: a Steam account has no password).

### `test-util/steamStub.ts` (new; the tester's)

A fake of Steam's Web API for every phase-2 test: one `http` listener on `127.0.0.1` port 0. No
test reaches Steam. Fixed surface (the tester may add fault knobs; each is documented in the file):

```ts
export interface SteamStubRequest {
  readonly method: string;
  readonly path: string;                 // the pathname
  readonly target: string;               // the raw request target, path and query
  readonly query: URLSearchParams;
  readonly headers: IncomingHttpHeaders;
}
export interface SteamStub {
  readonly url: string;                  // `http://127.0.0.1:<port>`, the fake of both API hosts
  readonly key: string;                  // the one key it accepts; generated per stub, never a literal
  readonly appId: number;                // default 480
  readonly requests: readonly SteamStubRequest[];   // every request received, in order
  /** A hex ticket that authenticates as `steamId` when checked with this `identity` and the stub's app id. */
  issueTicket(steamId: string, identity: string): string;
  /** What CheckAppOwnership answers for a player and the stub's app. A player never set does not own it. */
  setOwnership(steamId: string, ownership: { ownsapp: boolean; permanent: boolean; sitelicense: boolean; ownersteamid: string }): void;
  close(): Promise<void>;
}
export function startSteamStub(options?: { readonly appId?: number }): Promise<SteamStub>;
```

Behaviour, matching the live run and Valve's documentation:

- Only the two documented paths, with their trailing slash, are served; anything else is `404`.
  A parameter given twice is `400`.
- Key: taken from `x-webapi-key`, or the `key` parameter, as Steam takes both. None: `400
  text/html`. Another: `403 text/html`. Both carry a body.
- `GET /ISteamUserAuth/AuthenticateUserTicket/v1/`: a ticket the stub issued, with the identity
  it was issued for and the stub's `appid`: `200 application/json; charset=UTF-8`,
  `{"response":{"params":{"result":"OK","steamid":"<id>","ownersteamid":"<id>","vacbanned":false,"publisherbanned":false}}}`.
  No `identity` parameter: the same success (as Steam does). Another identity: `200`,
  `{"response":{"error":{"errorcode":105,"errordesc":"Identity parameter did not match"}}}`.
  Another `appid`: errorcode `102`, "Ticket for other app". Any other ticket: errorcode `3`,
  "Invalid parameter". A ticket authenticates any number of times. Tickets are long (hundreds of
  hex characters, as real ones are) and random.
- `GET /ISteamUser/CheckAppOwnership/v4/`: a missing `steamid` or one that is not 17 digits is
  `400`. Otherwise `200`,
  `{"appownership":{"ownsapp":…,"permanent":…,"timestamp":"…","timeexpires":"…","ownersteamid":"…","sitelicense":…,"usercanceled":false,"result":"OK"}}`;
  a player never set, or any `appid` but the stub's: `ownsapp` false, `permanent` false,
  `ownersteamid` `"0"`, `sitelicense` false.
- Faults, each for the next request to a named method: any status with any body, status text and
  headers; a `200` with any body bytes; a redirect to a given address; no answer at all; `200`
  headers and part of a body that then never ends; `200` headers and part of a body, then the
  connection closed; the connection closed with no answer.
- `close()` ends every open connection, hanging ones included.

### Contract additions after the artifact review

- `createSteamWebApi` also throws `ConfigError` with `setting` `MR_STEAM_APP_ID` (message without
  any value) when `config.steam.appId` is not the profile's app: not an integer from 1 to
  4294967295 (`0`, `1.5`, `NaN`, 4294967296), anything but `480` on a dev profile, or `480` on
  `production`. Checked after the key and the `baseUrl`/`timeoutMs` rules or before them: the
  order among construction refusals is not fixed.
- A `log` that returns a promise which rejects changes no result and leaves no unhandled
  rejection (as a `log` that throws changes none).
- `steamEntitlementSource`'s decision rejects with `TypeError` for a `steamId` that is not 17
  digits at run time (`'0'`, `''`, `'abc'`, 16 digits), on every profile, before `denied`,
  `devFlag` or `checkAppOwnership` is called.
- On `production`, a `checkAppOwnership` result whose `kind` is neither `answered` nor `failed`
  (a broken dependency) is not entitled: `{ entitled: false, reason: 'unavailable', … }`, whatever
  `ownership` it carries.
- A `200` body that is not UTF-8 is `malformed` (both calls).
- No `ConfigError` message for `MR_STEAM_APP_ID` holds the refused value: with `480` refused on
  `production`, and `' 480'` or `'481'` refused on a dev profile, the message does not contain it.
- `steam/ownership.ts` also exports `STEAM_SUBJECT_PREFIX` (`'steam:'`), the one spelling of the
  prefix.
- Answered, not built: a ban that commits while a decision is waiting on Steam does not change
  that decision; it holds from the player's next issuance (entitlement is re-read at every
  issuance by design).

## Tests and gates

The tester writes every file below and the stub. A gate id is the last token of a test title
(` acs-8.N`); the ledger CHECK runs the listed files whole and requires every tagged test passed.

| Gate | Files | What proves it |
|---|---|---|
| acs-8.1 | `src/steam/ownership.test.ts` | the sixteen combinations of the four inputs, one true; non-boolean members; the id compared exactly |
| acs-8.2 | `src/steam/webApi.test.ts`, `src/steam/ownership.test.ts` | each failure row of both calls against the stub gives `failed` with the right reason; the decision gives not entitled, `unavailable`; a marker in the stub's body, status text and headers is in nothing the error shows |
| acs-8.3 | `src/steam/webApi.test.ts` | every line logged across a full exchange (success, rejection and each failure, the stub echoing key and ticket back) holds neither; no other channel written |
| acs-8.4 | `src/denyList.test.ts`, `src/steam/ownership.test.ts`, `src/admin/cli.test.ts` | a denied id is not entitled on every profile whatever Steam or the flag says; the list's own behaviour; the admin command writes the list the decision reads |
| acs-8.5 | `src/config.test.ts` | table rows a to j; `startServer` starts under g and reports `steam`. The gate proves the configuration; the page that shows the Steam step is acs-10.5 |
| acs-8.6 | `src/steam/ownership.test.ts`, `src/denyList.test.ts`, `src/admin/cli.test.ts`, `src/steam/webApi.test.ts` | dev: the flag alone decides and the stub receives no ownership request; production: Steam decides and a set flag changes nothing; the admin command writes the flag the decision reads |

`docs/account-service.md` (the builder's, at close; checked by reading): the two calls as
confirmed against Valve's documentation, the fields read and not read, the live run under 480 with
no SteamID, key or ticket in it, the settings and refusals, the rule, the decision, the deny-list,
the admin commands, the stub.

## Plan deltas (spec plan -> built)

- `ownership.ts` "is the pure rule" -> it also holds the SteamID type and the per-profile decision,
  with every effect handed in (the module imports nothing at run time): the section's file list
  names no home for acs-8.6's decision, which acs-9 calls "the profile's entitlement source … per
  acs-8".
- `denyList.ts` "holds our own bans" -> it also holds the dev flag record: both are what the store
  keeps about a SteamID, and `ownership.ts` stays free of the store.
- `sqliteAdapter.ts` and its test are in `touches:` -> unchanged: both are ordinary records.
- `steamStub.ts` "a local fake of the Steam Web API and OpenID endpoints" -> the Web API alone;
  the OpenID endpoints are acs-10's, with their consumer (a tracked follow-up).
- "offer the Steam sign-ins beside the password form" (acs-8.5) -> the configuration member
  `steam` that acs-9's grant and acs-10's page read; `router.ts` and `pages.ts` are outside this
  slice and nothing exists yet to offer. The page is acs-10.5 (a tracked follow-up names it).
- "SHALL read only the admin flag" (acs-8.6) -> the deny-list is read first on every profile
  (acs-8.4: a denied SteamID is not entitled "whatever Steam answers"); between the flag and Steam,
  a dev profile reads only the flag.
- "no retry on a 4xx" -> no retry at all.
- acs-1's contract calls production's key a "key reference" -> `MR_STEAM_PUBLISHER_KEY` holds the
  key itself, as acs-8.5 and the dev key's file do.
- Not in the section: `production` refuses `MR_STEAM_APP_ID=480`; `deny` and `allow` admin
  commands.

## Notes to file (`mr-gates notes add`) at close

- acs-9 and acs-10 need `server.ts` (and its test) in `touches:`: only `startServer` holds the
  env the client reads its key from, and it passes the provider its sign-in step. Build the client
  at start, so a `production` without its Steam settings refuses to start. The compose recipe
  passes settings by name and passes no `MR_STEAM_*` (`ops/auth/docker-compose.yml`).
- acs-9: a ticket authenticates more than once while it lives, and travels in a request target, so
  a captured one is a sign-in; the constant identity does not stop that (a per-attempt identity
  would). Ask Steam about the SteamID `authenticateTicket` returned, never one the caller sent.
  `steamSubject` and `steamIdOfSubject` are in `steam/ownership.ts`. A dev profile with no key
  answers `unconfigured` and logs nothing.
- acs-10: `steamStub.ts` needs the OpenID endpoints (add the file to `touches:`); its
  `check_authentication` should answer `is_valid:true` for any intact assertion, with replay
  refusal a knob that is off by default. `findAccount` asks the dev step for every subject, so a
  `steam:` subject finds nothing and its chain is revoked: route it through `steamIdOfSubject`.
  `unavailable` must throw there, never revoke. Every issuance is a Steam call: a refresh limit or
  a short cache keeps one player from spending the address's quota.
- acs-11: `loadConfig` does not require production's Steam settings (the client does). The
  `appownership` envelope is undocumented and first met live there, with an owner and a non-owner.
  The key as a header is confirmed on the public host only. A 403 on the partner host brings
  "strict rate limits for the connecting IP": the client sends every check regardless. The key is
  an env value, not a file reference. `production` has no admin path: no client can be registered
  and no SteamID denied.
- Anything that subscribes to undici's `diagnostics_channel` (an APM agent) sees request headers,
  the key among them.

## Risks

- The `CheckAppOwnership` envelope (`appownership`) is not in Valve's documentation; it is built
  from the shape the API is known to answer with and fails closed (nobody entitled) if it differs.
- The key in a header is documented for the Web API as a whole and confirmed live on the public
  host only.
