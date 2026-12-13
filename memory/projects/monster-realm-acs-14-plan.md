# acs-14 plan — the account service issues world tickets and answers a world's check

Spec: `specs/monster-realm-v2/M-account-service.spec.md` §acs-14 (EARS acs-14.1 to acs-14.9).
Design SSOT: game `docs/refactors/account-checks.md` §5.2 (design B). Worktree
`projects/monster-realm/.claude/worktrees/acs-14`, branch `slice/acs-14`, base `origin/master`
1e17ffda. Tier: hard (an unauthenticated route, a new secret, per-address limits).

## What is measured

- **Node's own AES-SIV.** `createCipheriv('aes-256-siv', <64 bytes>, null)` works on Node 24.22.3
  (OpenSSL 3.5.9) on this host and in the pinned image `node:24.22.3-alpine@sha256:116b…`:
  RFC 5297 A.1 (`aes-128-siv`) gives the RFC's tag and ciphertext; two seals of one plaintext are
  equal; a changed tag, body or key fails at `final()`; a 32-byte key is refused; the plaintext
  must be given in one `update`. So the handle needs no new dependency.
- **Addresses.** `new URL('http://[<v6>]/').hostname` gives the RFC 5952 form and folds an
  IPv4-mapped address to hex pairs (`::ffff:7f00:1`), which is turned back into dotted IPv4; a zone
  id throws. `net.BlockList` matches an IPv4-mapped address against an IPv4 block.
- **The compose recipe passes settings by name** (`ops/auth/docker-compose.yml` lists each one), so
  a new `MR_ACCOUNT_*` setting reaches no container, and Caddy learns no new site name, without an
  edit to that file. It is not in `touches:`; it is asked for with `mr-touches widen` at the step
  that measures it (the deployment test red on the recipe).
- **`jose` is imported by production code (`attest.ts`) and not declared** (acs-3 note n1).
  `account-service/package.json` is in this slice's `touches:`: declare `"jose": "6.2.18"` (the
  version the lock pins under `oidc-provider`) and regenerate the lock's root entry.
- **acs-15's `touches:` hold `attest.ts` and not `worldTicket.ts`**, so nothing this slice adds may
  import from `attest.ts`: what the routes share with it lives in the new module and `attest.ts`
  imports it.
- **Existing pins the criteria change** (the tester rewrites them from the spec):
  `config.test.ts` `PRODUCTION` (a valid production configuration now names a handle key file);
  `server.test.ts` "production with valid settings, since there is no external signer", and every
  hosted-dev start there (a hosted-dev start now needs a handle key file).
- Baseline: `just account-test` 17 files, 1543 passed, 39 s (Docker Desktop up).

## Design

Functional core: `worldHandle.ts` (what a handle is) and the limiter. Shell: `worldTicket.ts` (the
ticket store calls and the two routes), `keys.ts` (the handle key file), `config.ts` (two
settings), `server.ts` (composition).

1. **Handle** (`worldHandle.ts`, pure). `createHandleCodec(keys)` gives `seal(account, world)` and
   `open(handle)`. A handle is `<kid>.<base64url(tag ‖ ciphertext)>`: AES-SIV (RFC 5297,
   `aes-256-siv`, a 64-byte key, no associated data) over the world's database identity (32 bytes)
   followed by the account's subject. `seal` uses the first key; `open` picks the key by `kid`
   among all of them, so a retired key still opens, and answers undefined for anything that is not
   the canonical spelling of an intact handle. An account is 1 to 255 visible ASCII; a world is 64
   lower-case hex digits (a SpacetimeDB identity).
2. **Handle keys** (`keys.ts`). A handle key file like the other key files:
   `{ "profile": …, "keys": [ { "kty": "oct", "kid": …, "k": <64 bytes, base64url> }, … ] }`, the
   first key current, the rest retired. `MR_ACCOUNT_HANDLE_KEY_FILE` names it; on a dev profile it
   defaults to `handle-keys.json` beside the login key file (so the recipe's keys volume and its
   backup already hold it); `production` has no key file and must set it (acs-14.9, refused in
   `loadConfig`). `local-dev` makes the file on first start; `hosted-dev` and `production` never do:
   a new key gives every account a new handle in every world, which a world reads as another
   account. Every refusal is a `ConfigError` naming `MR_ACCOUNT_HANDLE_KEY_FILE`, with no key
   material. `readHandleKeys` (reads, never writes) runs before the login keys are loaded and
   `createHandleKeys` (makes the file on `local-dev`, refuses its absence elsewhere) after, so a
   refused file leaves nothing written.
