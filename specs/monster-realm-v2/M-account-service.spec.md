# Spec: M-account-service — accounts, ownership and attestations (dev issuer now, Steam later)

**Status:** authored 2026-11-16 from the operator's rulings on monster-realm#821 and the same
day's follow-ups; revised the same day into two phases (the operator supplies the Steam app id and
publisher key about two months before early access); revised 2026-11-23 (phase 2 builds against Steam's development App ID 480, except production); the slices are the `### acs-` sections under "Slices", against game `master`
`08d4d12f` · **Project:** monster-realm (a new `account-service/` package, the server module, the
client, the desktop shell) · **Design SSOT:** the game's `docs/DECISIONS.md` entries "Every player
must own the game on Steam, for now", "The account service is our own small OIDC issuer; Steam is
the only player sign-in" and "A private world checks an
account itself: a one-use ticket at first contact, then the account's handle" · **Target:** the early-access release (ownership on every world) and the
official server (sign-in). **Anchors are symbols and files, never line numbers.** **Doctrine:**
`standards/testing-tdd.md` (no new eval scripts, source-text scans or checks-of-checks).

Slice ids use the `acs-` prefix. Build order is file order. A slice carrying `blocked:` is skipped
until its lifting event.

- **Phase 1 — the dev and test account service (acs-1 to acs-7), now.** The same service and token
  shape as production, with an email-and-password sign-in step in place of Steam and an
  entitlement each dev account carries or lacks as an admin sets it. It runs on `localhost` for
  development and tests, and at `auth.monster-realm.spookyowltech.com` for testing from other
  machines. Everything that consumes accounts (the world ticket, the module's ownership rule, the
  client's sign-in screen, M-local-play's world binding) builds and tests against it.
- **Phase 2 — Steam and production (acs-8 to acs-12).** It adds the Steam sign-in steps and the
  ownership check behind the same token shape, so nothing built in phase 1 changes but
  configuration. Operator, 2026-11-23: the operator has a Steamworks partner account, and until
  Valve has verified the operator's identity (about four weeks) and the game's own app exists,
  development uses App ID 480 (Spacewar, Valve's app for development). So acs-8, acs-9, acs-10 and
  acs-12 build now, in the dev profiles, against 480 and the Steam stub. acs-12 still follows
  M-local-play's shell (lpw-11). Only acs-11, production, stays `blocked:operator-steamworks` until
  the operator supplies the game's app id and publisher Web API key. 480 proves the sign-in steps,
  never ownership of our game: every Steam account can run Spacewar, and `CheckAppOwnership` answers
  only for the publisher's own apps. In the dev profiles, a Steam player is therefore entitled by
  the same admin flag as a dev account (`decision-defaulted:steam-dev`).

## Problem / intent

The operator ruled (2026-11-16): **for now, every player must own the game on Steam to play**,
browser players included, in every way to play — the official server, a friend's server and a
single-player world. Three things follow, and none exists today:

1. **An issuer the official server trusts.** SpacetimeDB accepts only signed JWTs from an issuer
   with OIDC discovery and a key set. Steam issues none (its browser sign-in is OpenID 2.0, its
   tickets are opaque and checked with our secret publisher key), so a service of ours must check
   Steam and sign the JWT. `ALLOWED_ISSUERS` in `server-module/src/accounts.rs` is still the
   fail-closed `.invalid` placeholder.
2. **Proof of ownership in worlds we do not run.** A friend's host cannot call Steam's publisher
   APIs (it would need our key), and a browser has no Steam ticket at all. A world
   checks the account itself: the player's one-use ticket at first contact and the account's handle
   after it, each answered by our service with the entitlement (`acs-14`; built in the module by
   lpw-23 and in the client by lpw-24). It replaced a signed per-world attestation, which acs-15 and
   lpw-33 removed; where a section below says "attestation", it is the record of that design.
3. **A sign-in for browser players that proves ownership.** Steam's OpenID 2.0 proves a Steam
   account, not a purchase, so the service checks the licence with `CheckAppOwnership` before it
   issues anything.

One service does all three: an OIDC provider built on `oidc-provider` (MIT, OpenID Certified,
v9.x). Its sign-in step is a pluggable method: the dev method now, the two Steam methods in phase
2. Every method yields the same token shape (`sub`, `aud`, `mr_ent`), so the module, the client and
the attestation never learn which method signed a player in.

## Research record (2026-11-16)

- **Valve.** `ISteamUserAuth/AuthenticateUserTicket` takes the publisher key, the app id, the hex
  ticket and an `identity` string ("only tickets created with that parameter will successfully
  authenticate"; the ticket comes from `GetAuthTicketForWebApi(identity)`, SDK 1.57+), returns the
  player's SteamID, and must be called from a secure server. `ISteamUser/CheckAppOwnership` (v4,
  partner host, publisher key) returns `ownsapp`, `permanent` (false for Family Sharing, free
  weekends and PC café), `ownersteamid` (the true owner under Family Sharing) and `sitelicense`.
  Steam's browser sign-in is OpenID 2.0, verified by posting the reply back with
  `openid.mode=check_authentication`.
- **SpacetimeAuth** (Clockwork Labs' hosted OIDC issuer, beta) exchanges a Steam session ticket
  (grant `urn:spacetimeauth:steam-ticket`, identity `spacetimeauth`) for an ID token carrying
  `steam_owned_games`. It has no Steam sign-in for a browser, its subject is its own user id (not
  the SteamID), and it has no per-world attestation; rejected (see Named deferrals).
- **Better Auth** (the game repo's never-deployed recipe in `ops/auth/`, with no `docs/DECISIONS.md` entry behind it) has no official Steam method; a third-party OpenID 2.0 plugin is at 0.1.1, and a
  ticket grant and the attestation route would be ours either way; rejected.
- **`oidc-provider` 9.15.0** (`panva/node-oidc-provider`): authorization code with PKCE,
  `registerGrantType` for a custom grant, `rotateRefreshToken`, app-owned interactions
  (`interactions.url`), a storage `adapter`, ES256 keys, and external signing keys (a KMS holds the
  private key).
- **`steamworks.js`** exposes `getAuthTicketForWebApi` (typings fixed in 0.3.2); Electron 21+'s
  memory cage broke older versions' ticket calls, so the shell slice pins a version measured
  against its Electron.
- **BitCraft** (Clockwork Labs' own SpacetimeDB game, on Steam) appears, from a third-party tool,
  to sign in through its own API rather than SpacetimeAuth's Steam path: an issuer of its own in
  front of SpacetimeDB, the shape chosen here. Unconfirmed; BitCraft has no browser client and no
  player-hosted servers.
- **App ID 480** (operator, 2026-11-23) is Valve's development app. Any Steam account can run it,
  so a ticket made with `GetAuthTicketForWebApi` under 480 and Steam's OpenID sign-in exercise the
  real Steam steps, but nothing under 480 can say whether a player owns our game. Its achievements,
  stats and lobbies are Spacewar's and shared with every developer who uses it. The operator
  registered an ordinary Web API key on 2026-11-23 (domain `localhost`). Steam's
  `ISteamWebAPIUtil/GetSupportedAPIList` for that key lists `ISteamUserAuth/AuthenticateUserTicket`
  v1 and not `CheckAppOwnership`, so a dev profile can check a real ticket under 480 but can never
  check ownership. acs-8 records the live result in `docs/account-service.md`.

## Named deferrals (declared, not dropped)

| Deferred | Target | Why |
|---|---|---|
| The live ownership check (`CheckAppOwnership`) and the game's own app id | acs-11 | The operator supplies the game's app id and publisher key once Valve has verified the operator (about four weeks from 2026-11-23); until then App ID 480 and the dev entitlement flag stand in, and acs-8 to acs-10 and acs-12 build against them |
| The production issuer's location | acs-11 (the operator names it) | `spookyowltech.com` hosts dev and test only, until the operator chooses where production runs |
| Guest (anonymous) play on the official server | the operator ("for now") | Ownership is required; the guest claim flow (`start_guest_claim`/`complete_guest_claim`) stays built and tested but no guest reaches `join_game` on an enforcing build (acs-6) |
| High availability (a second instance, Postgres) | after the official server's first month | One instance with SQLite on a volume and an hourly backup; discovery and keys are cached by every host for minutes to hours, so a short outage blocks only new sign-ins and new binds |
| SpacetimeAuth as the issuer | revisit if it gains Steam sign-in for browsers and SteamID subjects | Browser players must prove ownership; its subject is not the SteamID, so a browser and a desktop session would be two accounts |
| Steam game-server auth (`BeginAuthSession`) on friends' servers | none for now | Browser players need the attestation anyway; one mechanism, not two |
| A holder-bound credential instead of the per-world attestation | the "upgrade path" in the attestation decision | Unchanged from monster-realm#821 |
| Non-Steam sign-in methods for players (Google, Discord, …) | none while ownership is Steam-only | A method that cannot prove a Steam licence cannot satisfy the ownership rule |
| Ownership re-checked inside an existing world binding | accepted risk (below) | A binding is permanent and offline by design |

## Decisions the operator owns (defaults recorded; each reversible)

- `decision-defaulted:account-service-stack=node-ts-oidc-provider-in-game-repo` — TypeScript on the
  Node version the repo pins, `oidc-provider` 9.x, `jose` for the attestation, one package at
  `account-service/` in the game repo with its own lockfile and CI job (consumed by acs-1).
- `decision-defaulted:account-store=sqlite-single-instance` — provider storage, refresh tokens,
  pending sign-ins, the deny-list, dev accounts and (phase 2) Steam reply nonces in one SQLite file
  (consumed by acs-1).
- `decision-defaulted:dev-issuers=localhost-4455-and-auth-monster-realm-spookyowltech-com` — the
  local dev issuer is `http://localhost:4455`, the hosted dev and test issuer
  `https://auth.monster-realm.spookyowltech.com` (the operator's domain; `monster-realm` gets its own
  subdomain, and services live under it). Each has its own keys; test and dev builds of the module
  trust both, release builds trust neither (consumed by acs-1, acs-5, acs-6).
- `decision-defaulted:dev-entitlement=per-account-admin-flag-default-entitled` — a dev account
  carries `mr_ent` unless the admin command creates it without, so the not-owned path is testable
  with no Steam account (consumed by acs-2).
- `decision-defaulted:hosted-dev-host=operator-choice-recommend-small-vps-or-tunnel` — the hosted dev
  instance runs acs-4's recipe on whatever host the operator points the subdomain at; recommended a
  small VPS, or the dev machine behind a tunnel, with Caddy obtaining the certificate (consumed by
  acs-5).
- `decision-defaulted:ownership=permanent-licence-held-by-the-player` — (phase 2) entitled when
  `CheckAppOwnership` reports `ownsapp`, `permanent`, not `sitelicense`, and `ownersteamid` equal to
  the player's SteamID: a Family Sharing borrower, a free weekend and a PC café do not count, a
  refund removes entitlement at the next issuance (consumed by acs-8). Relaxing it is one policy
  function.
- `decision-defaulted:token-lifetimes=id-1h-refresh-30d-rotating-attestation-5m` — entitlement is
  re-read at every issuance, so a refund, ban or dev-flag change reaches the official server within
  an hour (consumed by acs-2, acs-3, acs-9, acs-10).
- `decision-defaulted:subjects=steam-steamid64-and-dev-uuid` — `sub` is `steam:<steamid64>` for both
  Steam methods and `dev:<uuid>` for dev accounts (consumed by acs-2, acs-9, acs-10).
- `decision-defaulted:entitlement-claim=mr_ent-base-game` — the ID token and the attestation carry
  `mr_ent: ["base-game"]`, issued only to entitled players; the module checks the claim, not the
  issuer alone, so a later free tier is an issuance change (consumed by acs-2, acs-3, acs-6, lpw-15).
- `decision-defaulted:steam-ticket-identity=monster-realm-account` — (phase 2) the identity string
  the shell passes to `GetAuthTicketForWebApi` and the service passes to `AuthenticateUserTicket`
  (consumed by acs-9, acs-12).
- `decision-defaulted:rate-limits=ticket-30h-per-steamid-60m-per-ip-attest-20h-dev-5-per-10m` —
  ticket exchanges 30 an hour per SteamID and 60 a minute per IP; attestations 20 an hour per
  account; dev password failures 5 per 10 minutes per account (consumed by acs-2, acs-3, acs-9).
- `decision-defaulted:steam-dev=app-480-dev-flag-entitlement-default-not-entitled` — (phase 2,
  operator 2026-11-23) the dev profiles (`local-dev`, `hosted-dev`) may take
  `MR_STEAM_APP_ID`, and accept only `480`, so a dev deployment can never act for the game's own
  app. They may also take `MR_STEAM_WEB_API_KEY`, the operator's ordinary Web API key, which is
  optional and is used only for a live ticket check. On the operator's machine it lives in
  `~/.config/monster-realm/steam-dev.env` (mode 600, outside every repository, with
  `MR_STEAM_APP_ID=480`), and a run sources that file and never prints it, copies it or commits it. They never take `MR_STEAM_PUBLISHER_KEY`,
  which stays production's alone. With 480 set, a dev profile offers the Steam sign-ins beside the
  password form. A Steam player's entitlement there is the admin flag
  (`set-entitlement steam:<steamid64> entitled`), and an account with no flag is not entitled:
  the hosted dev issuer is reachable from the internet, and any Steam account can run 480.
  `checkAppOwnership` is never called outside `production` (consumed by acs-8, acs-9, acs-10,
  acs-12).

## Operator questions (open)

- **Hosted dev instance (operator-owned).** The operator points
  `auth.monster-realm.spookyowltech.com` at a host that can run acs-4's recipe and records the host
  in the game's `docs/account-service.md`. Until then development and tests use `localhost` only;
  acs-5 waits.
- **Steamworks app and publisher key (operator-owned; planned about two months before early
  access).** The service needs the game's Steam app id and a publisher Web API key; the shell needs
  the app id. Status, 2026-11-23: the operator's Steamworks partner account exists and Valve is
  verifying the operator's identity (about four weeks), so App ID 480 stands in for development
  (`decision-defaulted:steam-dev`). The ordinary Web API key for the dev profiles' live ticket check
  was registered on 2026-11-23 (see `decision-defaulted:steam-dev` for where it lives). Lifting event for `blocked:operator-steamworks`: the operator records the app id in
  `docs/account-service.md` and stores the publisher key in the production deployment's secret
  store.
- **Production host and issuer domain (operator-owned, with the Steam inputs).** Where production
  runs and the issuer URL every release module will trust. Recommended: one small container with a
  persistent volume on a managed host, discovery and keys behind a CDN, signing keys in that host's
  KMS.

## Risks / flags

- **Phase 2 lands about two months before early access.** Four slices (acs-8 to acs-11) and the
  shell's (acs-12) fit that window only because phase 1 already built the provider, the token
  shape, the attestation, the module's rule and the client screen; phase 2 adds sign-in steps and
  configuration. Valve's response fields are re-confirmed against its partner documentation when
  phase 2 starts (acs-8).
- **A dev issuer must never be trusted by a release build.** The dev issuers' keys are ours but
  their accounts are made by an admin command, so a release module that trusted one would admit
  anyone the admin made. acs-6 makes the trusted issuer list a property of the build, and its test
  checks the release recipe lists neither dev issuer.
- **The issuer is a single point of failure for new sign-ins and new binds.** Hosts cache the key
  set (SpacetimeDB 2.11.0: refreshed after 300 s, dropped after 7,200 s), so play continues for
  connected and bound players; the CDN serves discovery and keys independently of the container.
- **Ownership inside a bound world is checked once.** A player refunded after binding keeps
  playing in that world until its host removes them; every other world and the official server
  see the refund at the next issuance. Accepted: a binding is offline by design.
- **A host can patch the module it runs** and switch ownership off on its own server. Accepted:
  ownership on a self-hosted server is as strong as the host's own build; the official server and
  every unmodified build enforce it.
- **The publisher key opens every partner API for the app.** It lives only in the production
  deployment's secret store, is read by one module (`steam/webApi.ts`), and never appears in a log,
  an error or a response.
- **Steam's OpenID reply is the weakest input.** It is checked by Steam (`check_authentication`),
  and its return address, endpoint, claimed id and single-use nonce are checked by us; a failure of
  any one ends the sign-in.

## Slices

### acs-1 — the account service: a provider that serves discovery and keys, runnable on localhost

type: feature · tier: hard
touches: account-service/package.json, account-service/package-lock.json, account-service/tsconfig.json, account-service/vitest.config.ts, account-service/src/server.ts, account-service/src/config.ts, account-service/src/config.test.ts, account-service/src/provider.ts, account-service/src/provider.test.ts, account-service/src/store/sqliteAdapter.ts, account-service/src/store/sqliteAdapter.test.ts, account-service/src/keys.ts, account-service/src/keys.test.ts, docs/account-service.md, justfile, .github/workflows/ci.yml, biome.json, .gitignore
after: []
- Contract: `server.ts` starts `oidc-provider` 9.x from `config.ts`, which loads one of three profiles: `local-dev` (issuer `http://localhost:4455`), `hosted-dev` (issuer `https://auth.monster-realm.spookyowltech.com`) and `production` (issuer, Steam app id and key reference supplied in phase 2). `keys.ts` loads ES256 signing keys by `kid` from a file (dev) or an external signer (production) and publishes only public keys; `local-dev` generates its keys on first start into a gitignored directory. `sqliteAdapter.ts` implements the provider's adapter contract. `just account-dev` runs the `local-dev` profile; `just account-test` runs the package's tests and joins `just ci`. `docs/account-service.md` records the design, the profiles, the operator inputs and the runbook headings.

- **acs-1.1:** WHEN the service starts, THE SYSTEM SHALL serve `/.well-known/openid-configuration` naming its profile's issuer, and a key set holding only public ES256 keys, each with its `kid`.

- **acs-1.2:** WHEN the `production` profile is loaded with any dev-only setting (the dev password method, a dev issuer, a key file marked dev, an `http:` issuer), or a dev profile is loaded with a production issuer or a Steam publisher key, THE SYSTEM SHALL refuse to start and name the setting.

- **acs-1.3:** WHEN an adapter record is written, read, consumed and expired through `sqliteAdapter.ts`, THE SYSTEM SHALL meet the provider's adapter contract, and a consumed or expired record SHALL read as absent.

- **acs-1.4:** WHEN `just account-dev` runs on a clean checkout, THE SYSTEM SHALL serve discovery at `http://localhost:4455` with keys it generated, and a second start SHALL reuse them.

- **acs-1.5:** WHEN `just ci` runs, THE SYSTEM SHALL run the package's lint, typecheck and tests.
- DoD: acs-1.1 to acs-1.5 green; `just ci` green.

### acs-2 — the dev sign-in: email and password behind authorization code and PKCE

type: feature · tier: hard
touches: account-service/src/interactions/router.ts, account-service/src/interactions/router.test.ts, account-service/src/interactions/devPassword.ts, account-service/src/interactions/devPassword.test.ts, account-service/src/interactions/pages.ts, account-service/src/interactions/pages.test.ts, account-service/src/interactions/flow.integration.test.ts, account-service/src/claims.ts, account-service/src/claims.test.ts, account-service/src/rateLimit.ts, account-service/src/rateLimit.test.ts, account-service/src/admin/cli.ts, account-service/src/admin/cli.test.ts, account-service/src/provider.ts, docs/account-service.md
after: [acs-1]
- Contract: the provider's authorization endpoint (code flow, PKCE S256 required, one registered redirect per client; the game client is a public client) hands its interaction to `router.ts`, which in the dev profiles shows the password form (`devPassword.ts`, argon2id hashes). Accounts are created, reset and flagged only by `admin/cli.ts` (no sign-up, no reset mail); each carries an entitlement flag, entitled unless created without. `claims.ts` builds the ID token: `iss`, `sub` `dev:<uuid>`, `aud` the client id, `mr_ent` only when entitled, `iat`, `exp` one hour. Refresh tokens rotate; reuse of a rotated one revokes its chain; every refresh re-reads the account's flag. `pages.ts` renders the form and the not-owned page, which names nothing about the account. The router is the seam phase 2's Steam methods plug into.

- **acs-2.1:** WHEN an entitled dev account signs in with the right password, THE SYSTEM SHALL return an authorization code exchangeable once, within 60 seconds, with the matching PKCE verifier, for an ID token whose claims are exactly those `claims.ts` names, and a refresh token.

- **acs-2.2:** WHEN a dev account created without entitlement signs in, THE SYSTEM SHALL show the not-owned page and issue no code.

- **acs-2.3:** WHEN a wrong password is given five times for one account within ten minutes, THE SYSTEM SHALL refuse that account's attempts until the ten minutes pass, and no answer SHALL say whether the account exists.

- **acs-2.4:** WHEN a refresh token is used, THE SYSTEM SHALL issue a new one and invalidate it, and WHEN an invalidated one is presented, THE SYSTEM SHALL revoke every token of that chain.

- **acs-2.5:** WHEN a refresh finds the account's entitlement removed, THE SYSTEM SHALL refuse it and revoke the chain.

- **acs-2.6:** WHEN the admin command creates or resets an account, THE SYSTEM SHALL store only the argon2id hash, and the command SHALL refuse to run against the `production` profile.

- **acs-2.7:** WHEN a token from this flow is checked with the key set from acs-1.1, THE SYSTEM SHALL verify it, and a token whose `exp` has passed SHALL not verify.
- DoD: acs-2.1 to acs-2.7 green; `just ci` green.

### acs-3 — the attestation route (superseded by acs-14, removed by acs-15)

type: feature · tier: hard
touches: account-service/src/attest.ts, account-service/src/attest.test.ts, account-service/src/keys.ts, account-service/src/keys.test.ts, account-service/src/server.ts, account-service/src/rateLimit.ts, account-service/src/rateLimit.test.ts, docs/account-service.md
after: [acs-2]
- Contract: `POST /attest` takes a bearer ID token from this issuer and `{world, nonce}` (the world's name: `spki:<fingerprint>/<db>`, `dns:<host>:<port>/<db>` or `ip:<address>:<port>/<db>`, as the player's own software authenticated the server; and the nonce that world issued). It returns a compact JWT signed with the attestation key (its own `kid`, its own issuer name `<issuer>/attest`, never the login key): `sub` the account, `aud` the world, `nonce`, `mr_ent`, `iat`, `exp` five minutes, `jti`. The route logs the account and the time, never the world. The public attestation keys of each profile are published as a file the module embeds as data (lpw-15); a dev build embeds the dev profiles' keys, a release build the production keys.

- **acs-3.1:** WHEN an entitled account's valid token asks for an attestation, THE SYSTEM SHALL return one signed by the attestation key whose claims are exactly those in the contract.

- **acs-3.2:** WHEN the bearer token is missing, expired, from another issuer, or lacks `mr_ent`, THE SYSTEM SHALL refuse with no attestation.

- **acs-3.3:** WHEN an account exceeds 20 attestations in an hour, THE SYSTEM SHALL refuse further ones until the window passes.

- **acs-3.4:** WHEN an attestation is checked against the login key set, THE SYSTEM SHALL not verify it, and a login token checked against the attestation keys SHALL not verify (the keys are disjoint).

- **acs-3.5:** WHEN any request to the route is logged, THE SYSTEM SHALL log no world identifier and no nonce.
- DoD: acs-3.1 to acs-3.5 green; `just ci` green.

### acs-4 — the deployment recipe: one container, Caddy in front, a runbook

type: feature · tier: routine
touches: account-service/Dockerfile, ops/auth/docker-compose.yml, ops/auth/Caddyfile, ops/auth/.env.example, ops/auth/README.md, docs/runbooks/observability-dr.md, docs/runbooks/account-service.md, docs/account-service.md
after: [acs-3]
- Contract: the account service replaces the never-deployed Better Auth recipe in `ops/auth/` and its section in `docs/runbooks/observability-dr.md` (§7 points at the new runbook). The image runs as a non-root user with a read-only root file system; the database and keys sit on volumes; Caddy (as `ops/observability/` already uses) terminates TLS with an ACME certificate for the profile's host name, or serves plain `http://localhost:4455` for `local-dev`. The runbook covers start, admin accounts, key rotation (next key published, then promoted, then the old retired), backup and restore, and moving to another host.

- **acs-4.1:** WHEN the image runs, THE SYSTEM SHALL run as a non-root user with a read-only root file system and refuse to start without its profile's secrets.

- **acs-4.2:** WHEN `docker compose` brings up the recipe in `ops/auth/` with the `local-dev` profile, THE SYSTEM SHALL serve discovery at `http://localhost:4455` and keep its database and keys across a restart.

- **acs-4.3:** WHEN a backup is restored into fresh volumes, THE SYSTEM SHALL keep every account, refresh-token chain and key (a drill recorded in the runbook).
- DoD: acs-4.1 to acs-4.3 green; `just ci` green; the runbook complete.

### acs-5 — the hosted dev and test instance at auth.monster-realm.spookyowltech.com

type: feature · tier: routine
touches: docs/runbooks/account-service.md, docs/account-service.md
after: [acs-4]
blocked: operator-dev-host — lifted when the operator points `auth.monster-realm.spookyowltech.com` at a host that can run acs-4's recipe and records the host in `docs/account-service.md` (operator questions); fallback: development and tests use `localhost` only.
- Contract: acs-4's recipe with the `hosted-dev` profile on the operator's host; the runbook records the deployment, the admin accounts made for testers (no passwords in the repo) and the smoke results.

- **acs-5.1:** WHEN the hosted instance is deployed, THE SYSTEM SHALL serve discovery and keys at `https://auth.monster-realm.spookyowltech.com` under a publicly trusted certificate, and the runbook SHALL record the check.

- **acs-5.2:** WHEN a dev build of the client and module, run on another machine, signs in an entitled and a not-entitled tester account against the hosted instance, THE SYSTEM SHALL let only the entitled one join, recorded in the runbook.
- Testers use private worlds on dev builds only where the build names the hosted-dev account service for worlds (lpw-23; operator, 2026-11-22, monster-realm#849). lpw-23 ends the forgeable local-dev attestation key (R-acs-3-DEVKEY-FORGEABLE), so acs-13 was dropped by lpw-35's design.
- DoD: acs-5.1 and acs-5.2 recorded; `just ci` green.
- Once it is deployed, `R-close-M-local-play-ONEFLOW` (MED) can be built: one desktop run from a clean install to a friend's visit with a world ticket. Until then it cannot: a dev module asks this instance alone (`DEV_WORLD_CHECK_URL`, `server-module/src/accounts.rs`), because the host refuses a check address on loopback.

### acs-6 — the module trusts issuers by build and admits only entitled players

type: feature · tier: hard
touches: server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/lib.rs, server-module/Cargo.toml, evals/account-e2e.eval.mjs, justfile
after: [lpw-9, acs-2]
- Contract: the trusted issuer list becomes a property of the build (the game's `docs/DECISIONS.md`, "Ownership is enforced unless a dev feature switches it off"): test and dev builds trust the two dev issuers; release builds trust only the production issuer, which stays the fail-closed `.invalid` placeholder until acs-11. One function `entitled(ctx)` in `accounts.rs`, called by `join_game` before any write: on an enforcing build the caller's connection must carry a token from a trusted issuer whose `mr_ent` names `base-game`, or (from lpw-15) a world binding that carried it. Release builds enforce; test builds do not, so the e2e suite's anonymous joins keep working; a dev-enforcing build (the dev issuers plus enforcement) is what developers and testers run against acs-1 or acs-5. `join_game` is the only door to a player row, so every gameplay reducer inherits the rule. The game's `docs/DECISIONS.md` "Accounts, guest identity and the claim flow" is amended in place: anonymous connections are accepted but cannot join on an enforcing build.

- **acs-6.1:** WHEN an anonymous connection calls `join_game` on an enforcing build, THE SYSTEM SHALL refuse it with one fixed error and write nothing.

- **acs-6.2:** WHEN a connection whose token lacks `mr_ent` (or names no `base-game`) calls `join_game` on an enforcing build, THE SYSTEM SHALL refuse it with the same error.

- **acs-6.3:** WHEN an entitled account from a dev issuer calls `join_game` on a dev-enforcing build, THE SYSTEM SHALL proceed as today.

- **acs-6.4:** WHEN the e2e suite runs on a test build, THE SYSTEM SHALL let anonymous connections join as today (the suite's existing joins are the control).

- **acs-6.5:** WHEN a release build is produced by the recipe that ships modules, THE SYSTEM SHALL enforce ownership and trust neither dev issuer (the recipe's test builds the module and checks both).
- DoD: acs-6.1 to acs-6.5 green; `just ci` and the e2e suite green.

### acs-7 — the client asks a player to sign in before playing

type: feature · tier: hard
touches: client/src/ui/claimModel.ts, client/src/ui/claimModel.test.ts, client/src/ui/claimView.ts, client/src/ui/claimView.test.ts, client/src/ui/screens/mainMenuScreen.ts, client/src/ui/screens/mainMenuScreen.test.ts, client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/main.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts, client/e2e/signin-gate.spec.ts
after: [acs-2, acs-6, lpw-4]
- Contract: toward an `official` or `test` target on an enforcing server, the first screen offers only sign-in (the existing OIDC flow, pointed at the build's issuer; the label is the build's `VITE_MR_OIDC_PROVIDER_NAME`, "Steam" in phase 2) before play; the error from acs-6.1 shows a "You need to own Monster Realm on Steam" message with the store link, never a raw reducer string. The e2e runs against the `local-dev` service with an entitled and a not-entitled dev account.

- **acs-7.1:** WHEN the client connects to an enforcing server without an account, THE CLIENT SHALL show the sign-in screen and call `join_game` only after sign-in.

- **acs-7.2:** WHEN `join_game` is refused for ownership, THE CLIENT SHALL show the not-owned message with the store link and offer sign-in again.

- **acs-7.3:** WHEN the target is `local` or `private`, THE CLIENT SHALL not show this screen (the world's own account check has its messages there, lpw-24).

- **acs-7.4:** WHEN the sign-in screen is shown, THE CLIENT SHALL be navigable with the arrow keys, Enter as A and Escape as B, and every string SHALL come from the catalogs in both locales.
- DoD: acs-7.1 to acs-7.4 green; `just ci` and the new e2e green.

### acs-8 — Steam checks and the ownership rule

type: feature · tier: hard
touches: account-service/src/steam/webApi.ts, account-service/src/steam/webApi.test.ts, account-service/src/steam/ownership.ts, account-service/src/steam/ownership.test.ts, account-service/src/denyList.ts, account-service/src/denyList.test.ts, account-service/test-util/steamStub.ts, account-service/src/config.ts, account-service/src/config.test.ts, account-service/src/admin/cli.ts, account-service/src/admin/cli.test.ts, account-service/src/store/sqliteAdapter.ts, account-service/src/store/sqliteAdapter.test.ts, docs/account-service.md
after: [acs-3]
- Built against App ID 480 and the stub (operator, 2026-11-23; `decision-defaulted:steam-dev`). `checkAppOwnership` is built and tested against the stub here, and its first live call is acs-11's.
- Contract: `webApi.ts` is the only reader of the Steam Web API key (production's publisher key; a dev profile's optional ordinary key), and the app id comes from the profile: `authenticateTicket(ticket, identity)` and `checkAppOwnership(steamId)`, each with a timeout and no retry on a 4xx. `ownership.ts` is the pure rule `entitled(ownership, steamId)` from the ownership default. `denyList.ts` holds our own bans by SteamID. `steamStub.ts` is a local fake of the Steam Web API and OpenID endpoints every phase-2 test uses; no test reaches Steam. The slice first confirms the response fields against Valve's current partner documentation and records them in `docs/account-service.md`.

- **acs-8.1:** WHEN `entitled` is given each combination of `ownsapp`, `permanent`, `sitelicense` and an `ownersteamid` equal to or different from the player's, THE SYSTEM SHALL return true only for an owned, permanent, non-site licence held by the player.

- **acs-8.2:** WHEN Steam answers with an error, a timeout or a body that does not parse, THE SYSTEM SHALL treat the player as not entitled and SHALL put no Steam response text in the error it returns.

- **acs-8.3:** WHEN any request, response or error is logged, THE SYSTEM SHALL log neither the publisher key nor a ticket (a test captures every log line of a full exchange against the stub).

- **acs-8.4:** WHEN a SteamID is on the deny-list, THE SYSTEM SHALL treat it as not entitled whatever Steam answers.

- **acs-8.5:** WHEN a dev profile is configured with `MR_STEAM_APP_ID` other than `480`, or with `MR_STEAM_PUBLISHER_KEY`, THE SYSTEM SHALL refuse to start, naming the setting and never its value; with `480` and with or without `MR_STEAM_WEB_API_KEY`, it SHALL start and offer the Steam sign-ins beside the password form.

- **acs-8.6:** WHEN a dev profile decides a Steam player's entitlement, THE SYSTEM SHALL read only the admin flag on `steam:<steamid64>` (an account with none is not entitled) and SHALL never call `checkAppOwnership`; `production` SHALL call it and never read a dev flag.
- DoD: acs-8.1 to acs-8.6 green; `just ci` green; a live `AuthenticateUserTicket` run under 480, with the key from `~/.config/monster-realm/steam-dev.env` and a ticket from the Steam client on the operator's Windows host, recorded in `docs/account-service.md`; if the loop cannot get a ticket, the PR says why.

### acs-9 — the desktop sign-in: a Steam ticket for an ID token

type: feature · tier: hard
touches: account-service/src/grants/steamTicket.ts, account-service/src/grants/steamTicket.test.ts, account-service/src/claims.ts, account-service/src/claims.test.ts, account-service/src/rateLimit.ts, account-service/src/rateLimit.test.ts, account-service/src/provider.ts
after: [acs-8]
- Contract: a grant `urn:monster-realm:steam-ticket` (`registerGrantType`) takes `steam_ticket` (hex) and the client id, calls `authenticateTicket` with the identity default and the profile's entitlement source (`checkAppOwnership` in `production`, the dev flag under 480, per acs-8), and returns an ID token from `claims.ts` with `sub` `steam:<steamid64>` and the same claims as acs-2.1. No refresh token: the desktop exchanges a fresh ticket.

- **acs-9.1:** WHEN a ticket that Steam authenticates for an entitled player is exchanged, THE SYSTEM SHALL return an ID token whose claims are exactly those `claims.ts` names, with `sub` `steam:<steamid64>`.

- **acs-9.2:** WHEN the ticket is refused by Steam, was made for another identity string, or belongs to a player who is not entitled, THE SYSTEM SHALL return `invalid_grant` with one fixed description and issue nothing.

- **acs-9.3:** WHEN a SteamID or an IP exceeds its window, THE SYSTEM SHALL refuse further exchanges until the window passes, without calling Steam.
- DoD: acs-9.1 to acs-9.3 green; `just ci` green.

### acs-10 — the browser sign-in: Steam OpenID as the production sign-in step

type: feature · tier: hard
touches: account-service/src/interactions/router.ts, account-service/src/interactions/router.test.ts, account-service/src/interactions/steamOpenId.ts, account-service/src/interactions/steamOpenId.test.ts, account-service/src/interactions/pages.ts, account-service/src/interactions/pages.test.ts, account-service/src/interactions/flow.integration.test.ts, account-service/src/claims.ts
after: [acs-9]
- Contract: in the `production` profile `router.ts` redirects the interaction to Steam's OpenID login with `return_to` exactly our callback and `realm` our origin. A dev profile keeps the password form and, when acs-8's config enables Steam (App ID 480), offers the same Steam step beside it; OpenID itself names no app id, and the entitlement source is the profile's (acs-8). `steamOpenId.ts` verifies the reply: Steam answers `is_valid:true` to `check_authentication`; `op_endpoint`, `return_to` and the interaction's state match exactly; `claimed_id` matches `^https://steamcommunity\.com/openid/id/(\d{17})$`; `response_nonce` was not seen within its window. The ownership rule then decides; an entitled player finishes as `steam:<steamid64>`, through acs-2's code, PKCE and refresh machinery; every refresh re-checks ownership.

- **acs-10.1:** WHEN an entitled Steam player completes the flow against the stub, THE SYSTEM SHALL return a code exchangeable for the same token shape as acs-2.1 with `sub` `steam:<steamid64>`.

- **acs-10.2:** WHEN Steam's reply fails any one of the checks in the contract (each tested alone: `is_valid:false`, another endpoint, another `return_to`, a mismatched state, a malformed claimed id, a reused nonce), THE SYSTEM SHALL end the sign-in with no code and no account.

- **acs-10.3:** WHEN the Steam player is not entitled, or a refresh finds them no longer entitled or on the deny-list, THE SYSTEM SHALL issue nothing and revoke any chain.

- **acs-10.4:** WHEN the same player signs in through the ticket grant and through the browser, THE SYSTEM SHALL issue tokens with the same `sub`.

- **acs-10.5:** WHEN a dev profile without Steam enabled serves the sign-in step, THE SYSTEM SHALL offer the password form alone; with Steam enabled it SHALL offer both, and a Steam sign-in there SHALL be entitled only by the dev flag.
- DoD: acs-10.1 to acs-10.5 green; `just ci` green.

### acs-11 — production: the issuer deployed and release builds turned on

type: feature · tier: hard
touches: docs/runbooks/account-service.md, docs/account-service.md, ops/auth/.env.example, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, desktop/electron/build.mjs
after: [acs-4, acs-6, acs-10]
blocked: operator-steamworks — lifted when the operator supplies the game's own Steam app id and publisher Web API key (Valve is verifying the operator's identity as of 2026-11-23, about four weeks; App ID 480 stands in until then), and the operator names the production host and issuer domain (operator questions); fallback: none — early access waits on it.
- Contract: the game's app id replaces 480 in `production` and in the shell's release build, and `checkAppOwnership` makes its first live call. acs-4's recipe with the `production` profile on the operator's production host; signing keys in its KMS through `oidc-provider`'s external signing; discovery and keys copied to a CDN on every key change. The release build's trusted issuer takes the real production value, and `audience_allowed` tightens to exact single-value equality, as that constant's sequencing note requires.
- **A late answer can end a session** (`R-rb-180-LATEROTATION`, LOW). The client gives up on an unanswered renewal
  after 30 s and the next attempt sends the same refresh token again (`client/src/net/connection.ts`,
  `attemptBuild`). If the issuer had rotated the token and only its answer was late, it sees a spent token and
  revokes the session, so the player signs in again. It cannot happen before a build has a real issuer: decide it here.
- **A page of the Electron app can still make Chromium look up a name** (`R-rb-181-DNSPREFETCH`, LOW). A script that
  writes `<link rel=dns-prefetch>` has any name it likes looked up, so a hostile one could send text out in names. No directive
  of the policy governs it; `X-DNS-Prefetch-Control: off` and the `dns-prefetch-disable` switch did not stop it (scratch app,
  Electron 45.8.2, Linux; the game's `docs/local-play.md` section 2). A `Connection-Allowlist` naming the world's addresses did,
  but it breaks the refusal of a navigation (`[lpw-11.2]`), and the operator kept the list that admits every address
  (monster-realm#1157). Before the release build, look for another way or record that it stays open.
- **A release build can carry a loopback server or issuer** (`R-acs-12-NOTE5D4F91`, LOW). `desktop/electron/build.mjs` takes
  `ws://` and `http://` on localhost, which the desktop e2e build needs, and nothing tells a release build apart. Such a
  release would sign its players in at whatever listens on their own machine: a release build refuses both values.
- **Nothing checks that a release raised its ordinal** (`R-wr261225-a-NOTE8A4EC2`, MED). `RELEASE_ORDINAL` in
  `desktop/electron/build.mjs` is raised by hand, and the app decides from it whether a world may be upgraded. From the
  second release on, the release build refuses an ordinal that is not above the last one released on its line.

- **acs-11.1:** WHEN the deployed production service is exercised with a real Steam ticket and a real browser sign-in by an owning account and by a non-owning account (the operator's two accounts), THE SYSTEM SHALL issue tokens only to the owner, recorded in the runbook.

- **acs-11.2:** WHEN a token from the production issuer connects to a release module, THE SYSTEM SHALL provision its account, and a token whose audience list holds any other value SHALL be disconnected.

- **acs-11.3:** WHEN a release module is built, THE SYSTEM SHALL trust the production issuer and no dev issuer (acs-6.5's test, now with the real value).
- DoD: acs-11.1 to acs-11.3 green; `just ci` green; the runbook complete.

### acs-12 — the desktop shell signs in with Steam

type: feature · tier: hard · size: L
touches: desktop/electron/src/steam.ts, desktop/electron/src/steam.test.ts, desktop/electron/src/steamTicket.ts, desktop/electron/src/steamTicket.test.ts, desktop/electron/src/gamePreload.ts, desktop/electron/src/channels.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/main.ts, desktop/electron/build.mjs, desktop/launcher/src/bridge.ts, desktop/launcher/src/main.ts, desktop/shell-core/src/lib.rs, desktop/shell-core/tests/vectors.rs, desktop/shell-core/tests/properties.rs, desktop/shell-core/vectors/**, desktop/shell-core-wasm/src/lib.rs, desktop/shell-core-wasm/src/lib_tests.rs, desktop/e2e/**, client/src/platform/shellHost.ts, client/src/platform/shellHost.test.ts, client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/net/credentialDecision.ts, client/src/net/credentialDecision.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/main.ts, justfile, docs/account-service.md, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-11, acs-7, acs-9, lpw-46, lpw-47]
- Shell ruling (operator, 2026-12-24, monster-realm#1085, recorded in `docs/DECISIONS.md` "The desktop shell is Electron" by monster-realm#1087): built in Electron; Tauri may be revisited later if its issues find solutions.
- Touches restated 2026-12-26 at `ea2db501`, from the code, for the layout of `docs/refactors/desktop-shells.md`. `desktop/package.json` and its lock file are out: the pinned `steamworks.js` 0.4.0 already types `auth.getAuthTicketForWebApi(identity, timeoutSeconds)` (read in its `client.d.ts`, not run). Four things the code does not have yet:
  - `initSteam` (`steam.ts`) answers a boolean and drops the client `init` returns, and its `SteamBinding` type names no ticket call.
  - No code opens an `official` target: `worldEntry.ts` refuses a `kind` field, and the shell core writes only `private`, pinned and (through Electron's `localDocument`) `local` documents. The kind needs a document function of its own in the crate, a launcher call that opens it, and an address that comes from the shell's build, never from a page.
  - The game page's `connect-src` names the world's origin, and since lpw-16 the telemetry origin of an opted-in `local` world only. An `official` target sends telemetry, so its policy names that origin too (`content_security_policy_with_telemetry`).
  - `client/src/main.ts` sets `WORLD_TICKET_ISSUER` to `''` in a desktop shell, so its page builds no ticket source, and `readShellHost` knows two verbs. The ID token reaches the page through one more verb of the shell bridge (`ShellBridge`, `gamePreload.ts`, `channels.ts`, `VERBS`).
- Built against App ID 480 (operator, 2026-11-23): a dev build's shell runs as app 480 and exchanges its ticket at a dev profile with Steam enabled (acs-8). The app id comes from the shell's build configuration and is never named in the page or the client bundle; a release build takes the game's id at acs-11.
- Contract: the shell's main process gets a ticket with `getAuthTicketForWebApi("monster-realm-account")`, exchanges it at acs-9's grant (`urn:monster-realm:steam-ticket`, the ticket as hex in `steam_ticket`), and hands the page an ID token through the shell bridge as one more `ConnectCredential` source; the page never sees the ticket. A world's one-use ticket (`POST /ticket`, acs-14) is not built here: `rb-176` in `residuals.spec.md` builds it.

- **acs-12.1:** WHEN the shell starts toward an `official` target with Steam running, THE SYSTEM SHALL sign the player in with no prompt and connect with the issued token (the desktop e2e against the stub; one live run as app 480 on the operator's Windows host is recorded in `docs/account-service.md` when the loop can drive it, per lpw-10).

- **acs-12.2:** WHEN Steam is not running or the exchange is refused, THE SYSTEM SHALL show acs-7's sign-in screen with the reason, and SHALL not fall back to anonymous play on an enforcing server.

- **acs-12.3:** WHEN a token nears expiry, THE SYSTEM SHALL exchange a fresh ticket before it expires.
- DoD: acs-12.1 to acs-12.3 green; `just desktop-test` and `just ci` green.

Build note (acs-12): acs-12 builds the official sign-in only. The contract's sentence 'The same ID
token goes to POST /ticket (acs-14) for each world the player joins' is not built: a desktop page of
a local or private world still builds no ticket source (client/src/main.ts WORLD_TICKET_ISSUER is ''
in a desktop shell), so a world that checks accounts refuses a desktop player's join. No criterion
of acs-12 names it, no e2e can run it locally (a module refuses a check address on loopback), and it
is a second bridge verb that needs its own attack. Design to take: the main process, which holds the
ID token (desktop/electron/src/steamTicket.ts createAccountSession), sends it to <issuer>/ticket for
the world its window was opened on (the name computed in the main process by
client/src/net/worldTicket.ts worldNameFor from the opened document, never from what the page sends)
and a second verb hands the page only the one-use ticket, as a TicketSource
(createIdTokenTicketSource's sibling); the page of a friend's server then never holds the ID token
and no page policy names the issuer. The contract sentence should move to that slice with a
criterion of its own.

Build note (acs-12): The shell's Steam sign-in has been run against the Steam fake only. No run as
App ID 480 on the operator's Windows host was made in this slice: it needs the Electron app built on
that host with the four MR_OFFICIAL_* settings, Steam running there, the account service started
with MR_STEAM_APP_ID=480 and the Web API key, and an enforcing server reachable from the host.
docs/account-service.md ('The desktop shell's sign-in', 'Not run against Steam') says so. What the
run would add: steamworks.js's real getAuthTicketForWebApi ticket accepted by AuthenticateUserTicket
for the identity monster-realm-account.

Build note (acs-12): desktop/electron/build.mjs accepts a loopback official server (ws:// on
localhost or 127.x) and a loopback http issuer, which the desktop e2e build needs. A release build
is not refused them: release packaging (acs-11) should refuse a loopback MR_OFFICIAL_URI or
MR_OFFICIAL_ISSUER, and should name the server once one is deployed.

### acs-14 — the account service issues world tickets and answers a world's check

type: feature · tier: hard
touches: account-service/src/worldTicket.ts, account-service/src/worldTicket.test.ts, account-service/src/worldHandle.ts, account-service/src/worldHandle.test.ts, account-service/src/attest.ts, account-service/src/server.ts, account-service/src/server.test.ts, account-service/src/provider.ts, account-service/src/provider.test.ts, account-service/src/config.ts, account-service/src/config.test.ts, account-service/src/keys.ts, account-service/src/keys.test.ts, account-service/src/rateLimit.ts, account-service/src/rateLimit.test.ts, account-service/src/store/sqliteAdapter.ts, account-service/src/store/sqliteAdapter.test.ts, account-service/src/deployment.test.ts, account-service/package.json, account-service/package-lock.json, ops/auth/Caddyfile, ops/auth/README.md, docs/account-service.md, docs/runbooks/account-service.md
after: [acs-3]
- Residuals: R-lpw-35-NOTEEB32F8.
- Design SSOT: the game's `docs/refactors/account-checks.md` §5.2 (lpw-35's design B, monster-realm#874). It supersedes acs-3; `POST /attest` stays until acs-15.
- Contract: `POST /ticket` takes a bearer ID token and `{world}` and answers a one-use ticket of 32 random bytes in base64url, kept for 60 s under its SHA-256. `POST /world/check` takes no token and accepts `{ticket, names, world}` or `{handle, world}`. The handle is the account and the world's database identity under deterministic authenticated encryption with a key id in front; retired keys still decrypt. The service keeps no table of which account joined which world. `address` in an answer is the request's source address under the trusted-proxy rule (acs-1's note n3). One IPv4-only and one IPv6-only name are part of the deployment recipe (operator-hosted; the runbook states the records, and no live name is needed here). Fork (f)'s code redemption is built with its own routes (R-lpw-19-BUILD) and issues a ticket through this slice's one issuing function.

- **acs-14.1:** WHEN a valid ID token asks for a ticket, THE SYSTEM SHALL issue one, whether or not the account is entitled; WHEN the token is missing, expired or from another issuer, THE SYSTEM SHALL issue none.

- **acs-14.2:** WHEN a ticket whose world is among `names` is presented, THE SYSTEM SHALL spend it and answer `handle`, `entitled`, `address` and the `name` it was issued for.

- **acs-14.3:** WHEN a ticket is unknown, spent, expired or names a world not in `names`, THE SYSTEM SHALL answer one fixed `403`, and a presented ticket SHALL be spent whatever the answer; of two presentations at once, at most one SHALL be answered.

- **acs-14.4:** WHEN a handle is presented for its own world, THE SYSTEM SHALL answer the handle under the current key, the account's entitlement and `address`; a gone account SHALL answer exactly as one that is not entitled.

- **acs-14.5:** WHEN a handle does not decrypt, or decrypts to another world, THE SYSTEM SHALL answer `entitled` false and no `handle`.

- **acs-14.6:** WHEN one account and world are checked twice under one key, THE SYSTEM SHALL answer one handle; another world or another account SHALL answer another; and a handle under a retired key SHALL answer its replacement under the current one.

- **acs-14.7:** WHEN a source address, or a handle from one source address, exceeds its limit, THE SYSTEM SHALL refuse that pair alone: the same handle from another source address SHALL still be answered.

- **acs-14.8:** WHEN either route logs, THE SYSTEM SHALL log the account and the time and never a world, name, handle, ticket or address; the store SHALL hold no ticket text.

- **acs-14.9:** WHEN a production profile starts with no handle key, THE SYSTEM SHALL refuse to start, naming the setting and never its value.
- DoD: acs-14.1 to acs-14.9 green; `just ci` green; `docs/account-service.md` states both routes.

### acs-15 — the attestation route and its keys go

type: feature · tier: hard
touches: account-service/src/attest.ts, account-service/src/attest.test.ts, account-service/src/keys.ts, account-service/src/keys.test.ts, account-service/src/server.ts, account-service/src/server.test.ts, account-service/src/rateLimit.ts, account-service/src/rateLimit.test.ts, account-service/src/config.ts, account-service/src/config.test.ts, account-service/src/deployment.test.ts, account-service/attestation-public-keys.json, account-service/Dockerfile, ops/auth/README.md, ops/auth/docker-compose.yml, docs/account-service.md, docs/runbooks/account-service.md, docs/local-play.md, docs/refactors/account-checks.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-33, acs-14]
- Residuals: R-lpw-35-NOTE830006.
- Contract: once lpw-33 has removed the module's verifier, no build accepts an attestation, so `POST /attest`, the attestation key files and `attestation-public-keys.json` with its generation are removed. lpw-33 is merged (monster-realm#1186), and so is lpw-51 (monster-realm#1188). lpw-33 left for this slice the comment of `account-service/src/keys.ts` that says a game build holds the keys it accepts, and the lines of `ARCHITECTURE.md` and the account documents that state the route as served.

- **acs-15.1:** WHEN `POST /attest` is requested, THE SYSTEM SHALL answer as it answers any path it does not serve.

- **acs-15.2:** WHEN the service starts in any profile, THE SYSTEM SHALL need, read and write no attestation key, and sign-in, `POST /ticket` and `POST /world/check` SHALL answer as before.
- DoD: acs-15.1 and acs-15.2 green; `just ci` green; no document but the design record states the attestation as current.

Build note (acs-15): After acs-15 removes attest.ts, account-service/src/worldTicket.ts keeps
surface only the attestation route used: IdTokenHolder.claims (worldTicket.ts:100, set at :140) has
no reader, and createIdTokenCheck, isVisibleAscii, mediaType, readBody and sendJson are exported
with no importer outside the file (errorClass keeps grants/steamTicket.ts). acs-15 leaves them:
worldTicket.ts is outside its touches and its scope says code the ticket and check routes share with
the attestation route stays. A slice whose touches name worldTicket.ts drops the claims member and
the five export keywords; no behaviour changes.

Build note (acs-15): As built (acs-15): POST /attest is answered exactly as a path the service never
had: 404 text/plain 'Not Found' under the service's own host, 421 under another host, for every
method and on both dev profiles. The start order is readHandleKeys, loadSigningKeys,
createHandleKeys; a hosted-dev start with no key files is refused naming MR_ACCOUNT_HANDLE_KEY_FILE
(before acs-15 it named the attestation key file). A file called attestation-keys.json in the data
or key directory is not opened, statted, written or removed, in any state (regular, mode 0000,
directory, FIFO, symlink). A setting (MR_ACCOUNT_KEY_FILE or MR_ACCOUNT_HANDLE_KEY_FILE) that names
a file called attestation-keys.json is read as that setting's file. rateLimit.ts, config.ts,
deployment.test.ts, the Dockerfile and ops/auth held nothing of the attestation and are unchanged.

Build note (acs-15): As built (acs-15): docs/DECISIONS.md entries retitled in place. 'The
attestation is signed with Ed25519, and no module build checks one' is now 'Login tokens are ES256
under P-256 keys, and no module build verifies a signature'. 'An attestation names the server as the
player's own software authenticated it' is now 'A world's name is the server as the player's own
software authenticated it'. 'A browser binds a friends server by a sign-in on the account service's
own origin; the attestation names the address the browser is sent back to' now ends 'the ticket
names the address the browser is sent back to'. A spec or document that cites one of the three by
its former title cites a title that no longer exists. Three more entries keep their titles with
restated bodies: the official build holds no key of the account service; private servers carry their
own encryption; the account service is our own small OIDC issuer.

Build note (acs-15): As built (acs-15): the attestation's token, origin, preflight, body,
rate-limit, log and store-failure tests live on POST /ticket in
account-service/src/worldTicket.test.ts (149 assertions re-pointed, the file widened into the slice
by mr-touches), and its key-file tests on the login and handle key files in keys.test.ts.
account-service/src/server.fileCalls.test.ts records every node:fs call of a start and fails on any
call that names attestation-keys.json.

### acs-16 — a browser signs in on the account service's own page and goes back to its friends server with a one-use code

type: feature · tier: hard · size: L
touches: account-service/src/bind.ts, account-service/src/bind.test.ts, account-service/src/bindName.ts, account-service/src/bindName.test.ts, account-service/src/bindName.vectors.json, account-service/src/publicSuffixes.ts, account-service/src/worldTicket.ts, account-service/src/worldTicket.test.ts, account-service/src/server.ts, account-service/src/server.test.ts, account-service/src/interactions/pages.ts, account-service/src/interactions/pages.test.ts, account-service/src/interactions/router.ts, account-service/src/interactions/router.test.ts, account-service/src/interactions/steamOpenId.ts, account-service/src/interactions/steamOpenId.test.ts, client/src/net/worldTicket.test.ts, docs/account-service.md, docs/runbooks/account-service.md, docs/local-play.md, docs/refactors/account-checks.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [acs-10, acs-14, acs-15]
- Residuals: the account service's part of R-lpw-19-BUILD, which stays open for the rest; R-acs-15-NOTEC3B861 (`worldTicket.ts` loses `IdTokenHolder.claims`, and the export of each name this slice does not import).
- Why: a browser cannot join a friends server that enforces ownership (operator, monster-realm#833), because the page a gate serves must never hold a login token. This slice is the service's half. The page's half and the gate's (a start from a press, `/bind-return`, the referrer and content security policies, the door under `Allowlist`) is sectioned when this one has merged, against the routes as built.
- Design SSOT: the game's `docs/local-play.md` §3, "A browser binds a friends server it reached by address", forks (f) and (g), as `docs/refactors/account-checks.md` §5.7 and `docs/DECISIONS.md` ("A browser binds a friends server by a sign-in on the account service's own origin; the ticket names the address the browser is sent back to") change it: a ticket in place of the attestation, no nonce, a bind at every browser session. The table "What the bind route requires" holds, without `nonce`.
- Contract: `POST /bind` takes a form of `return`, `db` and `challenge` (the SHA-256 of the page's verifier, base64url). It runs the profile's sign-in step on the service's own origin, creating no session, ID token, authorization code or refresh token; then it shows the server's address and database as the ticket will name them and asks for consent, every time. Continue answers `303` to `<return>/bind-return#code=<code>`, Cancel to `#error=access_denied`. `POST /bind/redeem` takes the code and the verifier and answers `{ "ticket" }` once. The ticket is made at the redemption, by the one function that makes tickets (`WorldTickets.issue`), so its 60 s start there; until then the account, the name, the return address and the challenge wait in memory for a minute at most. A redemption counts against the account's ticket limit, one limiter shared with `POST /ticket`.
- `decision-defaulted:bind-not-owned=the-sign-in-step's-own-page` — the design shows the consent to an account that does not own the game too. The sign-in steps as built answer `not-owned` with no subject and end on the service's own page; a bind keeps that, and nothing is sent to the server, which so learns nothing. Reversible.
- `decision-defaulted:bind-caps=as-sign-ins` — binds started are capped for one source address and for all together, apart from the caps on sign-ins started, so that a flood of binds does not stop a sign-in to the official server. Reversible.
- The public suffix list (its ICANN section) and the special-purpose address blocks are snapshots held in the repository, each with its source and date; `docs/account-service.md` says how one is refreshed. No dependency is added for them.
- The design was written before the sign-in gained its per-address caps and before acs-10's Steam step existed: where the code has moved, its rule holds and its anchor is re-read. The sign-in steps are shared with the authorization request, whose behaviour does not change: every existing sign-in test keeps its asserted outcome.

- **acs-16.1:** WHEN a request to `POST /bind` fails any one row of the design's table (its method or body type, `return`, `Origin`, the domain, the address, `db` or `challenge`), THE SYSTEM SHALL refuse it on a page of its own before any sign-in, and redirect nowhere; the `local-dev` profile alone SHALL also take the three loopback spellings.

- **acs-16.2:** WHEN a bind's `return` is accepted, THE SYSTEM SHALL derive the world name from it and `db` alone, equal for every row of one table of addresses held in the repository to the name that table gives, and the client's `worldNameFor` SHALL give the same name for every row whose address it takes.

- **acs-16.3:** WHEN a player signs in during a bind, by password or by Steam, THE SYSTEM SHALL issue no ID token, authorization code or refresh token and start no session, and SHALL send nothing to `return` before the player presses Continue or Cancel on a page that shows the address and the database.

- **acs-16.4:** WHEN a code is redeemed with its verifier and from its bind's origin within a minute, THE SYSTEM SHALL answer one ticket, which `POST /world/check` answers for the signed-in account under the derived name; a second redemption and an expired code SHALL get none.

- **acs-16.5:** WHEN a redemption carries another verifier or comes from another origin, THE SYSTEM SHALL refuse it, and the code SHALL still be good for the right one.

- **acs-16.6:** WHEN a bind is continued twice, or its cookie is presented for another bind, changed or expired, THE SYSTEM SHALL issue no second code; two binds in one browser SHALL each end as their own.

- **acs-16.7:** WHEN any request of a bind is answered, refused or fails, THE SYSTEM SHALL write no return address, database, name, challenge, verifier or code to a log or to the database; the ticket's own record is the exception, as for `POST /ticket`.

- **acs-16.8:** WHEN binds are started past their caps, THE SYSTEM SHALL refuse further ones and still start a sign-in for the game; WHEN an account is past its ticket limit, THE SYSTEM SHALL refuse the redemption.
- DoD: acs-16.1 to acs-16.8 green; `just ci` green; `docs/account-service.md` states both routes; the design record, the DECISIONS entry and `docs/refactors/account-checks.md` no longer say the service has no bind route, and still say that no page starts a bind.

Build note (acs-16): Design gap found at PLAN (measured 2027-01-01 on the public suffix list,
VERSION 2026-12-23_14-22-00_UTC): the list's ICANN section holds onion, arpa and home.arpa as
suffixes, so the rule of docs/local-play.md fork (f) as worded ('at least one label below a suffix
of the ICANN section') signs x.onion and x.home.arpa, which the same table ('What it stops') and the
measured rows say are refused. acs-16 takes the recorded outcome as the default: a name that is arpa
or under it, or under onion, is refused by name in account-service/src/bindName.ts, and the design's
table row says so. Reversible: two names in one list.

Build note (acs-16): **The browser bind's service half, as built (acs-16), for the section of the page's and the gate's half**

All under the issuer's `Host`; any other host, `/bind?x`, `/bind/` and a target over 2,048
characters are not the bind's (the provider answers `404`/`421`). Served on every profile that has
a sign-in step. The sign-in step is called directly, never through the OpenID provider: a bind
stores nothing, starts no session and issues no ID token, authorization code or refresh token.

**`POST /bind` (the page's one navigation)**
A top-level form post (`application/x-www-form-urlencoded`, at most 8,192 bytes) of exactly
`return`, `db`, `challenge`, each once, no other field.
- `return`: the page's own origin, `https:`, exactly the URL parser's serialization of its origin
  (no path, no trailing slash, no written `:443`, lower case). The `Origin` header must equal it
  (so the page's `Referrer-Policy` must disclose its origin; `null` is refused).
- Host: a domain with at least one label below a suffix of the public suffix list's ICANN section
  (default rule not applied; wildcard and exception rules applied, and the name a wildcard rule
  stands under is itself a suffix; nothing under `arpa` or `onion`; labels of letters, digits and
  inner hyphens, at most 63, host at most 253, no trailing dot), or an IPv4 address outside the
  special-purpose blocks (IANA's registry and 224.0.0.0/4), or an IPv6 address inside `2000::/3`
  and outside the IPv6 registry's blocks. Port not 0.
- `db`: `[A-Za-z0-9_-]+`; the derived name at most 512 characters.
- `challenge`: 43 base64url characters, the SHA-256 of the page's verifier.
- Where the browser sends `Sec-Fetch-Mode`/`Sec-Fetch-Dest` they must be `navigate`/`document`:
  a `fetch` or a frame starts no bind.
- `local-dev` alone also takes `http://localhost[:port]`, `http://127.0.0.1[:port]`,
  `http://[::1][:port]` (names `dns:localhost:<port>/<db>`, `ip:127.0.0.1:<port>/<db>`,
  `ip:[::1]:<port>/<db>`; no port is written as 80).
Refusals are HTML pages of the service's own (no redirect, no cookie, nothing counted): `405`
(`Allow: POST`), `415`, `413`, `400` (request shape, `db`, `challenge`, unknown source address,
and the address page for a `return` it will not name), `403` (`Origin`), `429` with `Retry-After`
(600 binds started per source address per 600 s; an IPv6 source counts under its /64), `503`
(20,000 in all per 600 s). These caps are separate from the caps on sign-ins started.
Accepted: `303` to `/bind/<id>` (`<id>` 43 base64url characters) with the cookie
`_bind_<id>`: signed, `HttpOnly`, host-only, `SameSite=Lax`, `Path=/bind/<id>`, `Secure` under an
`https:` issuer, `Max-Age` the 600 s a bind has. The cookie holds `return`, `db`, `challenge`, the
expiry and, once signed in, the account; until Continue or Cancel the bind lives nowhere else.

**The pages (`/bind/<id>`, `/bind/<id>/steam`, `/bind/<id>/consent`)**
Every page: the sign-in pages' headers plus `Cross-Origin-Opener-Policy: same-origin`.
- `GET /bind/<id>`: the password form (dev profiles; with the Steam link when Steam is
  configured), or `303` to Steam when Steam is the only step; once signed in, the consent page:
  the server's address as the name carries it (`host:port`), the database, that the host will
  learn the account's id and whether it owns the game, Continue and Cancel.
- `POST /bind/<id>`: the password form (from the issuer's own origin). Outcomes as the game's
  sign-in: wrong `400`, locked `429`, busy `503`, not owned `403` on the not-owned page (the bind
  ends there for that account: nothing is sent to the server; another account may sign in).
- `GET /bind/<id>/steam?state=...`: Steam's reply, checked by the Steam step against this address
  and a state that is an HMAC of the id. One reply is decided per bind at a time; a refused reply
  or Steam not answering ends the bind. A second load of the same reply (the raw query, byte for
  byte), while it is decided or when it is the last that signed the bind in, gets that reply's
  answer; a request that brings another query is decided as a reply of its own, after the one in
  flight. So the cookie from before a sign-in is signed in by no reply but the one it brings.
- `POST /bind/<id>/consent` with `answer=continue|cancel` (from the issuer's own origin): the
  bind is spent, the cookie cleared, `303` to `<return>/bind-return#code=<code>` (43 base64url
  characters) or `<return>/bind-return#error=access_denied`. A second press within 60 s, by the
  account that answered, gets the same address again; no second code is made. Nothing is sent to
  `return` until this answer.
A missing, changed, expired or another bind's cookie, a spent bind, or a second press by another
account signed in to the same bind: the ended page (`400`).

**`POST /bind/redeem` (the page's one request)**
A form post (`application/x-www-form-urlencoded`, a CORS simple request: no preflight; at most
1,024 bytes) of exactly `code` and `verifier` (43 to 128 characters of `[A-Za-z0-9._~-]`), with
the browser's `Origin`. It reads no cookie.
- `200 { "ticket" }` once, when the code is under 60 s old, base64url(SHA-256(verifier)) is the
  bind's challenge and `Origin` is the bind's `return`. The ticket is made then by the one ticket
  issuer (`createTicketIssuer`, shared with `POST /ticket`: 10 tickets a minute per account across
  both routes) under the derived name, and lives 60 s from the redemption; `POST /world/check`
  answers it for the account that signed in.
- `403 { "error": "code_refused" }` for an unknown, spent or expired code, another verifier or
  another origin: one fixed answer, and the code stays good for the right redemption.
- `429 { "error": "rate_limited" }` with `Retry-After` when the account is at its ticket limit
  (the code stays good until its own expiry); `500 { "error": "server_error" }` when the service
  fails (the code is spent).
- `405`, `415`, `413`, `400` `{ "error": "method_not_allowed" | "invalid_request" }`.
Only `200`, `429` and that `500` carry `Access-Control-Allow-Origin: <return>` (never `*`, no
credentials) and `Access-Control-Expose-Headers: retry-after`; every other answer carries no CORS
header, so the page sees a failed request. All answers: `Cache-Control: no-store`, `Vary: Origin`.

**What is kept and logged**
Memory only: that a bind is spent and the account a Steam reply signed in, with the SHA-256 of
that reply's query (until the bind's expiry); for a code's 60 s the account, the name, `return`,
the challenge and the address the browser was sent to. A timer drops each a second after its
time. The cookie's signing key is made at each start of the service, so a restart ends the binds
in progress. The database gets
only the ticket's record at the redemption (`WorldTicket`: account and world name under the
ticket's SHA-256, 60 s). Log lines: `account-service: ticket sub=<sub> at=<time>` per ticket (the
issuer's line, as for `POST /ticket`), `account-service: bind failed at=<time> error=<class>` when
the service fails, and the sign-in step's own lines. No line or record holds a return address,
database, name, challenge, verifier or code. The account is not read after the sign-in step: the
world's check answers for it (so a password reset between sign-in and Continue does not end a bind).

**The snapshots and their refresh**
- `account-service/src/publicSuffixes.ts`: the ICANN section of
  `https://publicsuffix.org/list/public_suffix_list.dat` (VERSION 2026-12-23_14-22-00_UTC, fetched
  2027-01-01, 6,953 rules), as published; the file keeps the list's MPL-2.0 notice. Refresh: fetch
  the list from that address; take the lines between `// ===BEGIN ICANN DOMAINS===` and
  `// ===END ICANN DOMAINS===`; drop comment lines (`//`) and blank lines; replace the rules of
  `PUBLIC_SUFFIX_RULES` with them in the list's order; set `PUBLIC_SUFFIX_VERSION` to the list's
  `// VERSION:` value and `PUBLIC_SUFFIX_FETCHED` to the day; run `just account-test`.
- `SPECIAL_PURPOSE_BLOCKS` in `account-service/src/bindName.ts`: every block of
  `https://www.iana.org/assignments/iana-ipv4-special-registry/iana-ipv4-special-registry-1.csv`
  and `.../iana-ipv6-special-registry/iana-ipv6-special-registry-1.csv` (fetched 2027-01-01), plus
  `224.0.0.0/4`. Refresh: fetch both files; the blocks are the first column (one IPv4 row holds
  two); keep `224.0.0.0/4`; set `fetched`; the IPv4 blocks must stay inside the list of
  `desktop/electron/src/acme.ts` (a test holds that), so a new IPv4 block is added there too.
- A suffix the snapshot lacks is refused; a block it lacks is signed until the refresh.
- The table both name rules are held to: `account-service/src/bindName.vectors.json` (192 rows),
  read by `account-service/src/bindName.test.ts` and `client/src/net/worldTicket.test.ts`.

**Not built here (the page's and the gate's half)**
No page starts a bind: the client has no bind flow, the gate serves no `/bind-return` and sets no
referrer or content security policy for it, and its door relays nothing of a bind.

**What the page's and the gate's half must hold to**
- The page starts a bind with a top-level form post (a navigation) of `return` = its own origin
  exactly as `location.origin` gives it, under a `Referrer-Policy` that sends `Origin`; it keeps
  the verifier (43 to 128 characters of `[A-Za-z0-9._~-]`) and sends only its SHA-256 (base64url,
  unpadded) as `challenge`.
- The gate serves `<return>/bind-return`; the page there reads `#code=` or `#error=access_denied`
  from the fragment and posts `code` and `verifier` as a form to `POST /bind/redeem` within 60 s.
  A refusal that is not the bind's own is unreadable by the page (no CORS header): it sees a
  failed request and can only start again.
- The ticket lives 60 s from the redemption and names `dns:<host>:<port>/<db>` or
  `ip:<address>:<port>/<db>` (a default port written as 443); the client's `worldNameFor` gives
  the same name for all 50 signed rows of the table.
- Not run here: a real browser, Steam itself, and any page or gate code.

Build note (acs-16): acs-16, beyond the design's table (for the section of the page's and the gate's
half, and for docs/local-play.md section 3 when it is next edited): the design assumed one browser
per bind. Two lens rounds found that whoever can plant a bind's cookie in another browser (a sibling
host of the issuer, cleartext on that host) could be handed the other player's sign-in or code.
Built rules, each tested: (1) a Steam decision is given only to a request that brings the same reply
query, byte for byte; another query is decided on its own. (2) a second press of Continue or Cancel
is told where the first went only when its cookie carries the account that answered. (3) a password
post whose bind ended while its body was on the way asks the sign-in step nothing. (4) memory is
dropped by timers (a bind's record a second after its expiry; a code's record and the remembered
Location 61 s after the answer), so 'a minute at most' holds on a quiet service. Left as is, by
decision of the builder: a holder of the cookie from before a sign-in can end that bind with a
made-up Steam reply (denial of that one bind only); a system clock stepped back by over a second
after a bind's expiry could read a replayed, cleared cookie as live again (gains only the player's
own account). Client: worldNameFor agrees with the derived name on all 50 signed rows of
account-service/src/bindName.vectors.json; no row was filed.

Build note (acs-16): structure: account-service/src/bind.ts :: createBindRoutes — one closure
holding the five route answers of a bind (the start, the bind's page and password post, Steam's
reply, the consent, the redemption) with the cookie, record and timer helpers they share

### acs-17 — a browser that opened a friends server by its address signs in and plays there

type: feature · tier: hard · size: L
touches: client/src/net/bindTicket.ts, client/src/net/bindTicket.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/main.ts, client/src/main.worldAccount.test.ts, client/src/main.targetKindGate.test.ts, client/src/main.menuWiring.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/e2e/browser-bind.spec.ts, desktop/shell-core/src/lib.rs, desktop/shell-core/tests/vectors.rs, desktop/shell-core/tests/properties.rs, desktop/shell-core/vectors/policy.json, desktop/shell-core-wasm/src/lib.rs, desktop/shell-core-wasm/src/lib_tests.rs, desktop/electron/build.mjs, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/electron/src/openToFriends.ts, desktop/electron/src/openToFriends.test.ts, docs/local-play.md, docs/hosting.md, docs/account-service.md, docs/refactors/account-checks.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [acs-16]
- Residuals: the page's half and the gate's half of R-lpw-19-BUILD, under the rule `Open`. The row stays open for `acs-18` (a world with a door).
- Why: a browser cannot join a friends server that enforces ownership (operator, monster-realm#833). The account service's routes exist (`acs-16`); no page starts a bind and no gate serves `/bind-return`.
- Design SSOT: the game's `docs/local-play.md` §3, "A browser binds a friends server it reached by address", fork (f), steps 2, 7 and 8 and the rules for an honest page, as `docs/refactors/account-checks.md` §5.7 changes it (a ticket, no nonce, `check_account` in place of `bind_world_account`). Where that text and the routes as built differ, `acs-16`'s build notes above rule, the one on what this half must hold to first.
- Contract, the page: a second `TicketSource` beside the two in `net/worldTicket.ts`, with the same two methods. `signIn` makes a verifier, keeps it in this tab's `sessionStorage`, and leaves by a top-level form post to `<issuer>/bind` of `return` (the page's own origin), `db` and `challenge`. `ticket` redeems a code the page came back with, once, and otherwise answers that a sign-in is needed. So the world's gate, its messages and `firstContact` stay as they are, and a start comes only from the player's press.
- Contract, which source: a page in a browser on a `private` target uses this source and never the one that signs in by OIDC, because a page a gate serves must hold no login token. It does so only when its own origin is the world's address over `https:`; on any other page it gets no ticket source. A `local` target and the desktop shell keep the sources they have.
- Contract, the gate: the listener beyond loopback answers `GET /bind-return` with the client page itself, never a redirect. Its pages are sent with a `Referrer-Policy` under which the browser sends `Origin` on a cross-origin post, and with a policy whose `connect-src` and `form-action` also name the account service. That address is the one the page was built with (`VITE_MR_WORLD_TICKET_ISSUER`), read and checked once by the build as the telemetry endpoint is; a build that names none serves the policy it serves today. The policy of a desktop shell's own page does not change.
- `decision-defaulted:bind-private-source=bind-only` — a browser page on a `private` target loses the OIDC source. Tests in `main.worldAccount.test.ts` that assert it there change, and the PR names each. Reversible.
- Known: Chrome applies `form-action` to every redirect of the post's navigation, and where Steam is the only step the service redirects `/bind` to `/bind/<id>` and on to Steam. Measure that chain in a real browser, with a stub for Steam's address; if the directive must name Steam's sign-in origin as well, name that origin alone and say so in the design record.
- Known: the service's `local-dev` profile is `http://localhost:4455`, and it names an `https:` return by the address alone, without asking DNS. So the browser test can serve a real gate under a public-looking name that the browser maps to loopback, with a certificate the test tells the browser to trust. A world lists a `dns:` name only under `--domain`, and a dev module asks the `hosted-dev` service about an account, not a local one: how far the test takes the world's own check is measured, and what it does not reach is named in the PR.

- **acs-17.1:** WHEN the player presses sign-in on a friends server's page in a browser, THE CLIENT SHALL post `return`, `db` and the verifier's challenge to the account service as a navigation; before that press it SHALL send the account service nothing and keep no verifier.

- **acs-17.2:** WHEN the page loads at `/bind-return`, THE CLIENT SHALL take the fragment off the address bar before it makes any request, and SHALL redeem a code only when this tab started a bind and the code has a code's shape; a code is redeemed once, and the verifier is gone from storage afterwards, whatever the answer.

- **acs-17.3:** WHEN a redemption answers a ticket, THE CLIENT SHALL hand it to the world's `check_account` on the connection's own identity and join when the world accepts; neither the code, the verifier nor the ticket SHALL reach a log.

- **acs-17.4:** WHEN the player cancelled, the code is refused or expired, or the account service does not answer, THE CLIENT SHALL show the world's gate with a way to sign in again, and SHALL start no bind by itself.

- **acs-17.5:** WHILE a page in a browser is on a `private` target, THE CLIENT SHALL hold no ID token, authorization code or refresh token, and SHALL send the account service nothing but the start and the redemption.

- **acs-17.6:** WHEN the listener beyond loopback answers a page or `/bind-return`, THE GATE SHALL send the policies of the contract, naming exactly the account service the build names; the loopback listener and the desktop shells' pages SHALL answer as before.

- **acs-17.7:** WHEN a real browser presses sign-in on a page the gate serves, signs in at the `local-dev` service and continues, THE SYSTEM SHALL bring it back to that page with a ticket that the service's `POST /world/check` answers for that account under the page's own address.
- DoD: acs-17.1 to acs-17.7 green; `just ci` green; `docs/hosting.md` says how a package is built so that a browser can enter play and which servers that holds for; the design record, the DECISIONS entry and `docs/refactors/account-checks.md` no longer say that no page starts a bind.

Build note (acs-17): The page's and the gate's half of the browser bind, as built (rule Open only;
for acs-18). START: a browser page gets the bind source only on a private target, in a build whose
client names VITE_MR_WORLD_TICKET_ISSUER, and only when the page is the world's own (pageIsWorld: an
https page and a wss world on one host and port); it never gets the OIDC source there, and any other
private page has no source. The press is the world gate's existing row (no new screen):
connection.checkIn() asks the source for a ticket, the source answers sign-in-needed, and the
connection calls source.signIn(). signIn() draws 32 random bytes as a base64url verifier, awaits its
SHA-256 challenge, stores the verifier in this tab's sessionStorage under mr.bindVerifier.v1, and
submits a form POST <issuer>/bind with exactly return (location.origin), db and challenge, in that
order. Nothing is sent or stored before the press. RETURN: the gate (a listener beyond loopback
whose build names the service) serves GET /bind-return, with or without a query, as the client page.
client/src/net/bindTicket.ts is the first module main.ts imports; when it is evaluated, and only at
pathname /bind-return, it reads the fragment, calls history.replaceState(null, '', '/'), and reads
and removes the verifier whatever the fragment says. It holds {code, verifier} only for a fragment
that is exactly #code=<43 base64url> and a stored verifier of 43 to 128 characters;
#error=access_denied and every other shape hold nothing, and the world's gate then shows as on any
first visit. REDEEM: the connection's first contact calls source.ticket(), which forgets the code
and then posts code=<code>&verifier=<verifier> as application/x-www-form-urlencoded to
<issuer>/bind/redeem with credentials omit, cache no-store, redirect error, and a 15 s deadline.
Status 200 with an own ticket of 43 base64url characters goes to the world's check_account;
everything else is unreachable on the world's gate, and only the next press starts another bind. A
world that knows the identity (not-entitled or moved) asks for no ticket by itself, so main.ts calls
checkIn() once for such a report while the source holdsCode() (a code under 60 s old by
performance.now()) and until this identity has joined on this page load. GATE: with a service named,
page and shell-document answers carry Content-Security-Policy = the world's policy with the service
added to connect-src and form-action '<service> https://steamcommunity.com', and Referrer-Policy
strict-origin-when-cross-origin (https service) or origin (http service, which the rules allow only
on localhost or 127.0.0.1); with none named every answer is as before. The service comes from the
client build's VITE_MR_WORLD_TICKET_ISSUER through desktop/electron/build.mjs
(__MR_WORLD_TICKET_ISSUER__) and openToFriends.ts to listenBeyond({accountService}). What acs-18
must keep: the door relays nothing of a bind today; a page behind the door has the same origin as
the world only if the door's page is served by the same listener; the password prompt must come
before the press, because the press leaves the page and only sessionStorage survives the round trip.
Not reached by any test: a join after a bind and the world's own check_account against an account
service (the e2e suite's module names an internet service and its world has no name, so
check_account refuses before it sends anything), Steam's pages, a public certificate, an ip: name, a
second machine, a browser other than Chromium.

Build note (acs-17): acs-17.2 says the client takes the fragment off the address bar before it makes
any request. Measured on the production bundle: the entry chunk statically imports a shared chunk
that awaits the wasm, so the browser loads the page's own chunks and the wasm before any module of
the entry is evaluated. The fragment is therefore off before the client connects or sends anything
of its own, but it stays in the address bar while those same-origin files load, and for good when
the page fails to start. Those loads carry no fragment (a Referer never holds one) and go to the
page's own origin. The criterion was built and tested in that reading (fragment off before
connect()).

Build note (acs-17): A link that drops while the redemption is in flight loses that sign-in:
firstContact presents a ticket only on the connection that asked for it, and the code is already
spent, so the player signs in again.

Build note (acs-17): On a browser's first visit to a private server the host notice
(chrome.status.privateHostNotice) takes the feedback line of the world's gate, so the gate's own
sentence (world.gate.signIn.body) is not shown on the visit where the player first meets the sign-in
row. Measured in client/e2e/browser-bind.spec.ts, which pins the notice there; the behaviour is the
base's (client/src/shell/menu.ts:97).

Build note (acs-17): client/e2e/browser-bind.spec.ts and client/e2e/signin-gate.spec.ts each start
the local-dev account service on port 4455, which the profile fixes. CI runs them in separate shards
on separate runners; a local just e2e-shards that puts both in flight at once makes one of them
refuse to start (each refuses a taken port).

Build note (acs-17): docs/local-play.md, 'What stays on a shared computer', says a browser keeps a
private world's token in localStorage. A browser keeps it per tab in sessionStorage
(client/src/net/authToken.ts tokenPersistenceFor), and that was so before acs-17; the sentence is
part of the attestation design's record and was left as it stood.

Build note (acs-17): STEAM_SIGN_IN_ORIGIN in desktop/shell-core/src/lib.rs is a second copy of the
origin of the account service's STEAM_OPENID_ENDPOINT (account-service/src/config.ts), and nothing
in the build compares them: the desktop package cannot import the account service's module, and the
rules crate reads no TypeScript. If the endpoint's origin changes, the gate's form-action keeps the
old one, and a browser's Steam sign-in from a friends server's page is blocked by the page's policy.

Build note (acs-17): The browser flow's rig (client/e2e/browser-bind.spec.ts), as built, for a slice
that copies it (acs-18): the page is a production vite build, and client/src/net/connectionConfig.ts
dbOf refuses the database name monster-realm in one, at build time and in the page on the document
the gate serves; CI and the nightly run the e2e suite with VITE_STDB_DB=monster-realm. The rig
therefore publishes the module, with its data deleted, to a database of its own,
<VITE_STDB_DB>-browser-bind, puts the gate in front of it and names it in the build. The module it
needs has the build profile test (a build that asks an account service; CI builds it with --features
dev_reducers and names it in MR_DEV_MODULE_WASM). With that variable set the rig reads the
artefact's mr_build_profile section and refuses, before its publish, one whose first line is not
profile=test: just ci (module-definition) leaves a default build at
target/wasm32-unknown-unknown/release/monster_realm_module.wasm, and with it the flow fails at the
world's gate. With the variable unset it publishes an open_join build from server-module, as
client/e2e/global-setup.ts does. A new e2e spec must be run once with CI's own environment
(STDB_SERVER and VITE_STDB_URI on a private host, VITE_STDB_DB=monster-realm) before its PR opens:
the first run of this one used another database name and passed.

### acs-18 — a browser passes the door of a friends server that has a password

type: feature · tier: hard · size: L
touches: client/src/net/worldDoor.ts, client/src/net/worldDoor.test.ts, client/src/net/authToken.ts, client/src/net/authToken.test.ts, client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/main.ts, client/src/main.worldAccount.test.ts, client/src/main.hostNotice.test.ts, client/src/shell/menu.ts, client/src/shell/menu.test.ts, client/src/shell/session.ts, client/src/shell/session.test.ts, client/src/shell/views.ts, client/src/ui/claimModel.ts, client/src/ui/claimModel.test.ts, client/src/ui/menuView.ts, client/src/ui/menuView.test.ts, client/src/ui/screens/mainMenuScreen.ts, client/src/ui/screens/mainMenuScreen.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/index.html, client/src/styles.css, client/e2e/browser-bind.spec.ts, desktop/electron/src/worldDoor.ts, desktop/electron/src/worldDoor.test.ts, docs/local-play.md, docs/hosting.md, docs/account-service.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [acs-17]
- Residuals: R-lpw-14-lpw-14.10 (a browser joiner is asked for a `Password` world's password), R-acs-17-NOTEB7E09F (the host notice hides the gate's sentence on a first visit) and R-acs-17-NOTE23AABD (a stale paragraph in `docs/local-play.md`). R-lpw-19-BUILD stays open after this slice, for `Allowlist` alone.
- Why: the gate's door (`POST /v1/door`) already checks a password, and already takes a request from the page it served. Only the desktop shell knocks on it, so under `Password` a friend in a browser loads the page and the world refuses them.
- `decision-defaulted:browser-allowlist=after-a-host-can-open-one` — re-read at a2f67d4f: neither the app nor the standalone server can open a world under `Allowlist` (`AccessRule` in `desktop/launcher/src/bridge.ts` is `open` or `password`), and the door calls every other rule `password`. So no page can meet that rule, and the ticket's way through the door is not built here. Reversible: it is a slice of its own once a host can choose the rule.
- Contract, the knock: the page knocks at its own origin's door before it connects, because the world refuses an unadmitted identity at the connect and the page has no other way to learn the rule. Only the world's own page in a browser knocks (`pageIsWorld` on a `private` target), whether or not the build names an account service; the desktop shell and a `local` target do not change. It sends its tab's token when it has one, and reads the door's answer as strictly as the shell's `knock` does (no door, a token the server does not know, and an answer it cannot read included). `knock` is in a module that needs Node; the desktop already imports from `client/src`, so one reader in `client/src/net/worldDoor.ts` that both use is preferred to a second copy. The shell's answers do not change.
- Contract, the identity: an identity the door makes comes with a token, and this tab connects with it and keeps it where it keeps a world's token today (`tokenPersistenceFor` answers `tab`), never on the device. An admitted identity is not asked again: the page that comes back from a sign-in (`/bind-return`) still holds its token, so it knocks, enters and redeems its code. The code lives 60 s, and the knock may not spend it.
- Contract, the password: it is asked for on the world's gate, by the input rules the name field follows (`client/src/ui/renameView.ts`), in a field that hides it. It goes to that door and nowhere else, and is kept nowhere. The door's counts, caps and order do not change.
- The prompt comes before the sign-in press: the press leaves the page, and only `sessionStorage` survives it (acs-17's first build note).
- The host notice (`chrome.status.privateHostNotice`, `main.ts` `onReady`) takes the gate's feedback line on a browser's first visit, and would hide the password's sentence as it hides the sign-in's. Both are to be readable on that visit. `browser-bind.spec.ts` pins the notice there today: that assertion changes, and the PR names it.

- **acs-18.1:** WHEN a page in a browser opens a world under `Password`, THE CLIENT SHALL ask for the password, and a right one SHALL let the identity the door admitted connect and reach the account check.

- **acs-18.2:** WHEN the door answers that the password is wrong, that there were too many attempts, that it is busy or that the world is closed, or does not answer, THE CLIENT SHALL say which and offer another try, and SHALL not knock again by itself.

- **acs-18.3:** WHEN the door answers, THE CLIENT SHALL write no password or token to a log or to `localStorage`, and SHALL send the password to no address but the page's own origin.

- **acs-18.4:** WHEN an identity the world has admitted opens the page again in the same tab, a return from a sign-in included, THE CLIENT SHALL ask for no password; WHEN the world is `Open` or has no door, THE CLIENT SHALL enter as it does today.

- **acs-18.5:** WHEN a browser visits a friends server for the first time, THE CLIENT SHALL show both the host notice and the gate's own sentence.
- DoD: acs-18.1 to acs-18.5 green; `just ci` green; one browser flow through a real gate under `Password`, run once with CI's own environment before the PR opens (acs-17's build note on the rig); `docs/hosting.md` no longer says that a friend in a browser is never asked for the password; `docs/local-play.md` "What stays on a shared computer" says a browser keeps the token per tab.

Build note (acs-18): After the door let a browser tab in, nothing knocks again on that page load. If
the world then stops admitting the identity (the host moved the rule from open to password while the
tab played, an admission was withdrawn, or the tab's token is withheld after two rejected connects,
which an anonymous connect can never clear under password), the page retries its connection as
before acs-18 and shows no prompt; only a reload knocks again. The desktop shell has the same gap
after its one knock. Not built in acs-18: no way to tell a connect the world refused for admission
from a lost link was measured (client/src/net/connection.ts onConnectError gets the SDK's error and
nothing of the refusal).

Build note (acs-18): A gate that opens announces its first line with announceNow, and the frame's
own label (pumpAnnouncements) replaces it in the live region within the 500 ms window: a screen
reader hears the frame's label and not the gate's sentence. acs-18 queues the first gate line
together with the host notice (queueNotice) on a first visit to a friends server, so that case is
heard; every other gate opening (the official server's sign-in gate, a world's gate with no notice
due) still loses its first line. The fix is to say a gate's first line through queueNotice in
shell/menu.ts showSignInGate; tests that spy liveRegion.announce (shell/menu.test.ts saidCount) then
move to the pump.

Build note (acs-18): isTokenShaped and its 4096-byte limit exist twice: client/src/net/worldDoor.ts
(the door's reader, which a browser page runs and so needs no Node) and
desktop/electron/src/publish.ts (Buffer.byteLength). publish.ts was outside acs-18's touches; a test
in desktop/electron/src/worldDoor.test.ts pins that the two agree. One of them can re-export the
other.

Build note (acs-18): As built: the world's own page in a browser (private target, pageIsWorld, not
the desktop shell) is handed a door by main.ts (WORLD_DOOR) whether or not the build names an
account service. connect() knocks once in place of its cold start (createDoorPass,
client/src/net/worldDoor.ts) and attemptBuild() returns at once until the pass has passed, so no
path builds before it. The door's gate is the world gate's phase door (worldGateStep), shown by
shell/menu.ts before any identity and without a ticket source. The token the door makes is kept by
AuthTokenGate.keepFromDoor: written to the tab's sessionStorage slot and held in memory ahead of it.
A page at /bind-return is an ordinary load: bindTicket.ts takes the code off the address first, the
knock carries the tab's token and touches nothing of the bind. The desktop shell's knock delegates
to the same reader (knockAt). What a later slice on this page must keep: the knock happens before
the connection and after the code is taken; the field #menu-entry-input is emptied by takeEntry, by
a hide and when it leaves the view.

Build note (acs-18): The browser flow's rig (client/e2e/browser-bind.spec.ts): the gate's door is
the real createDoor with the host's public key (GET /v1/identity/public-key), a password record from
the real passwordHasher, and an owner that does through the spacetime CLI what the app's owner
session does. The module's rule names are lowercase in CLI JSON ('{"password":[]}', '{"open":[]}')
and an identity argument is a one-element tuple ('[["0x<hex>"]]'). The door counts 5 attempts per
source and identity per 10 minutes, so a repeated run needs a fresh door per test (the rig builds
one per visit). Run it with CI's environment on a private in-memory host: STDB_SERVER and
VITE_STDB_URI on one port, VITE_STDB_DB=monster-realm, MR_DEV_MODULE_WASM naming a dev_reducers
build (just ci leaves a default-profile build in target/).

### acs-19 — a returned sign-in code leaves the address bar before the page loads anything else

type: feature · tier: routine · size: S
touches: client/index.html, client/vite.config.ts, client/src/net/bindTicket.ts, client/src/net/bindTicket.test.ts, client/src/main.ts, client/src/indexShell.smoke.test.ts, client/e2e/browser-bind.spec.ts, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [acs-18]
- Residuals: R-acs-17-acs-17.2 and R-acs-17-NOTEAC6CE6, one defect. Whoever merges this slice closes both.
- Why: in the production bundle the page's own chunks and the wasm load before the first module of `main.ts` runs, so the one-use code stays in the address bar for that long, and for good when the page fails to start. The verifier is needed to redeem it, so a code alone gives nobody a ticket: LOW.
- Known: a second module script in `client/index.html`, which the residual proposes, may be bundled into the same entry and then gain nothing: measure the built page first. `/shell-config.js` is a classic script that already runs before any module. The page's policy allows scripts of its own origin only, none inline. The return is still taken once, by one piece of code, and the page of every other host behaves as it does today.
- Since acs-18 the page knocks at the world's door before it connects. The code is taken off the address before that knock, and the knock touches nothing of the bind (acs-18's build note "As built"): keep both. The browser flow now has two tests, an open world and one with a password; extend the open one.

- **acs-19.1:** WHEN a production page loads at `/bind-return`, THE CLIENT SHALL take the fragment off the address bar before the wasm or any chunk of the client has loaded, proved in the browser flow with the wasm's answer held back; the code it took SHALL still be redeemed once.

- **acs-19.2:** WHEN the client fails to start on that page, THE CLIENT SHALL leave no code in the address bar.
- DoD: acs-19.1 and acs-19.2 green; `just ci` green; the DECISIONS entry of acs-17 no longer accepts that the code stays in the address bar.

Build note (acs-19): docs/refactors/client-shell.md line 3 calls client/src/main.ts 'the entry
module'. Since acs-19 the page's module script is client/src/entry.ts, which imports main.ts;
main.ts is the composition root. Not edited in the slice: mr-touches refused the file while rb-188
was unmerged and declared no touches.

## Post-integration verification

- Phase 1: `just ci` green with acs-1 to acs-7 merged; a developer runs `just account-dev`, makes an
  entitled and a not-entitled account with the admin command, and on a dev-enforcing build only the
  entitled one plays; on a `world` build that names that service, each presents a one-use ticket
  (`POST /ticket`) to a `local` world, which checks it itself, and only the entitled one joins. From another machine the same holds against
  `auth.monster-realm.spookyowltech.com` (acs-5).
- Phase 2: against the production issuer (acs-11), an owning operator account signs in on the
  desktop and in a browser as one `sub`; a non-owning account is refused in both; a refund or
  deny-list entry stops the official server within an hour. The account service's tests never
  reach Steam.
