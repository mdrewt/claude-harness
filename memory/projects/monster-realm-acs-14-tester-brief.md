# acs-14 — tester brief

You write the gating tests for slice `acs-14` of Monster Realm's account service: two new routes,
`POST /ticket` and `POST /world/check`, with the handle codec, the handle key file, two settings,
an atomic store read, the source-address rule and the recipe behind them. You do not implement the
feature. Everything you write goes under the slice worktree:

`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/acs-14`

(`WT` below; paths are relative to `WT/account-service/` unless they start with `/` or `ops/`).
The package exists with `node_modules` installed (`oidc-provider` 9.15.1, `jose` 6.2.18, `vitest`
4, TypeScript 7, Node 24.22.3; no new dependency may be added, and `fast-check` is not installed).
**`src/worldTicket.ts` and `src/worldHandle.ts` do not exist, and the other modules have none of
the new exports**, so new test files fail at import and appended tests fail on behaviour until the
implementer lands it. That is the expected red state. You have no shell: I run everything, prove
each red, and report back. Write code that typechecks under the package's `tsconfig.json` (strict,
`noUnusedLocals`, `noUnusedParameters`, `erasableSyntaxOnly`, `verbatimModuleSyntax`: use
`import type` for types; relative imports carry `.ts`) and is clean under biome (single quotes,
semicolons, 100 columns, 2 spaces; in test files a non-null `!` is allowed; write it formatted).

Two testers run at once on disjoint files. **Your prompt says which you are (A or B); write only
the files your part lists.** Read the whole brief either way: the contracts are shared.

## Read first

- The spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-account-service.spec.md`,
  section `### acs-14` (criteria acs-14.1 to acs-14.9 and its Contract).