3. **Tickets** (`worldTicket.ts`, `sqliteAdapter.ts`). `createWorldTickets(store)` gives the one
   issuing function `issue(account, world)`: 32 random bytes as base64url, stored as model
   `WorldTicket` under the SHA-256 of that text with `{ account, world }` for 60 s. `spend(ticket)`
   calls the store's new `take(model, id)`: one `DELETE … RETURNING` that removes the record and
   returns it only when it was live, so two presentations cannot both get it and a presented
   ticket is gone whatever the answer.
4. **Source address** (`rateLimit.ts`, `config.ts`). `MR_ACCOUNT_TRUSTED_PROXY` is a comma-separated
   list of addresses and CIDR blocks (at most 16), parsed by `loadConfig` into
   `trustedProxies: { address, prefix, family }[]`. `createSourceAddress(blocks)` reads a request's
   source: the socket's peer address, or, when that peer is in a block, the last entry of
   `X-Forwarded-For` when it is an address. Always in one canonical spelling. Unset: nobody is
   trusted. The provider's handler still removes every forwarding header.
5. **Routes** (`worldTicket.ts`, composed in `server.ts` beside `/attest`, each on its exact
   request target, never throwing).
   - `POST /ticket` under the issuer's host: bearer ID token (the same check `/attest` makes, moved
     to the new module, entitlement not required), body exactly `{ world }` (1 to 512 visible
     ASCII, at most 1024 bytes), at most 10 a minute per account, then `{ ticket }`. CORS as
     `/attest` (the client's page calls it).
   - `POST /world/check` under the issuer's host and under `ipv4.<host>` and `ipv6.<host>`: no
     token, no CORS. Order: method; the source address's limit (120 a minute, counted before the
     body is read); body (`415`/`413`/`400`), exactly `{ ticket, names, world }` or
     `{ handle, world }`. Ticket form: spend; unknown, spent, expired or issued for a name not in
     `names` gets the one fixed `403`; otherwise the account is read and the answer is
     `{ handle, entitled, address, name }`. Handle form: a handle that does not open, or opens to
     another world, gets `{ entitled: false, address }`; otherwise the pair's limit (12 an hour per
     account, world and source address), the account read, and `{ handle, entitled, address }` with
     the handle under the current key. A gone account and one not entitled answer alike. An account
     read that throws is `500` and the pair's hit is given back.
   - One line per ticket issued and per check answered for a known account, `sub=` and `at=` only.
6. **Recipe.** `Caddyfile`: the two family sites beside the issuer's, and `X-Forwarded-For` set to
   the peer Caddy saw. `docker-compose.yml` (widened): `MR_ACCOUNT_TRUSTED_PROXY` for the account
   containers (the private ranges a compose network is made from) and the family sites for Caddy.
   Runbook: the `A`-only and `AAAA`-only records, the handle key file at a hosted-dev start, its
   rotation and backup, and that an IPv6 source reaches Caddy only on a network with IPv6.

## Boundary contracts (the tester brief carries these in full)

`config.ts` `Config.handleKeys { path, generateIfMissing }`, `Config.trustedProxies`,
`AddressBlock`; `keys.ts` `HandleJwk`, `HandleKeys`, `HANDLE_KEY_FILE_NAME`, `generateHandleKey`,
`readHandleKeys`, `createHandleKeys`; `worldHandle.ts` `createHandleCodec`, `HandleCodec`;
`store/sqliteAdapter.ts` `AccountStore.take`; `rateLimit.ts` `createSourceAddress`, `addressLimitKey`, `maxKeys`;
`worldTicket.ts` `TICKET_PATH`, `WORLD_CHECK_PATH`, the limit and size constants,
`createWorldTickets`, `worldCheckHosts`, `createWorldRoutes`, `createIdTokenCheck`.

## Order of work

1. Plan review (reviewer, red-team), ledger CHECKs. 2. Tester (opus): the test files below.
3. Red proof per gate. 4. Implement: handle, keys, config, store, source address, routes, server,
`attest.ts` re-point, manifest. 5. Recipe and the widen. 6. Docs. 7. Lenses (reviewer, red-team,
verifier; no module or game-core change, so no reducer or desync lens). 8. `just ci`, `mr-gates check`.

## Gates → tests

| Gate | Files |
|---|---|
| acs-14.1 | `worldTicket.test.ts`, `server.test.ts` |
| acs-14.2 | `worldTicket.test.ts`, `server.test.ts` |
| acs-14.3 | `worldTicket.test.ts`, `store/sqliteAdapter.test.ts` |
| acs-14.4 | `worldTicket.test.ts` |
| acs-14.5 | `worldTicket.test.ts`, `worldHandle.test.ts` |
| acs-14.6 | `worldHandle.test.ts`, `worldTicket.test.ts`, `keys.test.ts` |
| acs-14.7 | `worldTicket.test.ts`, `rateLimit.test.ts` |
| acs-14.8 | `worldTicket.test.ts`, `server.test.ts` |
| acs-14.9 | `config.test.ts`, `server.test.ts` |

`deployment.test.ts` gains ungated tests of the recipe (a ticket issued and redeemed through
Caddy; `address` is the caller's and never the proxy's or a forged header's; a family host
answers the check).

## plan-delta

- Limits are this build's defaults, none set by the spec: tickets 10 a minute per account; checks
  120 a minute per source address and 12 an hour per account, world and source address.
- The family names are derived, `ipv4.<issuer host>` and `ipv6.<issuer host>` (the host with its
  port, as `URL.host` gives it): no setting.
- `world` in `/world/check` is 64 lower-case hex digits; lpw-23 sends the identity in that form.
- A malformed body (`400`) and a request over its address's limit (`429`) spend nothing: neither
  reads a ticket. A well-formed request spends its ticket whatever follows.
- No `docs/DECISIONS.md` entry: the design record holds the design, lpw-23 rewrites the entries.

After the plan review (reviewer, red-team; no blocker):

- acs-14.9 also covers a file that is not there: `readHandleKeys` refuses a missing file at once on
  a profile with no key file of its own (`production`), naming `MR_ACCOUNT_HANDLE_KEY_FILE`, before
  the external-signer refusal. A dev profile's missing file is refused, or made, after the login
  and attestation keys, so a hosted-dev start with no key file still names `MR_ACCOUNT_KEY_FILE`.
  The second step is `createHandleKeys(config)`, called only when the first found no file.
- A trusted peer that wrote no usable `X-Forwarded-For` entry has no source address: the check
  answers `400` and never the proxy's own address (a world stores `address`).
- Limits count an IPv6 source under its /64 (`addressLimitKey`); `address` in an answer stays the
  whole address. A limiter takes `maxKeys` and refuses a new key past it: keys on this route are
  free to whoever calls it.
- Stated bounds: `names` is 1 to 16 entries of 1 to 512 visible ASCII, the check's body at most
  16 KiB, `handle` 1 to 1024 visible ASCII, `ticket` 1 to 128 visible ASCII (a ticket of another
  shape is simply not found: the fixed `403`).
- A ticket for a gone account redeems as `{ handle, entitled: false, address, name }`, never `403`.
- The handle form logs nothing when it answers: its caller is anonymous and would write lines at
  will. A ticket issued and a ticket redeemed log one line each; a failure of the service logs one.
  The pair's hit is kept on a failure: during an outage a caller must not be able to repeat the
  account read without bound.
- `open` looks keys up in a `Map` (a `kid` named `constructor` finds nothing); a key file with two
  equal keys is refused, as two equal `kid`s are.
- Recipe: compose sets `MR_AUTH_SITE` to the issuer and its two check names for `local-dev` and
  `hosted-dev`; the Caddyfile's site line is unchanged. `production` keeps the issuer alone until
  acs-11 names its host.
- Accepted, written in `docs/account-service.md`: whoever redeems a ticket can state any world's
  identity and receive that world's handle for the player (design record §3.2); a handle's length
  shows its subject's length; a holder of a valid handle sees `429` where an invalid one never
  does; Node's own request timeout bounds a slow body, as on every route; `/ticket` verifies the
  token before any limit, as `/attest` does.
- Not built: a per-route body timeout; a per-address limit on `/ticket`.

After the lens batch (reviewer, red-team on the built code, verifier):

- The limiter key bounds are 1,000,000 source addresses and 250,000 pairs: at 100,000 a modest
  flood of new IPv6 /64s refused every new caller.
- A handle key path that is a link to nothing is refused before any key file is made; a handle
  key file setting that names the key file or the database is refused in `loadConfig`.
- An IPv4-mapped IPv6 entry in `MR_ACCOUNT_TRUSTED_PROXY` is refused: it would match nothing.
- The shared ID-token check returns the token's claims; `attest.ts` reads the entitlement claim
  itself, so nothing of the attestation's stays in `worldTicket.ts` when `attest.ts` goes.
- Tests added by a second tester round for eight wrong implementations the red-team found
  unprotected (the ticket's 60 s as a number, the documented limits, a body with no
  `Content-Length`, a failed handle check's place in the count, a member more than a form).
- Accepted: two processes writing one database file can answer `500` for a spend under
  contention (the ticket stays live); the service is one process. A source address that a
  trusted proxy reports and that is itself private is answered as it is (Docker Desktop shows
  Caddy every caller as the gateway). No route-level test fills a limiter's key bound.