- The design: `WT/docs/refactors/account-checks.md` §5.2 (and §5.1 for the caller's side).
- The route these supersede and its tests, for the harness patterns to copy (signing an ID token
  with `jose`, an in-process HTTP server around a route, a fake clock): `src/attest.ts`,
  `src/attest.test.ts`. Do not edit either.
- The file you extend, whole, before you append to it.

## Doctrine (binding)

`/home/mdrewt/.claude/harness/standards/testing-tdd.md`. The parts that bind here:

- A test executes code. It never reads hand-written source, config, recipes or docs as text, never
  checks another check, never pins prose: do not assert the wording of an error message, an error
  code string or a log line. Assert structure (status numbers; which members a body has; an
  error's `setting`), equality or inequality between two outputs, the presence of a datum that
  must be there (a setting's name; a subject and a time in a log line) and the absence of a value
  that must not appear.
- Deterministic: no fixed ports (listen on port 0), no dependence on test order, no sleeping for a
  result, injected clocks. Temp files go under `mkdtempSync(join(tmpdir(), 'acs14-'))` and are
  removed in `afterEach`. Every server and store opened is closed in `afterEach`.
- Test names lead with the behaviour they prove. **A gate id is the last token of the title of
  each test that carries a gate**, written exactly ` acs-14.N` (for example
  `test('a spent ticket gets the fixed refusal acs-14.3', …)`): the acceptance ledger selects
  passed tests whose full name ends with that token, and fails a file with any failed, skipped or
  todo test. Every gate needs at least one such test in each file the table below lists for it.
  Tests that carry no gate get no id. With `test.each`, put the id at the end of the title template.
- Tests earn their place by protecting something: who learns what from an unauthenticated route,
  that a ticket is one-use, that a handle is stable and unforgeable, that a limit falls on the
  right caller, what reaches a log or the store, which settings start the service. No trivia.
- Write assertions that a wrong implementation fails, not only a missing one. For each rule ask
  what the cheapest wrong implementation is and make sure a test of yours fails on it. For this
  slice: a ticket found and then deleted in two steps (two presentations at once both answered); a
  ticket spent only on success (a wrong-`names` presentation leaves it live); the four refusals of
  a ticket answering differently from one another; a ticket stored under its own text; a handle
  made with a random nonce (two checks, two handles); a handle that omits the world (the same
  handle in two worlds) or is checked without comparing the presented world; a handle answered
  back as it was presented instead of under the current key; a gone account answered `404` or
  without `handle`; a limit keyed on the handle alone (another source address locked out too) or
  on the address alone; a limit counted after the body is read; a source address taken from
  `X-Forwarded-For` whoever sent it, or from its first entry; a trusted proxy's own address
  answered as `address`; a log line that carries the world, the name, the handle, the ticket or
  the address; a production start that falls through to another refusal when the handle key
  setting is unset; a refusal that repeats a setting's value or a key's bytes.
  One assertion per behaviour beats one long test whose first `expect` hides the rest.

### Two repository scanners read test files too

- `scripts/check-secrets.mjs` (in `just ci`) fails any line matching
  `/(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']/i`. So **never write a quoted literal of
  8 or more characters after a name ending in `password`, `secret`, `apikey` or `api_key`**, on
  one line, with `:` or `=` between them. Build such values from `randomBytes`, or name the binding
  otherwise.
- The comment scan flags a criterion id in a comment (ids belong only at the end of a test title)
  and history words in comments: "no longer", "the old", "used to", "was", "previously", "now".
  Comments state what the code does, in the present tense.

## Contracts

Everything below is what the implementer will build. Names, signatures and shapes are fixed; where
the brief gives a number, import the constant instead of writing the number.

### `src/config.ts`

```ts
export interface AddressBlock {
  readonly address: string;          // as written in the setting
  readonly prefix: number;           // 0..32 for ipv4, 0..128 for ipv6
  readonly family: 'ipv4' | 'ipv6';
}
export interface Config {
  // …the existing members, and:
  readonly handleKeys: { readonly path: string; readonly generateIfMissing: boolean };
  readonly trustedProxies: readonly AddressBlock[];
}
```

- **`MR_ACCOUNT_HANDLE_KEY_FILE`**: the handle key file, an absolute normalised path under the same
  rule as `MR_ACCOUNT_KEY_FILE` (not relative, no `.`/`..`/doubled separator, not the root; the
  refusal names the setting and never repeats the value).
  - `local-dev`, `hosted-dev`: optional. Unset, `handleKeys.path` is `handle-keys.json` in the
    directory of the login key file (`dirname(config.keys.path)`; so beside a `MR_ACCOUNT_KEY_FILE`
    that lives elsewhere). `generateIfMissing` is true on `local-dev` only.
  - `production`: **required**. Unset or empty, `loadConfig` throws a `ConfigError` whose `setting`
    is `'MR_ACCOUNT_HANDLE_KEY_FILE'` (acs-14.9). It is checked after the issuer: a production env
    with no issuer still names `MR_ACCOUNT_ISSUER`; one with a bad key-file, Steam or data-dir
    setting still names that one. `generateIfMissing` is false.
- **`MR_ACCOUNT_TRUSTED_PROXY`**: optional on every profile. A comma-separated list of 1 to 16
  entries with no space anywhere; each entry is an IPv4 or IPv6 address (`prefix` 32 or 128), or
  `<address>/<prefix>` with a decimal prefix in range and no leading zero. Unset or empty:
  `trustedProxies` is `[]`. Anything else (an empty entry, a space, a host name, a zone id `%`, a
  prefix out of range, a seventeenth entry) throws a `ConfigError` whose `setting` is
  `'MR_ACCOUNT_TRUSTED_PROXY'`, never repeating the value. Example:
  `'10.0.0.0/8,192.0.2.7,fc00::/7'` loads as
  `[{ address: '10.0.0.0', prefix: 8, family: 'ipv4' }, { address: '192.0.2.7', prefix: 32, family: 'ipv4' }, { address: 'fc00::', prefix: 7, family: 'ipv6' }]`.
  Do not test IPv4-mapped IPv6 entries in the setting.
- Both names join the known settings; a misspelling of either is still refused as "not a setting".

### `src/keys.ts`

```ts
/** A handle key: 64 random bytes, as a JWK. */
export interface HandleJwk { readonly kty: 'oct'; readonly kid: string; readonly k: string }
/** The handle keys: the first seals; every one opens. */
export interface HandleKeys { readonly keys: readonly HandleJwk[] }
export const HANDLE_KEY_FILE_NAME = 'handle-keys.json';
/** A fresh key: `k` is 64 random bytes as unpadded base64url (86 characters), `kid` 1 to 64 of A-Z a-z 0-9 - _. */
export function generateHandleKey(): HandleJwk;
/**
 * The keys of the profile's handle key file, or undefined when there is no file. Writes nothing.
 * A profile with no key file of its own (config.keys.kind === 'external') is refused for a
 * missing file here.
 */
export function readHandleKeys(config: Pick<Config, 'profile' | 'keys' | 'handleKeys'>): HandleKeys | undefined;
/**
 * For a profile whose file is absent: makes it with one new key when
 * `handleKeys.generateIfMissing`, and refuses otherwise. Returns the file's keys.
 */
export function createHandleKeys(config: Pick<Config, 'profile' | 'keys' | 'handleKeys'>): HandleKeys;
```

- The file is `{ "profile": "<profile>", "keys": [ { "kty": "oct", "kid": …, "k": … }, … ] }`
  under the rules the login key file has: a regular file of at most 65 536 bytes; JSON; exactly
  `profile` and `keys`; marked for the profile that loads it; at least one key; no two equal
  `kid`s; and, off `local-dev` on POSIX, no access for group or others. Each key is an object with
  only `kty`, `kid`, `k`; `kty` is `'oct'`; `k` is exactly 64 bytes in canonical unpadded
  base64url. Two keys with equal `k` are refused.
- Every refusal is a `ConfigError` whose `setting` is `'MR_ACCOUNT_HANDLE_KEY_FILE'`, and its
  message holds no part of any `k` and none of the file's text.
- `createHandleKeys` on `local-dev` writes the file owner-only (0600; its directory 0700 when it
  makes it), and a second call, or `readHandleKeys` after it, returns the same keys. On
  `hosted-dev` it refuses and writes nothing.
- A file with a second key loads both, in order: that is how a retired key stays (acs-14.6).

### `src/worldHandle.ts`

```ts
export interface OpenedHandle { readonly account: string; readonly world: string }
export interface HandleCodec {
  /** The handle of `account` in `world`, under the first key. Throws a TypeError for an account that is not 1 to 255 visible ASCII or a world that is not 64 lower-case hex digits. */
  seal(account: string, world: string): string;
  /** What `handle` holds, whichever of the keys sealed it; undefined for anything else. Never throws. */
  open(handle: string): OpenedHandle | undefined;
}
export function createHandleCodec(keys: HandleKeys): HandleCodec;
```

- A handle is `<kid>.<body>`: the sealing key's `kid`, a dot, and unpadded base64url. It is visible
  ASCII and at most 1024 characters for any valid account.
- Deterministic: one account and world under one key give one handle, on every call and in every
  codec built from that key. Another account, another world or another first key gives another
  handle.
- `open(seal(a, w))` is `{ account: a, world: w }`. A codec whose keys are `[k2, k1]` opens a
  handle sealed by a codec whose keys are `[k1]`, and seals under `k2`.
- `open` answers undefined for: any change to the body (flip one character anywhere, truncate,
  extend); a `kid` that names no key, another key's `kid` in front of this body, a `kid` such as
  `constructor` or `__proto__`; a second spelling of the same bytes (base64 padding, a body whose
  last character has other unused bits, `+` or `/`, a trailing newline); the empty string; a
  string with no dot; a non-string.
- The world is a SpacetimeDB identity: 64 lower-case hex digits. The account is an ID token's
  `sub`, such as `dev:1b9d6bcd-bbfd-4b2d-9b5d-ab8dfbbd4bed` or `steam:76561198000000001`.
- The cipher is RFC 5297 AES-SIV from Node's own `crypto`. Do not test the cipher itself or
  re-derive a handle by hand; test the codec's behaviour.

### `src/store/sqliteAdapter.ts`

```ts
export interface AccountStore {
  // …adapter, purgeExpired, close, and:
  /**
   * Removes the record `id` of `model` and returns its payload when it was live (not expired).
   * The record is removed either way. One statement: of two calls for one record, at most one
   * is given it.
   */
  take(model: string, id: string): AdapterPayload | undefined;
}
```

Records are written as today, `store.adapter(model).upsert(id, payload, expiresIn)`.
`openAccountStore(path, now)` takes the clock (epoch seconds). A record written with `expiresIn`
60 at time `t` is live while the clock reads less than `t + 60`.

### `src/rateLimit.ts`

```ts
createRateLimiter(options: { limit; windowSeconds; now?; maxKeys? }): RateLimiter
```

- `maxKeys` (optional, a positive integer): while that many keys have a live hit, `take` of a key
  with no live hit returns false and records nothing; a key that already has live hits is
  unaffected; room opens as keys' hits die. Without it nothing changes.

```ts
/** Reads a request's source address: see below. */
export function createSourceAddress(
  trustedProxies: readonly AddressBlock[],
): (req: IncomingMessage) => string | undefined;
/** The key a per-address limit counts under: an IPv4 address itself; an IPv6 address's /64. */
export function addressLimitKey(address: string): string;
```

- **The trusted-proxy rule.** The source address of a request is its socket's peer address
  (`req.socket.remoteAddress`), unless that peer is inside one of `trustedProxies`: then it is the
  **last** entry of the request's `X-Forwarded-For` (entries are separated by commas, with
  optional spaces), the one the trusted proxy itself wrote. A peer outside every block is never
  believed: whatever `X-Forwarded-For` it sends, the source is the peer.
- The result is one canonical spelling: dotted IPv4; IPv6 in lower case with its longest run of
  zeros compressed (`2001:db8::1`); an IPv4-mapped IPv6 address (`::ffff:192.0.2.7`) as its IPv4
  form, for the peer, for the forwarded entry and for matching a block.
- It is undefined when nothing usable is known: the socket has no peer address; or the peer is
  trusted and wrote no `X-Forwarded-For`, or its last entry is not an IP address (a name, an
  address with a port, an empty entry, a zone id).
- A fake request for unit tests is enough: `{ socket: { remoteAddress }, headers }` cast to
  `IncomingMessage` (Node gives `headers['x-forwarded-for']` as one string, repeated headers
  joined with `, `).
- `addressLimitKey`: two IPv6 addresses in one /64 give one key; in different /64s, different
  keys; an IPv4 address never shares a key with another.

### `src/worldTicket.ts`

```ts
export const TICKET_PATH = '/ticket';
export const WORLD_CHECK_PATH = '/world/check';
export const TICKET_TTL_SECONDS = 60;
/** An account gets at most this many tickets within any TICKET_WINDOW_SECONDS. */
export const TICKET_LIMIT = 10;
export const TICKET_WINDOW_SECONDS = 60;
/** A source address is answered at most this often within any WORLD_CHECK_ADDRESS_WINDOW_SECONDS. */
export const WORLD_CHECK_ADDRESS_LIMIT = 120;
export const WORLD_CHECK_ADDRESS_WINDOW_SECONDS = 60;
/** One account in one world is checked by handle from one source address at most this often within any WORLD_CHECK_HANDLE_WINDOW_SECONDS. */
export const WORLD_CHECK_HANDLE_LIMIT = 12;
export const WORLD_CHECK_HANDLE_WINDOW_SECONDS = 3600;
export const MAX_WORLD_NAME_LENGTH = 512;
export const MAX_WORLD_NAMES = 16;
export const MAX_TICKET_BODY_BYTES = 1024;
export const MAX_WORLD_CHECK_BODY_BYTES = 16384;

export interface WorldTickets {
  /** Makes a ticket for `account` to join the world named `world`: 32 random bytes as unpadded base64url (43 characters), kept for TICKET_TTL_SECONDS under its SHA-256. */
  issue(account: string, world: string): Promise<string>;
  /** Spends a ticket: what it was issued for when it was live, undefined otherwise. Either way it is gone. */
  spend(ticket: string): { readonly account: string; readonly world: string } | undefined;
}
export function createWorldTickets(store: Pick<AccountStore, 'adapter' | 'take'>): WorldTickets;

/** The hosts `POST /world/check` is answered under: the issuer's, and `ipv4.` and `ipv6.` in front of it. */
export function worldCheckHosts(issuer: string): readonly string[];

export interface WorldRoutesOptions {
  /** The login issuer, as its tokens carry it. */
  readonly issuer: string;
  /** The login keys: a bearer token must verify under the public half of one of them. */
  readonly loginKeys: SigningKeys;
  readonly tickets: WorldTickets;
  readonly handles: HandleCodec;
  /** The account behind a subject, read for every check; undefined when there is none. */
  readonly account: (sub: string) => Promise<Account | undefined>;   // Account from './interactions/router.ts'
  /** A request's source address, or undefined when it cannot be known. */
  readonly sourceAddress: (req: IncomingMessage) => string | undefined;
  /** Receives every line the routes log. */
  readonly log: (line: string) => void;
  /** Whole epoch seconds; default the system clock. The only clock the routes read. */
  readonly now?: () => number;
}
/** Returns true when the request is for one of the two routes (it will be answered), false, having touched nothing, when it is not. Never throws. */
export function createWorldRoutes(options: WorldRoutesOptions): (req: IncomingMessage, res: ServerResponse) => boolean;
```

**The ticket store.** A ticket is stored as model `'WorldTicket'`, its record id the SHA-256 of
the ticket's text as unpadded base64url, its payload `{ account, world }`. Nothing in the store
holds the ticket's text (acs-14.8). The store's own clock decides expiry: give
`openAccountStore(path, now)` and the routes the same fake clock.

**Which requests.** Exactly the request target `/ticket` under the issuer's `Host`
(`new URL(issuer).host`), and exactly `/world/check` under one of `worldCheckHosts(issuer)`
(for `http://localhost:4455`: `localhost:4455`, `ipv4.localhost:4455`, `ipv6.localhost:4455`).
Any other target (`/ticket/`, `/TICKET`, `/world/check?x=1`), `/ticket` under an `ipv4.` host, and
any other `Host`, returns false with nothing touched.

**Every answer** is JSON with `cache-control: no-store` and `x-content-type-options: nosniff`. An
error is `{ "error": "<code>" }`, one member.

**`POST /ticket`**: `Authorization: Bearer <ID token>`, `Content-Type: application/json`, body
exactly `{ "world": "<name>" }`. Checked in this order; the first failure answers:

| Check | Answer |
|---|---|
| method `OPTIONS` | `204`, a CORS preflight answer (`access-control-allow-origin: *`, allowing `POST` and the `authorization` and `content-type` headers) |
| any method but `POST` | `405` with `allow` |
| the bearer token: an ES256 token signed by a login key, `iss` this issuer, an unexpired `exp`, a `sub` of 1 to 255 visible ASCII, a string `aud`. It need **not** carry `mr_ent` | `401` with `www-authenticate: Bearer` |
| `Content-Type` is `application/json` (parameters allowed) | `415` |
| the body is at most `MAX_TICKET_BODY_BYTES` | `413` |
| the body is a JSON object with exactly `world`, 1 to `MAX_WORLD_NAME_LENGTH` characters of visible ASCII (`0x21` to `0x7E`) | `400` |
| the account's limit (`TICKET_LIMIT` per `TICKET_WINDOW_SECONDS`, counted over requests that got this far) | `429` with `retry-after` (whole seconds, at least 1) |
| otherwise | `200 { "ticket": "<43 base64url characters>" }` |

- The token is checked before any of the body is read. The account is not read: a ticket is
  issued whether or not the account is entitled, and whether or not it still exists (acs-14.1).
- Every `/ticket` answer carries `access-control-allow-origin: *` (the game client's page calls
  it).
- A failure of the service (the store throws) is `500`; it issues nothing and does not count
  against the account's limit.
- One line is logged per ticket issued. It holds the token's `sub` and the time
  (`new Date(now() * 1000).toISOString()`), and never the world or the ticket. A refusal logs
  nothing.

**`POST /world/check`**: no token. `Content-Type: application/json`. Checked in this order:

| Check | Answer |
|---|---|
| any method but `POST` (`OPTIONS` included) | `405` with `allow` |
| the source address is known (`options.sourceAddress(req)` is not undefined) | `400` |
| the source address's limit: `WORLD_CHECK_ADDRESS_LIMIT` per `WORLD_CHECK_ADDRESS_WINDOW_SECONDS`, counted under `addressLimitKey(address)`, over every `POST` that got this far, whatever its body | `429` with `retry-after` |
| `Content-Type` is `application/json` | `415` |
| the body is at most `MAX_WORLD_CHECK_BODY_BYTES` | `413` |
| the body is a JSON object that is exactly one of the two forms below | `400` |

No `/world/check` answer carries any `access-control-*` header.

*Form 1, a ticket:* exactly `{ "ticket", "names", "world" }`. `ticket` is a string of 1 to 128
visible ASCII; `names` is an array of 1 to `MAX_WORLD_NAMES` strings, each 1 to
`MAX_WORLD_NAME_LENGTH` visible ASCII; `world` is 64 lower-case hex digits (the calling world's
database identity). Anything else is `400`, and a `400` spends nothing.
- The ticket is spent (`tickets.spend`). When it is unknown, already spent or expired, or the name
  it was issued for is not one of `names` (compared as exact strings), the answer is **one fixed
  `403`**: the same status, headers and body for all four (acs-14.3). The ticket is gone after any
  of these: presenting it again with the right `names` gets the same `403`.
- Otherwise the account is read (`options.account(ticket.account)`) and the answer is
  `200 { "handle", "entitled", "address", "name" }`, exactly those four members:
  `handle` is `handles.seal(account, world)`; `entitled` is true only when the account exists and
  is entitled; `address` is the source address; `name` is the name the ticket was issued for
  (acs-14.2). A ticket whose account is gone or not entitled still answers `200` with
  `entitled: false` and the handle.
- Of two presentations of one ticket at the same time, exactly one gets the `200` and the other
  the fixed `403`.
- One line is logged per ticket redeemed (a `200`), with the account's `sub` and the time.

*Form 2, a handle:* exactly `{ "handle", "world" }`. `handle` is a string of 1 to 1024 visible
ASCII; `world` is 64 lower-case hex digits. Anything else is `400`.
- A handle that does not open, or opens to another world than `world`, answers
  `200 { "entitled": false, "address" }`, exactly those two members: no `handle` (acs-14.5).
  It reads no account and counts under no handle limit.
- Otherwise the pair's limit applies: `WORLD_CHECK_HANDLE_LIMIT` per
  `WORLD_CHECK_HANDLE_WINDOW_SECONDS`, counted per account, world and `addressLimitKey(address)`
  together. Past it: `429` with `retry-after`, for that pair alone. The same handle from another
  source address, and another handle from this source address, are still answered (acs-14.7). A
  handle sealed under a retired key counts with its replacement: they are one account and world.
- Then the account is read and the answer is `200 { "handle", "entitled", "address" }`, exactly
  those three: `handle` is `handles.seal(account, world)`, so a handle presented under a retired
  key comes back under the current one (acs-14.6) and one under the current key comes back equal.
  An account that is gone (`account` resolves undefined) answers exactly as one that is not
  entitled: the same status, headers and body (acs-14.4).
- An answered handle check logs **nothing**: its caller is anonymous.

*Both forms:* when `options.account` rejects, the answer is `500`, and one line is logged with the
account's `sub`, the time and nothing of the error's message. A ticket presented in that request
is spent all the same. No log line of either route ever holds a world, a name, a handle, a ticket
or an address (acs-14.8): to prove it, use values for each that cannot occur by accident and
check every captured line.

A body the sender abandons gets no answer and nothing breaks; do not spend effort there beyond one
test if you want it.

### `src/server.ts` (`startServer`)

- Order at start: the configuration; `readHandleKeys`; the login keys; the attestation keys;
  `createHandleKeys` when the file was absent. A refused start writes nothing and listens on
  nothing, as today.
- `local-dev`: the first start writes `handle-keys.json` beside the login key file (owner-only); a
  second start reuses it, so a handle answered before a restart equals the one answered after.
- `hosted-dev`: needs a handle key file marked `hosted-dev` beside its key file (or where
  `MR_ACCOUNT_HANDLE_KEY_FILE` says), with no group or other access; the service never writes it.
  With login and attestation key files present and no handle key file, the start is refused with
  `setting` `'MR_ACCOUNT_HANDLE_KEY_FILE'`. With no key files at all it is still refused naming
  `'MR_ACCOUNT_KEY_FILE'`.
- `production`: `MR_ACCOUNT_HANDLE_KEY_FILE` unset is refused naming it (acs-14.9); set to a path
  with no file, refused naming it too; set to a valid file marked `production`, the start goes on
  to today's refusal naming `'MR_ACCOUNT_PROFILE'` (this build holds no external signer).
- Both routes are served when the profile has a sign-in step (the dev profiles), composed in front
  of the provider like `/attest`. The source address comes from
  `createSourceAddress(config.trustedProxies)`. Lines go to `startServer`'s `log`.
- `/attest` answers as before.

### The recipe (`ops/auth/`, driven by `src/deployment.test.ts`)

- Each account container trusts the private ranges a compose network is made from, so the address
  it reports for a request that came through Caddy is the one Caddy saw, never the Caddy
  container's own. A request made to the service from inside its own container (peer
  `127.0.0.1`) is not trusted: its `X-Forwarded-For` is ignored and its address is `127.0.0.1`.
- Caddy replaces whatever `X-Forwarded-For` a client sends, so a forged one never becomes
  `address`.
- Caddy serves the issuer and its two check names. For `local-dev`: `localhost:4455`,
  `ipv4.localhost:4455`, `ipv6.localhost:4455` (send the `Host` header yourself to the published
  port, as the file's `send` helper already does).
- The handle key file lives in the keys volume (`/var/lib/account-service/keys/handle-keys.json`),
  so the runbook's backup and restore carry it.

## Part A — `src/worldHandle.test.ts` (new), and appended to `src/keys.test.ts`, `src/config.test.ts`, `src/store/sqliteAdapter.test.ts`, `src/rateLimit.test.ts`

| File | Gates its tests must carry | What to cover |
|---|---|---|
| `src/worldHandle.test.ts` | acs-14.5, acs-14.6 | the codec contract above: stability, difference by account, world and key, round trip, retired keys, every way `open` must answer undefined, `seal`'s refusals |
| `src/keys.test.ts` | acs-14.6 | `generateHandleKey`, `readHandleKeys`, `createHandleKeys`: every file rule and refusal (naming the setting, leaking nothing), the three profiles, a two-key file keeps its retired key, nothing written on a refusal |
| `src/config.test.ts` | acs-14.9 | both settings on all three profiles; production without the handle key file setting; the order of production's refusals; no value repeated. **Existing tests that build a valid production configuration (the `PRODUCTION` constant and anything else that expects a production env to load) need the new setting: update them from the spec, and say which in your report** |
| `src/store/sqliteAdapter.test.ts` | acs-14.3 | `take`: gives a live record once and never again; removes an expired record and gives nothing; a second model or id is untouched; a file-backed store's bytes; two stores on one file cannot both take one record |
| `src/rateLimit.test.ts` | acs-14.7 | `createSourceAddress` (every clause of the rule), `addressLimitKey`, `maxKeys` |

## Part B — `src/worldTicket.test.ts` (new), and appended to `src/server.test.ts`, `src/deployment.test.ts`

| File | Gates its tests must carry | What to cover |
|---|---|---|
| `src/worldTicket.test.ts` | acs-14.1, .2, .3, .4, .5, .6, .7, .8 | `createWorldTickets` and `createWorldRoutes` over a real `openAccountStore(':memory:' or a temp file, clock)`, a real `createHandleCodec` over `generateHandleKey()` keys, ID tokens you sign with `jose` under `generateSigningKey()` keys, a fake `account`, a `sourceAddress` you control, and a fake clock. Every row of both tables, both forms, every limit, every log rule, the store's bytes |
| `src/server.test.ts` | acs-14.1, .2, .8, .9 | through `startServer` and a real sign-in (the file already signs an account in to an ID token: reuse its helpers): a ticket is issued and redeemed and the answer's handle re-checks; the log gains the lines above and never a world, name, handle, ticket or address; the database file's bytes hold no ticket text; the start rules above for all three profiles; the entry file as a process refuses a production env with no handle key setting, exits 1 and names it on stderr. **Existing hosted-dev starts in this file need a handle key file, and "production with valid settings, since there is no external signer" needs the setting naming a valid file: update them from the spec, and say which in your report** |
| `src/deployment.test.ts` | none (no gate id on these) | in the existing local-dev stack: a ticket issued through Caddy and redeemed through Caddy with a forged `X-Forwarded-For`, whose `address` is an IP address that is neither the forged one nor the Caddy container's (ask docker for that); a check sent from inside the account container with a forged `X-Forwarded-For` answers `127.0.0.1`; a check under `ipv4.localhost:4455` is answered and discovery under that host is not (`421`); and in the backup drill, a handle answered by the source stack equals the one the restored stack answers for the same account and world. Keep docker work small: reuse the stacks the file already brings up |

## What to hand back

1. The files, written into `WT`.
2. A short report: per file, the tests added and the gate ids they carry; every existing test you
   changed and why; the cheapest wrong implementations you made sure fail; anything in the
   contracts that is ambiguous or that you think is wrong (**findings**, apart from the tests: a
   defect you believe the contract has, or a question), and anything you could not cover.
3. Do not weaken or delete an existing test beyond the fixture updates named above.
