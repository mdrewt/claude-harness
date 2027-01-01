# Spec: M-local-play — single-player worlds and friends hosting

**Status:** elaborated 2026-11-16 (`lp-spec`); the slices are the `### lpw-` sections under "Slices" (lpw-28 and lpw-31 are not used); against game `master`
`63fc0b0a` (`84e3cd96` plus the doc-only #820) and `lpg-0`'s record (the game's
`docs/local-play.md`). The groundwork (LP0, LP1, LP10 as `lpg-0`, `lpg-1`, `lpg-10`) is built:
PLAN §Built · **Project:** monster-realm (client, server module, `game-core`, a new desktop shell
package) · **Design SSOT:** `game-design.md` §14 · **Target:** the early-access release.
**Anchors are symbols and files, never line numbers.** **Doctrine:** `standards/testing-tdd.md`
(no new eval scripts, source-text scans or checks-of-checks).

Slice ids use the `lpw-` prefix (`lp-` names the harness loop-infrastructure slices; `lpg-` the
groundwork). Build order is file order. A slice carrying `blocked:` is skipped until its lifting
event; lpw-1 to lpw-9 carry none and build first.

## Problem / intent

Early access is the Steam build: a player installs the game, plays a single-player world on a server
the game starts for them, and can open that world to friends or join a friend's. The same module and
the same client run as a local and a privately hosted game, without forking either.

The connection target is run-time configuration (a shell document the page receives before the
client starts); telemetry and the build's account sign-in go only to servers we operate; and
`docs/local-play.md` records the licence state, the desktop shell, the sign-in answers, the
footprint and the budgets. The groundwork's decisions are the game's `docs/DECISIONS.md` entries "The connection
target is run-time configuration", "The desktop shell is Electron", "Local-play budgets are
measured medians" and "A target's kind gates telemetry and account sign-in".

## Where each sketch item went

| Sketch item                    | Slices                                                                                                                                                          | Re-verified at `63fc0b0a`                                                                                                                                                                                                                                                                                  |
| ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| LP2 Desktop shell              | lpw-10 (overlay proof), lpw-44 (two-shell layout), lpw-11 (Electron app, join by address), lpw-45 (Tauri app), lpw-46 (comparison), lpw-12 (bundled host behind a host gate) | No shell package exists (no `desktop/`, no Electron dependency). The Steam overlay over an Electron window is still unmeasured (`docs/local-play.md` §2)                                                                                                                                                   |
| LP3 Worlds                     | lpw-13 (worlds), lpw-16 (telemetry opt-in)                                                                                                                      | No world registry; `init` stores the publisher as `config.owner_identity`, and `sync_content` refuses every other caller                                                                                                                                                                                   |
| LP4 Sign in once, then offline | lpw-1 (sign-in off), lpw-2 (identity across launches), lpw-15 (world binding)                                                                                   | `createAuthTokenGate` keeps the reconnect token in `sessionStorage` (`client/src/net/authToken.ts`); `ALLOWED_ISSUERS` in `server-module/src/accounts.rs` is the `.invalid` placeholder, so no account issuer exists                                                                                       |
| LP5 Open to friends            | lpw-18 (transport: per-world certificate, TLS at the gate, pinned invites), lpw-14                                                                              | Nothing listens beyond what the host is started with; the host fetches any issuer a token names (`docs/local-play.md` §5)                                                                                                                                                                                  |
| LP6 Private-server access      | lpw-7 (verifier spike), lpw-8 (access design), lpw-9 (access rule), lpw-15 (account check and allowlist)                                                        | The module has no access rule: `on_connect` opens a session for every connection and checks issuer and audience only for a token that carries a JWT                                                                                                                                                        |
| LP7 Standalone server package  | lpw-17, lpw-48 (automatic certificates for a domain), lpw-49 (for an address)                                                                                                             | Nothing packaged                                                                                                                                                                                                                                                                                           |
| LP8 Unattended upgrade         | lpw-3 (protocol numbers, every publish path re-seeds as the owner), lpw-4 (the client refuses a server it cannot speak to), lpw-13 (the shell upgrades a world) | `init` runs only at database creation; `just publish` makes no `sync_content` call (`playtest-up`, `playtest-wipe` and `scripts/smoke-republish.sh` do); the client has no version check, only the `content-stale` hint a failed zone switch raises                                                        |
| LP9 Alone is complete          | lpw-5 (content audit), lpw-6 (empty Challenges tab)                                                                                                             | No evolution path names a trade or PvP condition (`EvolutionPath` gates are level, essence, trust, quality time, nutrition). Players shows `social.players.none` (`leaderboardView.ts`), Trades `trade.status.none` (`tradeView.ts`), Rankings `leaderboard.empty`; only Challenges (`pvpView.ts`) is bare |

## What later slices consume

| Contract                                                                                                                                                                                                                 | Consumers                             | Where it is held                                                                                                                                                                                                           |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| LP1 — the shell document: `__MR_SHELL_CONFIG__`, `shell-config.js`, `connection.{uri,db,kind}`, its resolution rules (the `db` charset `[A-Za-z0-9_-]+`, a `uri` path that ends in `/` with no dot segment)              | lpw-2, lpw-11, lpw-13, lpw-16, lpw-14 | `docs/DECISIONS.md` "The connection target is run-time configuration" and `ARCHITECTURE.md` "Connection and store"; `shellDocument.test.ts`, `connectionConfig.test.ts`, `client/e2e/shell-config.spec.ts`                 |
| The desktop shell (Electron) sets `__MR_SHELL_CONFIG__` from a preload script before the page's module script runs                                                                                                       | lpw-11                                | "The desktop shell is Electron"; it stands on the Steam overlay drawing over an Electron window on Windows, proved by lpw-10 before anything else is built on the shell                                                    |
| Budgets (memory, idle CPU, start-up to playable, disk growth per hour) for a single-player world and a friends server                                                                                                    | lpw-12, lpw-14, lpw-17                | "Local-play budgets are measured medians"; `docs/local-play.md` §6. Each consuming slice's criteria cite a number from it                                                                                                  |
| LP10 — a `local`/`private` target gets no telemetry, and `connect` gets neither the build's issuer nor its client id                                                                                                     | lpw-1, lpw-16, lpw-15                 | "A target's kind gates telemetry and account sign-in"; `observability/config.test.ts`, `main.targetKindGate.test.ts`. lpw-16's opt-in, lpw-15's binding and lpw-1's sign-in-off mode are the only paths that may change it |
| The protocol numbers (lpw-3): `module_info.protocol` and `module_info.min_client_protocol`, and the client's own `protocol_version()`                                                                                    | lpw-4, lpw-13, lpw-17                 | lpw-3's `docs/DECISIONS.md` entry                                                                                                                                                                                          |
| The access design (lpw-8): how an unadmitted connection is held off world rows, how the official server refuses binding, how relay is closed                                                                             | lpw-9, lpw-14, lpw-15                 | lpw-8's `docs/local-play.md` §3 update and `docs/DECISIONS.md` entries                                                                                                                                                     |
| The host gate (lpw-12): the only listener a page or a friend reaches; a route allow-list, an `Origin` rule and the issuer rule in front of the host                                                                      | lpw-13, lpw-18, lpw-14, lpw-17        | lpw-12's `docs/DECISIONS.md` entry                                                                                                                                                                                         |
| The transport rule and the world certificate (lpw-18): TLS beyond loopback, the certificate fingerprint in the invite and the shell document, the shell's pin, the reconnect key `(fingerprint, db)` for a pinned target | lpw-14, lpw-17, lpw-8 (relay lead)    | the game's `docs/DECISIONS.md` "Private servers carry their own encryption: a real certificate for a domain, a pinned self-signed one otherwise; plaintext only on loopback"                                               |

## Named deferrals (declared, not dropped)

| Deferred                                                                                                                | Target                                                                                                                                                                                                                                       | Why                                                                                                                                                                                                                                                                                              |
| ----------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| A player opt-in that turns telemetry on in a `local` or `private` world                                                 | lpw-16                                                                                                                                                                                                                                       | It needs a settings surface and a stored choice per world (lpw-13); until then the rule is simply off                                                                                                                                                                                            |
| The bundled and standalone server sending nothing to our stack                                                          | lpw-12 (bundled host) and lpw-17 (standalone package)                                                                                                                                                                                        | Our stack only receives what we configure it to scrape; what the SpacetimeDB host itself sends off the machine is measured in `docs/local-play.md` §5 and held by the packaging slices                                                                                                           |
| Account sign-in toward a `local` or `private` world                                                                     | lpw-15                                                                                                                                                                                                                                       | The account token is the account issuer's id_token, addressed to the build-wide client id; a host that received it could replay it. lpw-1 makes sign-in off complete for those kinds; only the attestation binding (lpw-15) brings an account to such a world, and never as the connection token |
| OIDC issuer, client id and redirect as run-time configuration                                                           | lpw-15                                                                                                                                                                                                                                       | A world that is its own issuer changes what those values mean; they stay build-time until that design is verified                                                                                                                                                                                |
| A transport rule for plaintext `ws:` to a non-loopback host                                                             | the operator (decided 2026-11-16, monster-realm#821, revised the same day: plaintext only on loopback; a domain uses a real certificate, a bare IP or LAN address a pinned self-signed one), lpw-18 (enforces), lpw-17 (domain certificates) | The resolver accepts plaintext `ws:` to any host; with lpw-2 the token it carries also lives across launches                                                                                                                                                                                     |
| A friends-server footprint under battles and trades, not walking alone                                                  | follow-up row R-lp-spec-NOTED803F5 (`mr_load_driver` battle and trade load)                                                                                                                                                                  | `mr_load_driver` drives movement only; the friends-server memory and disk budgets stay a walking-only floor until the driver can battle and trade                                                                                                                                                |
| The opening notice that a host can read a joiner's data                                                                 | lpw-9                                                                                                                                                                                                                                        | Part of private-server access (decision-defaulted below)                                                                                                                                                                                                                                         |
| Steamworks in the shell: the overlay's opening, Steam Input                                                                    | `M21b-3 Steamworks in the shell` (PLAN §Built); the Steam sign-in is M-account-service acs-12                                                                                                                                                    | lpw-11 starts Steam and enables the overlay; the rest of the Steamworks wiring is the Steam build's integration, which M21b-3 scopes on top of lpw-11's shell                                                                                                                                      |
| A movement tick that commits a transaction five times a second while only idle players are in a zone (R-lpg-0-IDLETICK) | backlog (the open row)                                                                                                                                                                                                                       | NPCs step on that tick while a player is present, so an idle player's zone is not idle; whether a transaction that writes no row still appends to the commit log at 2.11.0 is unmeasured. 1.24 MiB an hour is a tenth of the single-player disk budget (12 MiB an hour, `docs/local-play.md` §6) |
| A rule in front of the official host that drops a token naming an unlisted issuer (R-lpg-0-ISSUERFETCH, official half)  | M25 (PLAN §9; follow-up row R-lp-spec-NOTEC8F763)                                                                                                                                                                                            | The official deployment is not this milestone; lpw-12, lpw-14 and lpw-17 close it for local, friends and standalone servers                                                                                                                                                                      |
| A wrong-audience account token on the host's HTTP call and sql routes (R-lpg-0-HTTPAUDIENCE)                            | lpw-8 measures it; it binds only on the audience-scoped fallback                                                                                                                                                                             | The own-issuer design never hands a private host an account token; the fallback makes the official module's audience check the single defence                                                                                                                                                    |
| A server-side refusal of a client older than `min_client_protocol`                                                      | none (by design)                                                                                                                                                                                                                             | lpw-4 is a player-facing message, not a security gate: every reducer already validates its own input against authoritative state                                                                                                                                                                 |

## Decisions the operator owns (defaults recorded; each reversible)

Each default stands unless the operator overrules it:

- Account checks at connection (operator, 2026-11-22, monster-realm#848; replaces the default
  `private-server-idp-unreachable=accept-seen-refuse-new`, which it keeps as cases 2 and 3): a
  world checks each player's account as part of every connection, in every kind of world. (1) An
  answer about the account arrives: the connection is admitted or refused by that answer, and the
  identity's stored status is written or updated. (2) No answer, an identity the world does not
  know: refused until an answer arrives and the account is verified. (3) No answer, a known
  identity: admitted or refused by its last known status, with no expiry; the next answer updates
  it. The host's own account is checked once a day, by the server (lpw-43). A binding is therefore not
  "checked once and kept": lpw-23, lpw-42 and lpw-43 (module) and lpw-24 (client) build it, and
  lpw-24 replaces lpw-15.6. The operator allows adjusting the workflow per kind of world, with
  judgement.
- `decision-defaulted:private-server-host-notice=yes-once-per-server` — a player sees, once per
  server, a notice that its host can read and change their data in that world (consumed by lpw-9).
- A player's character follows their account, not their client (operator, 2026-11-22,
  monster-realm#855): a world keeps a player's state per world against their Steam-backed account,
  whatever client they join with, so a player who joins a friend's server from the desktop app and
  later from another computer's browser, signed in to the same account, continues the same
  character. At sign-in the account service supplies the identity the world authenticates and
  authorizes; a desktop client may keep that identity so its player need not sign in each launch;
  a browser keeps nothing that outlives the browser session (no `localStorage`, no persistent
  cookie or cache of a token), so closing the browser ends it and the next visit signs in. Neither
  client creates a new character at every visit. This overrules the device-storage default below
  for a browser, and lpw-19's open question 3 (a public computer; a character per browser,
  R-lpw-19-SHAREDCOMPUTER). Its open question 2 (operator correction, 2026-11-22): the
  once-a-day re-check is the server's own and covers only the account hosting the server, never a
  joining player's; a joining player is checked at each connection (monster-realm#848), which for
  a browser means a sign-in at the start of every browser session and no daily re-check within
  it. lpw-24.3's client-side host re-check therefore moves to the server. lpw-35 designs the
  identity mechanism and names the slices that build it, including lpw-2's and lpw-24's changes.
- `decision-defaulted:address-changes-hands=accept-narrowed-for-early-access` — the two cases
  lpw-19 left open where a server's address changes hands (a browser still running an earlier
  holder's page; a moved server still accepting its old address until its certificate expires)
  are accepted for early access, mitigated by a random port per world, and narrowed by the plan
  above (the operator asked for question 1 to be re-evaluated against it, 2026-11-22,
  monster-realm#855): since a browser keeps nothing past its session, a friend's server serves
  its page with no persistent cache and no service worker, so an earlier holder's code survives
  only in a tab left open across the change; and the server's own daily call to the account
  service confirms the public address it is reached at, so a moved server stops accepting its
  old address within a day instead of the certificate's 160 hours. lpw-35 designs both against
  its chosen alternative (lpw-35.6); a name service stays the upgrade path
  (R-lpw-19-CHANGEDHANDS).
- `decision-defaulted:local-private-reconnect-token=device-storage` — toward a `local` or `private`
  target the anonymous reconnect token is kept in the origin's persistent storage, so a relaunch
  resumes the player; `official` and `test` keep per-tab storage (consumed by lpw-2). Reverting
  is a storage choice per kind; tokens already written stay until the player clears them.
- `decision-defaulted:publish-reseed=owner-sync-after-every-publish` — every publish path that keeps
  data calls `sync_content` as the owner right after the publish, and `sync_content` refreshes the
  protocol numbers whether or not content changed (consumed by lpw-3, lpw-13, lpw-17). Content still
  changes only on the owner's call.
- `decision-defaulted:world-address=fixed-loopback-port-per-world` — each world gets a loopback port
  when it is created and keeps it, so its reconnect key never changes (consumed by lpw-12).
- `decision:bundled-host-address=fixed-internal-port-with-alternatives` (operator, 2026-12-25,
  monster-realm#1090, supersedes the random address per open lpw-12 built): the bundled host listens
  on `127.0.0.1` at an internal port kept with the world, as lpw-12's contract words it, and on
  another port when a different program already holds that one (consumed by lpw-50).
- `decision:bundled-host-module-http=enabled` (operator, monster-realm#874, supersedes the lpw-12
  default `disabled`) — the host the shell starts leaves module HTTP on, so a world's own procedures
  redeem tickets and re-check handles at the account service (lpw-35's design B). Its config sets
  `enabled = true` inside the default file's existing `[module-http]` table; a second table stops the
  host from starting (lpw-35 P7). The host still refuses loopback and private addresses (P2), and
  outbound HTTP goes only to the account service the build names (consumed by lpw-12).
- `decision-defaulted:world-owner-credential=shell-held-never-in-page` — the token that published a
  world (its `config.owner_identity`) stays in the world's directory, readable by the user alone,
  never reaches the page and never enters a backup copy (consumed by lpw-13).
- `decision-defaulted:world-upgrade-backup=copy-before-publish` — before a new module is published
  over an existing world, the shell copies the world's data (not its owner token) beside it and
  keeps the last copy; deleting the world deletes the copy (consumed by lpw-13).
- `decision-defaulted:world-access-default=open-until-opened-to-friends` — a world with no access
  rule is `Open`; opening it to friends requires the host to choose a rule first (consumed by lpw-9,
  lpw-14).
- `decision-defaulted:world-telemetry=off-until-opted-in` — a world sends no telemetry until its
  player turns it on for that world (consumed by lpw-16).
- `decision-defaulted:invite-link=copyable-text-no-url-handler` — an invite is a `uri` and `db` as
  text the shell's address form accepts; the shell registers no URL scheme (consumed by lpw-14).

## Operator questions

- **Licence — ANSWERED 2026-11-29 (operator).** The licensor clarified that private servers players
  run are not "production" instances under SpacetimeDB's Additional Use Grant and may be
  redistributed; the one production instance is the official server. Recorded in the game's
  `docs/local-play.md` §1 and `docs/DECISIONS.md` "The official server is SpacetimeDB's one
  production instance; player-run servers are not production" (monster-realm#926). The packaging
  slices (lpw-12, lpw-13, lpw-14, lpw-16, lpw-17, lpw-18) bundle the host; the installed-host
  fallback is not needed for licensing. Still open, after early access: whether tables a mod adds
  make a world a "Database Service".
- **Who signs the attestation, and plaintext `ws:` for friends servers — ANSWERED 2026-11-16
  (monster-realm#821; the game's `docs/DECISIONS.md` "A private world verifies an account by a
  per-world attestation our account service signs" and "Private servers carry their own encryption…" (revised the same day)).** (1) A small attestation route beside the
  account service we deploy (the sign-in broker), with its own signing key and issuer name; the
  account service is otherwise unchanged. A holder-bound credential (the client signs each world's
  proof with a device key) was weighed and not chosen; it stays the named upgrade path. The service is M-account-service (PLAN §9): acs-3 builds the route, acs-5 hosts the dev and test instance, acs-11 deploys production; lpw-15 builds against the dev issuer. (2) Revised the same day (the operator's concern is Minecraft-style hosting over the internet, by bare IP or registered domain, more than LAN): plaintext `ws:` only on loopback; a server with a domain serves `wss:` with a real certificate (lpw-17 obtains and renews one, or the host's own reverse proxy); a server with a bare IP, public or LAN, or a shell world opened to friends serves `wss:` with a per-world self-signed certificate whose fingerprint the invite carries and the shell pins (lpw-18); a browser joiner accepts that certificate once. Game `docs/DECISIONS.md` "Private servers carry their own encryption: a real certificate for a domain, a pinned self-signed one otherwise; plaintext only on loopback".
- **A browser joins a friends server by its address — ANSWERED 2026-11-22 (monster-realm#833).**
  The lpw-8 default (on an enforcing build a friends server is joined from the desktop app only) is
  overruled: a player at a public computer with no desktop build must be able to join a friend's
  cloud server from a browser by navigating to its address, a static IP address included, with
  security kept. lpw-19 designs it (the sign-in on the account service's own origin that lpw-8
  weighed as "C2 with a browser flow", extended to a server reached by IP address); until it is
  built, lpw-18.7's browser joiner plays only on a build that does not enforce ownership.
  R-lpw-8-BROWSERBIND is lpw-19's residual.
- **Where the world password is checked — ANSWERED 2026-11-22 (monster-realm#840).** The operator
  wants a password exposed as little as possible, hashed or not, with a reader of logs as the
  attacker, leaned to checking it at the gate and left the choice to the build. Chosen: the gate
  checks the password and the module never receives one (alternative 3). The gate keeps the
  Argon2id salt and hash in the world's directory beside the owner credential, counts wrong
  attempts itself, and admits a joiner through the owner's outright admission; no reducer argument
  ever carries a typed password or a value derived from one, so the host's commit log holds
  neither the password nor a joiner's wrong guesses. A host with no gate has no password door: its
  owner admits identities from the command line. lpw-20 changes the module; lpw-14 builds the
  gate's check. It replaces the remedy R-lpw-9-COMMITLOG names (callers stretch the password
  before the call), which still put a password-equivalent in the log.

## Risks / flags

- **Identity continuity at a deployment.** The reconnect key is the raw `(uri, db)` pair, so a host
  whose document spells the target differently from the one it replaces (case, trailing slash,
  port) gives every returning anonymous player a new identity. Each deployment's document is checked against the previous spelling; lpw-12 fixes each world's port for this reason. A pinned target (lpw-18) keys the token on `(fingerprint, db)` instead, so a host whose address changes (a home or LAN address reassigned) keeps its returning players.
- **The host reaches out on a stranger's word.** A 2.11.0 standalone host given a token whose `iss`
  is any `http` or `https` issuer fetches that host's `/.well-known/openid-configuration` (no issuer
  allow-list). lpw-12's host gate drops such a token before the host sees it (R-lpg-0-ISSUERFETCH);
  the official deployment's rule is M25's.
- **A loopback host is reachable by every local process and every web page.** A WebSocket is not
  subject to CORS, so any site open in the player's browser can connect to `127.0.0.1:<port>`. The
  host is therefore never the listener: lpw-12's gate is, with an `Origin` rule and a route
  allow-list.
- **Device-kept tokens (lpw-2; overruled for a browser by monster-realm#855, lpw-35 names the change).** A token in persistent storage outlives the tab: anyone using the
  same OS account and browser profile resumes that player, and a script running in the page's
  origin can read every world's token. lpw-11's content security policy and the client's existing
  text discipline are the defence; a shared machine is out of scope.
- **The protocol bump is a rule, not a gate (lpw-3).** A schema change that should raise
  `min_client_protocol` and does not lets an old client meet a server it cannot speak to; it then
  fails as it does today (an SDK error). No test can tell a breaking change from an additive one
  without being a check of the check, so the rule lives in lpw-3's decision entry and in review.
- **Schema chain.** lpw-3, lpw-9 and lpw-15 change the schema. They are ordered (lpw-3, then
  lpw-9, then lpw-15), and each is published to a live server only knowing that a schema-changing
  publish disconnects connected clients.
- **Admission at 2.11.0 is unsolved until lpw-8.** A connection `on_connect` accepts can subscribe
  public tables at once. lpw-9's `touches:` are measured for the module files it must add; the
  guard sites its mechanism reaches are widened by its build (`mr-touches widen`).
- **mr-prune census** (game `63fc0b0a`, recorded as `M-local-play`): no `duplicates` and no
  `orphans` rows for the touched files. Named here as the loop requires, none a reason to change a
  test: `orphan-protected` `client/src/ui/i18n/plural.ts` ("cldr") and
  `client/src/ui/privacyBanner.ts` (`PRIVACY_PSEUDONYMIZATION_DISCLOSURE`), reached through
  `catalog.test.ts` (lpw-4, lpw-6, lpw-9, lpw-15 add keys beside them); `protected-churn` on
  `catalog.test.ts`, `accounts_tests.rs` and `privacy_enforcement_tests.rs` (the schema slices
  lpw-3, lpw-9 and lpw-15 change their pinned counts and lists, never their rules); source-text
  `signals` in `authToken.test.ts` (it reads the SDK's `dist`; lpw-2), `connection.test.ts`
  (`E1-MAIN` reads `main.ts`; lpw-4), `catalog.test.ts` and `privacy_enforcement_tests.rs`; churn
  on `native_host_tests.rs`, `pvpView.test.ts`, `connection.runtime.test.ts` and
  `main.targetKindGate.test.ts`; literal variants in `authToken.test.ts`, `connection.test.ts` and
  `feedbackPolicy.test.ts`.

## Sign-in design (lpw-7, lpw-8, lpw-9 and lpw-15 build against `docs/local-play.md` §3; the operator is open to alternatives)

The protocol stays **OpenID Connect** — OAuth 2.0 authorization code with PKCE, tokens as signed
JWTs. It is what SpacetimeDB consumes (an identity is derived from a token's issuer and subject) and
what the account issuer already speaks. SAML is not a fit: it is browser-redirect XML for workplace
single sign-on, SpacetimeDB does not accept it, and it has no good desktop or offline flow.

The isolation comes from **who vouches for the player in each world**, not from a new protocol:

- **Official server:** accepts account tokens only from the account issuer, addressed to it
  (`aud`); any other token is anonymous, and on an enforcing build an anonymous connection cannot join (every player must own the game; M-account-service acs-6). The
  official module checks issuer and audience only in its connect reducer (`provision_or_touch_account`);
  the host does not check `aud`, and whether a wrong-audience token is refused on the HTTP call and
  sql routes is untested (R-lpg-0-HTTPAUDIENCE; lpw-8 measures it).
- **Private server and single-player world:** a standalone host mints only anonymous tokens and a
  module cannot sign, so a world cannot issue its own account tokens. The player connects under the
  world's own anonymous token; to join, the client asks the account issuer for a short-lived
  **attestation** — "this account is valid" — addressed to that one server and bound to a nonce the
  server chose, and passes it as a reducer argument. A verifier compiled into the module checks it,
  then the host's access rule applies. The attestation is issued only to an account that owns the game and carries the entitlement, and every player binds, the world's own included (lpw-15).
- **Offline single-player** falls out of the same shape: the attestation is needed once, when the
  world is bound to the account; later sessions resume the world's own anonymous token, which the
  client keeps across launches (lpw-2, R-lpg-0-SESSIONTOKEN).
- The design holds on four conditions `docs/local-play.md` §3 leaves open: the in-module verifier
  spike (lpw-7); an endpoint beside the account service that signs the attestation (decided by the operator,
  see below; it ships with the account service); the official server refusing attestation binding, since the same module
  runs there; and the relay of an attestation from one private world to another closed, which
  audience and nonce do not stop because every standalone host calls itself `localhost` and its
  operator can sign any subject (R-lpg-0-ATTESTRELAY). lpw-8 designs the last two and lpw-15 tests
  them, with a hostile-host rig, before a private server sees a real attestation. With all four
  met, nothing the host ever holds is a login anywhere else.

**Decided shape of the attestation (operator, 2026-11-16, monster-realm#821).** The attestation is
signed by a route beside the account service, not by the account issuer's own key, so the official
server never trusts it. It is a compact signed JWT carrying a key id (`kid`); the module holds a
list of accepted attestation keys as module data, so a key can be rotated by shipping the next key
before the old one retires. The attestation lives minutes and names one world and that world's
nonce; the route rate-limits binds per account and does not keep the world it was addressed to
past the request. In the client the attestation is fetched behind one source interface (as
`ConnectCredential` isolates sign-in), so a second source can be added without touching the bind
path. Upgrade path, not built: a holder-bound credential (a JWT carrying the device key in `cnf`,
about a day long, with a client-signed proof per world) as a second source, if first binds on a LAN
with no internet, or keeping who-plays-with-whom from our service, become requirements.

Fallback if the verifier spike fails: audience-scoped tokens from the account issuer, with the
official module's audience check as the single defence (its HTTP-route question answered first);
a private host then learns official identities.

## Notes

- Private worlds run the official rules until `M-modding`; a host controls only who may join.
- **A LAN with no internet** gets encrypted, authenticated connections (checking a pinned fingerprint is local), and the open and password rules work. A first account bind needs the attestation route, so an `Allowlist` world cannot admit a new joiner until the network is back; earlier binds keep working.
- **Idle rule (operator, 2026-11-12):** a zone with no player in it does not update, or updates as
  little as possible. With nobody connected a world runs one
  write-free heartbeat call a minute and writes nothing to disk, and a player who returns appears
  on the tile they left. While any player is connected the movement tick commits a transaction
  every 200 ms whether or not anyone moves, about 1.24 MiB of commit log per hour with one player
  standing still (R-lpg-0-IDLETICK, deferred above).
- The cost that matters more on a player's machine than on ours is commit-log growth: 8.21 MiB per
  hour for one player walking, 44.99 for eight, with no shrink seen within an hour
  (`docs/local-play.md` §4).
- Nothing in the client sends data off the machine but the SpacetimeDB connection, the OTLP
  exporter (loaded only through the telemetry loader) and the OIDC flow; the F9 bug bundle is a
  player-initiated local download, and `playtest_event` is a private table in the world's own
  database, which its host can read.
- The privacy model (private tables behind owner-scoped views) still keeps one player's data from
  another player's client in every world. It does not keep it from the host, who owns the database.
- `M21b-3 Steamworks in the shell` (PLAN §Built) built the rest of the Steamworks wiring (the
  overlay's opening, Steam Input, the on-screen keyboard) on top of lpw-11's shell, which already enables the overlay, against App ID 480 until the game's own app exists; the Steam sign-in is M-account-service's acs-12.
- The shell's own screens (address form, world list, world settings) are shell UI, not client
  frames; each is navigable with the keys the virtual-button layer maps (arrows, Enter as A,
  Escape as B), and gamepad input reaches them with M21b-3 (sws-5).

## Post-integration verification

Each slice is green alone; the milestone is done when the merged whole is:

- Full `just ci` green on `master` with every merged `lpw-` slice; `bindings-drift` clean after
  lpw-3, lpw-9 and lpw-15; `evals/baselines/client-visible-tables.json` gains `module_info` and
  nothing else.
- The browser build, with a shell document of kind `local` against a loopback host, makes no
  request to any origin but the page's and the host's (lpw-1), and a second page load in the same
  browser profile resumes the first player (lpw-2).
- A world created on an older module and opened by a newer build plays with no operator step: the
  publish keeps the data, the owner's `sync_content` re-seeds and refreshes the protocol numbers
  (lpw-3, lpw-13), and a client older than the server's `min_client_protocol` shows the update
  message (lpw-4).
- Once the overlay proof lifts: from a clean install the shell creates a world,
  plays it, quits, reopens it as the same player within the `docs/local-play.md` §6 single-player
  budgets, opens it to a friend who joins under the host's rule, and closes it again (lpw-11 to lpw-14 and lpw-18, one e2e flow in lpw-14), the friend's shell connecting over `wss:` to the pinned certificate the invite names.
- Once the account service exists: a world bound to an account opens later with the network down
  (lpw-15), and no attestation a private host received is accepted by the official server or by
  another private world (lpw-15's hostile-host rig).

## Slices

### lpw-1 — a local or private target gets an explicit sign-in-off mode

type: feature · tier: hard
touches: client/src/net/connection.ts, client/src/net/credentialDecision.ts, client/src/net/credentialDecision.test.ts, client/src/net/connection.runtime.test.ts, client/src/main.ts, client/src/main.targetKindGate.test.ts, README.md
after: []

- Residuals: R-lpg-10-NOTEBFC99B (closes it).
- Contract: `ConnectionOptions` gains `signIn: 'oidc' | 'off'`; `main.ts` passes `'off'` unless the kind is `official` or `test` and the build names an issuer (wiring only, beside `OIDC_ISSUER`). The decision whether a credential attempt may reach the OIDC client is a pure function in `credentialDecision.ts`; with `'off'`, `connect` constructs no OIDC client at all. `connection.ts` receives wiring only.
- Re-verified: the Sign In offer is already gated (`SIGN_IN_OFFER` reads the empty issuer), but `resolveCredential` still calls `oidc.renewOrExchange()` when `wasEverAuthenticated` or the return leg is set, and with an empty issuer the discovery fetch goes to the page's own origin.
- Docs (no gate): the two `connection.ts` comments that say an absent issuer "contacts no network" describe the sign-in-off mode instead, and the game's `README.md` paragraph on `kind` says the OIDC variables and `VITE_MR_OTLP_ENDPOINT` take effect only for a target of kind `official` or `test`.

- **lpw-1.1:** WHEN the booted client's shell document names kind `local` or `private`, THE CLIENT SHALL make zero OIDC requests (no discovery, token or revocation fetch) from boot through every reconnect, even when the page URL carries an OIDC `code` and `state` and this target's storage holds an `account` kind marker and a stored verifier.

- **lpw-1.2:** WHEN `connect` runs with `signIn: 'off'`, THE CLIENT SHALL hand `.withToken()` only the anonymous reconnect token for every build.

- **lpw-1.3:** WHEN `startSignIn` is called on a connection with `signIn: 'off'`, THE CLIENT SHALL mint no claim code, call no reducer and make no request, and SHALL report `onSignInFailed('sign-in-off')`.

- **lpw-1.4:** WHEN the booted client's shell document names kind `local` or `private`, THE CLIENT SHALL pass `signIn: 'off'` to `connect` whatever the build's OIDC variables hold.

- **lpw-1.5:** WHEN the booted client's shell document names kind `official` with a configured issuer, THE CLIENT SHALL pass `signIn: 'oidc'` and keep today's sign-in behaviour (the existing `main.targetKindGate.test.ts` official cases stay green unchanged).
- Tests: `credentialDecision.test.ts` (the pure decision, every combination of mode, marker and return leg), `connection.runtime.test.ts` (a fetch spy over `connect`), `main.targetKindGate.test.ts` (a fetch spy over the whole booted page per kind).
- DoD: lpw-1.1 to lpw-1.5 green, the docs bullet done; `just ci` green.

Build note (lpw-1): With sign-in off the client never reads the OIDC return leg, so a ?code=&state=
on the page URL and any stored OIDC flow record (state, verifier, refresh token) under that target's
uri/db stay as they are: unread, unsent, and not scrubbed. Accepted for lpw-1 (no request leaves the
page; a hostile host already knows any code it put in the URL).

Build note (lpw-1): Red-team mutant: dropping the single-use reset of the OIDC return-leg flag in
connect()'s credential resolve (isReturnLegAttempt = false) keeps every client test green, so in
'oidc' mode a reconnect could re-drive the code exchange. Pre-existing gap, not lpw-1's change; an
oidc-mode runtime test that reconnects after a return-leg attempt and counts renewOrExchange calls
would close it.

### lpw-2 — a local or private world keeps its player across launches

type: feature · tier: hard
touches: client/src/net/authToken.ts, client/src/net/authToken.test.ts, client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/main.ts, client/e2e/local-identity.spec.ts
after: [lpw-1]

- Residuals: R-lpg-0-SESSIONTOKEN (client half; lpw-11's relaunch criterion and lpw-12's fixed port close the rest).
- Decision: `decision-defaulted:local-private-reconnect-token=device-storage`.
- Contract: `createAuthTokenGate(uri, db, host, persistence)` with `persistence: 'tab' | 'device'`; `'device'` reads and writes `localStorage` under the existing `storageKey` derivation, `'tab'` is today's `sessionStorage`. `ConnectionOptions` gains the target kind (wiring from `TARGET_KIND`); the kind-to-persistence rule is a pure function in `authToken.ts`. Claim codes and the OIDC flow stay per tab (lpw-1 turns them off for these kinds).
- New e2e: `client/e2e/shell-config.spec.ts` shows how a test serves a shell document; the new spec reuses that approach and `client/e2e/stdb.ts`, adding no helper.

- **lpw-2.1:** WHEN the target kind is `local` or `private`, THE CLIENT SHALL store and read the anonymous reconnect token in the origin's `localStorage` under the `storageKey` derivation `authToken.ts` uses today.

- **lpw-2.2:** WHEN the target kind is `official` or `test`, THE CLIENT SHALL keep the reconnect token in per-tab `sessionStorage` exactly as today.

- **lpw-2.3:** WHEN persistent storage throws on access or on write, THE CLIENT SHALL connect anonymously and keep playing, as the per-tab gate does today.

- **lpw-2.4:** WHEN the connection's credential is of kind `account`, THE CLIENT SHALL write nothing to persistent storage.

- **lpw-2.5:** WHEN a page for a `local` target is closed and a new page for the same target opens in the same browser profile, THE CLIENT SHALL resume the first page's identity and character (e2e, a fresh page in one persistent context).

- **lpw-2.6:** WHEN a new page for an `official` target opens in a fresh tab, THE CLIENT SHALL join as a new identity, as today (the same e2e, the control case).

- **lpw-2.7:** WHEN a second page opens the same `local` target while the first is connected, THE CLIENT SHALL join under the same identity, and closing either page SHALL leave the character in the world while the other stays connected.

- **lpw-2.8:** WHEN a token stored for a `local` target is rejected twice since the last success, THE CLIENT SHALL withhold it and connect anonymously, with the same `AUTH_REJECT_SUPPRESS_THRESHOLD` rule as the per-tab gate.
- DoD: lpw-2.1 to lpw-2.8 green; `just ci` and the new e2e green.

Build note (lpw-2): The withhold rule lpw-2.8 keeps (two verify failures since the last success,
then an anonymous connect that overwrites the stored token) costs more once the token is
device-kept: the SDK reports a non-2xx from the token-verify route with the same message as a
rejection, so two such answers followed by a successful anonymous connect replace a single-player
world's only credential for good, and the earlier character is out of reach. A listener in front of
the host that answers that route with a 5xx while the host is still starting would trigger it on an
ordinary launch. lpw-12's host gate should hold or refuse the connection (no HTTP answer on the
verify route) until the host is ready, or the client should keep the displaced token.

Build note (lpw-2): Pages of one browser profile share the device slot but not their state. Two
pages of a local target that start together with an empty slot each connect anonymously and mint an
identity; the last successful connect owns the slot, and the other page takes that identity on its
next reconnect, leaving its first character behind. The same happens after a host reset with two
pages open, because each page counts rejections on its own. Two pages that send moves for the one
character also share its input sequence: the server refuses the lower sequence as stale (silently,
by the movement rule) and each page reconciles against the other's queue. lpw-2.7 asks only that the
identity is shared and that closing either page leaves the character; nothing coordinates the pages.

Build note (lpw-2): docs/local-play.md section 3, 'What identifies a player between launches', still
says nothing does and that the token is in per-tab session storage. With lpw-2 a local or private
target keeps the token in the origin's localStorage, so a new page of the same browser profile
resumes the player; what stays open is whether the desktop shell's profile survives a relaunch
(lpw-11) and that a world's address stays fixed (lpw-12). The file was held by the concurrent lpw-7,
so this build did not edit it; the next slice that edits that section should state the rule. The
game's README paragraph on kind lists telemetry and sign-in but not the storage rule.

Build note (lpw-2): Comments in client/src/net/claimCode.ts, client/src/net/oidc.ts, oidc.test.ts,
claimCode.test.ts and credentialDecision.test.ts cite authToken.ts by line range (for example
'Mirrors authToken.ts:104-120'); the ranges were already off and lpw-2 moved them further, and
claimCode's storage helper no longer mirrors authToken's (which now takes the storage area).
ClaimCodeHost extends TokenStorageHost, so its type now admits localStorage though the claim code
reads only sessionStorage. Those files are outside lpw-2's touches.

Build note (lpw-2): lpw-2.5 to lpw-2.7 read 'one persistent context' as one Playwright
BrowserContext kept open across the page close (client/e2e/local-identity.spec.ts): it proves a
fresh page of the same profile resumes the player, not that the token survives a browser restart,
which is lpw-11's relaunch criterion. The slice also edited client/src/main.targetKindGate.test.ts
(a sibling test of main.ts: the booted page hands connect the document's kind), ARCHITECTURE.md (its
'Connection and store' sentence on token storage, widened as a stale claim) and one
docs/DECISIONS.md entry; none is in touches. R-lpg-0-SESSIONTOKEN's client half is built here; the
row stays open for lpw-11 and lpw-12.

### lpw-3 — the module publishes its protocol numbers, and every publish path re-seeds as the owner

type: feature · tier: hard
touches: game-core/src/lib.rs, game-core/src/protocol_tests.rs, client-wasm/src/lib.rs, server-module/src/schema.rs, server-module/src/module_info.rs, server-module/src/module_info_tests.rs, server-module/src/lib.rs, server-module/src/accounts_tests.rs, server-module/src/native_host_tests.rs, server-module/src/privacy_enforcement_tests.rs, client/src/module_bindings/index.ts, client/src/module_bindings/module_info_table.ts, client/src/module_bindings/types.ts, evals/baselines/client-visible-tables.json, evals/baselines/table-schemas.json, justfile, scripts/smoke-republish.sh
after: []

- Residuals: R-sr-4b-NOTE505D57 (closes it for this repository's publish paths; lpw-13 and lpw-17 carry it into theirs).
- Decision: `decision-defaulted:publish-reseed=owner-sync-after-every-publish`.
- Schema change (always-serial): one new public single-row table, `module_info { id: u32 (primary key, always 0), protocol: u32, min_client_protocol: u32 }`, classified `NotOwned` in `DATA_LIFECYCLE_MANIFEST` (module metadata, no player data). Adding a table is additive; a schema-changing publish to a live server disconnects its clients, so it ships at a publish window. Bindings regenerate only through `just gen`. Pins that count tables or modules change with it: `accounts_tests.rs` (`generated_table_set_equals_the_lifecycle_manifest_bt7_1`), `native_host_tests.rs` (`TABLE_DESCRIBERS`), `privacy_enforcement_tests.rs` (`EXPECTED_MODULES`), and the eval baselines `client-visible-tables.json` and `table-schemas.json` (data the evals read; the evals do not change).
- Contract: `game_core::PROTOCOL_VERSION` and `game_core::MIN_CLIENT_PROTOCOL` (both `u32`) are the single source; `client-wasm` exports `protocol_version()`. `module_info.rs` owns `ensure_module_info(ctx)` (write only when the row differs), called from `init` and from `sync_content` after the content step, outside its version gate (wiring in `lib.rs`; the owner check stays in `sync_content`'s own body, which `content.rs`'s `sync_content_guard_references_owner_identity` reads as text). The bump rule (the decision entry this slice writes): `PROTOCOL_VERSION` rises with every change to the module's tables or reducers; `MIN_CLIENT_PROTOCOL` rises only when an older client can no longer speak to the server (a removed or re-typed reducer argument or table column).

- **lpw-3.1:** WHEN the module is published to an empty database, THE SYSTEM SHALL hold exactly one `module_info` row whose `protocol` and `min_client_protocol` equal `game_core::PROTOCOL_VERSION` and `game_core::MIN_CLIENT_PROTOCOL`.

- **lpw-3.2:** WHEN the owner's `sync_content` runs on a database whose `module_info` row is missing or holds other numbers, THE SYSTEM SHALL write the module's numbers into exactly one row, whether or not `config.content_version` was current.

- **lpw-3.3:** WHEN `sync_content` runs on a database whose `module_info` row already holds the module's numbers, THE SYSTEM SHALL write no `module_info` row.

- **lpw-3.4:** THE SYSTEM SHALL keep `MIN_CLIENT_PROTOCOL` at or below `PROTOCOL_VERSION` (a `game-core` test).

- **lpw-3.5:** WHEN `just publish` publishes over a database that holds data, THE SYSTEM SHALL then call `sync_content` as the owner and exit non-zero when that call is refused.

- **lpw-3.6:** WHEN `scripts/smoke-republish.sh` republishes over live data with an unchanged `CONTENT_VERSION` and a `module_info` row it first overwrote with other numbers, THE SYSTEM SHALL show the module's numbers again after the owner's `sync_content`.
- DoD: lpw-3.1 to lpw-3.6 green; `just ci` green, `bindings-drift` clean, the surface and schema evals green with their edited baselines; `just smoke-republish` green.

Build note (lpw-3): For lpw-4: `module_info` holds one row with `id` 0 and a reader takes that row
(a row with another id can only come from the database owner's SQL; `ensure_module_info` does not
sweep it). Between a publish over an existing database and the owner's `sync_content`, a connecting
client sees no row (a database created before lpw-3) or the previous module's numbers. lpw-4 keeps
its mismatch message until reload, so a client that reconnects inside that window after a
schema-changing publish is told the host must update although the host is mid-upgrade: lpw-4 should
re-evaluate when the row arrives or changes.

Build note (lpw-3): `touches:` missed two files the build measured:
`server-module/src/content_tests.rs` (`nh_sync::world()` opens every table `init` and `sync_content`
write, and seven tests abort at the native host until it registers `module_info`) and `README.md`
(its `just publish` paragraph). The lpw-3.5 test is `justfile.test.mjs` at the repository root, run
by its own door in the `test` recipe. lpw-3.6 has no re-runnable gate (`mr-gates verify` has no
SpacetimeDB host); its evidence is a recorded `just smoke-republish` run and the nightly job.

Build note (lpw-3): While `PROTOCOL_VERSION` and `MIN_CLIENT_PROTOCOL` are both 1, no test can tell
`module_info.protocol` from `module_info.min_client_protocol`, nor `protocol_version()` from the
other constant. Every lpw-3 test compares against the constants, so the first slice that raises
`PROTOCOL_VERSION` alone makes them discriminating; a red on an lpw-3 test in that slice means a
swapped column, not a wrong test.

Build note (lpw-3): R-sr-4b-NOTE505D57 is closed for this repository: `just publish` now calls
`sync_content` as the publishing identity after the publish; `just playtest-up` and
`scripts/smoke-republish.sh` already did. Every other publish creates the database, so `init` runs:
`playtest-wipe`, `load-host`, the e2e global setup and the smoke script's first phase pass
`--delete-data`, and the nightly load-smoke job and `account-e2e` publish to a fresh in-memory host.
lpw-13 and lpw-17 carry it into the shell and the standalone package.

### lpw-4 — the client refuses a server it cannot speak to, naming which side to update

type: feature · tier: hard
touches: client/src/net/protocolCheck.ts, client/src/net/protocolCheck.test.ts, client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/net/connection.runtime.test.ts, client/src/shell/config.ts, client/src/shell/config.test.ts, client/test-util/mainBootHarness.ts, client/src/main.ts, client/src/main.protocolCheck.test.ts, client/src/ui/feedbackPolicy.ts, client/src/ui/feedbackPolicy.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts
after: [lpw-2, lpw-3]

- Contract: `protocolCheck.ts` exports a total pure `checkProtocol(server: { protocol: number; minClientProtocol: number } | 'missing' | 'refused', client: number): 'ok' | 'update-game' | 'update-server'`. `shell/config.ts` reads `protocol_version()` once beside the other wasm constants; `main.ts` passes it to `connect` and shows the outcome through the existing feedback sink as a new `protocol-mismatch` kind (wiring). `connection.ts` subscribes `SELECT * FROM module_info` alone, before the existing subscription set, and opens that set only on `'ok'` (wiring). `connection.test.ts` `ts-4.4` pins the exact subscription list, `feedbackPolicy.test.ts` the kinds, `catalog.test.ts` the keys, and `mainBootHarness.ts` mocks the wasm exports; each changes with it.
- A player-facing message, not a security gate (Named deferrals): every reducer already validates its own input.

- **lpw-4.1:** WHEN the server's `module_info.min_client_protocol` exceeds the client's `protocol_version()`, THE CLIENT SHALL subscribe nothing else, send no reducer call and show "This server runs a newer Monster Realm. Update the game to join."

- **lpw-4.2:** WHEN the server's `module_info.protocol` is below the client's `protocol_version()`, or the `module_info` subscription is refused or delivers no row, THE CLIENT SHALL subscribe nothing else, send no reducer call and show "This server runs an older Monster Realm. Its host must update it."

- **lpw-4.3:** WHEN the server's numbers admit the client, THE CLIENT SHALL open the full subscription set and join as today.

- **lpw-4.4:** WHEN the mismatch message is shown, THE CLIENT SHALL announce it through the live region once and keep it until reload.

- **lpw-4.5:** WHEN the locale is French, THE CLIENT SHALL show both mismatch messages from the French catalog.
- Tests: `protocolCheck.test.ts` (the total function), `connection.runtime.test.ts` (the gate before the subscription set), `main.protocolCheck.test.ts` (the booted client shows each message through the real UI). No new e2e: a mismatched server needs a second module build, and the booted-client test drives the real UI over the same seam; every existing e2e is the same-version case.
- DoD: lpw-4.1 to lpw-4.5 green; `just ci` and the full e2e green.

Build note (lpw-4): lpw-3's note n1 (re-evaluate when the row arrives or changes) is built in one
direction only. An admitted connection is judged again on every module_info row change and refused
when the numbers rule it out; a refused page is never admitted, because lpw-4.4 keeps the line until
reload and a client that joined under 'Update the game to join' would be told something false. What
is left: a client NEWER than the server it reaches (a new bundle loaded before the module is
published and the owner's sync_content has run, or a shell that opens the page while it is still
upgrading a world, or a module older than lpw-3) reads lower numbers or no row, is refused with 'Its
host must update it', and stays refused until reload although the server is fine a moment later.
Serving the bundle only after publish and sync avoids it for a hosted deployment; lpw-13 must load,
or reload, the page only after its publish and the owner's sync_content have finished (measured
against a 2.11.0 host: memory/projects/gates/lpw-4.live-host.log, scenario E). The alternatives
change lpw-4.4 and are the operator's: hold the verdict for a few seconds while the row may still
change, or clear the line when a later connection is admitted.

Build note (lpw-4): When an admitted connection is refused because the module_info row changed under
it, the store is wiped and the line is shown, but a frame that was open (the menu, a shop, a battle)
stays up over the emptied store until reload: main.ts closes frames after a drop only in onReconnect
(reconnectSweep, RECONNECT_RESETS), and a refused page never reconnects. Its buttons send nothing
(the link is frozen and there is no live connection). Measured by the red-team lens with the menu
open. The same sweep, run from onProtocolMismatch, would close them.

Build note (lpw-4): The game repo's .claude/skills/spacetimedb-client/SKILL.md, section 'Connect and
subscribe', still describes the base batch as the first thing a connection subscribes. Since lpw-4
each connection subscribes the bare string SELECT * FROM module_info alone first, opens the base set
only when checkProtocol admits the client, and a refusal is terminal for the page. One bullet there
should say so; ARCHITECTURE.md 'Connection and store' and the decision entry 'A client checks the
server's protocol numbers before anything else, and a refusal lasts until reload' carry the rule.

Build note (lpw-4): Measured, and it changes lpw-3's bump rule: on SDK 2.11.0 an older client cannot
read a table or view whose rows gained a column. The SDK decodes a row list back to back with the
client's own row type, so a client built before the column throws RangeError inside the SDK's row
parser, in the socket's message handler, and gets neither an applied nor an error callback (a
scratch module with one u32 appended to module_info, and separately to zone_def, read with the
committed bindings against a 2.11.0 host; memory/projects/gates/lpw-4.live-host.log). Two
consequences. (1) A column appended to any table or view a client subscribes is a change an older
client cannot talk across, so it raises MIN_CLIENT_PROTOCOL; lpw-3's contract text lists only
removed or re-typed columns and calls additive changes harmless. The game's docs/DECISIONS.md entry
'The module publishes its protocol numbers…' is corrected in the lpw-4 PR (the list gains the
appended column; 'additive change' is narrowed to a new table or a new reducer); the spec's lpw-3
contract sentence and the 'protocol bump is a rule, not a gate' risk should say the same. (2)
module_info's own three columns can never change: an older client must be able to read that row to
be told to update; a new fact goes in a new table. Recorded in the new decision entry 'A client
checks the server's protocol numbers before anything else, and a refusal lasts until reload'.

Build note (lpw-4): What the build measured about lpw-4's touches and contract. touches missed nine
files, each widened by measurement: six boot tests that mock the wasm pkg inline instead of through
mainBootHarness (main.frameErrorWiring, main.input,
ui/screens/{bag,journal,profile,social}Screen.boot: every test in them fails once shell/config.ts
reads protocol_version()), catalogParity.test.ts (the pinned roster of literal keys main.ts
resolves), resolver.test.ts (the pinned value table of plain chrome.* keys) and ARCHITECTURE.md
('Connection and store' said the base set is the first thing subscribed). docs/DECISIONS.md is
edited too. Built beyond the contract's letter, each after the plan review: an admitted connection
is re-judged on module_info row changes and refused when the numbers rule it out (lpw-4.1's WHEN can
become true on a live connection between a publish and the owner's sync); protocol-mismatch is the
one hint of rank 4, so no later hint takes its line or makes it be said twice; a refusal hides a
session-expired or auth-unreachable overlay; a module_info cache read that throws is judged as a
refused query. checkProtocol's precedence for a row whose floor is above its own protocol (both
mismatch conditions true) is 'update-server': only the host can repair that row. Accepted and left
as they are: any refused module_info query reads as an older server whatever the host's reason; a
send while refused still toasts the link-down line and startSignIn still reports transient-error; a
frame opened within the live region's 500 ms window of the refusal takes its announcement; an
unanswered module_info subscription leaves the client connecting, as an unanswered base set does.
For tests: connect() never removes its window listeners, so a test that dispatches pageshow on the
shared window wakes every earlier test's connection in the file; connection.runtime.test.ts calls
the test's own listener instead.

### lpw-5 — the content audit for playing alone

type: feature · tier: routine
touches: game-core/tests/solo_complete.rs
after: []

- Re-verified: `EvolutionPath` gates are level, essence, trust tier, quality-time tier and nutrition; no content registry names a trade or PvP condition. The audit makes that a test so a later content drop cannot lock a species or item behind another player.
- Contract: one integration test file over the public `game_core` loaders (`load_starter_kit`, `load_encounters`, `load_evolution_paths`, `load_shops`, `load_quest_defs`, `load_npc_defs`, `load_species`, `load_items`). It computes what a lone player can obtain from the content's own sources and compares it with every species and item id. Exceptions are a named list in the test, each with the content it belongs to (group content per `game-design.md` §14). If the audit starts red, the slice either fixes the content or lists each exception with its owner; it never weakens the reachability rule.

- **lpw-5.1:** WHEN the audit runs over the compiled content, THE SYSTEM SHALL find every species id obtainable by a lone player, or listed as a named exception.

- **lpw-5.2:** WHEN the audit runs over the compiled content, THE SYSTEM SHALL find every item id obtainable by a lone player, or listed as a named exception.
- DoD: lpw-5.1 and lpw-5.2 green; `just ci` green.

Build note (lpw-5): The audit reads four inputs beyond the spec's loader list, each needed to model
what the server grants: load_dialogue_trees (quests start and dialogue grants items only through a
tree), load_zone_maps + zone_0 (encounter tables and NPCs count only in zones reachable by warp from
the spawn zone), and MAX_ITEM_STACK (the server refuses a whole grant above the stack cap). The
starter species is a server-module constant, not content, so it is not a seed; a species reachable
only as the starter needs an encounter entry or an exception.

Build note (lpw-5): Known over-approximations of solo_complete (it can still read GREEN for): an
evolution essence gate whose affinity no wild species or obtainable item supplies; a zone with an
encounter table but no tall grass; contradictory conditions (HasFlag(f)+NotFlag(f), QuestActive
after done); a shop whose NPC's greeting can never open. Quest Collect/Defeat steps count as never
completable because the server emits only TriggerEvent::Talked; the audit reds (fails safe) once
content adds such a step, and must be revisited if the server starts emitting Collected/Defeated.

### lpw-6 — the Challenges tab says why it is empty

type: feature · tier: routine
touches: client/src/ui/pvpView.ts, client/src/ui/pvpView.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts, client/e2e/ui-social.spec.ts
after: [lpw-4]

- Re-verified: Players (`social.players.none`), Trades (`trade.status.none`) and Rankings (`leaderboard.empty`) already show an empty line; Challenges (`pvpView.ts`) renders a bare panel. The shared kit `client/src/ui/emptyState.ts` (`createEmptyState`) is the shape to use; the two existing lines keep their wording.

- **lpw-6.1:** WHEN the Challenges tab has no request and no sent challenge, THE CLIENT SHALL show "No challenges" through `createEmptyState`, with no focusable row in the panel.

- **lpw-6.2:** WHEN a lone player opens Social in a fresh world, THE CLIENT SHALL show an empty line on each of the four tabs (one e2e flow in `ui-social.spec.ts`).
- DoD: lpw-6.1 and lpw-6.2 green; `just ci` and the e2e green.

Build note (lpw-6): With no request, buildPvpChallengeViewModel always returns
{incoming:null,outgoing:null} (never null), so pvpView's status reads 'PvP Challenge' above the new
'No challenges' line; 'pvp.title.idle' is reachable only from tests and the 'pvp.title.challenge'
@desc ('while an incoming or outgoing challenge exists') is already false. Predates lpw-6; fix =
pick title.idle when no card renders (pins PV-01/PV-02 change) or retire pvp.title.idle. Also the
pvp.* @desc 'pvpView.ts:NNN' citations have drifted.

### lpw-40 — the Profile screen shows the player their own tag

type: feature · tier: routine
touches: client/src/ui/renameModel.ts, client/src/ui/renameModel.test.ts, client/src/ui/renameView.ts, client/src/ui/renameView.test.ts, client/index.html, client/src/main.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/catalog.test.ts, client/e2e/identity-handles.spec.ts
after: []

- Operator, 2026-11-23: pulled forward from M19 (deferred past early access with M18). Friends who trade and challenge each other see one another as a name and a tag (`noticeModel.ts` and `socialModel.ts` use `taggedName` and `formatTag`), but no surface shows a player their own tag, so a player cannot tell a friend which of several same-named players they are.
- Re-verified at harness `2192a1c`: the Profile frame's Name section (`renameView.ts`, `#rename-current`) shows the stored name alone, from `buildRenameViewModel(store.player(identity)?.name ?? '', '')` in `main.ts` `showProfile`; `StorePlayer.discriminator` is on the client (0 means no tag), and a tag is minted once per identity and never changes on a rename (the game's `docs/DECISIONS.md` "A player's tag is a minted sequence value").
- Contract: `buildRenameViewModel` takes the player's discriminator and returns `displayTag: string | null` from `formatTag` (`client/src/ui/playerTag.ts`), the one formatter, never a copy of its padding; `renameView.ts` writes it as text (never markup) in its own element after the current name, styled as the Players tab styles a tag. Client-only, no schema or reducer change.

- **lpw-40.1:** WHEN the Profile frame opens for a player whose row carries a tag, THE CLIENT SHALL show that tag, as `formatTag` gives it, beside the current name in the Name section.

- **lpw-40.2:** WHEN the player's row carries no tag (discriminator 0) or the store holds no row for the player, THE CLIENT SHALL show the current name alone, with no tag element text and no placeholder.

- **lpw-40.3:** WHEN the player renames and the new name arrives, THE CLIENT SHALL show the new name with the same tag.

- **lpw-40.4:** WHEN two identities join with the same default name and each opens Profile, THE CLIENT SHALL show each the tag the other's Players tab lists for them, both read against the minted `player.discriminator` from owner SQL (`identity-handles.spec.ts`).
- DoD: lpw-40.1 to lpw-40.4 green; `just ci` and the e2e green (the i18n completeness suite included, when the section gains a label).

Build note (lpw-40): Gate env: ~/.local/bin/spacetime is 2.12.0 while the pin is 2.16.1, and
mr-gates prepends ~/.local/bin to a CHECK's PATH; the lpw-40.3/.4 e2e CHECKs put
/tmp/mr-spacetime-2.16.1/bin (a symlink to the 2.16.1 spacetimedb-cli) first and need a 2.16.1 host
on 127.0.0.1:3000 (spacetime start --data-dir <scratch> --in-memory).

Build note (lpw-40): The Players-tab tag class mr-player-tag is written in two views
(leaderboardView.ts PLAYER_TAG_CLASS, renameView.ts literal); one exported constant in
ui/playerTag.ts would make it one (leaderboardView.ts was outside lpw-40's touches).

### lpw-7 — an attestation verifier compiled into the module (spike)

type: design · tier: hard
touches: docs/local-play.md
after: []

- The question `docs/local-play.md` §3 leaves open: what one signature check costs inside a reducer, and whether a pure-Rust ES256 or Ed25519 verifier builds for the module's `wasm32-unknown-unknown` target with no clock or randomness. The spike's code lives in a scratch directory and is not merged; a `judge` scores the two candidates.

- **lpw-7.1:** WHEN the spike is recorded, THE SYSTEM SHALL state in `docs/local-play.md` §3, for an ES256 and an Ed25519 verifier, whether it builds for the module target, the module's size change, and the median of 101 verifies inside one reducer on a 2.11.0 standalone host.

- **lpw-7.2:** WHEN neither candidate builds, or the median verify costs more than 5 ms (the budget this spec sets: a bind runs once per world, so the cost matters as a lever for flooding the reducer, not for play), THE SYSTEM SHALL record that the fallback (audience-scoped tokens) is the route.
- DoD: the record and a `docs/DECISIONS.md` entry naming the chosen verifier or the fallback.

Build note (lpw-7): lpw-15's bind needs rules its criteria do not name, drawn from the lpw-7
measurement (game docs/local-play.md §3, 'What the bind must add to the check'): refuse an
attestation longer than a fixed cap of a few KiB before decoding anything (one check's cost grows
with the token's length, passing 5 ms near 430 KiB with ES256 and 688 KiB with Ed25519, and a token
that fails costs what a valid one costs); require exactly three segments; decode base64url strictly;
call ed25519-dalek's verify_strict, never verify; take the algorithm and the key from the module's
own kid-keyed list, never from the token's header; key replay on the spent nonce, never on the
token's text. Also for lpw-8 (c): ctx.rng() is seeded from the reducer call's timestamp, so a nonce
drawn from it can be predicted by a caller who knows that timestamp; the relay design should not
rest on the nonce being secret.

Build note (lpw-7): The attestation key is Ed25519 (game docs/DECISIONS.md, 'The attestation is
signed with Ed25519 and checked by ed25519-dalek compiled into the module'), which M-account-service
does not yet say: acs-1's keys.ts loads ES256 keys only and acs-3 names no algorithm for the
attestation key. acs-3 should sign the attestation with an Ed25519 key, choose the JWS alg name
(EdDSA of RFC 8037, or Ed25519 of RFC 9864; the module never reads it), and publish each accepted
key with its kid and algorithm. acs-11's production host needs a key service that holds an Ed25519
key (AWS KMS and Google Cloud KMS document it; Azure Key Vault unconfirmed); if the chosen host
cannot, ES256 replaces Ed25519 as that decision entry says, and lpw-15 embeds p256 instead.

Build note (lpw-7): M-local-play.spec.md 'Sign-in design' is behind the record: it lists the
in-module verifier spike (lpw-7) as the first of four conditions docs/local-play.md §3 leaves open,
and words the fallback as pending ('Fallback if the verifier spike fails'). The record now leaves
three conditions open; the verifier is measured (Ed25519, 108.4 µs a check against the 5 ms budget;
ES256 593.3 µs) and the audience-scoped fallback is not the route. lpw-7's record also holds
measurements its criteria did not ask for: the cost against token length, one check per reducer
call, and the largest reducer argument the HTTP call route takes.

### lpw-8 — the access and attestation design

type: design · tier: hard
touches: docs/local-play.md
after: [lpw-7]

- Residuals: R-lpg-0-ATTESTRELAY (designed here, tested in lpw-15), R-lpg-0-HTTPAUDIENCE (measured here).
- Decides, with a `judge` over at least two alternatives each: (a) how a connection the host's rule has not admitted is kept from every world row and reducer (at 2.11.0 a connection `on_connect` accepts can subscribe public tables at once); (b) how the official server refuses attestation binding when the same module runs everywhere; (c) what the attestation names so a hostile host cannot relay one world's attestation to another (`docs/local-play.md` §3: the verifying key of the client's own world token, checked by the client, is the starting direction; a second candidate, from the operator's ruling on monster-realm#821, is the server certificate fingerprint the client pinned (lpw-18), named in the attestation request and compared by the world against its own, as Minecraft's online mode binds its session check to the server's key; it reaches every pinned server but not a domain server the client did not pin, which the design must cover). (d), plaintext `ws:` to a friends server, is decided (operator, 2026-11-16: plaintext only on loopback; lpw-18 enforces). (e) How a build says it enforces ownership (operator, 2026-11-16: every player must own the game on Steam, for now): the official module and every module the shell or the standalone server ships enforce it, test and dev builds do not, and the switch is shared by acs-6 (`entitled(ctx)` on the official server and the build's trusted issuer list) and lpw-15 (a binding that carried the entitlement); also how an unadmitted, unbound connection reaches the admission and binding calls before `join_game`.

- **lpw-8.1:** WHEN the design is recorded, THE SYSTEM SHALL name in `docs/local-play.md` §3 the chosen answer to each of (a) to (c) and (e), the rejected alternatives, and the test lpw-9 or lpw-15 runs to prove each.

- **lpw-8.2:** WHEN answer (b) is recorded, THE SYSTEM SHALL derive the official server's refusal from something a private host cannot set or unset (a build of the module or a key the official deployment alone holds), never from a row or flag the host controls.

- **lpw-8.3:** WHEN the design is recorded, THE SYSTEM SHALL record the result of one wrong-audience account token sent to `/v1/database/<db>/call/<reducer>` and `/v1/database/<db>/sql` on a 2.11.0 host, using the issuer rig `evals/account-e2e.eval.mjs` builds.

- **lpw-8.4:** WHEN answer (e) is recorded, THE SYSTEM SHALL name the build input that switches ownership on, show that the recipe producing shipped modules cannot omit it, and name the test acs-6 and lpw-15 run to prove both sides of the switch.
- DoD: the record and a `docs/DECISIONS.md` entry per decided fork.

Build note (lpw-8): Fork (c) of the access design (game docs/local-play.md section 3) is proved by
lpw-15.4 in two halves: the module refuses an attestation whose aud is another world's name, and the
client's name is a function of the authenticated target alone. The end-to-end proof the design's
judge asked for needs two standalone hosts behind their gates with per-world certificates: (i) plain
relay (H joins V, takes V's nonce, serves it to the player's shell pinned to H, presents the
attestation on V), (ii) an application-layer proxy, (iii) invites mixing one world's fingerprint
with the other's address; expected: (i) and (ii) refused with no binding or nonce write, (iii) opens
no WebSocket; positive controls and a bite-proof (the aud check replaced with true turns (i) and
(ii) red). It cannot run before lpw-18 and lpw-14 exist, and no criterion of theirs asks for it.
R-lpg-0-ATTESTRELAY stays open until it has run.

Build note (lpw-8): lpw-12 makes the gate the only listener a page reaches, but the host itself
still listens on a loopback port, and a WebSocket is not subject to CORS: any web page that finds
that port connects to it directly, past the gate's Origin rule and route allow-list (the 2.11.0 host
has no Origin handling). On a world whose rule is Open it is accepted and can subscribe. The access
design gives a way to close it inside the module: every world the shell starts carries a rule that
is not Open, with the shell's own player admitted, so an identity the shell did not admit is refused
at connect whatever port it came in on. That needs a rule value that admits by the owner alone
(lpw-9 specifies Open and Password) or the Password rule with a secret only the shell holds. The
same pass noted that lpw-9.1 (no access row means Open) fails open when a database is recreated
without its rows: the gate should listen beyond loopback only after reading back the rule the host
chose.

Build note (lpw-8): Under the access design an unadmitted identity is refused by the connect
reducer, and that this holds off every row on every route (WebSocket, call, sql, MCP) is a property
of the 2.11.0 host measured for lpw-8 (game docs/local-play.md section 3 and 7), not something any
test of lpw-9 can show natively. The live rig that could show it is the account e2e's wrong-audience
control, which covers the WebSocket only and the audience check only. Extending that control to one
call and one sql request (expect 403), and adding the admission case once lpw-9 has merged, would
hold the property on every CI run and at every host upgrade; the slice that next edits that rig is
acs-6. The per-route table must be measured again whenever the pinned SpacetimeDB version moves.

Build note (lpw-8): Fork (c) binds a private world from the desktop shell only. A page a world's
gate serves may be a hostile host's code, must never hold a login token, and cannot name a key; so
on an enforcing build a browser joiner of a friend's server cannot bind and cannot join (lpw-18.7
says the joiner plays; the transport decision calls the shell the recommended way). The flow that
would serve a browser at a domain server: the page sends the browser to the account service's own
origin, the player signs in there, and the service returns only an attestation whose aud it derives
from the address it returns to (dns:host:port/db). Required checks if built: WHATWG parse and
redirect to the parsed form; https only; no user-info; one fixed return path; refuse IP literals in
every spelling, single-label names and names with no registrable domain under the public-suffix
list; the database inside the signed name; a state value the page generated and a scrubbed fragment;
frame-ancestors none; no cookie as a way into the attest route; consent every time with the server's
name shown; the return address kept out of the proxy's access log. A browser at a bare-address
server stays shell-only (no trustworthy name).

Build note (lpw-8): The access design (game docs/local-play.md section 3, 'What this changes in the
slices as specified') differs from the M-local-play slices as written, and their sections need these
amendments. lpw-9: the admission reducer is admit(who, password), owner-only and relayed by the
gate; an unadmitted identity is refused at connect, the admission call included, where lpw-9.2 reads
'refuse every reducer but the admission call'; lpw-9.3's count is against who and bounds nothing
alone (identities are free), the gate limits by source address; the reducer that sets the rule
admits every identity in player_session when the rule leaves Open; the reducer check gets its own
census over the client-callable roster (14 of the 41 reducers call neither deletion gate); the
census refuses an HTTP handler and a client_visibility_filter; the connect refusal is the first
statement of on_connect and its log line is rate-limited. lpw-11: the preload exposes one more
function, attest(nonce), returning an attestation (lpw-11.1 and lpw-11.3 allow only the shell
document and no channel); no typed or imported entry carries a reconnect token (a property for
worldEntry.test.ts). lpw-12 and lpw-14: the gate gains a door endpoint it never forwards, a
per-address limit on door attempts, the identity behind each socket with the closing of a removed
identity's sockets, and reading the rule back before listening beyond loopback; it relays as an
owner identity that never joins. lpw-13: the shell admits its own player before the rule leaves
Open, writes the world's names (spki:<fingerprint>/<db>) at each start, and embeds the artefact just
release-module wrote by its hash. lpw-15: it needs the shell document's fingerprint field (lpw-18's
contract; shellDocument.ts and connectionConfig.ts are outside its touches) to name a local world
before the shell exists; the bind and the nonce reducer each gain an owner-only form taking the
joiner's identity for Allowlist, which the official build refuses with the same fixed error; a page
a world's gate serves does not sign in (the contract has every browser sign in through acs-2), only
a page from an origin registered as a sign-in redirect does; lpw-15.3 runs under the official build,
which needs a line in justfile (acs-6 holds it); one name function lives in the client and the shell
imports it. lpw-17: the standalone command writes the names (spki: for the world's own key,
dns:<host>:<port>/<db> only while it holds an unexpired certificate for the name) and
docs/hosting.md tells a host behind its own proxy to state its public name and port. lpw-18:
lpw-18.7's browser joiner plays only on a build that does not enforce ownership; a certificate from
a CA or supplied by the host is named only as dns:, so spki: is always the world's own key. The
'Sign-in design' section still lists the official server's refusal and the relay as open conditions;
both are designed (forks (b) and (c)) and not built.

Build note (lpw-8): The access design (game docs/local-play.md section 3, forks (b) and (e)) differs
from the M-account-service slices as written, and their sections need these amendments. acs-6: a
release build is one of two, official (the production login issuer, no attestation key) and world
(the production attestation keys, no login issuer), where the contract has release builds trust the
production issuer; the build input is the module's cargo features with enforcement as the default
(official, world, dev_issuers, open_join implying dev_issuers, dev_reducers implying open_join;
constants computed with cfg!() and a release feature winning; a release feature with dev_reducers is
a compile error except under clippy); the default build enforces and trusts nothing, so every site
that builds or publishes for anonymous play names open_join, including the first line of just test,
ci-fast and the mutation recipes, scripts/smoke-republish.sh, client/e2e/global-setup.ts and the
load smoke in .github/workflows/nightly.yml (the last three are outside its touches; a --module-path
publish passes the feature through --build-options); ranked_enforcement_active in
server-module/src/pvp.rs reads the same issuer list and switches on when the test build lists the
dev issuers, so pvp.rs and pvp_tests.rs change with it (outside its touches); the recipe just
release-module <official|world> builds into its own target directory, reads the profile from a
section in the artefact (mr_build_profile), refuses a dev reducer and records the SHA-256;
entitled(ctx) is one function over the profile, the claims and the binding with the profile an
argument, and never reads a binding on the official build; DECISIONS.md 'Dev-only reducers never
ship' says the playtest recipes publish the default build and changes with it; accounts_tests.rs
indexes ALLOWED_ISSUERS[0], which is empty on the default build. acs-3: the world argument is an
opaque string of bounded length in the POST body (spki:<fingerprint>/<db> or
dns:<host>:<port>/<db>), logged by neither the route nor the proxy in front of it; only the world
and dev builds embed attestation keys, where the contract has every release build embed the
production keys; a development profile's attestation key must be one the dev build can embed.
acs-11: acs-11.3's release module is the official build, and the official deploy publishes only an
artefact whose recorded profile is official and writes no world name. acs-12: toward a local or
private target the preload hands the page an attestation, never the ID token; the main process
computes the name from the pin it enforced and calls the attestation route. acs-7.1 has the client
show sign-in before join_game on an enforcing server, and nothing in the module tells a client
whether a build enforces before it calls join_game; a public value written from the build's
constants would also let a published module's profile be read.

Build note (lpw-8): account-service/package.json and client/package.json declare engines node
>=24.22.3 <25, and the repository pins 24.22.3. Under Node 24.22.3 the account-service test 'd taken
from a different key is refused' fails 8 of 8: that Node's key import accepts a P-256 JWK whose
private scalar does not match its public point, so loadSigningKeys accepts a key file it must
refuse. On 24.22.3 the test passes. Either the engines floor rises to a version whose import checks
the pair, or keys.ts checks the pair itself (derive the public point from d and compare) so the
refusal does not depend on the runtime.

Build note (lpw-8): lpw-15's section says 'Residuals: R-lpg-0-ATTESTRELAY (closes it with the
hostile-host rig)' and the Sign-in design says lpw-15 tests the relay with a hostile-host rig before
a private server sees a real attestation. Under the access design lpw-15 proves the relay closed in
two halves (lpw-15.4: the module's name check and the client's name function); the rig over two
gated hosts is R-lpw-8-RELAYRIG, and R-lpg-0-ATTESTRELAY stays open until it has run. The record
states that no world build is given the production attestation keys before then. lpw-15 also has to
build what a bind needs on the world's side and no slice lists: the private table of the world's
names, the owner-only reducer that writes it, and a development recipe that writes one fingerprint
into both the shell document and that table; and the shell document's fingerprint field moves from
lpw-18 to lpw-15.

### lpw-9 — a private server applies the host's open or password rule

type: feature · tier: hard
touches: server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/schema.rs, server-module/src/lib.rs, server-module/src/accounts.rs, server-module/Cargo.toml, Cargo.lock, server-module/src/accounts_tests.rs, server-module/src/native_host_tests.rs, server-module/src/privacy_enforcement_tests.rs, evals/baselines/table-schemas.json, evals/baselines/client-callable-reducers.json, evals/baselines/spacetime-types.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/set_world_access_reducer.ts, client/src/module_bindings/admit_reducer.ts, client/src/ui/hostNoticeModel.ts, client/src/ui/hostNoticeModel.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts, client/src/main.ts, client/src/main.hostNotice.test.ts
after: [lpw-8, lpw-3, lpw-6]

- Decisions: `decision-defaulted:private-server-host-notice=yes-once-per-server`, `decision-defaulted:world-access-default=open-until-opened-to-friends`.
- Schema change (always-serial, after lpw-3): a private `world_access` table (rule `Open | Password`, a salted password hash; `NotOwned`, no player data) and a private `world_admission` table (an admitted identity and when; `Erase` at the deletion cascade, not exported), an owner-only `set_world_access` reducer and one admission reducer (named by lpw-8's mechanism). A hashing crate enters `server-module/Cargo.toml`. The guard sites lpw-8's mechanism reaches are widened by the build.

- **lpw-9.1:** WHEN a world has no `world_access` row, THE SYSTEM SHALL treat its rule as `Open`.

- **lpw-9.2:** WHEN a connection not yet admitted joins a world whose rule is `Password`, THE SYSTEM SHALL deliver it no row of any table the module declares (the test lists the tables from the schema, not by hand) and refuse every reducer but the admission call.

- **lpw-9.3:** WHEN the admission call presents a wrong password, THE SYSTEM SHALL refuse it with no write to world state, and after five wrong attempts from one identity within ten minutes SHALL refuse that identity's attempts until the ten minutes pass.

- **lpw-9.4:** WHEN anyone but `config.owner_identity` calls `set_world_access`, THE SYSTEM SHALL refuse it.

- **lpw-9.5:** WHEN the owner admits an identity through `set_world_access`, THE SYSTEM SHALL admit that identity without a password (the shell admits its own player this way).

- **lpw-9.6:** WHEN a player first joins a `private` target, THE CLIENT SHALL show once, for that server, that its host can read and change their data in that world.
- DoD: lpw-9.1 to lpw-9.6 green; `just ci` green, `bindings-drift` clean.

Build note (lpw-9): lpw-9.3 as built: the door admit(who, password) answers Ok on a wrong password
and records the attempt, because a reducer that returns Err is rolled back by the host and would
lose the count; every other refusal of admit is an Err with no write. The caller reads the
world_admission row to learn the outcome. The wrong attempts live in a third private table,
world_admission_attempt (identity, up to five times, the latest of them indexed), beside the two
tables the slice names. The lockout is a sliding window: five wrong passwords less than ten minutes
old refuse that identity, the right password included.

Build note (lpw-9): lpw-9.2 as built: the 'no row of any table' half is held by the connect
reducer's refusal (on_connect tests in access_tests.rs) and was measured on a 2.11.0 host with the
built module: an identity never admitted is refused a sql read of all 68 tables the schema lists,
seven reducers, and its subscription socket (log: memory/projects/gates/lpw-9.live-probe.log). The
design's reducer census is an executing test (privacy_enforcement_tests.rs mod admission_roster: the
roster is the generated bindings' file names; each shipped reducer is called as an unadmitted
caller), not a parse of source; an HTTP handler or row filter cannot be declared while the
spacetimedb crate's unstable feature is off. Dev-only reducers make no admission check. There is no
removal reducer: lpw-9 has no criterion for one; the owner deletes the row over SQL.

Build note (lpw-9): Measured on 2.11.0: the host's commit log keeps the arguments of every committed
reducer call in the clear, so the password given to set_world_access and every password given to
admit (wrong guesses included) is on the host's disk whatever the table stores. The salted hash
protects the row, not a copied world directory. The callers (the shell that sets the password, the
gate that relays the door) must stretch the typed password before the call; neither is built.

Build note (lpw-9): A connection the rule refuses reaches the client as a socket that closes with no
message, before module_info can be read, so the client shows its generic connect failure. The join
flow that asks for a password (the door first, then the connection) is the gate's and the shell's.

### lpw-10 — the Steam overlay draws over the desktop shell's window: Electron, and Tauri beside it

type: design · tier: hard
touches: docs/local-play.md
after: [lpw-8, st-21, st-45]

- Operator, 2026-11-23. The operator has a Steamworks partner account. Until Valve has verified the operator's identity (about four weeks) and the game's own app exists, every Steam feature in development uses App ID 480 (Spacewar, Valve's app for development): the overlay, Steam Input, lobbies and P2P, achievements and the auth ticket. The operator's machine is the one the loop runs on: its Windows host has the Steam client, Node and a Rust toolchain at the versions the game pins, and WebView2, all reachable from WSL through interop (`powershell.exe`). The operator allows the run to drive it: build both probes in a scratch directory on the Windows filesystem (under `C:\dev\`, never a `\\wsl$` path), launch them, send Shift+Tab and take screenshots, which the run reads. The allowance does not cover a write into Steam's own directories or a change to its library or settings; a step that needs one goes into the script the operator runs. Each probe directory holds a `steam_appid.txt` of `480`. If the Steamworks SDK is needed, the operator places it outside the repository and names the path in `STEAMWORKS_SDK`. The repository is public and the SDK's licence forbids redistributing it, so no part of it is committed, copied into a branch or put in a PR.
- The client bundle is the one built from `master` once the client platform refactor has merged (operator, 2026-11-23): `after:` holds `st-21`, its design, and `st-45`, the plan's last extraction (sectioned by the supervisor, 2026-12-21). The bundle loads unchanged from a custom protocol in both shells.
- Probe: Electron 45 with `steamworks.js`, the main process calling `electronEnableSteamOverlay()`, app id 480; Shift+Tab opens the overlay over the game window. `lpw-8` in `after:` serializes the edits to `docs/local-play.md`, nothing more. The operator leans to Tauri (a smaller download, and a Rust shell), and neither shell's overlay has been measured, so the same session on the same machine also runs a Tauri window (WebView2 on Windows) with the same bundle and app id, its Steamworks binding initialised in the Rust process.
- Debugging allowance (operator, 2026-11-23). A shell is not ruled out the first time its overlay fails to draw. When it fails, the run works through that shell's alternatives: the GPU flags (`--in-process-gpu`, `--disable-direct-composition`, `--disable-gpu-sandbox`, hardware acceleration off and on; for Tauri, the same through WebView2's `additionalBrowserArgs`), an opaque and a transparent window, initialising Steam before the window is created, the repaint-every-frame and other overlay requirements the binding documents, and anything else its own research finds. It spends about two to three hours of wall-clock time per shell on this. A shell whose overlay draws at the first try needs none of it. A shell is ruled out only when its alternatives are used up, and every attempt is recorded with its result.
- The loop may not be able to drive the host: interop may be refused, Steam may not be signed in, or the overlay may ignore synthesized input or be missing from a screenshot. In any of those cases the run stops before ruling anything out. It leaves the probes and a script that runs them on the Windows host, and parks with `blocked: operator-steam-machine`. That block lifts when the operator runs the script and records what was seen in `docs/local-play.md` §2.
- If the overlay draws over both shells, the choice is a `type: design` slice that compares them like for like: the same client bundle, machine and app id, with the same checks under each shell. It measures performance (start to first frame; the client's frame time in one named zone for sixty seconds as a median and a 95th percentile; memory), download and installed size, portability, functionality (the client's flows, and the overlay, Steam Input and the auth ticket under 480) and visuals (the same frames captured under each shell). For portability it covers Windows and the Steam Deck: Tauri renders in WebKit on the Deck, where the suite does not run, so a second operator probe on a Steam Deck comes before that slice. Choosing Tauri rewrites more than the decision entry: lpw-11's page contract (a preload and `contextBridge`, the Electron window flags, "no IPC channel to the page"), lpw-12's child process, acs-12's hand-off and the desktop e2e's driver. If the overlay draws over neither, lpw-11 onward waits on a `type: design` slice that re-scores the shells with `docs/local-play.md` §2's evidence (Electron 44, the launcher 44, Tauri 43 without an overlay).

- Answered 2026-12-21 (operator, monster-realm#1063): "Build both, the Tauri and the Electron desktop apps. You may refactor the code first to make building the two different applications as easy as possible as long as the browser client still works. Once both apps are built, perform the like-for-like comparison. In addition to other metrics, I am interested in each app's CPU utilization, memory utilization, framerate, and file size. The goal is to provide the best experience for the player that has to download, install, and play the game on their personal machines which may be less powerful than mine. One note: If possible I would prefer a Vulcan surface over a Direct3D surface. However Direct3D may be used if Vulcan is not feasible. I do want the game to be playable on Linux machines as well as Mac/Windows." The comparison slice planned above is `lpw-46`, after `lpw-44` (the two-shell layout and any refactor first), `lpw-11` (the Electron app) and `lpw-45` (the Tauri app). The Steam Deck probe is no longer a precondition: the comparison covers Windows, Linux and macOS as `lpw-46` states (`decision-defaulted:shell-comparison-steam-deck-probe=not-a-precondition`, reversible). `docs/DECISIONS.md` "The desktop shell is Electron" stands until `lpw-46` records its result.

- **lpw-10.1:** WHEN the probe runs under the Steam client on Windows, THE SYSTEM SHALL record in `docs/local-play.md` §2 whether the overlay draws over the game window, for the Electron window and for the Tauri window, with the versions of each shell and of its Steamworks binding, the app id, and each debugging attempt made with its result.
- DoD: the record; a `docs/DECISIONS.md` amendment to "The desktop shell is Electron" either way.

Build note (lpw-10): lpw-10 outcome (2026-12-21, docs/local-play.md section 2): on Windows the Steam
overlay works over Electron 45.8.2 with steamworks.js 0.4.0's electronEnableSteamOverlay() (both of
its switches, --in-process-gpu and --disable-direct-composition, are needed: with the first alone
the window is empty), and over Tauri 2.13.1/WebView2 only with a transparent Direct3D popup the
Tauri process owns plus a Shift+Tab relayed by the page. The spec's 'draws over both shells' branch
applies if Tauri's route counts as drawing: the operator is asked in monster-realm#1063 whether
lpw-11 waits for the comparison slice (default: lpw-11 proceeds on Electron). lpw-11's contract does
not yet say that the main process must call electronEnableSteamOverlay() before the app is ready;
M21b-3 owns Steamworks wiring, so the call belongs there, but the two switches change how lpw-11's
window renders (GPU work in the main process) and its e2e should run with them.

Build note (lpw-10): The spec plans a like-for-like Electron/Tauri comparison (type: design) when
the overlay draws over both shells, with an operator Steam Deck probe first; no slice id exists for
it. lpw-10 leaves what it needs on the Windows host (C:\dev\mr-overlay-probe: both probes,
tools\run-all.ps1) and in docs/local-play.md section 2: the Tauri route's open gaps (the surface
does not follow the window; second swap chain cost, notifications and non-100% scaling unmeasured)
and what neither shell had measured (a start from the Steam library, a packaged build, Steam Input,
a physical keyboard).

Build note (lpw-10): Measured in lpw-10: a key held when Shift+Tab opens the Steam overlay stays
held for the page in both shells (no keyup for it). In Electron the page gets no blur,
visibilitychange or pagehide, and steamworks.js 0.4.0 has no GameOverlayActivated callback, so the
client cannot tell the overlay opened; closed by a click, the page is also left with Shift held. In
Tauri with the overlay surface the page gets blur and the Rust process gets GameOverlayActivated.
The Steamworks slice (M21b-3) needs an overlay-opened signal for Electron so the client can drop
held input; docs/refactors/client-platform.md's 'the overlay opened' row names the port.

### lpw-11 — the desktop shell joins a world by address

type: feature · tier: hard
touches: desktop/package.json, desktop/package-lock.json, desktop/tsconfig.json, desktop/vitest.config.ts, desktop/playwright.config.ts, desktop/src/main.ts, desktop/src/preload.ts, desktop/src/worldEntry.ts, desktop/src/worldEntry.test.ts, desktop/src/window.ts, desktop/src/window.test.ts, desktop/src/appProtocol.ts, desktop/src/appProtocol.test.ts, desktop/src/launcher/addressForm.ts, desktop/src/launcher/addressForm.test.ts, desktop/e2e/shell.spec.ts, justfile, .github/workflows/ci.yml, biome.json, .gitignore
after: [lpw-10, lpw-2, lpw-3, lpw-44, st-46]

- The Electron app of the two the operator asked for (monster-realm#1063); `lpw-45` builds the Tauri app on the same layout. `lpw-44`'s plan restates this slice's `touches:` and contract for its layout by a spec note, folded before launch; the criteria stand for either layout. Its window runs with the two switches lpw-10 found the overlay needs (`--in-process-gpu`, `--disable-direct-composition`), its e2e included.
- Not licence-dependent: the shell hosts the unchanged web client and joins a server someone else runs.
- Contract: a new `desktop/` package (Electron main + preload). `worldEntry.ts` turns a stored or typed entry into the shell document, validating it with the client's own `resolveConnectionConfig` (imported from `client/src/net/connectionConfig.ts`, never copied). `appProtocol.ts` registers the app's scheme as standard and secure (so `localStorage` persists) and serves `client/dist`. The preload exposes the document with `contextBridge.exposeInMainWorld('__MR_SHELL_CONFIG__', doc)` and, beside it, only the shell bridge st-21 designed (operator, 2026-11-27, monster-realm#892): named functions the shell validates, `openExternal(url)` for an address on the shell's allow-list and `saveFile(file)` written only where the player picks in a dialog (with acs-12, the ID token too); functions and plain data only, no Steamworks or Node object, set as an own non-writable property. `justfile` gains `desktop-test` and `desktop-e2e`; `ci.yml` runs them.

- **lpw-11.1:** WHEN the shell opens a world entry, THE SYSTEM SHALL expose it as `__MR_SHELL_CONFIG__`, an own non-writable property of the page's global, before the client's module script runs, in a window created with `contextIsolation: true`, `sandbox: true`, `nodeIntegration: false`, `webSecurity: true` and `webviewTag: false`.

- **lpw-11.2:** WHEN the page asks to navigate or redirect to an origin other than the app's own scheme, calls `window.open`, attaches a webview or requests a permission (camera, microphone, notifications or any other), THE SYSTEM SHALL refuse it.

- **lpw-11.3:** WHEN the shell serves a page, THE SYSTEM SHALL send a content security policy whose `connect-src` names only the world's server, and SHALL expose no channel to the page but the shell bridge's named functions, each refusing an argument it does not validate (an address off the allow-list, a save the player did not place).

- **lpw-11.4:** WHEN the app scheme receives a path outside `client/dist` (a `..` segment, an encoded one, or an absolute path) or `/shell-config.js`, THE SYSTEM SHALL answer 404.

- **lpw-11.5:** WHEN the player types or pastes an address, THE SYSTEM SHALL build a document of kind `private` from its `uri` and `db` alone, refusing any input that carries a `kind` or `telemetry` field, and SHALL show the resolver's reason for an address it refuses.

- **lpw-11.6:** WHEN the address form is open, THE SYSTEM SHALL move between its fields and buttons with the arrow keys, submit with Enter and close with Escape.

- **lpw-11.7:** WHEN the shell is quit and started again and the player opens the same entry, THE SYSTEM SHALL resume the same player (e2e: two launches over one user-data directory against one loopback host).
- Tests: `worldEntry.test.ts` includes a property test that no typed or pasted input yields kind `official`, `test` or `local`, or a `telemetry` field.
- DoD: lpw-11.1 to lpw-11.7 green; `just ci`, `just desktop-test` and `just desktop-e2e` green.

Build note (lpw-11): lpw-11 (built): the game page's connect-src holds 'self', the world's WebSocket
origin and the same host over http(s). Measured: with a kept reconnect token the pinned SDK requests
/v1/identity/websocket-token over HTTP before the socket, and Chromium does not let a ws: source
stand for http:, so under the WebSocket origin alone a relaunch never reconnected (criterion
lpw-11.3's 'names only the world's server' is read as that one host under both schemes;
docs/DECISIONS.md records it).

Build note (lpw-11): lpw-11 (built): contract details the criteria leave open. The
Permissions-Policy header is a deny-list of 24 features that leaves gamepad out. saveFile takes only
a .json name of at most 100 bytes with no Windows device stem, up to 32 MiB. world_origin takes
ws/wss with a host of plain labels, a canonical dotted-quad when the last label is numeric, and a
port 1-65535 with no leading zero; an IPv6 literal is refused with its own reason. The launcher
page's policy is connect-src 'none', so criterion lpw-11.4 is asserted from the game page in the e2e
and for the launcher scheme by unit tests of answerRequest. A typed or pasted address holds exactly
uri and db: an invite format with more fields (lpw-14) has to extend worldEntry and its refusal
list.

Build note (lpw-11): lpw-11 (built): Electron 45 loads Node's fetch classes at their first use, and
when that first use was a scheme request arriving during start-up the load failed about 1 start in
40 under the e2e (TypeError reading markResourceTiming in undici; the page then failed with
ERR_UNEXPECTED and stayed blank). The main process constructs a Response before it registers a
scheme; 208 starts after that showed none.

Build note (lpw-11): lpw-11 parks on one file outside its touches: evals/account-e2e.eval.mjs copies
the Cargo workspace by a fixed list (WORKSPACE_MEMBERS, line 92), so with desktop/shell-core and
desktop/shell-core-wasm as root-workspace members 'just ci' fails at the eval recipe ('failed to
load manifest for workspace member desktop/shell-core'). mr-touches refused the file (gate file,
never self-granted). Probe: with the two paths added to that list the eval passes (G22 live flow
green, all 15 milestones); a members pattern in Cargo.toml does not serve, cargo refuses it when
desktop/ is absent.

Build note (lpw-11): lpw-11 (not closed): WebRTC is outside connect-src. A page that runs script can
open an RTCPeerConnection to a TURN server over TCP; the window sets the disable_non_proxied_udp
handling policy, which stops direct UDP only, and the CSP 'webrtc block' directive was measured to
have no effect in Electron 45.

Build note (lpw-11): lpw-11 (not measured): the two Vulkan starts under the Steam overlay were not
run (they need the Windows host), so the app passes no backend switch and draws through Direct3D 11
there; Steam was exercised only as absent, and nothing is packaged.

Build note (lpw-11): lpw-11 (review): 'just ci' does not run desktop-test, though the desktop tests
import client modules (connectionConfig, shellHost, claimModel); only the remote desktop job runs
them, so a client change can break them while the local gate stays green.

### lpw-44 — two desktop apps from one client: the layout, the shared shell core and the render surface (design)

type: design · tier: hard
touches: docs/refactors/desktop-shells.md, docs/local-play.md
after: [lpw-10]

- Operator, 2026-12-21, monster-realm#1063: build both the Tauri and the Electron app; the code may be refactored first so that building two apps is as easy as possible, as long as the browser client still works. Inputs: `docs/local-play.md` §2 (lpw-10's probes and both overlay routes, left on the Windows host at `C:\dev\mr-overlay-probe`), st-21's shell bridge (`docs/refactors/client-platform.md`), lpw-11's contract.
- The plan, in `docs/refactors/desktop-shells.md`, decides: the repository layout of the two apps and what they share (the world entry and its validation through the client's `resolveConnectionConfig`, the address form, the app scheme's path rules and content security policy, the bridge's named functions), so that each shell keeps only its window, its bridge adapter, its process wiring and its Steamworks binding; the desktop e2e's driver for each shell; and, per shell and per OS (Windows, Linux, macOS), the graphics backend the page draws through and the surface the Steam overlay draws on, taking a Vulkan surface where the shell can use one and Direct3D (or the OS's own) only where it cannot, each choice with its reason.
- Any change the plan needs in `client/` is listed as extraction rows (structure.spec's form), so the supervisor sections them as `st-` slices before lpw-11 (CASES §Structural sectioning adds the last one to lpw-11's and lpw-45's `after:`); the browser client's `just ci` and e2e stay green through each.

- **lpw-44.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/desktop-shells.md` the layout, the shared core and each shell's own part, the e2e driver per shell, the backend and overlay surface per shell and OS with the Vulkan preference applied, and the client extractions it needs (or none).
- **lpw-44.2:** WHEN the design is recorded, THE SYSTEM SHALL restate, by a note in this spec, `touches:` and the contract of lpw-11 and lpw-45 for that layout, and name the changes it makes to acs-12's hand-off and to `docs/local-play.md` §2.
- DoD: the plan; the spec note; `just ci` green.

Build note (lpw-44): the two-shell layout (`docs/refactors/desktop-shells.md`) restates lpw-11 and
lpw-45 as follows. Their criteria stand, with the wording points marked below.

Build note (lpw-44): **One client change, to section before lpw-11** (the plan's §8, in
structure.spec's row form): the bug bundle saves through the hand-off port. `downloadBugBundle`
(`client/src/shell/bugReport.ts`) calls `saveFile` (`client/src/platform/handoff.ts`) and loses its
own Blob, object URL and anchor; serializing keeps a `try` of its own that runs the same console
fallback, because `saveFile` takes text. Kind interface, tier hard; touches
`client/src/shell/bugReport.ts`, `client/src/shell/bugReport.test.ts`,
`docs/refactors/client-platform.md` (rows D8 and F3, and §1.5's sentence about the bug bundle);
covering tests `client/src/shell/bugReport.test.ts`, `client/src/platform/handoff.test.ts`. Why it
is needed: both shells refuse every download and take saves through the bridge's `saveFile` alone,
and a refused download does not throw, so without the row the F9 bug bundle saves nothing under
either shell and says nothing. It is not behaviour-preserving in one respect: it is finding F3's
recorded fix (the anchor and URL released when a step throws), which is residual
`R-st-21-NOTED582FF`. A structure row fixes no defect, so it sections as that residual's slice, or
as an `st-` slice with the exception stated; the supervisor's call. The residual closes with it.

Build note (lpw-44): **lpw-11 (the Electron app), restated for the layout.** touches: Cargo.toml,
Cargo.lock, desktop/shell-core/**, desktop/shell-core-wasm/**, desktop/launcher/**,
desktop/electron/**, desktop/e2e/shell.spec.ts, desktop/e2e/driver.ts,
desktop/e2e/electronDriver.ts, desktop/e2e/global-setup.ts, desktop/package.json,
desktop/package-lock.json, desktop/tsconfig.json, desktop/vite.config.ts, desktop/vitest.config.ts,
desktop/playwright.config.ts, client/src/platform/shellHost.ts,
client/src/platform/shellHost.test.ts, client/src/platform/handoff.ts,
client/src/platform/handoff.test.ts, justfile, .github/workflows/ci.yml, biome.json, .gitignore,
ARCHITECTURE.md, docs/DECISIONS.md, docs/refactors/client-platform.md, docs/local-play.md,
evals/account-e2e.eval.mjs (granted by monster-realm#1074, two lines only: `desktop/shell-core` and
`desktop/shell-core-wasm` join the eval's `WORKSPACE_MEMBERS` copy list, because the two crates are
root-workspace members and the copied `Cargo.toml` fails to load without them; no other line of
the eval changes. `decision-defaulted:#1074=grant-the-two-members`, reversible: the run's own
recommendation, probed green with the two paths. Operator, 2026-12-22, monster-realm#1074: "Grant the file to
lpw-11" — the default confirmed.)
(`docs/refactors/client-platform.md` §1.5 says the bridge reader is not built; building it makes
those sentences false. `ARCHITECTURE.md` says the Cargo workspace has five members; two more make
that line false. `docs/DECISIONS.md`: two choices of this layout are at the entry bar when they are
built: the shell's rules live in a Rust crate that Electron's main process runs as wasm, and the
game page's policy allows `'unsafe-eval'` because the pinned SDK needs it.) Contract: a `desktop/`
tree. `desktop/shell-core` is a pure Rust crate and a member of the root workspace (so `just ci`
lints and tests it); `desktop/shell-core-wasm` exports it for Node (`wasm-pack --target nodejs`).
The crate holds every rule the shell enforces in its own process: `served_file(path, files)` (an
exact, undecoded match of the request's path, without its query, against the list of that scheme's
bundle files, `/` as `index.html`, `shell-config.js` always refused: lpw-11.4) and
`content_type(name)`; `world_origin(uri)`, `content_security_policy(origin)` and `launcher_policy()`
(lpw-11.3), sent with `X-Content-Type-Options: nosniff` and a `Permissions-Policy` granting nothing;
`private_document(uri, db)` (kind `private` and host `desktop` written by the crate from two
strings: lpw-11.5); `external_allowed(url)` and `saved_file_refusal(name, mime_type, byte_len)` (the
bridge's checks: lpw-11.3). `desktop/shell-core/vectors/` states each function's expected answers;
`cargo nextest` runs them against the crate and `vitest` against the wasm build. `desktop/launcher`
is TypeScript: `worldEntry.ts` turns typed or pasted text into `{ uri, db }` or a refusal, refusing
a `kind` or `telemetry` field and asking the client's own `resolveConnectionConfig` (imported from
`client/src/net/connectionConfig.ts`, never copied) for the reason; the launcher page is the address
form (lpw-11.5, lpw-11.6), served on its own scheme `mr-shell`; it calls `openWorld({ uri, db })`,
which the shell exposes to the launcher window alone and which answers with a refusal the page shows
(`world_origin` refuses some addresses the resolver accepts) or opens the game window; it keeps the
addresses it has opened in its own origin's `localStorage` (the contract's "stored entry", and
lpw-11.7's "the same entry"). `bridge.ts` declares the page globals and their function types.
`desktop/electron` keeps the windows (a launcher window, closed while a world is open and created
again when the game window closes, the app quitting when the player closes it; and a game window
created per opened world with the lpw-11.1 flags and that world's document and policy), two preloads
(`contextBridge.exposeInMainWorld` of `__MR_SHELL_CONFIG__` and of the shell bridge for the game
window; of the launcher bridge for the launcher window), the `mr` and `mr-shell` scheme handlers
registered standard and secure, the IPC handlers that call the crate's checks, and its Steamworks
binding. The main process imports `worldEntry.ts` and resolves the address again before it opens a
world. The client's side of the bridge (`client/src/platform/shellHost.ts`, read once as an own
property of the page global, and `handoff.ts` calling it; a verb the bridge lacks runs the browser's
code) is built here: it is new client behaviour, not an extraction. `desktop/e2e/shell.spec.ts` is
written against `ShellDriver` (`driver.ts`), which the Electron driver implements over Playwright's
Electron support; lpw-45 adds a second driver and changes no check. Beside lpw-11's own cases the
spec asserts that the page boots under `mr://app` with the policy (it was measured over loopback
HTTP only), that `Notification.requestPermission()` answers `denied`, and that a download is
refused. `justfile` gains `desktop-test` (the wasm build, then `vitest` for `desktop/`) and
`desktop-e2e <shell>`; `ci.yml` runs them. Tests: `worldEntry.test.ts` holds lpw-11's property test
(no input yields anything but a refusal or exactly `{ uri, db }`); a crate test holds that
`private_document` writes kind `private` for any two strings.

Build note (lpw-44): **lpw-11, continued.** Wording points for the criteria (the builder cannot
reword a criterion): · lpw-11.3 says `connect-src` "names only the world's server". Measured
(`docs/local-play.md` §2): the page fetches its wasm module from its own origin, so the policy's
`connect-src` is `'self'` and the world's origin. The same measurement fixes the rest of the policy:
`script-src 'self' 'unsafe-eval'` (the pinned SpacetimeDB SDK compiles its serializers with
`Function(...)`; without it the connection fails), `style-src-attr 'unsafe-inline'`, `worker-src
blob:`. · lpw-11.4 and lpw-12.3 say "the app's own scheme". The page's origin is `mr://app` under
Electron, and under Tauri `mr://localhost` (macOS, Linux) or `http://mr.localhost` (Windows); a
check on an `Origin` header takes the shell's value. · lpw-11.5: an address the resolver accepts can
still be refused by `world_origin`, with its own reason: a host holding `;`, `,`, `'` or `*`, a name
in another script, an empty port, and a bracketed IPv6 address (a policy's host source has no form
for one, so a world on IPv6 is joined by a name). The launcher shows that reason as it shows the
resolver's. · lpw-11.4's `..` segment: a webview resolves a plain `..` before the handler sees the
path, so the e2e sends the encoded form and a missing name, and the crate's vectors hold the plain,
backslash and absolute forms. Graphics. Windows: before the window code is written, on the
operator's Windows host (driven as lpw-10 drove it, which needs the operator's allowance restated
for this slice), run `C:\dev\mr-overlay-probe\tools\vulkan-overlay.ps1` (two starts of the Electron
probe with `--use-angle=vulkan`). If the overlay opens with Shift+Tab, takes a click and closes, the
app passes `--use-angle=vulkan` beside the two overlay switches; if not, or the host cannot be
driven, it ships Direct3D 11. Either way the rows go into `docs/local-play.md` §2. lpw-44 could not
run them: Steam was closed and the host was in use. Linux: the app passes `--ozone-platform=x11
--in-process-gpu` and no backend switch; the Vulkan set (`--use-angle=vulkan` with the features
`Vulkan`, `DefaultANGLEVulkan` and `VulkanFromANGLE`) is added only after a start on a Linux machine
with a GPU reads a Vulkan renderer with GPU compositing on, which lpw-46 owns (CI's virtual display
draws in software and shows nothing about it). Nothing on Linux is measured, those two switches
included. macOS: `--in-process-gpu`, ANGLE's Metal backend, unmeasured. Size: the shared core (the
crate, its vectors, the wasm build, `worldEntry.ts`, the launcher page) can be a slice of its own
before the Electron app, if lpw-11 is too large for one run; the supervisor's call.

Build note (lpw-44): **lpw-45 (the Tauri app), restated for the layout.** touches: Cargo.toml,
desktop/tauri/**, desktop/e2e/tauriDriver.ts, desktop/e2e/shell.spec.ts,
desktop/launcher/src/bridge.ts, desktop/shell-core/**, desktop/package.json,
desktop/package-lock.json, desktop/playwright.config.ts, justfile, .github/workflows/ci.yml,
biome.json, .gitignore, docs/local-play.md (`desktop/shell-core/**` for `document_script(json)`,
which only Tauri needs: the text of the script that defines the document, the JSON carried as a
string literal for `JSON.parse`, with vectors holding a quote, a backslash, `</script>`, U+2028 and
a NUL. `shell.spec.ts` for the one Tauri-only check, an ungranted `invoke`.) Contract:
`desktop/tauri/src-tauri` is a Cargo workspace of its own, excluded from the root one (it links the
system webview), and depends on `desktop/shell-core` by path; its lockfile is a second one for
`cargo audit`. It adds no rule: its `mr` and `mr-shell` scheme handlers call `served_file` and
`content_type` and send the crate's policy and fixed headers with every response (Tauri's built-in
asset protocol is not used: it answers an unknown path with `index.html`, and Tauri's configured
policy covers only that protocol). The game window's initialization script runs `document_script`'s
text and defines the shell bridge, each a frozen, non-writable own property. `withGlobalTauri` is
off; every command is listed in `AppManifest::commands`; the game window's capability file grants
`open_external`, `save_file` and `open_overlay` and no core or plugin permission, and the launcher
window's grants `open_world` alone. lpw-45.2's "the bridge's named functions" are those commands;
`open_overlay` (the relayed Shift+Tab: no argument, ignored when Steam is absent or the overlay is
open, at most one call a second) is called by the initialization script and is not a member of the
bridge the client reads. Navigation, new windows and downloads are refused with `on_navigation`,
`on_new_window` and `on_download`. `desktop/e2e/tauriDriver.ts` implements `ShellDriver` over
`tauri-driver` (W3C WebDriver: `msedgedriver` on Windows, `WebKitWebDriver` on Linux); macOS is
recorded as not driven (`tauri-driver` has no macOS support).

Build note (lpw-44): **lpw-45, continued.** The Tauri resolver difference (the plan's §3.2): the
Rust process cannot run `resolveConnectionConfig`, so under Tauri it runs in the launcher page and
in the client page, and the Rust process checks what it acts on (`world_origin`, `private_document`,
`document_script`). A launcher page made to send an address the resolver refuses gets a game window
whose client refuses the document at boot; lpw-45.1's e2e asserts that outcome where lpw-11's
asserts no window. The slice measures first, and records in `docs/local-play.md` §2, what no source
settled: that the initialization script runs before the page's scripts; what each webview answers to
a permission request with no handler, and how the refusal is installed (lpw-11.2); whether `'self'`
in the policy matches the page's custom-scheme origin, and under WebKit whether `worker-src blob:`
and `style-src-attr` are honoured (a refused texture worker stalls the boot); whether the bridge's
`invoke` calls pass a `connect-src` holding only `'self'` and the world's origin (if not, the Tauri
policy also names Tauri's IPC origin), and whether the capability must name the window's origin as a
remote address; whether `localStorage` persists across launches under the Tauri origins (lpw-11.7);
whether the client draws under WebKitGTK on a virtual display in CI. If `localStorage` does not
persist on a system, the client's token store (`TokenStorageHost`, `client/src/net/authToken.ts`)
needs a port the shell can supply: a client interface change of its own, to section before the Tauri
app can meet lpw-11.7 there. Graphics (the plan's §6). "Vulkan where `lpw-44` found it feasible"
reads: on Windows the page moves to Vulkan only if a start with the browser arguments
`--use-angle=vulkan --in-process-gpu --disable-direct-composition` reads a Vulkan WebGL renderer
with GPU compositing on and the two surface starts of lpw-10's record (t21, t22) still open, take a
click and close with those arguments (the slice measures both; else Direct3D 11, WebView2's default,
and no argument: under WebView2 `--in-process-gpu` also puts Steam's module in the browser process,
where the overlay read no input), and the overlay surface is the measured Direct3D 11 one, made to
follow its window (of the host's two GPUs only the NVIDIA one reports a transparent alpha mode for a
Vulkan window surface, so one surface for every GPU was chosen, and Direct3D 11 is the only one
measured to work). On Linux and macOS the slice builds the app and its package (lpw-45.3) and no
overlay surface: the plan names an X11 Vulkan (else GLX) surface and a Metal layer, and neither is
built until a machine with that system's Steam client can measure it. The overlay under Tauri is
therefore Windows-only after lpw-45.

Build note (lpw-44): **lpw-46 (the comparison).** Beside its listed measures: each app under both of
its Windows backends where the app slices found Vulkan works (frame time, CPU, and whether the
page's HTML is rasterized on the GPU: under Vulkan Electron reported GPU rasterization unavailable),
stating which backend its decision keeps; the Linux start that decides Electron's Vulkan set there,
where it can reach a Linux machine with a GPU (or the operator's probe on one); one start of a
packaged Electron app, since no earlier slice packages it and wasm in a packaged main process is the
judge's first reversal of the layout. Its spec note also restates the `desktop/src/**` paths of the
later slices (lpw-12, lpw-13 and after) for the chosen shell: under this layout they are
`desktop/electron/src/**` or `desktop/tauri/src-tauri/**`, and `desktop/launcher/src/**` for the
launcher's pages.

Build note (lpw-44): **acs-12's hand-off.** Its `touches:` name `desktop/src/steamTicket.ts`,
`desktop/src/steamTicket.test.ts`, `desktop/src/preload.ts` and `desktop/src/main.ts`. Under this
layout they are, for Electron, `desktop/electron/src/steamTicket.ts`,
`desktop/electron/src/steamTicket.test.ts`, `desktop/electron/src/gamePreload.ts` and
`desktop/electron/src/main.ts`, or for Tauri files under `desktop/tauri/src-tauri/`; plus
`desktop/launcher/src/bridge.ts`, `desktop/shell-core/**` and, for the client's reader of the new
bridge function, `client/src/platform/**`. Its contract's "hands the page an ID token through the
preload hook" becomes: through one more function of the shell bridge, declared in `bridge.ts` and
implemented by the chosen shell's bridge adapter; the page still never sees the ticket. An
`official` target needs a document function of its own in the crate (`private_document` writes kind
`private` only) and a policy whose `connect-src` also names the telemetry endpoint that kind uses.
lpw-46's note still names the shell.

Build note (lpw-44): **`docs/local-play.md` §2.** lpw-44 adds: a sentence at the section's head
pointing at the plan; a record "Which graphics backend the Electron window's page draws through"
(seven hidden starts, and the host's two GPUs' Vulkan surface alpha modes); a record "What a content
security policy must allow for the unchanged client" (eight loads); the method of both in §7; one
clause in the overlay record's not-measured list. It also corrects
`docs/refactors/client-platform.md` §1.3 and §1.7, which the policy record made false (widened).
lpw-11 adds the overlay-on-Vulkan rows; lpw-45 adds its measurements.

Build note (lpw-44): **`docs/DECISIONS.md`.** Not touched: "The desktop shell is Electron; a preload
script hands the client its connection" stands until lpw-46 rewrites it (lpw-46.2), and the plan
says so in its head. No entry is added by a plan with no code; lpw-11 adds the two named above.

Build note (lpw-44): **Question for the supervisor (Steam in the app slices).** lpw-46 compares the
overlay under both apps, and lpw-11 as specified leaves Steamworks to M21b-3 while lpw-45 includes
the overlay route. The plan has each app slice initialise Steam (app id 480 from `steam_appid.txt`,
running without it when Steam is absent) and enable the overlay, and nothing more; if that belongs
to M21b-3 instead, lpw-46 needs M21b-3's Electron half before it.

Supervisor (2026-12-22, `decision-defaulted:lpw-44-steam-in-app-slices=plan-default`): the plan's
default stands. Each app slice (lpw-11, lpw-45) initialises Steam (app id 480 from `steam_appid.txt`,
running without it when Steam is absent) and enables the overlay, and nothing more; the rest of
Steamworks stays with M21b-3, and lpw-46 does not wait on M21b-3. Reversible: M21b-3 can take the
initialisation over. `decision-defaulted:lpw-44-client-change=st-46`: the bug bundle change is
sectioned as `st-46` in `structure.spec.md` (lpw-11 gains it in `after:`), not as the LOW residual's
own slice. `decision-defaulted:lpw-11-size=one-slice`: lpw-11 is not split; the shared core stays
in it.

Build note (lpw-44): **lpw-18's gate policy.** lpw-18's gate is to serve a policy holding
`worker-src 'none'` (lpw-35's note). Measured: under it the client's boot stalls before it connects
(PixiJS's texture worker is a `blob:` worker). Tracked as a follow-up on lpw-18.

Build note (lpw-44): **One game origin for every world.** Every world's page shares the game origin,
so the device-kept reconnect tokens of all worlds are readable by a script in any one world's page,
and the policy cannot forbid `eval`. An origin per world would confine it; the plan does not take
it. Tracked as a follow-up for a decision.

Build note (lpw-44): **lpw-11 (the Electron app), restated for the layout.** touches: Cargo.toml,
Cargo.lock, desktop/shell-core/**, desktop/shell-core-wasm/**, desktop/launcher/**,
desktop/electron/**, desktop/e2e/shell.spec.ts, desktop/e2e/driver.ts,
desktop/e2e/electronDriver.ts, desktop/e2e/global-setup.ts, desktop/package.json,
desktop/package-lock.json, desktop/tsconfig.json, desktop/vite.config.ts, desktop/vitest.config.ts,
desktop/playwright.config.ts, client/src/platform/shellHost.ts,
client/src/platform/shellHost.test.ts, client/src/platform/handoff.ts,
client/src/platform/handoff.test.ts, justfile, .github/workflows/ci.yml, biome.json, .gitignore,
ARCHITECTURE.md, docs/DECISIONS.md, docs/refactors/client-platform.md, docs/local-play.md
(`docs/refactors/client-platform.md` §1.5 says the bridge reader is not built; building it makes
those sentences false. `ARCHITECTURE.md` says the Cargo workspace has five members; two more make
that line false. `docs/DECISIONS.md`: two choices of this layout are at the entry bar when they are
built: the shell's rules live in a Rust crate that Electron's main process runs as wasm, and the
game page's policy allows `'unsafe-eval'` because the pinned SDK needs it.) Contract: a `desktop/`
tree. `desktop/shell-core` is a pure Rust crate and a member of the root workspace (so `just ci`
lints and tests it); `desktop/shell-core-wasm` exports it for Node (`wasm-pack --target nodejs`).
The crate holds every rule the shell enforces in its own process: `served_file(path, files)` (an
exact, undecoded match of the request's path, without its query, against the list of that scheme's
bundle files, `/` as `index.html`, `shell-config.js` always refused: lpw-11.4) and
`content_type(name)`; `world_origin(uri)`, `content_security_policy(origin)` and `launcher_policy()`
(lpw-11.3), sent with `X-Content-Type-Options: nosniff` and a `Permissions-Policy` granting nothing;
`private_document(uri, db)` (kind `private` and host `desktop` written by the crate from two
strings: lpw-11.5); `external_allowed(url)` and `saved_file_refusal(name, mime_type, byte_len)` (the
bridge's checks: lpw-11.3). `desktop/shell-core/vectors/` states each function's expected answers;
`cargo nextest` runs them against the crate and `vitest` against the wasm build. `desktop/launcher`
is TypeScript: `worldEntry.ts` turns typed or pasted text into `{ uri, db }` or a refusal, refusing
a `kind` or `telemetry` field and asking the client's own `resolveConnectionConfig` (imported from
`client/src/net/connectionConfig.ts`, never copied) for the reason; the launcher page is the address
form (lpw-11.5, lpw-11.6), served on its own scheme `mr-shell`; it calls `openWorld({ uri, db })`,
which the shell exposes to the launcher window alone and which answers with a refusal the page shows
(`world_origin` refuses some addresses the resolver accepts) or opens the game window; it keeps the
addresses it has opened in its own origin's `localStorage` (the contract's "stored entry", and
lpw-11.7's "the same entry"). `bridge.ts` declares the page globals and their function types.
`desktop/electron` keeps the windows (a launcher window, closed while a world is open and created
again when the game window closes, the app quitting when the player closes it; and a game window
created per opened world with the lpw-11.1 flags and that world's document and policy), two preloads
(`contextBridge.exposeInMainWorld` of `__MR_SHELL_CONFIG__` and of the shell bridge for the game
window; of the launcher bridge for the launcher window), the `mr` and `mr-shell` scheme handlers
registered standard and secure, the IPC handlers that call the crate's checks, and its Steamworks
binding. The main process imports `worldEntry.ts` and resolves the address again before it opens a
world. The client's side of the bridge (`client/src/platform/shellHost.ts`, read once as an own
property of the page global, and `handoff.ts` calling it; a verb the bridge lacks runs the browser's
code) is built here: it is new client behaviour, not an extraction. `desktop/e2e/shell.spec.ts` is
written against `ShellDriver` (`driver.ts`), which the Electron driver implements over Playwright's
Electron support; lpw-45 adds a second driver and changes no check. Beside lpw-11's own cases the
spec asserts that the page boots under `mr://app` with the policy (it was measured over loopback
HTTP only), that `Notification.requestPermission()` answers `denied`, and that a download is
refused. `justfile` gains `desktop-test` (the wasm build, then `vitest` for `desktop/`) and
`desktop-e2e <shell>`; `ci.yml` runs them. Tests: `worldEntry.test.ts` holds lpw-11's property test
(no input yields anything but a refusal or exactly `{ uri, db }`); a crate test holds that
`private_document` writes kind `private` for any two strings.

### lpw-45 — the Tauri desktop app joins a world by address

type: feature · tier: hard
touches: desktop/**, justfile, .github/workflows/ci.yml, biome.json, .gitignore, docs/local-play.md
after: [lpw-44, lpw-11]

- The Tauri app of the two the operator asked for (monster-realm#1063), built on `lpw-44`'s layout and shared core after the Electron app (lpw-11), so the core is written once; `lpw-44`'s spec note narrows `touches:`. It hosts the unchanged web client and meets lpw-11's criteria with the shell's own equivalents: an initialisation script in place of the preload (the document an own non-writable property before the module script), no Tauri command or event exposed to the page but the bridge's named functions (Tauri's capability files grant nothing else), and the overlay route lpw-10 found (a Tauri-owned transparent surface, Vulkan where `lpw-44` found it feasible, with the relayed Shift+Tab).

- **lpw-45.1:** WHEN the Tauri app is built, THE SYSTEM SHALL meet lpw-11.1 to lpw-11.7 under it, each with the equivalent `lpw-44` names, through the desktop e2e's Tauri driver.
- **lpw-45.2:** WHEN the page calls any Tauri command, event or plugin API but the bridge's named functions, THE SYSTEM SHALL refuse it.
- **lpw-45.3:** WHEN the Tauri app is built for Windows, Linux and macOS (each in CI or, where CI cannot, recorded as not built with the reason), THE SYSTEM SHALL produce an installable package for each.
- DoD: lpw-45.1 to lpw-45.3 green; `just ci`, `just desktop-test` and `just desktop-e2e` green for both apps.

Operator, 2026-12-22, monster-realm#1076 (supersedes the run's default of a follow-up slice): "Restate
the host allowance for lpw-45 (drive it as lpw-10 did: start the app, send Shift+Tab and a click,
capture). Then the slice builds and measures all of it, including the Vulkan arguments." The
allowance of this spec's lpw-10 context (the operator's Windows host through interop, scratch under
`C:\dev\`, app id 480, nothing of the Steamworks SDK committed) is restated for lpw-45. lpw-45
therefore builds and starts on that host the Steamworks binding, the shell-owned Direct3D 11 overlay
surface that follows the game window, keyboard hand-over on `GameOverlayActivated`, `open_overlay`
granted to the game window as the restated contract says, and `steam_api64.dll` shipped beside the
executable in the Windows package; it measures the Vulkan arguments (lpw-44's note) and records the
rows in `docs/local-play.md` §2. If the host cannot be driven, the slice parks
`blocked: operator-steam-machine` as lpw-10 would, leaving a script the operator can run. No
follow-up slice for these is added, and lpw-46's `after:` is unchanged.

Operator, 2026-12-23, claude-harness#423 (after `master` af050cd9, lpw-45's merge, went red on CI run
51268428597 twice only because GitHub assigned no `macos-latest` runner to `tauri-package`): "Make the
macOS tauri-package job non-blocking on master." The macOS entry of `tauri-package` stays in the
matrix and still runs on every pull request and on `master`, but its failure no longer fails the
`master` CI run; the Ubuntu and Windows packages stay blocking. lpw-45.3's "each in CI" is met for
macOS by a green macOS job on the pull request. A `ci-fix` run lands the change in
`.github/workflows/ci.yml` and records it in `docs/DECISIONS.md`.

Operator, 2026-12-23, claude-harness#425 (after ci-fix-20261223T1902, #1079, had made the macOS
package pull-request-only, and the pull request's own macOS job again got no runner on two attempts):
"Take macOS out of CI entirely until hosted capacity is reliable, and record it as not built in CI."
This supersedes the #423 note above. No CI job runs on a macOS runner, on a pull request or on
`master`: `tauri-package` builds the Linux and Windows packages only, and its macOS-only steps go.
lpw-45.3 is met for macOS by its own escape clause: recorded as not built in CI, with the reason
(hosted macOS runner capacity unreliable; GitHub cancels a job no runner takes). lpw-46 records the
macOS package as not built and its figures as unmeasured, with that reason. `docs/DECISIONS.md`'s
"The macOS Tauri package is built on pull requests only" entry is superseded in place, and the
residual on moving the macOS job to its own workflow (R-ci-fix-20261223T1902-X6) is superseded by
this ruling. A `ci-fix` run lands the change. macOS returns to CI only by a new operator ruling.

Build note (lpw-45): lpw-45 (not built): the Tauri app holds no Steamworks binding, no Windows
Direct3D 11 overlay surface, no open_overlay command (its game capability grants open_external and
save_file only) and no Vulkan measurement. All four need the operator's Windows host with Steam,
which a build session cannot drive; the decision is asked in monster-realm#1076 and the default
taken is to build them in a slice of their own before lpw-46, whose after: should name that slice.
The app draws through each system webview's default backend and never initialises Steam.

Build note (lpw-45): lpw-45 (not measured): the Tauri app ran on Linux (WebKitGTK) only. For Windows
(WebView2) and macOS (WKWebView) it was type-checked with cargo check and its packages are built in
CI, and nothing else: the order of an initialization script against the page's scripts, each
webview's answer to a permission request, 'self' for a page WebView2 serves at http://mr.localhost,
whether invoke needs an origin in connect-src where it is a request, whether localStorage persists
across launches (if it does not, the client needs a token storage port, which is outside this
slice's files), and what a page's window.close() does (wry handles it on Linux only, so on macOS the
launcher's Escape and Close button may leave the window open) are all open there.
desktop/e2e/tauriDriver.ts runs on Linux only: no run drives WebView2 through msedgedriver, which
the restated contract names, because that needs a SpacetimeDB host and the client build on a Windows
runner. No run has driven the save dialog on any system, so the path from a picked file to the write
has no check.

Build note (lpw-45): lpw-45 (built, beyond the restated contract): shell-core gained answer_request
(status, file and headers for a request), bundle_file_refusal, external_open_allowed with
OPEN_EXTERNAL_GAP_MS, and document_script. The first three are rules the Electron app also enforces,
in TypeScript of its own (its protocol handler, its one-second gap, its bundle-name check); they
were written into the crate, not into the Tauri process, so that the Tauri app adds no rule the
crate should decide. Two copies of each now exist: the crate's, with vectors, and Electron's.
shell-core-wasm exports none of the four, so their vector files run against the native build only,
and docs/DECISIONS.md 'A desktop shell's rules are one Rust crate' says so.

Build note (lpw-45): lpw-45 (measured, Electron): when the Electron app cancels a download
(will-download), Chromium has already written the download's bytes to a hidden scratch file
(.org.chromium.Chromium. and six characters) in the download directory, and removes it a few
milliseconds later; a 2 ms watcher saw it in about half the runs, for a blob: link and for a link to
the page's own origin. Nothing is left afterwards, and the shared e2e asserts that lasting state.
Under the Tauri app on WebKitGTK no such file appears.

Build note (lpw-45): lpw-45 (red-team, both shells): the bridge's saveFile and openExternal need no
input from the player. A script in the game page can show the save dialog again each time it is
cancelled (one at a time), and can open the allow-listed store address once a second for as long as
it runs. saveFile's text is read into the shell's process whole before its size is checked.

Build note (lpw-45): lpw-45 (built): contract details the criteria leave open. The app takes its
data directory from a --user-data-dir=<path> argument when one is given (the e2e driver's means),
else the system's local data directory, and holds a lock on instance.lock there: a second start on
the same directory exits with status 0. The launcher bridge answers every call the app rejects
before its command runs (an entry with a member beside uri and db, a call the access check refuses)
with one fixed reason, never Tauri's own message, which repeats what was typed. The process reads no
clock (clippy.toml bans it in every crate): the one-second gap between two links is a flag that a
thread sleeping OPEN_EXTERNAL_GAP_MS clears, so the gap is never shorter than the rule's and may be
a little longer. The tauri dependency names the custom-protocol feature, so the tests, the e2e
binary and the packages are one build flavour. The system browser and the save dialog come from the
open and rfd crates, called from the app's own commands, and no Tauri plugin is linked, so no plugin
command exists for a capability to grant.

Build note (lpw-45): lpw-45 (review): what has no check. The capability files, tauri.conf.json and
the bridge scripts are proven only by the e2e (the two lpw-45.2 tests execute the access check from
each window and fail on a widened grant or on withGlobalTauri; tests that read those files as text
were removed under testing-tdd.md's rule on hand-written files), so a grant to a remote origin, a
window declared in the configuration, or a capability for something outside the e2e's call lists
would pass. Each command's own caller check (the window's label and that it shows its own page) is a
second barrier behind the access check and no test reaches it alone. The download handler's refusal
is likewise unreached on WebKitGTK: with the handler accepting everything, a download link to a
blob: address is still refused as a navigation and one to the app's own scheme starts no download. A
game window that fails to build is logged while the launcher has already been answered ok; the claim
on the world is released, so a second try works.

Build note (lpw-45): lpw-45 (tooling): the Tauri crate is its own Cargo workspace, so just ci, just
lint and just test do not reach it; just desktop-tauri-lint, just desktop-tauri-test, just
desktop-tauri-package and just desktop-e2e tauri do, and CI's desktop job runs them and audits its
lock file. Building it on Linux needs libwebkit2gtk-4.1-dev; the e2e needs tauri-driver (cargo
install tauri-driver --version 2.2.0 --locked) and WebKitWebDriver (the webkit2gtk-driver package)
on PATH. On the operator's machine the build session had no sudo: it installed tauri-driver into
~/.cargo/bin with cargo and copied WebKitWebDriver 2.52.6, taken out of the Ubuntu package, to
~/.local/bin; that copy has to match the installed libwebkit2gtk and is replaced by the package once
it is installed. WebKitGTK's automation mode is switched on by the TAURI_WEBVIEW_AUTOMATION
environment variable in any build of the app, a release build included; setting it needs control of
the app's environment.

Build note (lpw-45): lpw-45 (ruling, monster-realm#1076, 2026-12-22): the operator answered after
the PR (mdrewt/monster-realm#1077) was opened: the host allowance is restated for lpw-45 and the
slice itself builds, starts and measures the Steamworks binding, the Direct3D 11 overlay surface,
the keyboard hand-over, open_overlay and the Vulkan arguments; no follow-up slice is added. Note
n1's default of a slice of its own is superseded. The PR holds the app without them and is not to
merge as it stands; the handoff names the resume point. Measured for the resume: the Windows host is
reachable through interop (cargo and rustc 1.99.0, node, lpw-10's probe in C:\dev\mr-overlay-probe,
the SDK in C:\dev\steamworks-sdk); Steam was installed and not running.

Build note (lpw-45): lpw-45 (built and measured, ruling monster-realm#1076): the Tauri app holds, on
Windows only, the Steamworks binding (the steamworks crate 0.13.1 under the app id of
steam_appid.txt, which the build reads and checks; the app runs without Steam when its client is not
running), a Direct3D 11 surface the app owns over the game window's client area that follows a move,
a resize, a minimise and a restore, the keyboard hand-over on GameOverlayActivated, and
open_overlay, granted to the game window alone and called by a relay script that is added to the
game window's initialization script only when Steam was initialised. steam_api64.dll comes from the
steamworks-sys package the lock file names (or the directory STEAM_SDK_LOCATION names, as that
package itself does), is staged by build.rs and shipped beside the executable; nothing of the SDK is
committed, and the crate's registry checksum is what binds the library (no separate hash).
shell-core gained overlay_open_allowed, steam_app_id and OPEN_OVERLAY_GAP_MS with vectors. Beyond
the contract's three conditions (Steam absent, overlay open, one call a second) the app ignores
open_overlay while its surface presents no frame or the game window is not the window in front, as a
shell's own part may refuse more (DECISIONS, 'A desktop shell's rules are one Rust crate'), and a
call ignored while the overlay is open has the surface take the keyboard again. Measured on the
operator's host (docs/local-play.md section 2, 'The Tauri app on Windows'; 34 starts over four
builds): Steam keeps its overlay open and reports nothing when the game window under it closes, so
the app keeps Steam's last report for the next game window. The Vulkan arguments are not passed:
with them the page reads a Vulkan renderer but WebView2 composites in software, so lpw-44's
condition fails and the page draws through Direct3D 11. On Linux and macOS the app links no Steam
binding and Steam counts as absent. Note n1 is met by this.

Build note (lpw-45): lpw-45 (measured on Windows; what stays open): of note n2's list, WebView2 is
now measured on the operator's host: 'self' matches http://mr.localhost and the unchanged client
joins under the game policy, the shell document is a non-writable frozen own property the client
boots from, invoke is answered with no Tauri origin in connect-src, an ungranted command is refused
by the access check, a notification request answers denied, and localStorage persists across ten
launches with one identity at the server, so no token storage port is needed on Windows. Open on
Windows: the order of the initialization script read directly, what window.close() does, a
permission request other than a notification's, the save dialog, and WebRTC, which the app switches
off in WebKitGTK alone: under WebView2 RTCPeerConnection exists in the game page, and connect-src
does not govern what it sends. Open as before: everything on macOS, and a run of the desktop spec
against WebView2 through msedgedriver. Of the overlay, not measured: a physical keyboard,
fullscreen, a second display, a scaling other than 100%, a Steam shortcut other than Shift+Tab (the
relay reports Shift+Tab alone, and with Steam present it also takes Shift+Tab's focus move from the
page), an overlay Steam opens by itself, the installed package under Steam, and Steam exiting while
its overlay is open (the app keeps Steam's last report, so if Steam reports no close a surface holds
the keyboard over each later game window until the app is started again).

Build note (lpw-45): lpw-45 (review and red-team, answered and not changed): open_overlay, like
saveFile and openExternal (note n5), needs no input from the player: a script in the game page can
ask for the overlay once a second while the game window is in front, and the boolean it answers
tells the page whether Steam is there and whether a request was passed on. steam_app_id in
shell-core is a second copy of the rule in the Electron app's initSteam, and stricter (it refuses 0,
a value past 32 bits and a byte-order mark); the Electron copy is outside this slice's files. The
Tauri app initialises Steam before it checks that it is the only instance on its data directory,
because the binding sets environment variables and must run before any thread starts. The
Windows-only code (the binding, the surface, the hand-over) has no automated check: it is
type-checked and linted for x86_64-pc-windows-msvc, built and started by the tauri-package job
without Steam, and measured on the operator's host by a script that is not in the repository
(docs/local-play.md section 7).

### lpw-46 — the Electron and Tauri apps compared like for like, for a player's less powerful machine (design)

type: design · tier: hard
touches: docs/local-play.md, docs/DECISIONS.md, scripts/shell-compare/**
after: [lpw-11, lpw-45]

- Operator, 2026-12-21, monster-realm#1063: once both apps are built, compare them like for like; besides other metrics, each app's CPU use, memory use, framerate and file size; the goal is the best experience for a player who downloads, installs and plays on a machine that may be less powerful than the operator's. This is the comparison lpw-10 planned (the same client bundle, machine and app id 480, the same checks under each shell), with its measures kept: start to first frame, the client's frame time in one named zone for sixty seconds (median and 95th percentile), download and installed size, functionality (the client's flows, the overlay, Steam Input and the auth ticket under 480) and visuals (the same frames under each shell).
- Measured on the operator's Windows host (the run may drive it as lpw-10 did), each figure taken unconstrained and under a low-end profile the slice names and records (CPU and memory capped), as medians over repeated runs with their spread. Linux and macOS: what the run can reach (a build, its size, a run under WSLg named as not representative) is measured; a platform it cannot run natively is recorded unmeasured with what it would take, and a non-blocking `mr-ask-drew` may ask the operator for a probe on one; it does not hold the slice. The script that measures is kept under `scripts/shell-compare/` so a later re-run measures the same way.
- Choosing Tauri rewrites lpw-12's child process, acs-12's hand-off and the M21b-3 elaboration (lpw-10's list); the slice names those changes by a spec note.

- **lpw-46.1:** WHEN the comparison is recorded, THE SYSTEM SHALL state in `docs/local-play.md` §2, for each app and platform measured, CPU use, memory use, framerate (median and 95th percentile frame time), start to first frame, download and installed size, the graphics backend and overlay surface used, and the functionality and visual checks, each figure under both profiles with the method and the platforms left unmeasured.
- **lpw-46.2:** WHEN the comparison is recorded, THE SYSTEM SHALL rewrite `docs/DECISIONS.md` "The desktop shell is Electron" in place to the shell the figures choose, weighted to the less powerful machine, with the figures that decide it, and name by a spec note the slices the choice changes.
- DoD: the record, the decision entry and the spec note; `just ci` green.

Build note (lpw-46): The comparison keeps Electron (docs/DECISIONS.md "The desktop shell is
Electron; a preload script hands the client its connection"; 104 / 89 / 92 of 135 for Electron
everywhere / Tauri everywhere / Tauri on Windows alone, docs/local-play.md section 2). The slices a
Tauri choice would rewrite keep what they build: lpw-12 (the child process and its gate), acs-12
(the Steam ticket hand-off) and the M21b-3 elaboration stand as written for an Electron main
process, as do lpw-13, lpw-14, lpw-15 and lpw-20. Their `touches:` read the built layout:
`desktop/src/<file>` is `desktop/electron/src/<file>` (main.ts, host.ts, hostGate.ts, worlds.ts,
publish.ts, worldCert.ts, tlsPin.ts, openToFriends.ts, serverCli.ts, acme.ts, steamTicket.ts, each
with its test), `desktop/src/preload.ts` is `desktop/electron/src/gamePreload.ts` (the launcher page
has `launcherPreload.ts`), `desktop/src/launcher/<file>` is `desktop/launcher/src/<file>`;
`desktop/e2e/**`, `desktop/package.json` and its lock file stay where they are, and an e2e spec
there runs through `desktop/e2e/electronDriver.ts`. On Windows the Electron app keeps Direct3D 11
and passes no `--use-angle` switch: through Vulkan the Steam overlay draws nothing. The Electron app
as measured is a plain tree with the app under `resources/app`; its start to first frame is 426 ms
with no cap and 598 ms under the low-end profile, which lpw-12.7 leaves out of its 800 ms.

Build note (lpw-46): No recipe of `just ci` runs `scripts/shell-compare/*.test.mjs` (187 tests) or
the two checks of the record (`record.mjs check`, `score.mjs check`): the justfile holds a door for
`scripts/*.test.mjs` and one for `scripts/net-experiment/*.test.mjs`, and it is outside this slice.
The checks compare generated tables and the totals sentence and read no prose; a document with a
stale second copy of a table passes them.

Build note (lpw-46): The comparison measured one machine. Not measured, and each could change the
choice or a later slice: a slower processor or an integrated GPU, the Steam Deck, Linux with a GPU
(which also decides whether the Electron app passes Vulkan switches there), macOS (no package is
built), the Electron app packed into an archive loading the shared core, the Tauri suite on
WebView2, and the Steam overlay over either app on Linux.

### lpw-47 — the shell comparison questioned: what the operator asked before ruling (design)

type: design · tier: hard
touches: docs/local-play.md
after: [lpw-46]

- Operator, 2026-12-24, monster-realm#1081 (not a ruling; a request for more detail before one): count download and installed size in the criteria, which shifts the verdict toward Tauri; re-check that Electron really measured the smaller memory footprint, and how each figure was measured, since the common criticism of Electron is memory, download size and performance; whether either shell has a better way to carry the Steam overlay; why the Windows app saw the host's GPU (an RTX 5080) while the Linux app under WSL did not, and whether that can be fixed; which shell has more room to improve if optimized, by an analysis of the code, including whether porting code to native Rust under Tauri would make the app faster or leaner; the gains to expect from a dedicated optimization and refactor pass for each shell; and anything else that should weigh in the choice.
- Constraint (operator): research and analysis of the existing code, the recorded results under `scripts/shell-compare/results/` and public sources only. The run starts no new automated test, measurement or build, and drives no host. Where a question can only be settled by a new measurement, the section names that measurement and what it would take, for the operator to authorize.
- `docs/DECISIONS.md` "The desktop shell is Electron" (as lpw-46 rewrote it) is not changed here; the ruling stays with the operator on #1081. lpw-12 and acs-12 are held until it (`blocked: operator-shell-ruling`). Ruled 2026-12-24 on monster-realm#1085: Electron stays; both holds lifted.

- **lpw-47.1:** WHEN the investigation is recorded, THE SYSTEM SHALL answer in `docs/local-play.md` §2, under its own heading after "The Electron and Tauri apps compared like for like", each of the operator's questions in #1081's comment of 2026-12-24T01:42:50Z, each answer citing the recorded result, code line or source it rests on and marking what is measured, what is inferred and what is unmeasured.
- **lpw-47.2:** WHEN the memory and size figures are re-examined, THE SYSTEM SHALL state, for each shell, which processes each memory figure counted (main, renderer or WebView, GPU and utility processes, WebView2's shared runtime), whether the two were counted alike, and the comparison re-weighted with download and installed size as criteria, stating whether the verdict changes and by which figures.
- **lpw-47.3:** WHEN the optimization headroom is assessed, THE SYSTEM SHALL name, per shell, the concrete changes an optimization and refactor pass could make (code moved to Rust under Tauri or to native modules under Electron, packaging and runtime trimming, render-path changes) with the expected direction and rough size of each gain and the evidence for it, and the WSL GPU finding with its cause and fix or why none exists.
- DoD: the section; `just ci` green (doc-only).

Build note (lpw-47): The part docs/local-play.md 'The comparison questioned' holds five tables
generated from scripts/shell-compare/results (windows.jsonl, sizes-windows.jsonl, judged.json)
through the kit's own cells(), measuredScores(), totals() and ratioScore(). The ledger's two CHECK
lines rebuild them and compare them with the part; no just recipe runs that comparison, so the
part's tables are checked at merge and not afterwards. The recorded rows they derive from are fixed
files.

Build note (lpw-47): The part names eleven measurements that only a new run can settle (its table
'What only a new measurement can settle'), each the operator's to authorize on monster-realm#1081:
none was made, by the operator's instruction. The cheapest is glxinfo -B under WSL on the virtual
display and on WSLg's display, which would say why the Linux rows drew in software; this system
holds /dev/dxg, WSL's Direct3D 12 libraries and a Mesa with the d3d12 driver.

### lpw-12 — the shell starts a bundled host behind a host gate

type: feature · tier: hard
touches: desktop/src/host.ts, desktop/src/host.test.ts, desktop/src/hostGate.ts, desktop/src/hostGate.test.ts, desktop/src/main.ts, desktop/e2e/host.spec.ts, desktop/package.json, docs/local-play.md
after: [lpw-11, lpw-46, lpw-47]
- Shell ruling (operator, 2026-12-24, monster-realm#1085, recorded in `docs/DECISIONS.md` "The desktop shell is Electron" by monster-realm#1087): Electron stays the primary shell; `blocked: operator-shell-ruling` lifted. Build it in Electron (`steamworks.js` for the Steam binding); Tauri may be revisited later if its issues find solutions.

- Waits on the shell comparison (`lpw-46`, monster-realm#1063): its child process and gate are built once, in the shell the comparison chooses; `lpw-46`'s spec note restates this slice's `touches:` if the choice moves them.

- Residuals: R-lpg-0-ISSUERFETCH (local half).
- Decisions: `decision-defaulted:world-address=fixed-loopback-port-per-world`, `decision:bundled-host-module-http=enabled` (#874).
- Contract: `host.ts` owns the child process: `spacetimedb-standalone start --data-dir <world>/data --jwt-key-dir <world>/keys --listen-addr 127.0.0.1:<internal port> --non-interactive` with a `config.toml` setting `enabled = true` in its one `[module-http]` table. `hostGate.ts` is the only listener a page reaches (the world's fixed port, loopback): it forwards the SDK's WebSocket route and `/v1/ping` and nothing else, checks `Origin`, and drops a token naming any issuer but `localhost`. The token is read from every place the SDK puts one (the `Authorization` header and the WebSocket upgrade's query string), checked against the pinned SDK when built.

- **lpw-12.1:** WHEN the shell opens a world, THE SYSTEM SHALL start its host, confirm that the process answering is the child it started, and open the page only after `/v1/ping` answers through the gate.

- **lpw-12.2:** WHEN a request reaches the gate for any route but the WebSocket route and `/v1/ping` (`/v1/identity`, `publish`, `sql`, `logs`, `call` and any other), THE SYSTEM SHALL refuse it without forwarding it.

- **lpw-12.3:** WHEN a WebSocket upgrade reaches the gate with an `Origin` other than the app's own scheme, THE SYSTEM SHALL refuse it.

- **lpw-12.4:** WHEN a token reaches the gate whose `iss` is not exactly `localhost`, or that does not parse as a JWT (bad base64, an `iss` that is not a string, an oversized token), THE SYSTEM SHALL drop the request, and the host SHALL log no issuer lookup (asserted on the host's log in the e2e).

- **lpw-12.5:** WHEN the shell quits, THE SYSTEM SHALL stop the host it started, and WHEN the shell starts and finds a recorded host for the world, THE SYSTEM SHALL stop it only if its executable and start time match the record.

- **lpw-12.6:** WHEN the world's port or the host's internal port is taken by another process, THE SYSTEM SHALL tell the player and start nothing.

- **lpw-12.7:** WHEN a single-player world is measured by `docs/local-play.md` §7's method under the shell, THE SYSTEM SHALL stay within §6's single-player budgets (330 MiB peak memory, 1.4 % idle CPU, 800 ms start-up to playable excluding the shell's own start, 12 MiB an hour of disk while walking), and a number over budget is a failure unless a `docs/DECISIONS.md` entry raises that budget.

- **lpw-12.8:** WHEN the bundled host runs for 65 minutes under the §5 capture, THE SYSTEM SHALL record no connection attempt off the machine.
- DoD: lpw-12.1 to lpw-12.8 green, the measurements recorded in `docs/local-play.md` §4 and §5; `just desktop-test` and `just desktop-e2e` green.

Build note (lpw-12): lpw-12.2 names "the WebSocket route". The pinned SDK (2.16.1) connects in two
requests when it holds a token: POST /v1/identity/websocket-token with the kept token in the
Authorization header, then the upgrade of /v1/database/<db>/subscribe with the short-lived token in
the query. The gate forwards both, answers the first one's preflight itself, and checks the token in
both places; refusing the exchange would stop a returning player resuming (lpw-2). Every other
/v1/identity route is refused.

Build note (lpw-12): The gate's route, Host, Origin and issuer rules are TypeScript in
desktop/electron/src/hostGate.ts (a pure gateAnswer and tokenRefusal beside the listener), not
functions of desktop/shell-core. docs/DECISIONS.md "The host gate is the only door to a bundled
host" records why, and "A desktop shell's rules are one Rust crate" now scopes the crate to the
windows, schemes and bridge. A second shell that hosts worlds moves the rules into the crate.

Build note (lpw-12): What lpw-13 builds on: a world is a directory holding world.json ({"db",
"port"}; the port is the world's fixed loopback port, where the gate listens), data/, keys/ and,
while a host runs, host.json (pid, executable, start time). openWorld(dir, origin, deps) in host.ts
opens it; main.ts opens one world at start from the --mr-world=<dir> switch and has no world list.
The shell expects the host binary at electron/dist/host/spacetimedb-standalone(.exe). The page's
shell document is {connection: {uri: "ws://127.0.0.1:<port>/", db, kind: "local"}}.

Build note (lpw-12): The contract's --listen-addr 127.0.0.1:<internal port> is built as a loopback
address drawn at random from 127.0.0.0/8 (127.0.0.1 on macOS, which routes no other) with a port the
system chose, both new at every open and written nowhere, so a page in the player's browser cannot
name the host's own listener. The operator ruled for the fixed internal port instead
(monster-realm#1090, 2026-12-25): lpw-50 replaces this address. The child is confirmed by comparing GET /v1/identity/public-key on that
address with the world's keys/id_ecdsa.pub.

Build note (lpw-12): Measuring lpw-12.8 with the whole shell inside the capture namespace found that
Electron's main process looks up redirector.gvt1.com at every start (28 queries in the first 30 s),
for a spell-check dictionary; this is the shell of lpw-11, not the host, which sent nothing. main.ts
now sets no spell-check language on the session, and the capture of docs/local-play.md section 5 is
of the shell and the host together.

Build note (lpw-12): mr-touches widen refused every path this slice asked for (the
desktop/shell-core files a crate-side rule needs), naming the file list of the open sibling PR
monster-realm#1088 as the cause. The slice stayed inside its declared files; the decision on where
the rules live was taken on its merits and is in docs/DECISIONS.md.

Build note (lpw-12): Identifying a recorded host on Windows (a PowerShell query of the executable
path and creation time) and on macOS (ps) is written and unit-tested over injected output, and has
run on neither system: every e2e and measurement of this slice ran on Linux. Two behaviours to check
there: a query that cannot say what a pid is reads as "no such process" (the host is then not
stopped, and the new one finds its port taken), and on macOS the host's own port is drawn on
127.0.0.1 and can equal a world's port.

Build note (lpw-12): Nothing in the build puts spacetimedb-standalone at
desktop/electron/dist/host/: the e2e links the installed binary there and a packaged app has none.
The app refuses to open a world without it and says which file is missing.

Build note (lpw-12): parseWorld accepts any port from 1024 to 65535. Chromium refuses to connect to
some of them (6000, 6665 to 6669 and others on its restricted list), so a world created on one would
start and its page would fail to connect. lpw-13 chooses the port and should not choose from that
list.

Build note (lpw-12): A recorded host is stopped when the pid's executable and start time match
host.json, as lpw-12.5 says. A program already running as the player can write a host.json that
names another of the player's processes with its true executable and start time, and the shell would
signal it at the next open of that world. Comparing the process's --data-dir argument with the
world's directory would narrow that to hosts of this world. Also left as built: the shell killed
between spawning a host and writing its record leaves a host nothing records (the next open finds
the port taken and says so), and a world.json that is a FIFO blocks the open until the 60 s limit.

Build note (lpw-12): When a world cannot be opened or its host stops, main.ts reopens the launcher
and shows a native message box with the reason. The e2e asserts the reason on the process's error
output and that nothing was started, not the box, which Playwright cannot read; the text is not
translated.

Build note (lpw-12): Correction to the note on the host's address: the shell writes the address
nowhere and gives it to no page, but spacetimedb-standalone logs it (Starting SpacetimeDB listening
on …) in <world>/data/logs/ and carries it in its command line, so a program on the machine can read
it there. docs/DECISIONS.md "The host gate is the only door to a bundled host" states the limit;
monster-realm#1090 has the same correction as a comment.

Build note (lpw-12): lpw-12.7 measured the memory budget (330 MiB, peak since the server started)
with no world created, because the app creates none: 148.7 MiB. The budget includes creation. A
check by this slice's verifier, not by the method of docs/local-play.md section 7: publishing the
module to a 2.16.1 host confined to two threads peaked at 241 to 248 MiB (3 runs), and on an
unconfined host at 398 to 421 MiB (11 runs). lpw-13 creates worlds under the app and is the slice to
measure that peak on the profile against 330 MiB.

Build note (lpw-12): The verifier found the e2e of lpw-12.5 (a host a killed shell left behind)
failing about 1 run in 17: on Linux a process that is exiting loses its /proc/<pid>/exe link while
its other threads still hold its files, so the old host read as gone while it held the lock on the
data directory. identifyProcess now waits out a process that procExiting(stat) says is exiting
(PF_EXITING, or a zombie main thread with more than one thread). After the change the test passed 60
of 60 repeats.

Build note (lpw-12): The contract's --listen-addr 127.0.0.1:<internal port> is built as a loopback
address drawn at random from 127.0.0.0/8 (127.0.0.1 on macOS, which routes no other) with a port the
system chose, both new at every open and written nowhere, so a page in the player's browser cannot
name the host's own listener. Whether that is enough against a page that scans is the open question
of monster-realm#1090. The child is confirmed by comparing GET /v1/identity/public-key on that
address with the world's keys/id_ecdsa.pub.

### lpw-13 — worlds: create, list, open, upgrade and delete

type: feature · tier: hard
touches: desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/publish.ts, desktop/electron/src/publish.test.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/main.ts, desktop/electron/src/channels.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/launcherPreload.ts, desktop/electron/build.mjs, desktop/launcher/index.html, desktop/launcher/src/worldList.ts, desktop/launcher/src/worldList.test.ts, desktop/launcher/src/main.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/style.css, desktop/e2e/worlds.spec.ts, desktop/e2e/host.spec.ts, desktop/e2e/shell.spec.ts, desktop/package.json, justfile, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-12, lpw-4, lpw-9]

- Residuals: R-sr-4b-NOTE505D57 (the shell's publish path).
- Decisions: `decision-defaulted:world-owner-credential=shell-held-never-in-page`, `decision-defaulted:world-upgrade-backup=copy-before-publish`, `decision-defaulted:publish-reseed=owner-sync-after-every-publish`.
- Contract: one world is one database with its own directory (data, keys, owner token, port, module hash). `publish.ts` talks to the host directly on its internal port, never through the gate: `POST /v1/identity` once at creation for the owner token, `PUT /v1/database/<db>` with the module wasm the build embeds, then `sync_content` as the owner. It never requests data deletion. On Windows the token file's permissions are an ACL for the user alone.

- **lpw-13.1:** WHEN the player creates a world, THE SYSTEM SHALL create its directory, publish the module the build embeds into a new database, keep the owner token in the world's directory readable by the user alone, and admit the shell's own player through `set_world_access`.

- **lpw-13.2:** WHEN the shell builds a page or writes a backup copy, THE SYSTEM SHALL put the owner token in neither.

- **lpw-13.3:** WHEN the world list is shown, THE SYSTEM SHALL list every world directory with its name and last-played time, navigable with the arrow keys, Enter to open and Escape to close.

- **lpw-13.4:** WHEN the player opens a world whose recorded module hash differs from the module the build embeds, THE SYSTEM SHALL copy the world's data, publish the embedded module over the data, call `sync_content` as the owner and open it.

- **lpw-13.5:** WHEN that publish or `sync_content` is refused, or the shell dies between the copy and a finished upgrade, THE SYSTEM SHALL restore the copied data and old module on the next open and tell the player this build cannot open the world.

- **lpw-13.6:** WHEN the player deletes a world after confirming, THE SYSTEM SHALL stop its host and remove its directory and its backup copy, and no other world's directory SHALL change.
- DoD: lpw-13.1 to lpw-13.6 green; `just desktop-test` and `just desktop-e2e` green.

Build note (lpw-13): R-lpw-12-NOTED9C1A2 is met in the Electron app: `chromiumRefusesPort`
(`desktop/electron/src/worlds.ts`) holds Chromium's restricted ports, a new world's port is drawn
until it is none of them, and `--mr-world` refuses a directory whose `world.json` names one. The
gate's own `parseWorld` is unchanged (`hostGate.ts` is outside this slice's files): it still accepts
any port from 1024 to 65535, and the two callers that open a world check the port before it.

Build note (lpw-13): R-lpw-12-NOTEE015BA is measured: a host that creates a world under the app (the
app publishes the module, calls `sync_content` and admits its player) peaked at 248.6, 257.1 and
252.8 MiB in three runs on the section 7 profile (host on two threads, 2 GiB, no swap), median 252.8
against the 330 MiB budget: within. Raw rows: `$MEM/gates/lpw-13.night/raw/C1.json` to `C3.json`;
the record is docs/local-play.md section 4 and section 7. The module was the `open_join` build; the
`world` build a packaged app embeds was not measured, and the two differ by one cargo feature.

Build note (lpw-13): R-sr-4b-NOTE505D57 holds for the shell's publish path: `worldSteps` calls
`sync_content` as the owner after the publish that creates a world and after the publish that
upgrades one, and records the module hash only after that call answered. A refused `sync_content` on
an upgrade leaves `upgrading` in `state.json`, so the next open puts the copy back.

Build note (lpw-13): The contract's publish is one request; the built one differs in three ways. (1)
An upgrade is two requests: `POST /v1/database/<db>/pre_publish` for the host's plan, then `PUT
/v1/database/<db>?policy=BreakClients&token=<plan token>`. The host answers a bare `PUT` over
existing data with a refusal when the change disconnects clients, and the plan request is where a
change the host cannot make by itself is refused before anything is written. (2) `POST /v1/identity`
runs once at creation for the owner token, as the contract says, and every later owner session
presents that stored token; before it does, the host must prove it holds the world's key by issuing
a fresh identity token that the world's public key verifies (docs/DECISIONS.md, 'The owner token
goes only to a host that proved it holds the world's key'). (3) The plan token is printed by host
2.16.1 with leading zeros dropped: 2 of 33 databases had 63 digits, and the app accepts 1 to 64 hex
digits. No request carries a delete-data flag.

Build note (lpw-13): lpw-13.5 as built: the upgrade's steps are copy (no host running), write
`upgrading` (host up), publish, `sync_content`, write the new hash. A death at or after the
`upgrading` write restores the copy on the next open, refuses that open with 'this build cannot open
this world', and the open after it tries the upgrade again. A death after the copy and before the
`upgrading` write changes nothing in the world: the data is still paired with its old module, so the
next open copies again and upgrades, with no restore and no message. The criterion's 'between the
copy and a finished upgrade' reads as covering that window too; nothing was written to the data
inside it. The kill sweep is a unit test over a fake host (every file step and every request); the
e2e writes the files a death leaves rather than killing a shell mid-upgrade.

Build note (lpw-13): lpw-13.1's admission as built: the main process reads token-shaped values from
the game page's own storage (keys that hold the world's database name), keeps only one the world's
key signed, and as the owner calls `set_world_access(Open, [that identity])`. It always names the
rule `Open`, because the app has no other rule yet. Once lpw-14 gives a world Password or Allowlist,
this call would reset the rule at every open: lpw-14 must make it carry the rule in force. Admission
also trusts any world-signed token in the page's storage, which is the page's own player today.

Build note (lpw-13): What ran and what did not. The Electron e2e ran on Linux only: the Windows ACL
(`icacls`), the absence of `O_NOFOLLOW` on Windows, and macOS never ran. `just desktop-build world`
(the `world` artefact embedded in the app) was never executed; every run embedded the `open_join`
build. The e2e's upgrade republishes the same wasm under a changed recorded hash, so an upgrade
between two different real modules ran only in a probe. Durability across power loss is unverified:
the tests simulate a process death, not a lost write. `main.ts` has no unit suite, so the order
'stop the host, then remove' on delete is held by the e2e alone.

Build note (lpw-13): On a `world` build the Electron app has no sign-in (acs-12), so its player can
create, list, open, upgrade and delete a world, connect to it and read it, and every play reducer
answers `ownership required`. The module's ownership rule is unchanged. `just desktop-build` with no
module embeds none; that app lists and deletes its worlds and refuses to create or open one from the
list. No recipe places the host binary at `desktop/electron/dist/host/`: the e2e links the installed
one there, and a packaged app has none until a packaging slice ships it (lpw-12 recorded this).

Build note (lpw-13): Left as they are, all needing the player's own user account: a
`<userData>/world-backups` that is itself a link is followed; a world directory swapped for a link
during a delete has `state.json` removed in the link's target; a `spacetime.pid` naming a process id
since reused by another `spacetimedb-standalone` of the same user refuses the open and the delete
with a message naming it; a recorded process the system cannot identify is treated as no host
running, because refusing would lock every world whose stale record names a reused id. A program on
the machine can take a world's port before the host does (the gate takes it first while the app
runs; monster-realm#1090), and the host's proof carries no nonce: it is a token issued within five
seconds on a pinned connection.

Build note (lpw-13): Not built here: `set_world_names` at start (the names a world answers to come
with lpw-18's certificate). Creating a world also opens it. A world's directory copied by hand to
another name or machine is unsupported: its identifier, database name and backup are tied to the
directory it was created in. The CI `desktop` job runs `just desktop-test` and `just desktop-e2e`
for both shells (.github/workflows/ci.yml), so it now builds the `open_join` module there; the
slice's brief said CI does not run the desktop e2e.

Build note (lpw-13): docs/refactors/desktop-shells.md describes the launcher as the address form
alone, and this slice's files do not include it: lines 29-30 and 187-197 (the launcher page calls
one function, `openWorld`; 'the shell's process stores no world in this plan'), line 227 (the
launcher bridge is `openWorld` alone) and line 287 ('One spec, `desktop/e2e/shell.spec.ts`'). Under
Electron the launcher page also lists the app's worlds and calls `worlds.list`, `create`, `open` and
`remove`, the app stores its worlds, and `desktop/e2e/host.spec.ts` and `worlds.spec.ts` run against
Electron only. Two code comments (`desktop/electron/src/host.ts:6`, `hostGate.ts:6-7`) cite the
gate's decision by the first half of its title.

### lpw-18 — the friends-server transport: a per-world certificate, TLS at the gate, pinned invites

type: feature · tier: hard
touches: desktop/electron/src/worldCert.ts, desktop/electron/src/worldCert.test.ts, desktop/electron/src/tlsPin.ts, desktop/electron/src/tlsPin.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/publish.ts, desktop/electron/src/publish.test.ts, desktop/electron/src/main.ts, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/windows.ts, desktop/electron/src/windows.test.ts, desktop/launcher/index.html, desktop/launcher/src/addressForm.ts, desktop/launcher/src/addressForm.test.ts, desktop/launcher/src/worldEntry.ts, desktop/launcher/src/worldEntry.test.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/main.ts, desktop/shell-core/src/**, desktop/shell-core/tests/**, desktop/shell-core/vectors/**, desktop/shell-core-wasm/src/lib.rs, desktop/tauri/src-tauri/src/**, desktop/tauri/src-tauri/tests/**, desktop/e2e/tls.spec.ts, desktop/e2e/host.spec.ts, desktop/e2e/worlds.spec.ts, desktop/e2e/shell.spec.ts, desktop/package.json, client/src/net/shellDocument.ts, client/src/net/shellDocument.test.ts, client/src/net/connectionConfig.ts, client/src/net/connectionConfig.test.ts, client/src/net/authToken.ts, client/src/net/authToken.test.ts, client/src/main.claimCode.test.ts, client/src/net/worldTicket.ts, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-13]

- Decision: the operator's transport rule (monster-realm#821, 2026-11-16; game `docs/DECISIONS.md` "Private servers carry their own encryption…").
- Contract: `worldCert.ts` makes one key pair and self-signed certificate per world, kept in the world's directory (readable by the user alone, kept across restarts and upgrades, in the world's backup copy so a restore keeps every friend's pin). The fingerprint is the SHA-256 of the certificate's public key (SPKI), printed in a form the invite and the address form share. Beyond loopback the gate ends TLS with that certificate and forwards to the host on loopback; it also serves the client's built page and a shell document naming itself, so a browser joiner loads the page and its `wss:` from one origin. The shell document gains an optional `connection.fingerprint`; the shell pins it for every connection its window makes (`tlsPin.ts`, through Electron's session certificate check). The client's reconnect key for a target with a fingerprint is `(fingerprint, db)`; without one it stays `(uri, db)` (the `storageKey` derivation, one function in `authToken.ts`).

- **lpw-18.1:** WHEN a world is created, THE SYSTEM SHALL create its key pair and certificate, and WHEN the world is restarted, upgraded, or restored from its backup copy, THE SYSTEM SHALL serve the same certificate.

- **lpw-18.2:** WHEN the gate listens beyond loopback, THE SYSTEM SHALL accept only TLS with the world's certificate on that interface and refuse a plaintext connection.

- **lpw-18.3:** WHEN the shell connects to a target whose shell document carries a fingerprint, THE SYSTEM SHALL complete the connection only if the server's certificate matches it, refuse a mismatch with a named error even when a certificate authority would accept that certificate, and open no WebSocket on a refused connection.

- **lpw-18.4:** WHEN a shell document names a `ws:` uri whose host is not a loopback address, THE CLIENT SHALL refuse the document with a named error and open no connection.

- **lpw-18.5:** WHEN a shell document names a `wss:` uri with no fingerprint, THE CLIENT SHALL connect under the platform's ordinary certificate checks (the registered-domain case).

- **lpw-18.6:** WHEN a pinned target's address changes and its certificate does not, THE CLIENT SHALL resume the identity stored for `(fingerprint, db)`.

- **lpw-18.7:** WHEN a browser loads the client page from the gate over `https:`, THE SYSTEM SHALL serve the page and a shell document whose `uri` is the gate's own `wss:` origin, and the joiner SHALL play without any other origin.
- **lpw-18.8:** WHEN the gate serves the page or any asset, THE SYSTEM SHALL send `Cache-Control: no-store` and a content security policy holding `worker-src blob:` and no other worker source; in the e2e, `navigator.serviceWorker.register` rejects, `getRegistrations()` is empty and a reload after the gate stops loads nothing (lpw-35.6).
- Supervisor (2026-12-25, `decision-defaulted:lpw-18-worker-src=blob-only`): lpw-18.8 said `worker-src
  'none'`. lpw-44 measured that the unchanged client never connects under it (PixiJS's texture worker
  is a `blob:` worker; R-lpw-44-NOTEE3A4E5), so it could not hold together with lpw-18.7. It now says
  `worker-src blob:`, what the shells' game policy already sends. The property lpw-35.6 asks for is
  unchanged and still tested: a service worker's script must be an `http(s)` address, which `blob:`
  does not admit, so `register` rejects.
- Supervisor (2026-12-25): `touches:` restated for the layout lpw-44, lpw-12 and lpw-13 built. The
  shell document of a typed address and the game policy are written by `desktop/shell-core`, which the
  Tauri app links too, so those files are in it: a shell that enforces no pin refuses a document or an
  invite that carries a fingerprint, and never connects without the check.
- Supervisor (2026-12-25): the module and the client already hold parts of the contract (lpw-23,
  lpw-24): the client's `connection.fingerprint` field, 1 to 128 characters of `[A-Za-z0-9_-]`, and the
  `spki:<fingerprint>/<db>` world name. The printed fingerprint fits that shape.
- Supervisor (2026-12-25, `decision-defaulted:lpw-18-touches=grant-both`, monster-realm#1093):
  `touches:` gains two files, one token each. `client/src/main.claimCode.test.ts`: the second
  fixture's `ws://bravo.example:5050/` becomes `wss:`, because lpw-18.4 refuses the old address; the
  case tests storage keys per target, not the transport, and no assertion changes.
  `client/src/net/worldTicket.ts`: `isLoopback` is exported, so the loopback rule has one copy.
  `mr-touches` refused both only because it reads at most 100 files of a PR and monster-realm#1088
  changes 163; the full list holds neither.
- Operator ruling monster-realm#833: lpw-18.7's browser joiner plays on an enforcing build once lpw-19's design is built; until then only on a build that does not enforce ownership.
- DoD: lpw-18.1 to lpw-18.8 green; `just desktop-test`, `just desktop-e2e` and `just ci` green.

Build note (lpw-18): A pinned world's game window runs in its pin's own Electron session partition
(Electron caches a certificate verdict per certificate and host name and a new verify proc does not
clear it, measured on 45.8.2), so the page's localStorage is that partition's: key bindings
(mr.controls) and text size (mr.display) start from their defaults in each pinned world and a change
made there stays there. Follow-up: the shell carries the player's settings into a pinned world's
storage, or the client keeps them through a shell port.

Build note (lpw-18): createAuthTokenGate reads the pinned fingerprint from the page's own shell
document (readShellDocument(host) resolved again) because its caller connection.ts takes its options
from client/src/main.ts, which monster-realm#1088 holds. Follow-up once #1088 merges: main.ts passes
WORLD_FINGERPRINT and DESKTOP_SHELL through connect() to the gate and the second read of the
document goes.

Build note (lpw-18): mr-touches widen refuses every path of every slice while an open PR changes
more than 100 files: it reads the PR's files from 'gh pr list --json files', which returns at most
100, and treats a shorter list than changedFiles as 'undeclared = colliding'. monster-realm#1088
changes 163 files, so lpw-18 was refused client/src/net/worldTicket.ts and
client/src/main.claimCode.test.ts, neither of which is in #1088 (gh api --paginate
repos/mdrewt/monster-realm/pulls/1088/files lists all 163). Asked of the operator in
monster-realm#1093.

Build note (lpw-18): For lpw-14, which opens a world to friends: (1) host.ts keeps the gate it
starts to itself, so nothing can reach HostGate.listenBeyond; the open-to-friends step needs it
handed out with the world's certificate (ensureWorldCert) and the client bundle's file list. (2) The
TLS listener takes one request per connection and answers every page file no-store, so a browser
joiner opens a TLS connection per asset: lpw-14.3's connection limit must count that, or the page
will not load under a small cap. (3) A refusal of ensureWorldCert is said on stderr only and the
world still opens for its owner; open-to-friends must show it and stop. (4) set_world_names replaces
the whole set, and the shell sends ['spki:<fingerprint>/<db>'] once per certificate, remembered in
<world>/tls/named; a slice that adds a dns: name must send both and change what that record means.
(5) Time limits on the listener are 10 s each for the handshake, the request head and a page reader
that takes nothing; none is configurable.

Build note (lpw-18): lpw-18.1 and the contract say the certificate is in the world's backup copy. As
built it is not: the key and certificate are in <world>/tls/, beside data/, and lpw-13's copy stays
data/ alone, so the copy never holds the private key (as it never holds the owner token) and a
restore, which replaces data/ only, leaves the pair as it was. The same certificate is served after
a restart, an upgrade and a restore (worlds.spec.ts [lpw-18.1]). A world lpw-13 created gets its
pair at its next open, before its host starts. A world opened with --mr-world (unlisted,
development) gets none. A copy of the whole world directory made by hand does hold the key.

Build note (lpw-18): A pinned window's session partition refuses every TLS host that does not show
the pinned key, so a page in it reaches no other https: origin (an account service, a sign-in page).
Whatever a pinned world's page must fetch from another origin has to go through the shell's main
process or the default session. Also keyed on (uri, db) and not on the fingerprint, so they do not
follow a pinned server to a new address: the claim code, the nudge state and the target-kind marker.

Build note (lpw-18): The gate's loopback listener (lpw-12) lets Node answer three requests by
itself: one with no Host (400), one with Expect: 100-continue (100 Continue) and one with another
Expect (417), none through gateAnswer. lpw-18's TLS listener refuses the first itself and drops the
other two (requireHostHeader: false, checkContinue, checkExpectation); the loopback listener was
left as lpw-12 tested it. Reachable from this machine's processes only.

Build note (lpw-18): docs/PLAYTEST.md (about lines 40 and 52) and
docs/local-play-transport-security.md (lines 453, 458, 510) say the wss: transport or the gate is
not built. Both files are outside lpw-18's touches and the widen is refused (monster-realm#1093).
After lpw-18 the Electron shell's gate has the TLS listener and no shipped path opens it, so a
hand-started playtest server still has no encrypted route: the guidance is right and the wording
'not built' is stale. lpw-14, which opens the listener, changes what those pages should say.

Build note (lpw-18): One loopback rule: `client/src/net/worldTicket.ts` exports `isLoopback` and
`client/src/net/connectionConfig.ts` imports it for the `ws:` rule (R-lpw-18-NOTE09ADEE, fixed in
monster-realm#1094). That export and the DOC_B fixture's `ws:` to `wss:` in
`client/src/main.claimCode.test.ts` were made under `decision-defaulted:lpw-18-touches=grant-both`;
monster-realm#1093 was never answered.

Build note (lpw-18): The client's ws: rule (client/src/net/connectionConfig.ts isLoopbackHost) is a
second copy of worldTicket.ts's isLoopback: mr-touches refused the widen to export the one in
worldTicket.ts (monster-realm#1093). A test in connectionConfig.test.ts holds the two to one answer
over a host table and any IPv4 address. Export one and delete the copy once worldTicket.ts can be
edited.

Build note (lpw-18): Note n4 is done in this slice (monster-realm#1094 at 378a52ce) and its row
R-lpw-18-NOTE09ADEE is closed as fixed: client/src/net/worldTicket.ts exports isLoopback,
client/src/net/connectionConfig.ts imports it, and the isLoopbackHost copy is gone. The two
one-token edits outside the launch touches (that export, and the DOC_B fixture's ws: to wss: in
client/src/main.claimCode.test.ts) were made under decision-defaulted:lpw-18-touches=grant-both
while monster-realm#1093 was unanswered. When folding, drop n4's last sentence: nothing is left to
do for it.

### lpw-14 — open a world to friends, and close it again

type: feature · tier: hard
touches: desktop/electron/src/openToFriends.ts, desktop/electron/src/openToFriends.test.ts, desktop/electron/src/worldDoor.ts, desktop/electron/src/worldDoor.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/publish.ts, desktop/electron/src/publish.test.ts, desktop/electron/src/worldCert.ts, desktop/electron/src/worldCert.test.ts, desktop/electron/src/tlsPin.ts, desktop/electron/src/tlsPin.test.ts, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/main.ts, desktop/electron/src/channels.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/launcherPreload.ts, desktop/launcher/src/worldSettings.ts, desktop/launcher/src/worldSettings.test.ts, desktop/launcher/src/worldList.ts, desktop/launcher/src/worldList.test.ts, desktop/launcher/src/addressForm.ts, desktop/launcher/src/addressForm.test.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/main.ts, desktop/launcher/src/style.css, desktop/launcher/index.html, desktop/shell-core-wasm/src/lib.rs, desktop/shell-core-wasm/Cargo.toml, Cargo.lock, desktop/e2e/friends.spec.ts, desktop/e2e/tls.spec.ts, desktop/e2e/worlds.spec.ts, desktop/package.json, docs/local-play.md, docs/local-play-transport-security.md, docs/PLAYTEST.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-18, lpw-9, lpw-23]

- Residuals: R-lpg-0-ISSUERFETCH (friends half), R-lpw-18-NOTEAA7DB8, R-lpw-18-NOTE0C0D81, R-lpw-13-NOTEBCD942, R-lpw-20-NOTEF5E4AE, R-lpw-9-REFUSEDJOIN (the desktop shell's half).
- Decisions: `decision-defaulted:invite-link=copyable-text-no-url-handler`, `decision-defaulted:world-access-default=open-until-opened-to-friends`.
- Contract: opening makes the gate (lpw-12) listen on the chosen interface as well, with the same route allow-list and issuer rule; beyond loopback it serves only TLS with the world's certificate (lpw-18), and the `Origin` rule admits a joiner's page served by the gate itself or the app's own scheme. The host stays on loopback. Joiners use kind `private`.

- Operator ruling monster-realm#840: the gate checks the world password itself (lpw-20 takes it out of the module). It keeps an Argon2id salt and hash in the world's directory with the owner credential's permissions, never in a backup copy's readable part or a log, counts wrong attempts by source address and by identity (five in ten minutes, as lpw-9.3), and on the right password admits the joiner through the owner's `set_world_access` admission.

- **lpw-14.1:** WHEN the player asks to open a world whose rule is still the default `Open`, THE SYSTEM SHALL ask the host to choose `Open` or `Password` first and open nothing until they do.

- **lpw-14.2:** WHEN the player opens a world to friends, THE SYSTEM SHALL accept joiners on the chosen interface under lpw-9's rule, and each joiner's character SHALL be their own in that world.

- **lpw-14.3:** WHEN the gate listens beyond loopback, THE SYSTEM SHALL hold at most 32 upgraded connections in all and 4 from one address, SHALL bound the connections that are not upgraded by limits of their own under which a browser still loads the whole client page, and SHALL close a connection that has sent no whole request head within 10 seconds of its handshake.

- **lpw-14.4:** WHEN the player closes the world to friends, THE SYSTEM SHALL stop listening beyond loopback and close every connection that came in that way, upgraded WebSockets included, while the host's own player keeps playing.

- **lpw-14.5:** WHEN a player copies the invite, THE SYSTEM SHALL produce the world's `wss:` `uri`, `db` and certificate fingerprint as text that lpw-11's address form accepts as kind `private`.

- **lpw-14.6:** WHEN a joiner gives the gate's door the world's password, THE SYSTEM SHALL admit that identity without any call to the module that carries the password or a value derived from it, and WHEN the password is wrong SHALL admit nobody, write nothing to the world's database and refuse that identity and that address after five wrong attempts in ten minutes.
- **lpw-14.7:** WHEN a joiner the world has not admitted gives the door a ticket, THE SYSTEM SHALL relay it once through the owner's `check_account_for` (lpw-23) and SHALL keep and log neither the ticket nor the answer's handle.
- **lpw-14.8:** WHEN the shell opens a world again or admits an identity, THE SYSTEM SHALL name the access rule in force in its `set_world_access` call, and SHALL send the calls that change the rule and the calls that admit one at a time, so that neither resets the other's rule.
- **lpw-14.9:** WHEN the world has no usable certificate, THE SYSTEM SHALL tell the player why it cannot be opened to friends and SHALL listen on no interface beyond loopback.
- **lpw-14.10:** WHEN a player joins a world whose rule is `Password` through the desktop shell and has not been admitted, THE SYSTEM SHALL ask for the world's password before the game connects, and SHALL say so when the password is wrong or attempts are refused.
- Supervisor (2026-12-25): `touches:` restated for the layout lpw-44, lpw-12, lpw-13 and lpw-18 built.
  `client/src/` is not in it: `client/src/main.ts` is held by monster-realm#1088, so the password is asked for
  by the shell. A browser joiner's own prompt for it is not built here: file it as a follow-up.
- Supervisor (2026-12-25, `decision-defaulted:friends-connection-caps=upgraded-32-and-4-others-apart`):
  lpw-14.3 counted every connection. lpw-18's listener answers one request a connection and keeps no
  asset, so a page load opens a connection for each file, and a cap of 4 from one address would
  refuse part of it. The caps now count upgraded connections; the build picks the
  other limits and proves them with a browser's page load and with a flood from one address.
- Supervisor (2026-12-25): the password's hash. Electron 45.8.2 has `crypto.argon2` and answers it
  with "Argon2 algorithm not supported" (its crypto is BoringSSL; run with the app's own binary), so
  the Argon2id hash comes from Rust through `desktop/shell-core-wasm`, which is why that crate and
  `Cargo.lock` are in `touches:`. Tests that run under plain Node do not show this.
- Supervisor (2026-12-25): where it lands. The door (the password check, the attempt counts, the ticket
  relay) is a module of its own, `worldDoor.ts`, and opening and closing is `openToFriends.ts`;
  `hostGate.ts` and `main.ts` gain a call to each, not a body.
- Supervisor (2026-12-25): R-lpw-8-RELAYRIG (the relay run over two gated hosts) is not this slice's: it
  stays an open residual, and no criterion here asks for it.
- DoD: lpw-14.1 to lpw-14.10 green; the milestone's one e2e flow (create, play, quit, reopen, open to a friend, the friend joins, close) green in `desktop/e2e/friends.spec.ts`.

Build note (lpw-14): A browser that loads the client page from a world opened to friends under
Password is never asked for the password: the page connects and the module refuses it. The shell's
own joiner asks (addressForm). The door answers a cross-origin or preflighted request 404 and sends
no CORS headers, and client/src was outside lpw-14's touches. Needed: a prompt in the client when a
private world's door answers 401 password-required, posting to /v1/door same-origin with the page's
reconnect token, and storing a token the door gives.

Build note (lpw-14): The app offers Open and Password only. The door relays a ticket once through
check_account_for (lpw-14.7: unit tests at the door, at publish.checkAccountFor and at doorOwner;
the real host's answer to the call was probed at plan time), but the shell has no source of tickets
and no Allowlist setting, so no end-to-end run relays one. Needed: the Allowlist choice in
worldSettings, a ticket from the joiner's signed-in shell, and an e2e that relays it through a real
host.

Build note (lpw-14): Closing a world to friends ends every connection that came through the open
listener, but nothing closes one identity's connections when its admission is withdrawn, and
changing the password removes nobody the module already admitted. docs/local-play.md section 3 lists
this as not built.

Build note (lpw-14): Red-team, lpw-14: (1) a page-file answer beyond loopback has an idle limit (30
s per 64 KiB) and no whole-answer limit, so four addresses reading slowly can hold all 64 plain
places, which also keeps knocks at the door out; (2) the door's owner lookups have no rate limit: a
holder of more than 256 valid world tokens can cycle the admitted cache and keep the four owner-call
places busy, and a friend's right password then gets 503 busy after its attempt was counted, five of
which lock that friend out for ten minutes. Both need someone on the reachable network.

Build note (lpw-14): A world closed to friends by closing its friends window cannot be opened to
them again until it is started again: the launcher that stays beside a world is that start's friends
window, and a launcher opened later is refused (NO_FRIENDS_WINDOW). The knock's hidden window
(mr://app/door in the pinned partition) is a BrowserWindow the e2e driver's window filters can see
while a knock is in flight. The door is asked only for an entry that carries a fingerprint. A host
behind a router has no way to name a public address in the invite: lanAddresses lists the computer's
own IPv4 addresses.

Build note (lpw-14): structure: desktop/electron/src/hostGate.ts :: listenBeyond — the listener's
option checks, the connection counts and their release, the handshake and head timers, the door body
read, and the listener's lifecycle

Build note (lpw-14): The desktop-e2e recipe pastes its arguments into a shell script: a -g pattern
holding a space is split and one holding parentheses is a syntax error, so a title pattern must use
dots (-g 'whose.friends.window').

### lpw-19 — a browser binds a friends server it reached by address (design)

type: design · tier: hard
touches: docs/local-play.md
after: [lpw-8]

- Residuals: R-lpw-8-BROWSERBIND.
- Operator ruling monster-realm#833 (2026-11-22): a player with no desktop build joins a friend's
  cloud server from a browser by its address, a static IP address included, with security kept.
  Fork (c) of the access design binds only from the desktop shell, because a page a world's gate
  serves may be the hostile host's code and must never hold a login token. The design to judge,
  over at least two alternatives: the page sends the browser to the account service's own origin,
  the player signs in there, and the service returns only an attestation whose `aud` it derives
  from the address it returns to. lpw-8's note lists the checks for a domain server (WHATWG parse,
  `https:` only, no user-info, one fixed return path, the database inside the signed name, a state
  value the page made, a scrubbed fragment, `frame-ancestors 'none'`, no cookie as a way into the
  attest route, consent each time with the server's name shown, the return address kept out of
  access logs). The open question is what names a server reached by IP address: a browser has no
  trustworthy name for a self-signed certificate, so the candidates are a publicly trusted
  certificate for the IP address (the gate or the standalone server obtains and renews one) named
  as an address, and a name the account service issues for the server's own key.

- **lpw-19.1:** WHEN the design is recorded, THE SYSTEM SHALL name in `docs/local-play.md` §3 how a browser joiner of a friends server at a domain name and at a bare IP address obtains an attestation, what the attestation's `aud` is in each case and what authenticated it, the rejected alternatives, and the test that proves each.

- **lpw-19.2:** WHEN the design is recorded, THE SYSTEM SHALL show that a page a hostile host's gate serves never holds a login token the official server accepts, and that the relay of fork (c) stays closed for a browser joiner by relay, by proxy and by an address that changes hands.

- **lpw-19.3:** WHEN the design is recorded, THE SYSTEM SHALL list the changes it makes to lpw-15's client bind flow, lpw-17, lpw-18.7, acs-3's route and the world's names, and state what a joiner at a server whose address has no publicly trusted certificate is shown.
- DoD: the record, a `docs/DECISIONS.md` update of "An attestation names the server as the player's own software authenticated it" (the desktop-only default is overruled), and the slices that build it named in this spec by a note.

Build note (lpw-19): The browser bind design (game docs/local-play.md section 3, 'A browser binds a
friends server it reached by address') leaves two cases open when a server's address changes hands,
both stated in its attack table. (1) The past holder: a browser that loaded an earlier server's page
at the same address and port can still run that page's service worker or cached pages, which act as
the new server's page (measured in Chromium 149: the worker answered the navigation to /bind-return
and read the fragment with no request reaching the new server). The design's only mitigation is a
random public port per world. (2) The new holder: a world that moved and still runs, configured for
its old address and holding an unexpired certificate for it, keeps listing the ip: name for up to
160 hours (longer while the new holder forwards the certificate authority's validation to it), and
the new holder can bind its own identity there under a visiting player's account. Three ways to
tighten, none designed: the standalone server asks a party outside its network which address its
connections come from and drops the name on a mismatch; it watches the certificate-transparency logs
for a certificate for its address that it did not order; or we operate a DNS zone and certificate
broker that give each server a name derived from its key (alternative G2, scored 54 against the
chosen 61), which closes both cases and the certificate warning as well, at the cost of an always-on
service whose compromise reaches every browser joiner. A domain name that changes hands has case (2)
for its certificate's whole life, for the shell's unpinned dns: path too.

Build note (lpw-19): Ruling monster-realm#833 has a player join a friends server from a public
computer. Two things specified before it do not fit that case, and the browser bind design (game
docs/local-play.md section 3) states both without changing them. (1) lpw-2 keeps a private world's
anonymous token in the origin's localStorage
(decision-defaulted:local-private-reconnect-token=device-storage), so the next person at that
browser resumes the player until the site's data is cleared; the spec's 'Device-kept tokens' risk
says a shared machine is out of scope. A gate-served page needs at least a way to play without
keeping the token, or to clear it on leaving. (2) A world identity is that token, so a player who
joins from another browser is a new identity with a new character, bound to the same account:
nothing carries a character between the desktop app and a browser, or between two browsers. If a
browser joiner is meant to play their own character, a world needs a way to hand a bound account its
existing identity's player, which no slice designs.

Build note (lpw-19): lpw-19's design (game docs/local-play.md section 3, 'A browser binds a friends
server it reached by address') is built by these slices; its last table has the detail for each. (1)
A NEW M-account-service slice, after acs-3 (merged), not blocked: POST /bind, the consent page and
POST /bind/redeem beside POST /attest, the name derivation with its public-suffix and address-block
snapshots, one limiter shared with /attest, a cap of its own, the local-dev loopback exception;
suggested files account-service/src/bind.ts, bindName.ts, bind.test.ts, bindName.test.ts, the
sign-in pages and request handler (one more cookie passed on), docs/account-service.md; it runs on
the dev sign-in now and on Steam once acs-10 lands (acs-10 gains a second return address). (2)
lpw-24 (already after: lpw-19): the bind route as a third attestation source for a private target on
the page's own origin, /bind-return handling, the two identity rules, the cannot-bind message, the
bind address as a build value for local and private targets; add client/e2e/browser-bind.spec.ts to
its touches and the two DECISIONS.md amendments the design names; lpw-24.1 becomes 'when the world
needs one, and once a day' for a gate-served page (a default put to the operator). (3) lpw-17: a
certificate for a public IP address over ACME (ip identifier, shortlived profile, the world's own
key), where lpw-17.5 has the self-signed certificate; ip: and dns: names by the design's rule; a
random public port per world by default. (4) lpw-18: lpw-18.7 excepts the account service during a
bind; the gate serves the client page at /bind-return, serves a browser a shell document that
carries the fingerprint exactly when its certificate is the self-signed one, and sends a referrer
policy that discloses its origin and a content security policy naming the account service. (5)
lpw-14: the gate's door for a browser joiner under Allowlist. (6) lpw-23: bind_world_account refuses
an attestation for another account over an existing binding. (7) R-lpw-8-RELAYRIG: the run over two
real hosts gains the browser rows of the design's attack table, over TLS under a test certificate
authority; it still has no slice.

Build note (lpw-19): Spec text the lpw-19 design changes or found wrong, for the fold. lpw-19: its
touches: lists docs/local-play.md alone while its DoD requires the docs/DECISIONS.md update (edited
as the doc set allows). lpw-15's contract 'in a browser it signs in to our issuer (acs-2's flow)'
does not hold for a page a gate serves: that page never signs in, it sends the browser to the
account service's bind route. lpw-18.7 'the joiner SHALL play without any other origin' excepts the
account service, by one navigation and one request during a bind. lpw-24.1 'before each join_game'
cannot hold for a page a gate serves, where each bind is a sign-in and a consent; the design's
default is when the world needs one and once a day. acs-3.5 (no world identifier and no nonce in a
log) extends to the bind route's return address, database, nonce and challenge, in logs and in the
database. The Sign-in design section's attacker is silent on two things the browser design writes
out: no browser-trusted certificate for an address the host does not control, and not on the network
path; and it adds that a player's browser may have loaded the hostile host's page before. The
Operator questions entry for monster-realm#833 says lpw-19 designs the browser flow 'extended to a
server reached by IP address'; the design does so only for an address with a publicly trusted
certificate, and a server under its self-signed certificate stays shell-only on an enforcing build.

Build note (lpw-19): Merge check for lpw-19 (operator's decision review, 2026-11-22): lpw-19.1's
alternatives must cover the shape Plex uses for home servers: the account service issues the server
a hostname pointing at its address and the server obtains an ordinary certificate for it. The record
states which certificate authority issues the certificates and how its per-domain rate limits are
met, and that the service can then obtain a certificate for any friends-server name and what that
means for fork (c). A record that does not weigh it goes back to its run.

### lpw-20 — the module never receives a world password

type: feature · tier: hard
touches: server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/privacy_enforcement_tests.rs, evals/baselines/client-callable-reducers.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/set_world_access_reducer.ts, client/src/module_bindings/admit_reducer.ts, docs/local-play.md, client/src/net/wireContract.json, game-core/src/lib.rs
after: [lpw-15]

- Residuals: R-lpw-9-COMMITLOG (the module half; lpw-14 builds the gate's check).
- Operator ruling monster-realm#840 (2026-11-22). Measured in lpw-9: the host's commit log keeps the arguments of every committed reducer call in the clear. Schema stays additive: `world_access`'s salt and hash columns stay and are written empty. Always-serial after lpw-15 (both edit `access.rs`).

- **lpw-20.1:** WHEN the owner sets the rule to `Password`, THE SYSTEM SHALL store the rule with no salt and no hash and admit only the owner and admitted identities, and no reducer the module declares SHALL take a password, a hash of one or a value derived from one as an argument.

- **lpw-20.2:** WHEN a world holds a salt and hash stored by an earlier module, THE SYSTEM SHALL clear them at the owner's next `set_world_access` and admit nobody by them meanwhile.

- **lpw-20.3:** WHEN an identity the owner admitted outright joins a `Password` world, THE SYSTEM SHALL admit it as lpw-9.5 does, and an identity never admitted SHALL be refused at connect and in every reducer as lpw-9.2 does.
- DoD: lpw-20.1 to lpw-20.3 green; `just ci` green, `bindings-drift` clean; `docs/DECISIONS.md` "The door records a wrong password and answers Ok…" rewritten to the gate's check.

Build note (lpw-20): lpw-20 as built, where the section is silent. (1) set_world_access(rule, admit)
stores world_access with an empty salt and hash under every rule; the reducer admit is removed with
its hashing and lockout; a Password world admits the owner and admission-row holders only.
admit_identity still deletes the admitted identity's world_admission_attempt row, and the cascade
still erases it. (2) PROTOCOL_VERSION 3 -> 4; MIN_CLIENT_PROTOCOL stays 1: no game client calls
set_world_access or admit (git log -S finds none ever did), and the protocol decision rules out
raising it for a change no older client reads. (3) client/src/net/wireContract.json does not exist
(lpw-25 unbuilt), so no entry was appended. (4) The no-password census (privacy_enforcement_tests.rs
mod reducer_arguments) cannot read the reducers from the native host's module definition, which
holds only the run_as trampoline; it describes each shipped reducer through the reducer macro's
FnInfo/Args and checks the client-callable list against the generated bindings (bindings-drift keeps
those current) and the scheduled list against the scheduled tables. The dev builds' reducers are
listed by hand. It is a tripwire for text arguments: a derived value could ride in a numeric or
Identity argument.

Build note (lpw-20): Stale text outside lpw-20's touches, left for a slice that holds the files:
ARCHITECTURE.md:164 names the admit reducer and the door in the access row;
server-module/src/schema.rs:1931-1933 (WorldAccess: the columns are the Argon2id salt and hash of
the host's password), :1952-1955 (world_admission_attempt cites the door and
ADMIT_MAX_WRONG_ATTEMPTS), :2220 (manifest basis: the next door call sweeps stale rows; no call
writes or sweeps them now, so a legacy row stays until its identity is admitted or erased), :2399
(world_access basis: 'password hash'); server-module/src/world_binding.rs:588 ('the door');
server-module/Cargo.toml:26-30 and Cargo.lock keep argon2, which nothing uses, under a comment
naming the world password; server-module/proptest-regressions/access_tests.txt seeds a proptest
lpw-20 deleted.

Build note (lpw-20): For lpw-14 (and lpw-32): set_world_access sets the rule and admits in one call,
so the gate's admission names the rule in force; an owner rule change landing between the gate's
read and its call is overwritten, and as a rule change it carries over every live session the newer
rule admitted. lpw-14's touches are desktop/ only, so the remedy (an owner-only admit-only reducer,
or an expected-rule argument refused on mismatch) needs a slice that holds
server-module/src/access.rs. Separately, world_admission_attempt is written by nothing after lpw-20
(rows are only deleted, at admission and at the cascade); lpw-32's removal list names world_access's
salt and hash columns but not this table.

### lpw-15 — every player binds a world once with an attestation; ownership and the allowlist

type: feature · tier: hard
touches: server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/schema.rs, server-module/src/lib.rs, server-module/src/accounts.rs, server-module/src/privacy.rs, server-module/Cargo.toml, Cargo.lock, server-module/src/accounts_tests.rs, server-module/src/native_host_tests.rs, server-module/src/privacy_enforcement_tests.rs, evals/baselines/table-schemas.json, evals/baselines/client-callable-reducers.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/bind_world_account_reducer.ts, client/src/net/attestation.ts, client/src/net/attestation.test.ts, client/src/net/oidc.ts, client/src/net/oidc.test.ts, client/src/main.targetKindGate.test.ts, client/src/ui/profileView.ts, client/src/ui/profileView.test.ts, client/src/ui/screens/profileScreen.ts, client/src/ui/screens/profileScreen.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts, client/src/main.ts, client/src/main.worldBinding.test.ts
after: [lpw-9, lpw-7, acs-3, acs-6, acs-7]

- Residuals: R-lpg-0-ATTESTRELAY (closes it with the hostile-host rig).
- Decision: `decision-defaulted:private-server-idp-unreachable=accept-seen-refuse-new`.
- Schema change (always-serial, after lpw-9): a private `world_binding` table (identity, account subject, bound at; `Erase` at the deletion cascade and included in the player's data export) and a private nonce table (one outstanding nonce per identity, from `ctx.rng()`, expiring in minutes), the reducer `bind_world_account(attestation)`, and `Allowlist` added to `world_access`'s rule. The verifier lpw-7 chose, with the accepted attestation keys (published by M-account-service acs-3) as a `kid`-keyed list in module data. **Every player of a `local` or `private` world binds** (operator, 2026-11-16: every player must own the game on Steam, for now): the attestation is issued only to an entitled account and carries `mr_ent`, the binding records it, and `entitled(ctx)` (acs-6) accepts a binding that carried it, so on an enforcing build (lpw-8 (e)) no unbound connection reaches `join_game` under any access rule. The client asks for the attestation once per world, before the first `join_game` there: in a browser it signs in to our issuer (M-account-service acs-2's flow; acs-10 adds Steam behind the same flow) in a sign-in that never reaches `connect` or the host, which amends lpw-1.1 to allow requests to our issuer during a bind and nowhere else (`main.targetKindGate.test.ts` updated, not weakened: a boot that does not bind still makes zero OIDC requests); in the shell it uses acs-12's Steam source (phase 2). Builds and tests against the account service's `local-dev` profile (acs-1, acs-2); production binds wait on acs-11.

- **lpw-15.1:** WHEN `bind_world_account` receives an attestation that verifies, names this world as lpw-8 defines it, carries this identity's outstanding nonce and has not expired, THE SYSTEM SHALL record the binding for `ctx.sender()` and spend the nonce.

- **lpw-15.2:** WHEN the attestation fails any of those checks, or its nonce was spent or expired, THE SYSTEM SHALL refuse it with no write.

- **lpw-15.3:** WHEN `bind_world_account` runs on an official build, THE SYSTEM SHALL refuse it with no write (lpw-8 (b)).

- **lpw-15.4:** WHEN a hostile-host rig relays to this world an attestation the player's client fetched for the rig's own world, by lpw-8 (c)'s attack, THE SYSTEM SHALL refuse it.

- **lpw-15.5:** WHEN a world's rule is `Allowlist`, THE SYSTEM SHALL admit a joiner only with a binding whose account is on the list, and a joiner who presents no attestation only if that identity was admitted before.

- **lpw-15.6:** WHEN a bound world is opened later, THE CLIENT SHALL make no request to the account service and resume the world's own identity.

- **lpw-15.7:** WHEN a connection with no binding, or with a binding whose attestation carried no `mr_ent`, calls `join_game` in a `local` or `private` world on an enforcing build, THE SYSTEM SHALL refuse it with acs-6.1's error and write nothing, under `Open`, `Password` and `Allowlist` alike.

- **lpw-15.8:** WHEN an account that is not entitled asks for an attestation through the client, THE CLIENT SHALL show acs-7.2's not-owned message and call no reducer.
- DoD: lpw-15.1 to lpw-15.8 green; `just ci` green, `bindings-drift` clean.

Build note (lpw-15): lpw-15 as built, where the section is silent or says otherwise. (1) Split: this
PR is the module half (lpw-15.1 to .5 and .7); the client bind flow (lpw-15.6, lpw-15.8) is deferred
to backlog, and with it the client half of fork (c) (the name function in
client/src/net/attestation.ts). The client slice needs files this section's touches do not name
(net/connection.ts, net/store.ts, shell/session.ts, net/shellDocument.ts and net/connectionConfig.ts
for the fingerprint field, the pinned subscription set) and a development recipe in justfile that
writes one fingerprint into the shell document and calls set_world_names; its naming rules also wait
on the ruling on monster-realm#833. (2) Module surface, all in server-module/src/world_binding.rs:
reducers request_bind_nonce(), bind_world_account(attestation), the owner-relayed
request_bind_nonce_for(who) and bind_world_account_for(who, attestation), and the owner-only
set_world_names(names) and set_world_allowlist(accounts); private tables world_binding {identity,
account_subject, bound_at_ms, entitled, key_id}, world_bind_nonce {identity, nonce, expires_at_ms},
world_name {name}, world_allowlist {account_subject}; owner-scoped views my_bind_nonce and
my_world_binding (a client reads its nonce and its binding through them; the client subscription set
does not hold them yet). (3) Client contract: join_game answers 'ownership required' to an unbound
caller; the client then calls request_bind_nonce, reads my_bind_nonce (32 hex characters, good for 5
minutes, replaced by the next request), has POST /attest sign {world, nonce}, and calls
bind_world_account; each refusal is a fixed string (constants REJECT_* in world_binding.rs); a
second bind replaces the identity's binding. (4) A binding records the kid that signed it and counts
only while the build holds that key, so a binding made under a dev key counts for nothing after a
republish as world. (5) The build guard is 'this profile holds no attestation key' (official,
default, conflict, and world today: PRODUCTION_ATTESTATION_KEYS is empty), answered as 'this server
takes no world binding' before anything is read. (6) Allowlist as built: the owner is admitted; an
identity with a trusted binding is admitted exactly while its account is on the list, whatever
admission row it holds; an identity with no trusted binding is admitted only with a world_admission
row. The list is read at every check. The host's own player gets in by its account being on the list
(lpw-13 and lpw-14: the shell lists it). A rule change to a rule that is not Open gives an admission
row only to the live identities the rule before the call admitted. (7) Known limits: exp is compared
with the host clock with no leeway, so a host whose clock runs more than five minutes fast cannot
bind; iss, iat and jti are not read; a guest claim neither moves nor erases a binding (only dev
builds hold both a login issuer and an attestation key); the artefact's mr_build_profile section
does not list attestation keys. (8) lpw-15.4 proves the module's half only, and R-lpg-0-ATTESTRELAY
stays open until the two-host run (R-lpw-8-RELAYRIG), as the access design says.

Build note (lpw-15): The official-build tests of lpw-15.3 (mod official_build in
server-module/src/world_binding_tests.rs, 5 tests) run in no line of just test, so just ci does not
run them: justfile is not grantable to a build run. They are the only tests that kill three mutants
(a binding reducer with no build guard, the build guard moved after the admission or owner check,
the official build reading a binding). The line to add beside the dev_issuers one: cargo nextest run
--workspace --no-default-features --features monster-realm-module/official -E
'package(monster-realm-module) & test(/official_build/)'. A slice whose touches name justfile adds
it.

Build note (lpw-15): On a world build no account row exists (it trusts no login issuer), so
delete_account and request_data_export cannot be reached by a bound player: nothing lets a player
erase or export the world_binding row that holds their account subject, although the manifest
classifies it Erase and exportable. There is also no unbind reducer: the host deletes rows over SQL,
as for admissions, and under Open or Password a banned or refunded account's bound identity stays
entitled until then. A slice has to decide who erases a binding in a world its host owns (a
self-serve unbind for the caller, an owner unbind by account subject, or both) and whether the
export has a world-build path.

Build note (lpw-15): R-acs-3-DEVKEY-FORGEABLE targets lpw-15 and is not closed by it: the dev
attestation keys are live in test and dev-enforcing builds since this PR, and the local-dev key is
derivable from the repository, so a dev_issuers build's ownership check in a local or private world
stops nobody who signs with it. No feature set holds the hosted-dev keys alone, and hosted-dev
publishes none. The row needs a new target once its decision is taken.

Build note (lpw-15): The section says world_binding is 'included in the player's data export'. As
built it is Erase and NOT exported. The first build exported it and the full gate went red in the
account e2e check ([s9/export-extra-table] chunk exists for NON-exportable table world_binding):
that check holds a hand transcription of the lifecycle manifest (M22S9_MANIFEST_TRANSCRIPTION in
account-e2e.eval.mjs, 64 entries, with its own census and a pin in accounts_tests.rs) and refuses a
chunk for a table it does not list, and that script is not grantable to a build run. Making the
binding exportable is: exportable: true and a rows_world_binding exporter in privacy.rs (EXPORTERS
in manifest order, after player_handle), the transcription entry world_binding:Erase:identity:1 with
its census, and the exporter-set and export-reaper sizing pins in privacy_tests.rs and
accounts_tests.rs for a 21-row minimum bundle (re-derived once on this branch: 18 x 21 = 378 rows,
13 stamps, the tuples (256, 16, 21, 16) and (256, 16, 21)). On a world build the export cannot be
reached at all (no account row), which the other follow-up of this slice covers.

Build note (lpw-15): More measurements of account-service/src/deployment.test.ts on the dev machine,
2026-11-22 between 03:07 and 03:28 local, while building lpw-15 (which touches neither
account-service nor ops): just ci or just account-test failed at that file six times of seven, four
of them started straight from the calling shell, each time one bring-up waiting 60 s on the
published Caddy port (ECONNREFUSED); the file run alone passed three times of three (twice in the
slice worktree, once on an untouched origin/master tree); the full account suite on that untouched
origin/master tree failed the same way once. So a direct start does not avoid it, and the failure
follows the full suite, not the tree. Logs: memory/projects/gates/lpw-15.ci-red2.log to -red5.log
(red at account-test), lpw-15.ci-rest.log (every other step of just ci green in one run),
lpw-15.ci.log (the green full run at fdfe0e61).

### lpw-16 — a world's player may turn telemetry on

type: feature · tier: hard · size: M
touches: client/src/net/shellDocument.ts, client/src/net/shellDocument.test.ts, client/src/net/connectionConfig.ts, client/src/net/connectionConfig.test.ts, client/src/shell/config.ts, client/src/observability/config.ts, client/src/observability/config.test.ts, client/src/main.ts, client/src/main.targetKindGate.test.ts, README.md, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/worldEntry.ts, desktop/launcher/src/worldEntry.test.ts, desktop/launcher/src/worldSettings.ts, desktop/launcher/src/worldSettings.test.ts, desktop/launcher/src/main.ts, desktop/electron/src/main.ts, desktop/electron/src/channels.ts, desktop/electron/src/launcherPreload.ts, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/appProtocol.test.ts, desktop/electron/build.mjs, desktop/shell-core/src/lib.rs, desktop/shell-core/tests/vectors.rs, desktop/shell-core/tests/properties.rs, desktop/shell-core/vectors/policy.json, desktop/shell-core-wasm/src/lib.rs, desktop/shell-core-wasm/src/lib_tests.rs, desktop/e2e/worlds.spec.ts, ops/observability/Caddyfile, ops/observability/.env.example, ops/observability/docker-compose.yml, ops/observability/alloy/config.alloy, ops/observability/validate.mjs, ops/observability/README.md, justfile, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-14, lpw-15]

- Touches restated 2026-12-26 at `2c3dc866`: the desktop code moved to `desktop/electron/src` and `desktop/launcher/src`, and `host.ts` writes the `local` document's `connection`.
- Restated again 2026-12-26 at `622043be`, from the code. The toggle needs a launcher call of its own: `bridge.ts`, `channels.ts`, `launcherPreload.ts`, the handler in the shell's `main.ts`, and the launcher's `main.ts`, which mounts the settings panel. Two things stop an opted-in world's telemetry after the client has started it, and 16.4 and 16.5 are new for them:
  - The game page's policy (`content_security_policy` in `desktop/shell-core/src/lib.rs`) names only the page's own origin and the world's server in `connect-src`, so the page may not post to the endpoint.
  - The ingest (`ops/observability/Caddyfile`) answers one origin, `MR_OTLP_ALLOWED_ORIGIN`; the desktop page's origin is `mr://app`.
- The endpoint stays a build value, `VITE_MR_OTLP_ENDPOINT`, which the client's build already reads. The shell's build takes the same value, so that the page and its policy cannot name different endpoints; how it reaches the policy is the builder's choice. The shell core checks it as strictly as it checks the world's origin: such text must not end a directive or widen a source.
- Only a shell that hosts worlds has the setting, so the Tauri app and the standalone server's page (`hostGate.ts`, kind `private`) keep the policy they have. A caller of `content_security_policy` that passes no endpoint gets today's text, byte for byte.
- The document and the policy are fixed for a window's life, so a changed setting takes effect the next time the world is opened; the panel says so.
- `docs/DECISIONS.md` "A target's kind gates telemetry and account sign-in" says a `local` target never sends telemetry. The entry is rewritten in place for the player's opt-in; `private` stays off, and account sign-in is unchanged.
- From `ci-fix-20261226T0655` (monster-realm#1115), for whoever edits the desktop specs: before it opens a pinned world the Electron shell loads `mr://app/door` in a hidden window, so a page matched by the prefix `mr://app/` may be that one and not the game's. `worlds.spec.ts` matches by that prefix and is safe only while it opens worlds with no pin.

- Decision: `decision-defaulted:world-telemetry=off-until-opted-in`.
- Contract: the shell document gains an optional `connection.telemetry: 'on'`, accepted only with kind `local`; kind `local` itself is accepted only for a loopback `uri` host. `shell/config.ts` exports the resolved flag and `main.ts` passes it to `resolveTelemetryConfig`, which enables telemetry for `local` only when it is set. The shell writes it from the world's stored setting; `README.md`'s shell-document paragraph names the field.

- **lpw-16.1:** WHEN a `local` document carries `telemetry: 'on'`, THE CLIENT SHALL start telemetry toward the build's endpoint, as for `official`.

- **lpw-16.2:** WHEN a document of any other kind carries `telemetry`, or a `local` document names a `uri` whose host is not loopback, THE CLIENT SHALL refuse the document at start-up with the resolver's error.

- **lpw-16.3:** WHEN a world is created, THE SYSTEM SHALL store telemetry off for it, and only the player's toggle in that world's settings SHALL change it, leaving every other world's setting as it was.

- **lpw-16.4:** WHEN the shell opens a world whose telemetry is on and the build names an endpoint, THE SYSTEM SHALL serve the game page with a policy whose `connect-src` also names that endpoint's origin and is otherwise unchanged, and for every other world the policy SHALL name no telemetry origin.

- **lpw-16.5:** WHEN a page at `mr://app` or at the configured origin asks the ingest, THE SYSTEM SHALL answer with that page's own origin allowed, and a page at any other origin SHALL be given no allowance.
- DoD: lpw-16.1 to lpw-16.5 green; a desktop end-to-end test opens an opted-in world against a loopback receiver and sees the page's export request arrive, and sees none from a world left off; `just ci`, `just desktop-test` and `just desktop-e2e electron` green. The deployed ingest changes only when the operator deploys it; the PR says so.

Build note (lpw-16): The telemetry setting is kept in the world's state.json, as the contract has
it, so a world directory copied from another machine arrives with the setting its last player chose:
opened here, it sends telemetry though nobody on this machine turned it on. No function of the app
copies a world in (the standalone server's restore drops the field), so this takes a copy made by
hand. Keeping the choice outside the world's directory (a file in the app's user data, keyed by
world id) would bind it to the machine.

Build note (lpw-16): While a world is open to friends, the host's own page stays kind local and
follows the host's telemetry choice (lpw-16.4 as written: the shell opens that world). Its
measurements then include mr_client_interp_gap_ms, how late the host's page draws the other players'
characters: a timing with no name, but it describes play with friends who did not choose. Friends'
pages are kind private and send nothing. Recorded in the rewritten DECISIONS entry; a ruling could
instead turn the host's page off while the world is open to friends.

Build note (lpw-16): docs/refactors/client-platform.md:78 (the row for
client/src/observability/telemetry.ts loadOtelSdk) says the metrics exporter's request is made only
toward an official or test target. With the opt-in it is also made toward a local target whose shell
document carries telemetry: 'on'. The file is outside lpw-16's touches, so the line is left as it
is.

### lpw-17 — a standalone server package

type: feature · tier: hard · size: M
touches: desktop/electron/src/serverCli.ts, desktop/electron/src/serverCli.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/electron/src/openToFriends.ts, desktop/electron/src/openToFriends.test.ts, desktop/electron/src/worldDoor.ts, desktop/electron/src/worldDoor.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/worldCert.ts, desktop/electron/src/worldCert.test.ts, desktop/electron/src/publish.ts, desktop/electron/src/publish.test.ts, desktop/electron/src/main.ts, desktop/electron/build.mjs, desktop/e2e/server.spec.ts, desktop/package.json, justfile, docs/hosting.md, docs/local-play.md, docs/PLAYTEST.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-14]

- Residuals: R-lpg-0-ISSUERFETCH (standalone half).
- Contract: a headless command built from the same `worlds.ts`, `publish.ts`, `host.ts`, `hostGate.ts`, `worldCert.ts` and `worldDoor.ts` as the shell, run by Node without Electron and distributed outside the Steam store; `docs/hosting.md` is the host's guide (install, access rule, backup without the owner token, upgrade, and how to serve TLS: the host's own certificate or a proxy in front, or the world's self-signed certificate and its fingerprint; a certificate the command obtains itself is lpw-48's).
- The packaged module is the `world` build of `just release-module` (R-sr-4b-NOTE505D57's rule for publish paths), embedded by its hash as the shell's is; `open_join` is for tests only.
- Supervisor (2026-12-25), restated for the built layout after `lpw-14` (monster-realm#1096) and `wr261225-a` (#1097) merged: the shell's modules are in `desktop/electron/src`, not `desktop/src`, and the command goes beside them, where `just desktop-test` and `build.mjs` already look. ACME left this slice for `lpw-48` (17.4 and 17.6 moved there; their ids are not reused here). `touches:` names every module the command reuses so that a contract that assumes a window can change; edit only those that need it.
- What those modules assume and a headless host lacks: a friends window (`FriendsDeps.beside`), the world's own player joined first (`FriendsDeps.joined`; the `password` rule names that player), and Electron's `userData` for the world directories. A world served by the command has no player of its own; the owner token still never leaves the host's machine.
- A world last played on a newer build is refused here too, ahead of any step that writes in its directory or stops a process (`newerRefusal`; the game's DECISIONS, "A world's upgrade is undone from a copy, by one file's say").
- Known at the gate and not this slice's unless it changes them: the page-file and owner-lookup limits, and the missing browser password prompt, in lpw-14's build notes. `docs/hosting.md` states what a public host is exposed to.

- **lpw-17.1:** WHEN a host runs the standalone command to create, start or upgrade a world, THE SYSTEM SHALL do what the shell does for the same step, with the same gate and access rule.

- **lpw-17.2:** WHEN a host backs up and restores a world as `docs/hosting.md` describes, THE SYSTEM SHALL restore every row (a test restores a backup into a fresh directory and compares).

- **lpw-17.3:** WHEN the standalone host runs idle with nobody connected, measured by `docs/local-play.md` §7's method, THE SYSTEM SHALL stay within the friends-server idle budget (1.0 % of one thread, §6), and a number over budget is a failure unless a `docs/DECISIONS.md` entry raises it.

- **lpw-17.5:** WHEN a host gives a certificate and key path, THE SYSTEM SHALL serve those, and WHEN the host gives neither, THE SYSTEM SHALL serve the world's self-signed certificate (lpw-18) and print its fingerprint with the invite; a certificate or key that cannot be used SHALL be refused with its reason, and nothing SHALL be served in plaintext beyond loopback.

- **lpw-17.7:** WHEN the command starts a world that has no access rule chosen, THE SYSTEM SHALL ask for `Open` or `Password` and listen beyond loopback only once one is given, and a password SHALL reach it by no command-line argument and appear in no log.

- **lpw-17.8:** WHEN the command is told to stop (SIGINT or SIGTERM), THE SYSTEM SHALL close the gate, stop the host it started and exit, leaving a world the next start opens.
- DoD: lpw-17.1, 17.2, 17.3, 17.5, 17.7 and 17.8 green; a `just` recipe builds the package and a test runs the command from the built package, not from the sources; `just desktop-test` and `just desktop-e2e` green.

Build note (lpw-17): The standalone command's restore removes a leftover data.failed before it
copies (worlds.ts copyBeside, the shell's putBack order). After a restore cut between its two
renames, data.failed is the only copy of the data being replaced; a second restore whose copy then
fails (backup unreadable) has removed it. Needed: remove data.failed only once the copy is whole,
which changes putBack's step order and the shell's tests that pin it.

Build note (lpw-17): At the unseen password prompt a password typed or pasted before the prompt
appears is echoed by the terminal (raw mode starts with the question) and then accepted. The prompt
asks once, with no confirmation; --new-password replaces a mistyped one (docs/hosting.md).

Build note (lpw-17): Not run for the standalone server: Windows and macOS (the package, signals, the
detached host, the unseen prompt); a reverse proxy in front of the listener; a systemd unit
(KillMode=mixed is advised in docs/hosting.md from reading); a friend's real client through the
listener on the world module (no sign-in for a private world exists yet); a playtest.

Build note (lpw-17): For lpw-48 (ACME): the command reads --cert and --key once at start, so a
renewed certificate needs a restart; a world served under a host-given certificate is still told
only its spki: name (nameByCertificate uses the world's own certificate), and no dns: or ip: name is
written; givenCertificate (worldCert.ts) refuses, before anything starts, a pair Node's TLS 1.3
context refuses and key kinds other than RSA, RSA-PSS, EC, Ed25519, Ed448, but not an EC curve TLS
1.3 has no signature scheme for.

Build note (lpw-17): createFriends.open records the access choice before the listener beyond
loopback starts (the shell's order). A standalone start given --access that then fails at
listenBeyond (the address and port taken by another program) has recorded the new choice;
docs/hosting.md says so. An unusable certificate no longer reaches that point.

Build note (lpw-17): 17.3 was measured with the world module at commit 52073b3b; later commits of
the slice change the command's stop, restore, fault and prompt paths, not what runs while a world is
served. Raw runs and scripts: $MEM/gates/lpw-17.night/ (run.mjs, night.sh, prep.sh, analyze.mjs,
gen-docs.py, raw/E1..E3.json). The ledger CHECK recomputes the figure from the raw runs and compares
it with the row in docs/local-play.md section 4.

Build note (lpw-17): structure: desktop/electron/src/server.ts :: serve — the pre-checks and
questions, the bounded opening with the shell's steps, the opening to friends, the close order, and
the stop and abort promises, sharing about ten mutable variables in one closure of over 200 lines

Build note (lpw-17): Residual R-lpw-17-NOTE5BA509 (restore removing a leftover data.failed before it
copies) is closed inside lpw-17: with the port held and no state.json, restore renames data.failed
back to data before copyBeside runs, so a second restore whose copy fails keeps the data
(server.test.ts restore tests, 40 kill -9 restores in the second red-team round). The shell's
putBack order is unchanged.

Build note (lpw-17): The given-certificate rule serves only an RSA key or an EC key on P-256 or
P-384: the second red-team round measured that Electron's Chromium cannot connect to P-521 or
Ed25519 certificates and that an RSA-PSS key passes every check and serves no client. Ed448 against
a client was not measured; it is refused with the rest. lpw-48 (ACME) has to request one of these
kinds.

Build note (lpw-17): No committed test runs the unseen password prompt on a real terminal: the unit
tests drive it through a fake input and the e2e through pipes. The verifier ran it once through a
pty by hand (echo off during the prompt and back on after, Ctrl-C exits 0, the password not shown).

Build note (lpw-17): Note n4's last clause on key kinds (RSA-PSS, Ed25519 and Ed448 served; EC
curves not checked) describes an earlier commit of the slice and is replaced by n9: at merge,
givenCertificate serves an RSA key or an EC key on P-256 or P-384 and refuses every other kind and
curve before anything starts. The rest of n4 stands (the pair is read once at start; a world under a
host-given certificate is told only its spki: name).

### lpw-48 — the standalone server certifies its own domain name

type: feature · tier: hard · size: M
touches: desktop/electron/src/acme.ts, desktop/electron/src/acme.test.ts, desktop/electron/src/serverCli.ts, desktop/electron/src/serverCli.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/openToFriends.ts, desktop/electron/src/openToFriends.test.ts, desktop/electron/src/worldCert.ts, desktop/electron/src/worldCert.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/build.mjs, desktop/e2e/acme.spec.ts, desktop/e2e/server.spec.ts, desktop/package.json, desktop/package-lock.json, justfile, docs/hosting.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-17]

- Split from `lpw-17` (supervisor, 2026-12-25): its criteria 17.4 and 17.6. Restated for the built command after `lpw-17` (monster-realm#1099) merged; a bare public IP address, which `docs/local-play.md` §3 fork (g) also gives this slice, is `lpw-49`'s.
- Contract: `acme.ts` obtains and renews a certificate for one domain name over ACME (HTTP-01 on port 80, or TLS-ALPN-01 on 443); its tests run against Pebble, the ACME test server, never a public CA. A new npm dependency makes the slice serial (`package-lock.json`).
- What `lpw-17` left it: the pair is read once at start, so the listener needs a way to take a new pair while it serves, with no connection dropped; the pair passes `givenCertificate`'s rule (RSA, or EC on P-256 or P-384); no option carries a secret.
- Default, reversible: `decision-defaulted:lpw-48-key=the-worlds-own-key`. The order is made for the world's own key (`tls/key.pem`, P-256), so the invite's fingerprint and the `spki:` name hold through every renewal and a pinned friend's app still connects. The ACME account's key is a separate one, kept beside it for the user alone, and neither is in a backup or a log.
- Default, reversible: `decision-defaulted:lpw-48-first-issue=refuse`. A start that has no usable certificate for the name and cannot obtain one is refused with the authority's reason and nothing listens beyond loopback but what answers the challenge; the host can start without the domain option meanwhile.
- `set_world_names` replaces the world's whole set, and `<world>/tls/named` records only a fingerprint: telling the world a `dns:` name sends both names and changes what that record means (lpw-18's build note).

- **lpw-48.1:** WHEN a host gives the standalone command a domain name, THE SYSTEM SHALL obtain a certificate for it over ACME, serve `wss:` and `https:` with it, and renew it before it expires without a restart.

- **lpw-48.2:** WHEN certificate issuance or renewal fails, THE SYSTEM SHALL keep serving the last valid certificate, log the failure, and never fall back to plaintext beyond loopback.

- **lpw-48.3:** WHEN the command holds an unexpired certificate a certificate authority issued for the domain, THE SYSTEM SHALL tell the world its `dns:` name beside its `spki:` name, and WHEN the authority refuses a renewal or the certificate expires, THE SYSTEM SHALL remove the `dns:` name and keep the `spki:` one.

- **lpw-48.4:** WHEN the command starts again while its certificate for the domain is not yet due for renewal, THE SYSTEM SHALL serve that certificate and place no order.
- DoD: lpw-48.1 to lpw-48.4 green; `just desktop-test` and `just desktop-e2e` green for both shells; the Pebble tests fail, and are not skipped, where Pebble cannot run on Linux, and they pass in the hosted `desktop` job; `docs/hosting.md` says that the challenge's port must stay reachable and which servers a browser can bind.

Build note (lpw-48): the ACME client is desktop/electron/src/acme.ts, written over node:crypto and node:https with no npm dependency (acme-client 5.4.0: last release 2024-07, pulls axios, node-forge and an X.509 stack). http-01 only, on --challenge-port (default 80). The certificate is for the world's own key; the account key, the kept chain and the record of asks are in <world>/tls/acme/. Spacing: an ask is recorded before its first request; after n failures min(24 h, 15 min * 2^(n-1)); a start with nothing to serve asks once in 15 min; after an issue min(1 h, life/3); an order has 120 s. docs/DECISIONS.md 'The standalone server certifies its domain over ACME with its own client, for the world's own key, and spaces its orders'.

Build note (lpw-48), for lpw-49: acme.ts takes another identifier kind at Identifier (a type union), generalName (the subjectAltName arm; the switch fails to compile for a new kind), certificateRefusal (reads DNS names only: needs an IP arm), challengeAnswer (the Host rule: an unbracketed IPv6 literal is not handled) and server.ts domainAsked/certifierFor (a sibling path for an address). OrderRequest.profile and CertifyRequest.profile are passed through to newOrder; no command option sets one. docs/local-play.md still says ACME is not built (its lines are lpw-49's to correct).

Build note (lpw-48): the Pebble end-to-end spec (desktop/e2e/acme.spec.ts) copies the pebble binary and its test certificates out of ghcr.io/letsencrypt/pebble:2.10.3 pinned by digest (docker create + docker cp) and runs it as a host process, because a container cannot reach a listener in WSL under Docker Desktop. It needs docker and a pull from ghcr.io, and fails where either is missing. Pebble's own localhost certificate in that image expires 2027-10-03: the pin must move before then. The spec skips, like server.spec.ts, on a non-Linux platform and on a computer with no address beyond loopback.

Build note (lpw-48): Follow-up (lpw-48): the challenge answerer (acme.ts nodeListen, crowded) drops,
when its 16 places are full, the oldest connection of the address holding the most. Fifteen or more
addresses connecting at once, or one address behind a forwarder that connects under its own address
(a port proxy, a reverse tunnel), can still push the authority's connection out; the order then
fails as a refusal, the dns: name is withdrawn and the backoff grows to a day. docs/hosting.md 'What
a public host is exposed to' states it. A per-order retry of the challenge, or tls-alpn-01 on the
world's own listener, would narrow it.

Build note (lpw-48): Follow-up (lpw-48): a clock ahead by just under two thirds of a certificate's
life (59 to 60 days of 90) makes each new certificate fall due about an hour after it is issued, so
the server orders about hourly with no warning until the authority's own duplicate-certificate limit
turns the orders into failures, which back off to a day (red-team round 2, finding 3: 20 orders in
24 h). The hold and warning for a certificate due when asked (acme.ts dueWhenAsked) could extend to
one due within a tenth of its life.

Build note (lpw-48): Follow-up (lpw-48): server.ts WORLD_NAME_MAX repeats the 256 of publish.ts
WORLD_NAME (publish.ts was outside the slice's files): export one limit and use it in both.
desktop/e2e/acme.spec.ts and desktop/e2e/server.spec.ts each carry their own helpers for starting
the command, reading its output and waiting for its exit: a shared helper module under desktop/e2e
would remove the copy.

Build note (lpw-48): Follow-up (lpw-48), not built: tls-alpn-01; ACME renewal information (ARI); a
public-suffix check of --domain; command options for an ACME profile or a contact address; honouring
Retry-After on the first look at an order after finalize (acme.ts certificateFor asks at once, one
extra request an order); polling an order for ready before finalize (an authority that lags fails
that order, which is retried by the spacing).

### lpw-49 — the standalone server certifies its public IP address

type: feature · tier: hard · size: M
touches: desktop/electron/src/acme.ts, desktop/electron/src/acme.test.ts, desktop/electron/src/serverCli.ts, desktop/electron/src/serverCli.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/e2e/acme.spec.ts, justfile, docs/hosting.md, docs/local-play.md, docs/DECISIONS.md
after: [lpw-48, st-48]

- Split from `lpw-48` (supervisor, 2026-12-25). Design: `docs/local-play.md` §3 fork (g), G1. Restated for what `lpw-48` (monster-realm#1100) built; `st-48` reshapes `serve` first.
- `docs/local-play.md` is also edited by the open monster-realm#1088: launch this slice once #1088 has merged or closed. It corrects that file's statements that ACME is not built.
- The client is our own `acme.ts`, so whether a library orders a certificate for an address no longer decides anything: `OrderRequest.profile` is passed through already, and lpw-48's second build note names the five places that take another identifier kind. `worldNameFor` (`client/src/net/worldTicket.ts`) already spells an `ip:` name, and `nameWorld` already takes further names.
- Default, reversible: `decision-defaulted:lpw-49-challenge=http-01-only`. Fork (g) allows `http-01` on port 80 or `tls-alpn-01` on 443; `lpw-48` built the first alone and `docs/DECISIONS.md` says why. `tls-alpn-01` stays in R-lpw-48-NOTEEA420C.
- The `shortlived` profile's certificate lives 160 hours, so the renewal and retry spacing `lpw-48` built is read against that life, and against the authority's limit of 5 certificates for one address in 7 days.

- **lpw-49.1:** WHEN a host gives the standalone command its public IP address to certify, THE SYSTEM SHALL order a certificate with an `ip` identifier and the `shortlived` profile for the world's own key, serve it, renew it without a restart, and print the `https:` address for browser joiners beside the invite.

- **lpw-49.2:** WHEN the command holds an unexpired certificate a certificate authority issued for the address, THE SYSTEM SHALL tell the world its `ip:` name as fork (g) spells it, and SHALL remove it when a renewal is refused or the certificate expires.

- **lpw-49.3:** WHEN the address given is outside the globally reachable ranges, THE SYSTEM SHALL refuse it before any order is placed and write no `ip:` name.
- DoD: lpw-49.1 to lpw-49.3 green against Pebble; `just desktop-test` and `just desktop-e2e` green for both shells.

Build note (st-48), for lpw-49, which edits the same two files: Test gap, same at the base: no test in
desktop/electron/src/server.test.ts fails when the goOn() after friends.open (server.ts
openedToFriends) is removed. closeAll awaits certifier.stop() before friends.close(), so under a
domain an opening to friends can finish after a stop; that goOn is what keeps the invite unprinted
and the certifier's keep uncalled. lpw-49 adds the test: hold certifier.stop and listenBeyond, stop
the serving, release the listener, and expect a StopRefusal with no line said. `serve` now settles
its options in `settledOptions`, wraps the shell's steps in `reportedSteps` and opens to friends in
`openedToFriends`; an address option is refused in the first.

Build note (lpw-49): Follow-up (lpw-49): a public IPv6 address is refused by --public-address before
any order. The gate's listener takes only names hostGate.ts isAuthority accepts, which is shell-core
world_origin, and that refuses a bracketed IPv6 host by design (it writes a content security
policy); the listener binds IPv4 only (hostGate.ts securedServer, openToFriends.ts lanAddresses).
Serving an IPv6 address needs those three, then acme.ts takes a 16-byte iPAddress and a bracketed
Host.

Build note (lpw-49): the option is --public-address <ipv4> (ServeOptions.publicAddress). acme.ts addressRefusal accepts one spelling (four decimal numbers, no leading zero) and refuses every block of the IANA IPv4 special-purpose registry, 224.0.0.0/4 and 240.0.0.0/4; it runs in server.ts certifyAsked (settledOptions) and again at the top of acme.ts order. The order names the shortlived profile (certifierFor). A certificate for an address that lives over 7 days, begins more than 7 days ahead or has unreadable dates is not served (ADDRESS_LIFE_MAX_MS). The failure wait is capped at a twentieth of the held certificate's life for both kinds (RETRY_LIFE_SHARE; unchanged for a life of 20 days or more). The line printed is 'browser: https://<address>[:<port>]/'. docs/DECISIONS.md 'The standalone server certifies a public IPv4 address, in one spelling, and no other kind of address'.

Build note (lpw-49): the e2e runs Pebble with PEBBLE_VA_ALWAYS_VALID=1 for an address: Pebble dials the address it validates and no address addressRefusal accepts reaches a test computer. So Pebble's http-01 request to an address is not exercised end to end (the Host rule is challengeAnswer's unchanged one, unit-tested with an address), and the refused renewal is scripted: a fake authority on Pebble's port answers 403 rejectedIdentifier. The shortlived profile is proven by the served certificate's life (Pebble configured with default 90 days and shortlived 160 hours or seconds).

Build note (lpw-49): Follow-up (lpw-49), both kinds of certificate: acme.ts spends an issuance where
a kept certificate could serve. (1) started(): a certificate the authority issued that cannot be
written to tls/acme/cert.pem refuses the start, and each start 15 minutes later orders again (plan
red-team: 8 certificates in 2 h under a restart loop, against Let's Encrypt's 5 for one name or
address in 7 days). (2) asksOf(): a start with another address, domain or authority discards the
kept certificate and its record, so alternating options orders at every start. docs/hosting.md and
the DECISIONS entry say both. A mark in state.json for 'issued, not kept', and kept files per
authority and identifier, would close them.

Build note (lpw-49): Follow-up (lpw-49), both kinds of name: server.ts serve warns and goes on when
the world could not be told its names at a start (named(...).catch). A start with neither --domain
nor --public-address after a run that listed a dns: or ip: name then opens to friends with that name
still listed and no certificate behind it, until a later start tells the world. Refusing the start
when tls/named held a further name and the telling failed would close it.

Build note (lpw-49): Follow-up (lpw-49), the domain arm of acme.ts certificateRefusal, unchanged by
this slice: dnsNamesOf splits Node's subjectAltName text on ', ' without heeding its quoting, so one
dNSName whose text holds ', DNS:<domain>' would count as the domain (the address arm uses
X509Certificate.checkIP); and a leaf whose dates Node cannot read is neither expired nor ever due
(the address arm refuses it). Both need an authority that issues such a certificate.

Build note (lpw-49): Follow-up (lpw-49), the clock that runs ahead, read for a 160-hour certificate:
with the clock ahead by c under 106 h 40 min the server orders every (106 h 40 min - c), never under
1 h, with no warning, so it passes 5 certificates in 7 days from about 3 days ahead; from 4.4 to 6.7
days ahead it waits half of what is left of the life (warned); at 6.7 days or more each certificate
reads as expired when issued and the failure waits apply. A clock more than 53 h 20 min behind
renews after the real expiry. docs/hosting.md and the DECISIONS entry state it as not defended.

Build note (lpw-49): Follow-up (lpw-49): ARCHITECTURE.md line 39 names only the domain and its dns:
name for the standalone server's certificate; the server also certifies a public IPv4 address and
lists its ip: name. The file is outside this slice's touches and the line is incomplete, not false.

Build note (lpw-49): the ARCHITECTURE.md desktop row now names the public IPv4 address and the ip: name beside the domain and the dns: name; the slice corrected it as a line its change made stale, so the follow-up filed for that row has nothing left to do.

### lpw-50 — the bundled host listens on the world's fixed internal port, with alternatives

type: feature · tier: routine · size: S
touches: desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/hostGate.ts, desktop/electron/src/hostGate.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/e2e/host.spec.ts, desktop/e2e/worlds.spec.ts, desktop/e2e/server.spec.ts, desktop/e2e/friends.spec.ts, desktop/e2e/acme.spec.ts, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-12, lpw-13, lpw-48]

- Decision: `decision:bundled-host-address=fixed-internal-port-with-alternatives` (monster-realm#1090: "The fixed internal port, as the contract words it. With alternatives if the port is already being used by another program."). It replaces lpw-12's build note on the host's address and the internal-port half of lpw-12.6. The world's own port, where the gate listens, is not part of the ruling: it stays fixed and a taken one still refuses the opening, because the page's reconnect token is keyed on it.
- Contract: the host starts with `--listen-addr 127.0.0.1:<internal port>` on every system; the draw from 127.0.0.0/8 goes. The internal port is recorded in the world's directory when the world is created. A world made before this slice has none: its first open chooses one and records it, and changes nothing else in the world.
- The order in `openWorld` matters: `freeEndpoint` runs before `stopRecordedHost` today, so a host a killed shell left behind would hold the world's own internal port and look like another program. The port is judged taken only after that host is stopped. The gate still takes the world's port before anything else is touched.
- A port found free can be taken before the host binds it. A host that exits because it could not bind is the taken case (lpw-50.2), with a bounded number of tries. The world's-key check before the page opens, and the owner token's proof (`docs/DECISIONS.md` "The owner token goes only to a host that proved it holds the world's key"), are unchanged and matter more with a fixed port: a program that answers there is never sent the page or the owner token.
- Default, reversible: `decision-defaulted:lpw-50-alternative=this-open-only`. An alternative serves the open that needed it and is not recorded; the next open tries the world's fixed port first.
- Default, reversible: `decision-defaulted:lpw-50-port-choice=ports-browsers-refuse-first`. The fixed port, and each alternative, is chosen first from the ports of 1024 and above that browsers refuse to connect a page to (as built: `INTERNAL_PORTS` in `host.ts`, 17 ports; Chromium 156 connects a page to 4190 and 6679, so they are left out), and from any free port only when all of those are taken. The host answers every origin, so this is what may keep a page out of a port it can guess; Node's `http` and `net`, which the gate and `publish.ts` use, have no such list. Two worlds may share a fixed port: the second one open takes an alternative. If the measurement of lpw-50.4 shows a browser connects anyway, keep the choice and record the result.
- What the ruling accepts, for `docs/DECISIONS.md` "The host gate is the only door to a bundled host" (rewrite its Decision, Why and Not-defended text, and remove the open question): a web page that finds the internal port reaches the host without the gate, except where the browser refuses the port.

- **lpw-50.1:** WHEN a world is opened and its internal port is free, THE SYSTEM SHALL start the host on `127.0.0.1` at that port, the same one at every open.

- **lpw-50.2:** WHEN another program holds the world's internal port, before the opening or between the check and the host's bind, THE SYSTEM SHALL start the host on another free port and open the world, and SHALL leave that program and the world's recorded port as they were.

- **lpw-50.3:** WHEN a world made before this slice is opened, THE SYSTEM SHALL choose and record an internal port for it and open it with its data, database name and own port unchanged.

- **lpw-50.4:** WHEN a page of another origin in Chromium (the e2e's browser) requests the host's internal port over `fetch` and over a WebSocket while a listed port was free, THE SYSTEM SHALL have the host on a port that browser refuses; the e2e asserts that both fail and that the same requests from Node are answered.

- **lpw-50.5:** WHEN a killed shell left the world's host running, THE SYSTEM SHALL stop it by its record and start the new host on the world's fixed internal port, not on an alternative.
- DoD: lpw-50.1 to lpw-50.5 green through the shell, and 50.1 to 50.3 through the standalone command, whose backup and restore still give a world that opens; `just desktop-test` and `just desktop-e2e` green for both shells; `docs/DECISIONS.md` rewritten as above. `docs/local-play.md` is not edited (open monster-realm#1088 edits it).

Build note (lpw-50): world.json is {db, port, internalPort}; a two-key file is read and gets its
internalPort at the first open that reaches the host's start (after beforeHost), not at one refused
earlier. An older build refuses the three-key file (its parseWorld takes exactly db and port), so
its world list shows such a world as unreadable. The host's port is chosen by host.ts
freeInternalPort from CHROMIUM_RESTRICTED (moved there from worlds.ts), 19 ports, tried from a
random one on. At most 4 children an opening.

Build note (lpw-50): openWorld asks more than the public-key check the section calls unchanged.
Measured on spacetimedb-standalone 2.16.1: a child that finds its port taken lives 50 to 75 ms, in
which the program holding it can answer ping and the (public) key, and an owner session's proof in
publish.ts passed with a replayed token in 8 of 8 trials (iat is rounded to the nearest second and
five seconds of age are allowed). So whoever listens must also sign a new nonce: the shell signs a
token for a random subject with keys/id_ecdsa and hands it to POST /v1/identity/websocket-token,
whose answer must be a host-minted token for that subject. publish.ts is unchanged. The gate's host
is a function (hostGate.ts GateOptions.host) that gives undefined until that proof and after the
child's exit: 502, nothing connected.

Build note (lpw-50): lpw-50.4 measured: Electron's Chromium refuses both fetch (no-cors) and a
WebSocket to the host's listed port from a page of another origin; the same page reaches an unlisted
port, and Node is answered on the listed one. Other browsers were not run.

Build note (lpw-50): The owner session's own proof (publish.ts openOwnerSession) accepts a token up
to five seconds old. With a fixed internal port, a program that kept a token the host just minted
and takes the port at the moment the host dies under an open world could answer an owner session
that opens before the shell sees the exit, and be sent the owner token. Needed: sign a new nonce
there too, as host.ts holdsKeys does.

Build note (lpw-50): docs/hosting.md, table under 'What a world's directory holds': the world.json
row says the database name and the port; it now also holds the port of the host. mr-touches refused
the file while monster-realm#1088 is open.

Build note (lpw-50): Corrects n1 and the spec's lpw-50-port-choice text: the host's port is chosen
from INTERNAL_PORTS (host.ts), 17 ports, not from all of CHROMIUM_RESTRICTED. Chromium 156 (Electron
45.8.2) connects a page to 4190 and 6679, measured by fetch and WebSocket; the first hosted CI run
of the PR found it. Those two stay in CHROMIUM_RESTRICTED for a world's own port. The lpw-50.4 e2e
now tries every free listed port, so an Electron upgrade that connects to another one fails it.
INTERNAL_PORTS and CHROMIUM_RESTRICTED live in host.ts, not worlds.ts.

### lpw-21 — the allowlist is seeded when switched on and always lists the host

type: feature · tier: hard
touches: server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/lib.rs, client/src/net/wireContract.json, game-core/src/lib.rs
after: [lpw-15]

- Decision: operator, 2026-11-22, monster-realm#846. A bound identity is governed by the list alone (lpw-15's default stands), and the list is each world's own (one module database is one world). On top of it: switching a world to `Allowlist` creates the list from the players already let in, the host's own account is always on it, the host adds or removes accounts, and switching the rule off restores the rule lpw-9 built. No new table: the seed is read from the existing `world_binding` and `world_admission` rows. `decision-defaulted:allowlist-reenable=union-with-kept-list` (the list is kept while the rule is off, and a later switch back adds the seed to it rather than replacing it; reversible).
- Contract: no schema change. `set_world_access` seeds the list inside the same transaction as the rule change; `set_world_allowlist` (lpw-15) keeps the owner's account whatever the call names. The game's `docs/DECISIONS.md` entry for the allowlist (written by lpw-15) is amended in place to state these rules.

- **lpw-21.1:** WHEN the owner changes a world's rule to `Allowlist`, THE SYSTEM SHALL add to the list the account of every binding whose identity the rule in force before the call admitted (under `Open` every binding, under `Password` each identity holding an admission), and the owner's own bound account, keeping every account already listed.

- **lpw-21.2:** WHEN that seed would put more than `MAX_ALLOWLIST_ACCOUNTS` accounts on the list, THE SYSTEM SHALL refuse the rule change with lpw-15's too-many error and write nothing.

- **lpw-21.3:** WHEN a world's rule is `Allowlist` and the owner's identity is bound, THE SYSTEM SHALL keep the owner's account on the list: a `set_world_allowlist` call that omits it stores it anyway, and an owner who binds while the rule is `Allowlist` has their account added.

- **lpw-21.4:** WHEN the owner removes an account from the list, THE SYSTEM SHALL refuse every later reducer call (`join_game` included) from each bound identity whose account it was, connected or not, and WHEN the owner adds an account, THE SYSTEM SHALL admit an identity bound to it at its next call.

- **lpw-21.5:** WHEN the owner changes the rule from `Allowlist` to `Open` or `Password`, THE SYSTEM SHALL admit exactly as lpw-9 defines for that rule, the list unread until the rule is `Allowlist` again.
- DoD: lpw-21.1 to lpw-21.5 green; `just ci` green; the game's `docs/DECISIONS.md` allowlist entry amended.

Build note (lpw-21): As built, where the section is silent. (1) 'Every binding' is every binding the
build counts (lpw-15's trusted binding): a row signed by a key the build does not hold seeds nothing
and keeps nothing, the owner's included; a build with no attestation key reads no binding and seeds
nothing. Entitlement plays no part: a trusted binding whose attestation carried no mr_ent is seeded
like any other. (2) The owner's account is kept while the rule is Allowlist and not under Open or
Password, where the list is stored as named and unread; the next change to Allowlist lists it again
through the seed. (3) The list never passes MAX_ALLOWLIST_ACCOUNTS and nothing is trimmed: besides
the seed (lpw-21.2), a set_world_allowlist that would store the owner's account beside 256 others,
and an owner's bind under Allowlist of an account a full list lacks, are refused with the same
too-many error and no write. (4) The seed runs only when the rule changes to Allowlist; Allowlist
set over Allowlist adds nothing. A world already on Allowlist when this ships is not seeded until
its rule next changes to Allowlist. (5) An owner who binds to a second account under Allowlist has
both listed; removing the first is the owner's call. (6) set_world_access's admit argument adds no
account to the list.

Build note (lpw-21): The owner's account is the account of config.owner_identity's own trusted
binding. A host who plays as a second identity (a shell keeps its owner token and admits its player)
is covered once the owner identity itself is bound to the host's account, which lpw-23 and lpw-24 do
for the host's daily check; until then nothing stops the host's own set_world_allowlist from leaving
out the account their player is bound to, and one more call puts it back. Leaving Allowlist and
returning undoes a removal (the kept list plus a new seed): Open lists every trusted binding again,
anyone's who bound meanwhile included, and Password lists whoever holds an admission row, which a
rule change gives each connected identity. A seeded account stays on the list after its player's
binding is erased, until the host removes it.

Build note (lpw-21): For lpw-22: under Allowlist an identity with no trusted binding is admitted by
its world_admission row (lpw-15), and a rule change gives every connected identity the rule in force
admitted such a row. Once a player can unbind, an account the owner removed from the list gets back
in by unbinding, whenever its identity holds an admission row (from the door, the owner's admit list
or a rule change). lpw-22's unbind deletes the binding and the nonce 'and nothing else'; it has to
close this, for example by dropping the caller's admission row with the binding.

Build note (lpw-21): A change to Allowlist is refused when more than 256 distinct accounts would be
listed (lpw-21.2), and under Open anyone may bind: a joiner can bind many identities to many
accounts, and world_binding has no bound (one row per identity that ever bound; one account may bind
any number of identities). The owner has no reducer that drops a binding, so the ways round are
Password first (it lists only identities holding an admission row) or deleting binding rows over SQL
as the database owner. The change to Allowlist also scans every world_binding row.

Build note (lpw-21): server-module/src/schema.rs documents world_allowlist as 'Written only by the
owner's set_world_allowlist'. Since lpw-21 a change to Allowlist (set_world_access) and a bind of
the owner's identity write it too, all through world_binding.rs and all in calls the owner makes, so
the lifecycle manifest's basis ('written only by the module owner') still holds. schema.rs is an
always-serial path outside this slice's touches, with st-13 and lpw-19 in flight, so the comment is
left for a slice that holds the file.

### lpw-22 — a player erases and reads their own world binding without the host

type: feature · tier: hard
touches: server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/lib.rs, evals/baselines/client-callable-reducers.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/unbind_world_account_reducer.ts, client/src/net/wireContract.json, game-core/src/lib.rs
after: [lpw-15, lpw-21]

- Decision: operator, 2026-11-22, monster-realm#847. In a world we do not operate, a player erases their own binding by a reducer and reads it through the owner-scoped view lpw-15 already ships; keep what a world holds about accounts and identities minimal and secure. No new table, column or export machinery (export is data about the person through simple queries on existing tables).
- Decision: operator, 2026-11-23, monster-realm#861 (recommendation accepted). An unbind of a binding the build counts also deletes the caller's `world_admission` row under every rule, so an account the owner removed can never get back in through an unbind; a removed player reaches the unbind only over a connection opened while admitted (the owner can still delete the binding row over SQL).
- Contract: `unbind_world_account()` deletes the caller's `world_binding` row, any outstanding nonce for `ctx.sender()` and, when the binding is one the build counts, the caller's `world_admission` row, and nothing else; on an official build it is refused with no write (lpw-8 (b)). It is the one reducer the access rule does not gate, so a player the host has removed can still erase their link. The game's `docs/DECISIONS.md` world-binding entry (written by lpw-15) is amended in place to state this.

- **lpw-22.1:** WHEN a bound identity calls `unbind_world_account` in a `local` or `private` world, THE SYSTEM SHALL delete that identity's binding, outstanding nonce and (for a counted binding) admission row, and write nothing else.

- **lpw-22.2:** WHEN the caller has no binding, THE SYSTEM SHALL succeed with no write.

- **lpw-22.3:** WHEN the world's rule (`Open`, `Password` or `Allowlist`) refuses the caller, including an account the owner removed from the list, THE SYSTEM SHALL still run `unbind_world_account` for that caller.

- **lpw-22.4:** WHEN `unbind_world_account` runs on an official build, THE SYSTEM SHALL refuse it with no write.

- **lpw-22.5:** WHEN an identity reads the owner-scoped binding view, THE SYSTEM SHALL return only that identity's own binding, and after lpw-22.1 none.

- **lpw-22.6:** WHEN an unbound identity later calls `join_game` on an enforcing build, THE SYSTEM SHALL refuse it as lpw-15.7 defines, until it binds again.
- DoD: lpw-22.1 to lpw-22.6 green; `just ci` green, `bindings-drift` clean; the game's `docs/DECISIONS.md` world-binding entry amended.

Build note (lpw-22): lpw-22 as built, where the section is silent or says otherwise. (1) The unbind
also withdraws the caller's world_admission row when the erased binding is one the build counts,
under every rule; this goes beyond the Contract's and lpw-22.1's 'and nothing else' and is what
closes R-lpw-21-UNBIND-READMIT: while a counted binding exists Allowlist governs the identity by its
account and leaves the row unread, so a kept row let a removed account back in (unbind after the
delisting; unbind while listed, then the delisting; either with the unbind under Password or under
Open and the player offline at the change back). Withdrawing only under Allowlist, or only for a
caller refused at the call, was measured to leave paths open. An uncounted binding (a key the build
does not hold) keeps the row. The wrong-password record is never touched. (2) lpw-22.6 as built:
under Open, and for the owner under every rule, an unbound caller's join_game gets acs-6.1's error
until it binds again; a non-owner who unbinds under Password or Allowlist is refused earlier by the
access check (no write) and binds again only through the owner (door, admission list, relayed bind).
(3) lpw-22.2 read literally: no binding row -> Ok with no write, an outstanding nonce kept; the
Contract's 'any outstanding nonce' applies when a binding is erased, expired nonce rows included.
(4) A bound caller whose account is pending deletion is refused by the deletion gate (DEL-06 census;
the cascade erases the binding); an unbound one gets lpw-22.2's Ok. (5) The build guard is lpw-15's:
refused on every build holding no attestation key (official, default, conflict, and world while
PRODUCTION_ATTESTATION_KEYS is empty). (6) The ungated reducer is reachable only over a connection
the connect reducer admitted: a removed player who has disconnected cannot unbind (every route runs
the connect reducer first, measured at 2.11.0, not re-measured at 2.12.0). (7) PROTOCOL_VERSION 2 ->
3, MIN_CLIENT_PROTOCOL stays 1. (8) client/src/net/wireContract.json, named in touches, does not
exist and was not created; types.ts and lib.rs needed no change.

Build note (lpw-22): Stale docs outside lpw-22's touches, for a slice that holds docs/local-play.md:
line 1335 says 'there is no unbind reducer' and line 549 'An unadmitted identity can call nothing'
(both false since lpw-22: unbind_world_account is ungated); lines 643-645 list the reducers the
official build refuses (unbind_world_account is a fifth).

### lpw-41 — the native test host runs procedures, with the HTTP answer stubbed

type: feature · tier: hard
touches: vendor/spacetimedb/**, vendor/native-host.patch, vendor/PRISTINE.sha256, vendor/README.md, server-module/src/native_host_tests.rs
after: [lpw-34]

- Residuals: R-lpw-35-NOTE894961.
- Contract: the vendored crate's native branches refuse a `ProcedureContext` (2.16.1: `src/lib.rs` panics, `src/http.rs` returns an error). A `cfg` edit in `vendor/native-host.patch` lets a native test build one, and `native_host_tests.rs` supplies the `procedure_*` host functions, as "Server-module tests run on our own host ABI…" (game `docs/DECISIONS.md`) allows. `Fixture` gains one way to run a procedure as a sender or as the database, at a time, with a queue of stubbed HTTP answers that also records each request. The wasm build of the crate is unchanged: every edit is behind a native `cfg`.

- **lpw-41.1:** WHEN a native test runs a procedure that sends an HTTP request, THE TEST HOST SHALL give it the next stubbed answer or error, and SHALL record the request's method, URL, body and timeout, and SHALL open no socket.

- **lpw-41.2:** WHEN a procedure sends a request with no stubbed answer left, THE TEST HOST SHALL fail that test with a message that says so.

- **lpw-41.3:** WHEN a procedure's `with_tx` body returns, THE TEST HOST SHALL keep its writes; WHEN `try_with_tx`'s body returns an error, or a body panics, THE TEST HOST SHALL keep none of that transaction's writes.

- **lpw-41.4:** WHEN a test changes a row while a procedure waits for its stubbed answer, THE PROCEDURE SHALL see the changed row in its next transaction.

- **lpw-41.5:** WHEN the release module is built, THE SYSTEM SHALL produce the wasm it produced at the merge base.
- DoD: lpw-41.1 to lpw-41.4 green on a test-only procedure, with lpw-41.5 shown by the two artefacts' hashes in the PR; `just ci` green.

Build note (lpw-41): For lpw-23 (and lpw-42, lpw-43), what lpw-41 built in
server-module/src/native_host_tests.rs: Fixture::run_procedure(Caller::Sender(id) |
Caller::Database, at, &mut HttpQueue, |ctx| ...) hands a real ProcedureContext to a plain fn.
HttpQueue::push(HttpAnswer::status(code, body) | HttpAnswer::error(text)) stubs the answers in
order, HttpAnswer::while_waiting(closure) runs test code while the procedure waits (lpw-23.4), and
HttpQueue::requests() returns each SentRequest {method, url, body, timeout}. Limits a test of lpw-23
will meet: request headers are not recorded and a stubbed answer has no headers; the timeout is
recorded and never enforced; ctx.timestamp and every transaction's timestamp are the one 'at' (the
clock does not move during a wait, so code that stamps from ctx.timestamp where it means
tx.timestamp passes here); ctx.connection_id() is None for both callers; sleep_until refuses
natively; a commit never fails. A request with no answer left gets an Err and fails the test when
the procedure returns; a second one in the same run stops the procedure at that request. The
fixture's module definition (Fixture::module_def) lists the trampoline procedure
native_host_run_procedure and no shipped procedure, so lpw-23.9's check of declared procedures reads
the built wasm (findDefinitionViolations), not the fixture. Fixture::writes_to counts insert, update
and delete calls and not datastore_clear; an aborted transaction restores the counts.

### lpw-23 — a world checks a player's account itself: first contact and every later connection

type: feature · tier: hard
touches: server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/guards.rs, server-module/src/schema.rs, server-module/src/lib.rs, server-module/src/lifecycle_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/privacy_enforcement_tests.rs, server-module/src/native_host_tests.rs, game-core/src/lib.rs, scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, evals/baselines/table-schemas.json, evals/baselines/client-visible-tables.json, evals/client-surface-privacy.eval.mjs, evals/account-e2e.eval.mjs, client/src/module_bindings/**, client/src/net/wireContract.json, docs/account-service.md, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-15, lpw-22, lpw-35, lpw-41, acs-14]

- Residuals: R-lpw-35-NOTE830006 stays open for acs-15.
- Design SSOT: the game's `docs/refactors/account-checks.md` §5 (design B, operator-delegated choice, monster-realm#874). §5.1, §5.3 and §5.6 bind here. This section replaces the attestation form of lpw-23 (monster-realm#848's cases 1 to 3 hold). lpw-42 builds the character move and lpw-43 the daily check and the address rule. The split is for size and nothing is deployed between them.
- Contract: `account_checks.rs` alone declares and writes `world_account {handle, identity, entitled, checked_at_ms, is_host}`, `world_check_budget` and `recheck_schedule` (all private), the view `my_world_account`, and the procedures `check_account(ticket)`, `check_account_for(who, ticket)` (owner only) and `recheck_account` (the database only). `entitled(ctx, profile)` reads `world_account` and no longer `world_binding`, so an attestation grants nothing from here on. Each build profile names the account service a world asks, or none. `unbind_world_account` deletes the caller's `world_account` row and, as now, its admission row. `is_admitted`, `set_world_allowlist` and the allowlist seeding (lpw-21) use handles. lpw-15's tables, views and reducers stay for lpw-33 to remove. A check that names the world presents its `ip:` names unconditionally until lpw-43. Until lpw-42, a handle another identity holds is refused.

- **lpw-23.1:** WHEN an identity the world does not know calls `check_account` with a ticket the service accepts, THE SYSTEM SHALL store the answered handle and entitlement for it in one transaction and tell the caller the outcome, positive or negative.

- **lpw-23.2:** WHEN a ticket is not 43 base64url characters, or 30 first-contact redeems were sent in the current minute, THE SYSTEM SHALL refuse the call and send no request.

- **lpw-23.3:** WHEN the service refuses, errors, answers a body that does not parse or takes more than 3 s, THE SYSTEM SHALL refuse the call and change no `world_account` row.

- **lpw-23.4:** WHEN another transaction changes a row the check decides on while its request waits, THE SYSTEM SHALL decide from the row as it is in the check's transaction.

- **lpw-23.5:** WHEN an identity that holds a `world_account` row connects, was last checked 10 minutes ago or more and has no re-check armed, THE SYSTEM SHALL arm one `recheck_account` run, SHALL admit it by its stored status until an answer lands, and SHALL then store that answer; a failed run leaves the status unchanged and is not run again in that connection.

- **lpw-23.6:** WHEN an answer carries a handle under a newer key, THE SYSTEM SHALL replace the old handle in `world_account` and in `world_allowlist` in the same transaction.

- **lpw-23.7:** WHEN `join_game` is called on an enforcing build, THE SYSTEM SHALL admit an identity whose `world_account` row says entitled, however old, and refuse every other with acs-6.1's error, an attestation binding included.

- **lpw-23.8:** WHEN anyone but the owner calls `check_account_for`, or anyone but the database calls `recheck_account`, THE SYSTEM SHALL refuse it and send no request; on a build that names no account service for worlds, every procedure SHALL refuse as its first statement.

- **lpw-23.9:** WHEN the module definition holds any procedure or schedule beyond the ones this slice declares, or any HTTP handler, HTTP route or row filter, THE SYSTEM SHALL fail `findDefinitionViolations`, and the reducer census SHALL fail on a procedure declared outside `account_checks.rs` or a write from one outside its named tables.

- **lpw-23.10:** WHEN an account is deleted or exported, or an identity calls `unbind_world_account`, THE SYSTEM SHALL erase or include that identity's own `world_account` row and no other's.

- **lpw-23.11:** WHEN an identity reads `my_world_account`, THE SYSTEM SHALL return its own row alone.
- DoD: lpw-23.1 to lpw-23.11 green with the HTTP answer stubbed (lpw-41); `just ci` green, `bindings-drift` clean; in the game's `docs/DECISIONS.md` the private-world account entries and "Observability: the module never times itself or calls out" rewritten to the built state.

Build note (lpw-23): From M-weekly-review-2026-11-27 (wr261127-a): a completed guest claim must also
erase the retired guest's world_account row (lpw-23 keys it by identity, like world_binding), and
the owner needs a drop of another identity's world_account row like wr261127-a's drop_world_binding,
else the allowlist seed-cap DoS (R-lpw-21-SEED-CAP-DOS) returns on design B's handles. Add both to
lpw-23's contract or to lpw-33's removal.

Build note (lpw-23): lpw-23 as built, where the section is silent or differs. (1) lpw-23.2:
check_account refuses at 30 redeems a minute; the owner's check_account_for counts in the same row
and is never refused by it (plan-review finding: free identities in an Open world could otherwise
starve the host's own relay). The spec text 'refuse the call' should name check_account. (2)
lpw-23.5: arming a re-check at connect stamps world_account.checked_at_ms, so an identity is asked
about at most once in 10 minutes whatever the run does (security lens: the host spends the one-shot
row before the run ends, and a failed run stores nothing, so a reconnect loop sent a request per
connection). checked_at_ms therefore means 'when the world last asked', not 'last answered':
lpw-43's 'last success 23 hours old' needs its own stamp. An identity pending deletion arms nothing.
(3) A re-check answered under a newer handle that another identity holds stores the standing on the
old row and keeps its handle (lpw-42's move settles which identity keeps the account). (4) An answer
with no handle is stored as not entitled whatever its entitled member says. (5) Procedures return
Result<bool, String> (check_account, check_account_for) and Result<(), String> (recheck_account); a
refusal is the Err text. (6) The wire contract gained a procedure rule
(client/src/net/wireContract.ts, widened): clientToServer.procedures {name: {args, returns}}; a
named type a return reaches is server-sent. (7) Spec note n1 is built here: a guest claim erases the
retired guest's world_account row, and drop_world_binding erases a named identity's world_account
row with its admission row. (8) For lpw-33: trusted_binding, bound_entitled, bound_accounts and
counts_under are already removed (dead once nothing reads a binding); drop_world_binding and
unbind_world_account now also serve world_account and must stay; bind_identity no longer writes
world_allowlist. (9) evals/account-e2e.eval.mjs seeds one world_account row for its deletion subject
with a check time a day ahead, so the rig sends nothing to an account service.

Build note (lpw-23): set_world_access gives every live connection an admission row when the rule
leaves Open, and drop_world_binding answers 'that identity holds no world binding' for an identity
with neither a world_account row nor a binding, so a host that closes an Open world its
account-check budget was being spent in cannot put those identities out (lpw-23 plan red-team
HIGH-1; the carry-over predates lpw-23). Smallest fix: let the owner's drop withdraw the admission
row of an identity that holds neither row, or add an owner-only reducer for it.

Build note (lpw-23): Stale text lpw-23 found outside its files: (a) justfile: 'just
module-definition' prints 'declares no HTTP handler, HTTP route or row filter' on success although
the check now also refuses an unlisted procedure or schedule. (b)
.claude/skills/spacetimedb-reducer/SKILL.md describes reducers only; it should name the three
procedures of account_checks.rs, their two-transaction shape (read again what you decide on; a body
logs nothing) and the definition check's allow-lists. (c) docs/refactors/account-checks.md section
5.8's removal list for lpw-33 still names functions lpw-23 removed (trusted_binding, bound_entitled,
bound_accounts). (d) Test names in world_binding_tests.rs and accounts_tests.rs still say 'bound' or
'counted' where the subject is now a world_account row.

### lpw-42 — one character per account in a world, whatever the client

type: feature · tier: hard
touches: server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/schema.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/privacy_enforcement_tests.rs, server-module/src/lifecycle_tests.rs, server-module/src/native_host_tests.rs, game-core/src/lib.rs, evals/baselines/table-schemas.json, evals/baselines/client-visible-tables.json, evals/account-e2e.eval.mjs, client/src/module_bindings/**, client/src/net/wireContract.json, docs/local-play.md, docs/DECISIONS.md
after: [lpw-23]

- Design SSOT: `docs/refactors/account-checks.md` §5.4 (operator, monster-realm#855). Adds the private table `world_move {identity, moved_at_ms}` and the view `my_world_move`. The move is a primitive of its own, never `rekey_all`.

- **lpw-42.1:** WHEN an identity that owns no character presents a ticket whose handle another identity holds, THE SYSTEM SHALL move that character's every row to the caller, point the handle at it, and leave the source identity nothing that a later move, deletion or export must find but its `world_move` row; finished battles stay under the source as history.

- **lpw-42.2:** WHEN the first identity checks in again with the same account, THE SYSTEM SHALL move the character back and delete its `world_move` row.

- **lpw-42.3:** WHILE either identity is in a battle or a trade, or the caller already owns a character, WHEN such a ticket is presented, THE SYSTEM SHALL refuse the move and change nothing.

- **lpw-42.4:** WHEN the source identity is connected, THE SYSTEM SHALL move its live position, and its later disconnect SHALL write nothing of the moved character.

- **lpw-42.5:** WHEN the ticket named neither a `spki:` name, a `dns:` name nor an `ip:` name the world has confirmed, THE SYSTEM SHALL move nothing (no `ip:` name is confirmed before lpw-43).

- **lpw-42.6:** WHEN an account is deleted or exported, THE SYSTEM SHALL erase or include its own `world_move` row, and an identity SHALL read its own alone.
- DoD: lpw-42.1 to lpw-42.6 green; `just ci` green, `bindings-drift` clean; the cost of one move for a full collection measured and recorded in `docs/local-play.md`.

Build note (lpw-42): lpw-42 as built, where the section is silent or differs. (1) Presence is not
re-keyed: a source that is in the game has its character's zone, tile and facing saved as the
destination's last_position, and its character, move_intent and player rows are deleted; the
destination's own join_game makes a new character there. Measured reason: guards::authorize_move
refuses an input sequence at or below move_intent.last_input_seq, a relay's who is not connected,
and lpw-24.1 calls join_game after check_account. The design's 'the player row included'
(account-checks.md 5.4) is met as: no player row stays behind. (2) lpw-42.1 'nothing but its
world_move row; finished battles stay': also left under the source are playtest_event (7-day
telemetry of its battles, as the guest claim leaves it; erasing it is a full-table scan per move),
player_session, world_admission (deleted only when the access rule was refusing the source before
the move, so a move admits nobody under Allowlist), world_admission_attempt, world_binding,
world_bind_nonce and account. (3) lpw-42.3 refusals as built: the caller owns a character -> 'this
identity already plays a character here'; either identity in an ongoing battle, a trade offer or a
trade session, or the source's account pending deletion (not in the EARS: the cascade keyed on the
source must still find the character) -> one reason, 'this character cannot change clients right
now'; lpw-42.5's name rule -> 'this account already plays here under another identity'; a failed
monster re-key -> 'the character could not be moved'. 'Change nothing' excludes world_check_budget,
charged by the transaction before the request. (4) join_game and complete_guest_claim refuse an
identity that holds a world_move row ('this character is playing on another client; sign in again to
play here') until its next successful check: where a token or an open build entitles the source it
would otherwise be granted a second starter. (5) A handle whose holder owns no character is
re-pointed the same way and the holder gets a world_move row. (6) is_host stays with the handle's
row through a move (for lpw-43). (7) name_carries_move(name, ip_confirmed) in account_checks.rs is
the seam for lpw-43.6; the shell passes false. (8) The deletion cascade and the guest claim erase
world_move (account_checks::erase_world_move); unbind_world_account and drop_world_binding do not.
(9) Under Allowlist a source with no admission row is refused at connect after the move and returns
only through the owner's relay, so lpw-24.5's screen is reachable under Open and Password, and under
Allowlist only for a source that holds an admission row. (10) Cost: 2 write calls per monster, 1 per
item stack, 1 per quest row and about 30 more; 237 for 100 monsters (docs/local-play.md). Wall-clock
on a published module was not measured. (11) PROTOCOL_VERSION is 8; my_world_move {identity,
moved_at_ms} is in the bindings for lpw-24.5. (12) touches widened: server-module/src/ranking.rs and
its tests (ranking::move_profile re-keys the whole profile row; rekey_profile tombstones the source
row in place, which owns_character counts).

Build note (lpw-42): Stale text lpw-42 found outside its files: (a) server-module/src/lib.rs module
comment says the procedures write account_checks' tables and the host's allowlist; they also write a
character's tables through accounts::move_character and world_admission. (b) 'Called only from
accounts::rekey_all' or '...account_deletion_reaper' doc lines that move_character now also calls:
npc.rs (rekey_npc_state, erase_npc_state), economy.rs (rekey_wallet, erase_wallet), pvp.rs
(erase_pvp_rows), monster_mgmt.rs (rekey_monsters; and the update_monster_synced note that the one
owner-only write is the guest claim, whose guards leave neither identity a player row),
inventory.rs, raising.rs, evolution.rs, onboarding.rs, schema.rs rekey_formation, access.rs
withdraw_admission. (c) ARCHITECTURE.md: the account_checks row of the module table and the
'Private, owner-readable' list name neither world_move nor my_world_move, nor the character move.
(d) docs/refactors/account-checks.md 5.4 says the move carries the player row and names
account_checks_tests.rs as the one test file; 5.9 lists the move's cost as not measured. (e) Test
names ending _lpw23_1 and _lpw23_4 in account_checks_tests.rs were rewritten to the move rule
(a_handle_another_identity_holds_is_stored_for_the_caller,
a_handle_taken_during_the_wait_is_judged_as_held_after_the_wait).

Build note (lpw-42): unbind_world_account, the owner's drop_world_binding and a guest claim delete a
world_account row while its identity keeps the character, so the handle reads as free: a later check
from another identity of the same account inserts a new row and its join starts a second character
with a second starter kit, and the first character is unreachable on an enforcing build (its
identity holds no account row; a check under the handle is refused because it owns a character,
lpw-42.3). Smallest fixes: refuse the unbind and the drop while the identity owns a character, or
let a caller that owns a character take a handle whose holder owns none; for the claim, re-point the
guest's row to the claimer. world_binding.rs is outside lpw-42's touches.

Build note (lpw-42): A ticket is a bearer credential for its 60 s and names no redeeming identity
(account_checks.rs TicketCheck): whoever redeems it first names the identity. Before lpw-42 a ticket
for an account that already plays in the world was refused; since lpw-42 it moves that account's
character to the redeemer, who can then hold a trade session open against the move back. Fix on the
service side: POST /ticket takes the world identity the client connects under, and POST /world/check
answers it, so the world refuses a redeem for any other identity.

Build note (lpw-42): Three bounds lpw-42 does not set. (a) A move has no cooldown: two clients of
one account can move a character back and forth at the world's check budget (30 a minute), each move
re-writing the whole collection and, for a ranked player, rescanning the profile table. (b) A
world_move row of an identity that never returns (every browser session connects under a fresh
identity) is kept until that identity checks in, is deleted or claims; nothing sweeps it. (c) A
deletion requested by an identity whose character moved away erases only that identity's leftovers;
the character stays under the identity that holds it, which has no account row on a world build. (d)
A partner standing beside a connected source can hold a trade session open against a move (lpw-42.3
refuses while in a trade).

### lpw-43 — the server's own daily check, and an address that changes hands

type: feature · tier: hard
touches: server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/schema.rs, server-module/src/privacy_enforcement_tests.rs, server-module/src/native_host_tests.rs, game-core/src/lib.rs, scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, evals/baselines/table-schemas.json, client/src/module_bindings/**, client/src/net/wireContract.json, docs/local-play.md, docs/DECISIONS.md
after: [lpw-42]

- Design SSOT: `docs/refactors/account-checks.md` §5.1 (3) and §5.5; `decision-defaulted:address-changes-hands=accept-narrowed-for-early-access`. Adds the private tables `world_egress` and `host_check_schedule`, the owner-only reducer `set_host_identity(who)` and the scheduled procedure `host_account_check` (the database only), and allows exactly these in the definition check and the census.

- **lpw-43.1:** WHEN the owner calls `set_host_identity`, THE SYSTEM SHALL mark that identity's `world_account` row, clear every other mark and arm the hourly check; anyone else SHALL be refused.

- **lpw-43.2:** WHEN the hourly tick runs, and the last success is 23 hours old or more or the world's names changed since it, THE SYSTEM SHALL ask about the marked handle and no other, and store the answer; otherwise it SHALL send nothing.

- **lpw-43.3:** WHEN that request fails, THE SYSTEM SHALL leave the status unchanged and ask again at the next tick.

- **lpw-43.4:** WHILE a joining player stays connected through 48 simulated hours of ticks, THE SYSTEM SHALL send no request about that player beyond the one its connection armed.

- **lpw-43.5:** WHEN an answer reports an address, THE SYSTEM SHALL store it for its family, and SHALL present an `ip:` name only while no address of its family is stored, or the stored one equals it and was confirmed in the last 25 hours; a `spki:` or `dns:` name is always presented.

- **lpw-43.6:** WHEN a ticket's only name is an `ip:` name the world has confirmed under lpw-43.5, THE SYSTEM SHALL allow lpw-42's move.
- DoD: lpw-43.1 to lpw-43.6 green; `just ci` green, `bindings-drift` clean; the changed-address part of the game's `docs/DECISIONS.md` entry rewritten to the built state.

Build note (lpw-43): lpw-43.5's presentation rule can leave a world closed to first contact: once
the stored address of a family is 25 hours old or differs from the world's ip: name, the name is not
presented, and only an answer refreshes the row (the hourly host check when a host is marked, or the
re-check of a known identity that connects). A world reached only by an ip: name, with no marked
host and no returning player, then refuses every first contact (no name to present) until the owner
adds a spki: or dns: name. Plan red-team MED-1. Smallest fix: present an ip: name of the asked
family whatever the row says and keep the decision where lpw-43 already makes it, in the transaction
that stores the answer, against the address that answer reports; it needs lpw-43.5 reworded. Weaker
fix: a names change deletes the world_egress rows.

Build note (lpw-43): The client-surface privacy check's hidden-type roster does not list lpw-43's
two private row types, WorldEgress and HostCheckSchedule (the check's script is outside lpw-43's
touches and cannot be granted). privacy_enforcement_tests.rs proves both tables private in the
generated definition and that no view returns their rows; the roster is the second net that would
catch a later view over them. Add both type names to that roster.

Build note (lpw-43): lpw-43 as built, where the spec text is silent or narrower. (1) A world whose
ip: names are of both address families asks over IPv4 and never presents the IPv6 one: one request
reports one family, and lpw-43.5's 'only while' is read as a necessary condition. (2)
set_host_identity refuses, after the owner check and in this order, an identity whose account is
pending deletion, a build that names no account service, and an identity with no world_account row
('that identity holds no account here'). (3) A redeem stores the answer's address in a transaction
of its own before the one that stores the account, where docs/refactors/account-checks.md section
5.1 has one transaction: a refusal aborts the storing transaction and lpw-43.5 stores the address of
every answer. (4) The answered name must be one the world presents when the answer lands, that
answer's own address counted, so a world whose requests leave from another address than its ip: name
checks nobody in through that name, the first redeem included. (5) 'The last success' is
host_check_schedule.last_success_ms; the row is deleted and re-inserted, never updated (the pinned
host re-queues an updated scheduled row at the call and drops the entry when the transaction aborts;
read in its source at v2.16.1, not measured). (6) The host's check sends nothing while the marked
account is pending deletion, stores no status for one that entered deletion during the wait, and
stamps a success only when the world still asks over the address family the request went over. (7)
world_egress is NotOwned in the lifecycle manifest: the world's own address, keyed by no identity.
(8) The ip: prefix is case-sensitive, as the account service writes it: a name spelled IP: is not an
address name and is always presented. (9) An answer that reports an address of the other family than
the one asked, which needs a check name that resolves to both families, is stored under its own
family and leaves the asked family's row to vouch for up to 25 hours. (10) On the pinned host each
transaction of a procedure carries the time it opened
(crates/core/src/host/wasmtime/wasm_instance_env.rs, procedure_start_mut_tx, v2.16.1), not the time
the procedure started; the native test host gives every transaction of one run the run's time.

Build note (lpw-43): The closed-to-first-contact case is wider than a world reached only by an ip:
name. A world that also lists a spki: or dns: name withholds its ip: name once the stored address is
stale or differs; the account service then spends every ticket issued under that name and answers
403 with no address (account-service/src/worldTicket.ts), so a browser joiner's ticket is refused,
spent and refreshes nothing. Only a re-check of a known identity or the host's own check refreshes
the row. The refusal a world gives when it withholds every name is 'this world has no name to check
an account under', which reads as if the owner had set none.

Build note (lpw-43): Text outside lpw-43's files that the slice left stale. ARCHITECTURE.md's server
module table names three procedures of account_checks and neither set_host_identity nor
host_account_check, and its table list lacks world_egress and host_check_schedule.
docs/refactors/account-checks.md section 5.1 stores a redeem's egress address in the transaction
that stores the account (it is stored first, in its own), and section 5.5 says a new world's first
contact can redeem through an ip: name before an address is stored (it can only when the answer
reports the name's own address). .claude/skills/spacetimedb-reducer/SKILL.md says no std::net, while
account_checks.rs uses std::net::IpAddr as a pure value type that clippy allows.

### lpw-24 — the client gets a world its ticket, and a browser keeps nothing past its session

type: feature · tier: hard
touches: client/src/net/worldTicket.ts, client/src/net/worldTicket.test.ts, client/src/net/authToken.ts, client/src/net/authToken.test.ts, client/e2e/local-identity.spec.ts, client/src/net/oidc.ts, client/src/net/oidc.test.ts, client/src/net/connection.ts, client/src/net/connection.test.ts, client/src/net/store.ts, client/src/net/store.test.ts, client/src/net/shellDocument.ts, client/src/net/connectionConfig.ts, client/src/shell/session.ts, client/src/main.ts, client/src/main.worldAccount.test.ts, client/src/main.targetKindGate.test.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.test.ts
after: [lpw-15, lpw-19, lpw-23, lpw-42]

- Design SSOT: the game's `docs/refactors/account-checks.md` §5.1, §5.4 and §5.7 (operator, monster-realm#848 and monster-realm#855). This is the client flow lpw-15 deferred; it replaces lpw-15.6 and carries lpw-15.8. A browser at a friends server gets its ticket from the code redemption lpw-19 designed (R-lpw-19-BUILD); this slice takes a ticket from one source interface and builds the source that holds an ID token. A development recipe it needs (`justfile`) is named in the PR body for the supervisor.
- Contract: the client asks `POST /ticket` for the world as its own software authenticated it and calls `check_account` only when the world holds no `my_world_account` row for its identity; a known identity joins with no request, because the world re-checks it. A ticket is held in memory until it is spent. The daily host check is the server's (lpw-43). In a browser a `local` or `private` target keeps its reconnect token per tab; lpw-2.1, lpw-2.5 and lpw-2.7 hold for the desktop shell only.

- **lpw-24.1:** WHEN the client opens a `local` or `private` world that does not know its identity and the service answers, THE CLIENT SHALL call `check_account` with the ticket before `join_game`.

- **lpw-24.2:** WHEN the world knows its identity, THE CLIENT SHALL call `join_game` with no request to the account service and show the module's answer.

- **lpw-24.3:** WHEN the service cannot be reached for a world that does not know the identity, THE CLIENT SHALL say that a first visit needs the account service and offer to try again.

- **lpw-24.4:** WHEN the check answers not entitled, THE CLIENT SHALL show acs-7.2's not-owned message (lpw-15.8).

- **lpw-24.5:** WHEN `my_world_move` holds the caller's row, THE CLIENT SHALL say the character is playing on another client since that time and offer to sign in again, which runs lpw-24.1.

- **lpw-24.6:** WHILE the client runs in a browser toward a `local` or `private` target, THE CLIENT SHALL write neither the reconnect token nor a ticket to storage that outlives the tab, and SHALL remove a token an earlier build left there for that target.

- **lpw-24.7:** WHEN the desktop shell relaunches into a world it knows, THE CLIENT SHALL resume the identity with no ticket request.

- **lpw-24.8:** WHEN the client boots toward any target and opens no `local` or `private` world, THE CLIENT SHALL make zero requests to the account service for a world.
- DoD: lpw-24.1 to lpw-24.8 green; `just ci` green.

Build note (lpw-24): lpw-24 as built, where the section is silent or differs. (1) The shell document
gains two optional fields (client/src/net/connectionConfig.ts): top-level host, whose only value is
'desktop', and connection.fingerprint (1 to 128 characters of A-Z a-z 0-9 - _); both accepted with
every kind; shell/config.ts exports DESKTOP_SHELL and WORLD_FINGERPRINT. 'In a browser' is: the
document carries no host. (2) tokenPersistenceFor(kind, desktop) keeps a token on the device only
for local or private in the desktop shell; connect() removes this target's localStorage token once
before its first build for a local or private target kept per tab (removed, not carried over). (3) A
ticket comes from one interface, TicketSource { ticket(world), signIn() }
(client/src/net/worldTicket.ts); the one source built holds an ID token in memory and is built only
for a local or private target, outside the desktop shell, when the new build value
VITE_MR_WORLD_TICKET_ISSUER is set (the OIDC client id and redirect are the existing
VITE_MR_OIDC_CLIENT_ID and VITE_MR_OIDC_REDIRECT_URI) and worldNameFor gives a name. lpw-1.1 and
lpw-1.4 therefore hold unless that value is set, and then OIDC requests are made only during a first
contact; connect still gets signIn off and no account token. With no source (every shipped build
today, the desktop shell included) a world is joined as before and the module's answer is shown; an
ownership refusal from a world that does not know the identity reads 'a first visit needs the
account service' as a status line, not the not-owned line. (4) worldNameFor names a local target
spki:<fingerprint>/<db> only on a loopback host with a fingerprint in the document, and a private
target only over wss, as ip:<address>:<port>/<db> or dns:<host>:<port>/<db>; a fingerprint names
nothing for private in a browser. (5) Only the page's first snapshot of an unknown identity runs
first contact by itself; later ones say again what the gate was last told and wait for the player
(Connection.checkIn), because an account gets ten tickets a minute across every world. This also
holds when the link dropped before that first ticket arrived: the player then presses the gate's row
once. A ticket request gets 15 seconds. (6) check_account answering 'this server checks no account'
is joined as before; 'the account service gave no answer' reads as lpw-24.3; any other refusal shows
the world's text when it is 1 to 160 printable ASCII characters. (7) A local or private world's
ownership refusal never withholds a later join (the world asks about a known account again by
itself). (8) The world's gate is the menu frame's gate mode (shell/session.ts buildWorldGateView),
12 new catalog keys world.gate.*. (9) net/store.ts and net/oidc.ts needed no change: the join gate
reads the SDK cache and the OIDC client already keeps its flow per tab. touches widened:
client/src/shell/config.ts, client/src/ui/i18n/catalogParity.test.ts. (10) The whole path against a
live account service runs only against hosted-dev (a procedure cannot reach a loopback service); the
PR body names the development recipe.

Build note (lpw-24): For lpw-11, lpw-17, lpw-18 and acs-12 (from lpw-24). lpw-11: the shell's
worldEntry.ts must write top-level host: 'desktop' into every document it builds, or a relaunch
starts a new identity (lpw-11.7) and the page builds a page-held ticket source; the client reads
nothing else to tell the shell from a browser. lpw-17 and lpw-18: a gate that serves the page to a
browser must never write host, or a browser joiner keeps its token in localStorage (lpw-24.6).
lpw-18: the fingerprint the invite prints must fit connection.fingerprint's alphabet (A-Z a-z 0-9 -
_, 128 at most) or connectionConfig.ts is widened there; spki: for a pinned private target is not
computed by worldNameFor, because only a shell that enforced the pin may name it, so the shell names
it (or worldNameFor gains a pinned input then); whatever writes a world's ip: and dns: names must
spell them as worldNameFor does (host as the URL parser writes it, IPv6 in brackets, the port always
written). acs-12 and R-lpw-19-BUILD: the shell bridge and the code redemption are two more
TicketSource implementations handed to connect() as world.tickets; until one exists the desktop
shell has no source and a first visit to an enforcing world reads 'a first visit needs the account
service'.

Build note (lpw-24): Stale text lpw-24 found outside its files: (a) docs/local-play.md section 3
'What identifies a player between launches' says a local or private target keeps its token in the
origin's localStorage and cites the decision entry by its earlier title; the entry is now 'The
desktop shell keeps a single-player or friends world's reconnect token on the device; a browser
keeps every target's per tab'. (b) docs/local-play.md 'The design later work elaborates against'
lists the client's bind flow and the name function in client/src/net/attestation.ts as not built; a
browser page's names are worldNameFor in client/src/net/worldTicket.ts and the client flow is the
ticket flow. (c) docs/refactors/account-checks.md section 5.4's table says a browser's private
target 'never writes localStorage' is proved in authToken.test.ts alone; connection.runtime.test.ts,
main.targetKindGate.test.ts and e2e/local-identity.spec.ts hold it too, and section 5.7's lpw-2 row
should name the shell document's host field. (d) README.md's paragraph on kind does not state the
storage rule.

Build note (lpw-24): A browser page removes only its own target's reconnect token from localStorage
(lpw-24.6 names that target's). Tokens that earlier builds left there under other targets' keys
(another world served from the same origin, or another spelling of the same uri) stay on a shared
computer until that target is opened again. Smallest fix: a page that keeps its token per tab
removes every mr.authToken.v1 key of its origin's localStorage once at connect.

Build note (lpw-24): Two things the world's gate does not show yet. (1) A re-check that turns
my_world_account.entitled false while the player is connected shows nothing: the join gate reads the
row only at a snapshot, so the player meets reducer refusals (lpw-36) until the next connection,
where the join's refusal raises the not-owned gate. (2) With no ticket source, a my_world_move row
that is deleted while the page is open (the owner relays a check for that identity) does not rejoin
until the next connection, and the status line stays. Smallest fix for both: handle the two views'
insert and delete on the live connection as the join gate handles a snapshot.

Build note (lpw-24): The development recipe lpw-24's section asks for is not in the repository:
justfile and client/vite.config.ts are outside the slice's files. The dev server's shell document is
always kind test with no fingerprint (client/vite.config.ts shellDocument), so no vite dev page can
be a local world that names itself. The recipe needs two plugin inputs (a kind and a fingerprint for
the served document), a publish of the module with --no-default-features --features dev_issuers (it
asks hosted-dev's /world/check), a set_world_names call with spki:<fingerprint>/<db>, and the client
built with VITE_MR_WORLD_TICKET_ISSUER, VITE_MR_OIDC_CLIENT_ID and VITE_MR_OIDC_REDIRECT_URI for an
origin hosted-dev registers as a sign-in redirect. The pull request body has the recipe text.

### lpw-25 — a change an older client cannot read fails the build until `MIN_CLIENT_PROTOCOL` rises

type: feature · tier: hard
touches: client/src/net/wireContract.test.ts, client/src/net/wireContract.json, client-wasm/src/lib.rs, game-core/src/lib.rs, docs/DECISIONS.md
after: [lpw-15, lpw-34]

- Operator, 2026-11-22 (decision review, concern 2). "The module publishes its protocol numbers…" says its bump rule has no test, and the failure it guards is silent: the 2.11.0 SDK throws inside its row decoder on a subscribed row that gained a column, with neither an applied nor an error callback.
- Contract: one committed file, `client/src/net/wireContract.json`, holds one entry per `PROTOCOL_VERSION`, appended and never rewritten; entries below `MIN_CLIENT_PROTOCOL` may be deleted. An entry is read from the generated bindings (`client/src/module_bindings/`), never from hand-written source, with names as they travel on the wire, in two parts. Server to client: every subscribable table and view with its columns in order and its primary key, and every type reachable from a column, with its fields or variants in order. Client to server: every reducer with its arguments in order, and every type reachable only from an argument. The check: the current bindings must keep every entry from `MIN_CLIENT_PROTOCOL` up to the current number. For the server-to-client part any difference in something an entry holds breaks it. For the client-to-server part a removed, re-typed or reordered argument, field or variant breaks it, and an added variant or a new reducer does not. The test reads both numbers through wasm exports; `min_client_protocol()` is added to `client-wasm` beside `protocol_version()`, with the parity test its neighbour has. The test's update mode writes only a missing entry for the current `PROTOCOL_VERSION` and never overwrites one; a slice still iterating deletes its own new entry by hand, so the deletion shows in its diff. Bootstrap: nothing is deployed, so this slice raises `MIN_CLIENT_PROTOCOL` to the current `PROTOCOL_VERSION` and records that one entry. Every later slice that changes the bindings appends its entry: the two files it needs for that (`client/src/net/wireContract.json`, `game-core/src/lib.rs`) are in the `touches:` of lpw-20 to lpw-23 and lpw-32.

- **lpw-25.1:** WHEN the generated bindings differ in any way from the entry recorded for the current `PROTOCOL_VERSION`, or the file holds no entry for it, THE SYSTEM SHALL fail the client test run until `PROTOCOL_VERSION` rises and its entry is recorded.

- **lpw-25.2:** WHEN the generated bindings break, as the contract defines for each direction, anything held by any entry from `MIN_CLIENT_PROTOCOL` to the current number, THE SYSTEM SHALL fail the client test run until `MIN_CLIENT_PROTOCOL` rises above every entry the change breaks.

- **lpw-25.3:** WHEN the bindings differ from those entries only by tables, views, reducers or types none of them holds, or by a variant added to a type reachable only from a reducer argument, THE SYSTEM SHALL pass with `MIN_CLIENT_PROTOCOL` unchanged.

- **lpw-25.4:** WHEN a table an entry above `MIN_CLIENT_PROTOCOL` first recorded gains a column, THE SYSTEM SHALL fail as lpw-25.2 does (a client at that entry's number subscribes it). The operator kept this rule although SDK 2.16.1 skips a trailing top-level column (monster-realm#873): nothing is deployed, so it costs nothing now; revisit before early access.
- DoD: lpw-25.1 to lpw-25.4 green, each watched failing once on bindings regenerated from an uncommitted scratch schema edit; `just ci` green; "The module publishes its protocol numbers…" in the game's `docs/DECISIONS.md` rewritten to name the check.

Build note (lpw-25): lpw-25 as built, where the section is silent. (1) The logic lives in
client/src/net/wireContract.ts (widened: the tester-owned test file cannot hold the implementation);
the test file is the shell (bindings import, wasm numbers, JSON read/write, update mode). (2) Member
names: tables, views, columns and reducers by wire name; fields, variants and arguments by the
bindings' own keys (BSATN sends them by position and the bindings hold no other name). A renamed
member counts as a change. (3) Client to server, an ADDED argument or product field breaks
(positional BSATN), and only a variant appended at the end of a sum keeps an entry; an inserted
variant is a reorder. (4) Fail loud: bindings that declare a procedure, an event table or an outbox
table are refused (the contract has no rule for them; the slice that adds one extends it). (5)
Beyond the EARS: every number in [MIN_CLIENT_PROTOCOL, PROTOCOL_VERSION) must hold an entry (so
PROTOCOL_VERSION rises by one), an entry above PROTOCOL_VERSION fails, the file parses strictly, and
an update-mode run that writes the file fails (only a run that writes nothing passes). (6)
Bootstrap: MIN_CLIENT_PROTOCOL 1 -> 4 and entry 4 recorded; protocol 4 had already removed the admit
reducer and set_world_access's password argument (#863), so a protocol 1-3 client could not talk to
it anyway. (7) The appended-column rule stays breaking as lpw-25.4 says although SDK 2.16.1 skips
trailing top-level columns: the tolerance does not cover a field appended inside a named type, and
telling the two apart would model the SDK decoder; recorded in docs/DECISIONS.md as a default the
operator may overrule.

Build note (lpw-25): Residual of the lpw-25 contract: a hand edit of a recorded entry (rewriting a
merged entry to match new bindings, hollowing or deleting part of an older one) passes the check;
only diff review catches it, as the spec's own 'deletes its own new entry by hand, so the deletion
shows in its diff' assumes. A merge-time comparison of the entries at the merge base against the
branch's (every base entry at or above MIN_CLIENT_PROTOCOL byte-identical) would close it; it needs
the base commit, which a vitest run in a shallow CI checkout does not have, so it belongs to the
supervisor's merge audit or a CI step.

Build note (lpw-25): Outside lpw-25's touches, found by its lenses: while PROTOCOL_VERSION ==
MIN_CLIENT_PROTOCOL (both 4 after the bootstrap) a swap of the two numbers is invisible, so the
'kills: the numbers swapped' claims at server-module/src/module_info_tests.rs:40 and
server-module/src/content_tests.rs:2409 and scripts/smoke-republish.sh:182's restore check hold only
once the numbers differ (they regain teeth at the next PROTOCOL_VERSION rise). The wasm-boundary
skill (.claude/skills/wasm-boundary/SKILL.md, 'The exports are ...' list) names neither
protocol_version nor min_client_protocol; skills are not grantable to a build run.

### lpw-26 — a zone's movement tick runs only while there is work for it (design)

type: design · tier: hard
touches: docs/refactors/idle-tick.md, docs/DECISIONS.md
after: [lpw-25, lpw-34]

- Residuals: R-lpg-0-IDLETICK.
- Operator, 2026-11-27 (monster-realm#888, the recommendation accepted): the empty ticks stay; build zt-1 (design C, the NPC's row written once a step) and stop; a reduced-motion NPC step drawn with no walking frame is accepted; zt-2 (design D) is not built. Revisit when the world has many zones holding a resting player.
- Operator, 2026-11-22 (decision review, concern 3). A zone with a player in it commits a `movement_tick` transaction every `STEP_MS` whether or not anything moves: 1.24 MiB of commit log an hour for one player standing still, 8.21 walking and 44.99 for eight, with no shrink seen (`docs/local-play.md` §4). The operator wants the empty transactions gone for disk, bandwidth and reducer-thread reasons, client prediction kept, and a remote player's stop never left wrong on another client. Ordered after lpw-25 by the operator; nothing in it depends on that slice.
- The design to judge, over at least two alternatives: a tick armed as a one-shot only while work is pending (an undrained input that can drain, a character whose row still shows a step that has ended, an NPC move coming due), which does not re-arm when it finds none; NPC wander derived from the clock or scheduled at its next move. Alternatives include a slower interval while a zone is quiescent and leaving the interval and shrinking what each tick writes. The smoothness contract ("Bounded client prediction", "Held keys", "Remote interpolation") is the constraint. Each alternative is measured from an unmerged prototype branch whose commit the record names; the slice merges no code. Whether an event table (rows broadcast and not stored) fits any of it is answered for the SpacetimeDB version the game pins.

- **lpw-26.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/idle-tick.md`, for each alternative and for today, the transactions per hour (from the host's `/v1/metrics` reducer counters) and commit-log bytes per hour (by `docs/local-play.md` §7's method) for one player standing still, one walking and eight walking, in a zone with NPCs and in one without, and the bytes of one transaction that writes no row.

- **lpw-26.2:** WHEN the design is recorded, THE SYSTEM SHALL show by measurement on the pinned host (2.16.1 after lpw-34) that under the chosen alternative a walking player's step-timing distribution is no wider than today's (`docs/send-pipeline-depth.md`), that a remote client receives the row that ends a walk no later than it does today, what a client that reconnects mid-walk is sent, and what arming from the intake reducers adds to a walking player's rows.

- **lpw-26.3:** WHEN the design is recorded, THE SYSTEM SHALL name everything the interval tick does today with how it is done under the chosen alternative: NPC wander; releasing an NPC from a conversation that ended; the drain lock while a battle holds a queue (a held queue is not work); the grass trigger; warps; publishing the standing row and settling it to Idle; the disarm and the NPC reset when the last player leaves; the recovery after a tick whose transaction failed (a one-shot row is consumed and its re-arm rolled back); and converting the interval rows a live database holds at publish. It SHALL name the slices that build it, by a note in this spec.

- DoD: the record, a judge's scores over the alternatives, and "An empty zone does no work; no state depends on a tick having run" amended in the game's `docs/DECISIONS.md`.

Build note (lpw-26): lpw-26 chose C: the movement interval row stays, and an NPC's wander step is
written once, at rest (the game's docs/refactors/idle-tick.md; a judge scored C 87, today 81, D 69,
D without its one-shot 69, B 60 and A 43 of 100). Measured on SpacetimeDB 2.16.1: a transaction that
writes no row adds nothing to the commit log and sends nothing, so R-lpg-0-IDLETICK's 1.24 MiB an
hour is the wandering NPC's row written twice a step (0.62 written once), and an empty tick costs
0.14 % of one hardware thread for each zone with a player at rest. The record names two slices, zt-1
and zt-2, each with its own note here. zt-2 (design D, the empty ticks go) is built only on the
operator's answer to monster-realm#888, which also asks about C's reduced-motion change; the record
takes the defaults (no zt-2; accept). lpw-26.2 is shown for C within the spread of today's own runs,
not as less-or-equal on every statistic: without NPCs C's standard deviation is 0.49 ms against 0.48
and its walk-ending row 200.0 ms against 199.9 at the median. The prototypes and the rig are
unmerged branches proto/lpw-26-* of the game repo. The record is deleted by zt-2, or by the change
that records the operator's no.

Build note (lpw-26): lpw-26 names a new slice zt-1 (after lpw-26; docs/refactors/idle-tick.md
section 7 line 1): an NPC's wander step is written once, at rest. A game-core rule returns the step
with action Idle on the new tile, placed below line 61 of game-core/src/npc/rules.rs (which
.cargo/mutants.toml pins by line), and the wander block of movement_tick writes what it returns; no
schema change, no new row, no new reducer. Criteria: a wander step writes the NPC's character row
once, Idle on the new tile, and no later tick writes it to settle it; the tick's settling branch for
a character with no intent row stays; the client draws a step that arrives as Idle as a walk until
the NPC is on its tile (a new renderResolver test: none feeds a step that arrives as Idle today); an
idle player beside the NPC costs 0.62 MiB of commit log an hour where it costs 1.26, by
docs/local-play.md section 7's method; docs/local-play.md section 4 no longer says each tick commits
a transaction of about 72 bytes. Touches: game-core/src/npc/rules.rs,
game-core/src/npc/rules_tests.rs, server-module/src/movement.rs,
server-module/src/movement_tests.rs, client/src/render/renderResolver.test.ts, docs/DECISIONS.md,
docs/refactors/idle-tick.md, docs/local-play.md. Under reduced motion the NPC's step is then drawn
without its 200 ms walking frame: a player-visible default the operator may overrule
(monster-realm#888, question 2). File list read at game commit 26e1e085; read it again when the
slice is sectioned.

Build note (lpw-26): lpw-26 names a new slice zt-2 (after zt-1, and blocked on the operator's yes to
monster-realm#888 question 1; docs/refactors/idle-tick.md sections 6.2, 6.3 and 7 line 2): the empty
ticks go (design D). A zone holds its STEP_MS interval row only while a character in it has work; an
intent write to a zone with no row arms a one-shot at the next multiple of STEP_MS, never earlier
than one STEP_MS after the writer's character was last touched, and that tick inserts the interval
row; an interval tick deletes its own row after a second of rest. NPC wander moves to a new private
scheduled table npc_wander_schedule and a scheduler-only reducer npc_wander_tick, one interval row
per zone with a player and an NPC that wanders: an additive schema change, and PROTOCOL_VERSION
rises by one with MIN_CLIENT_PROTOCOL unchanged (regenerated bindings gain one type, 7 lines of
types.ts, measured on the prototype). Costs measured on the prototype: 237 bytes of commit log per
burst of work, 1.7 ms on the first step interval of a walk from rest, and a failed opening tick
leaves its input waiting for the next key press (the game client never sends again by itself). The
record's criteria and touches are in its section 7; they include server-module/src/schema.rs, the
censuses in privacy_enforcement_tests.rs, evals/baselines/table-schemas.json,
evals/account-e2e.eval.mjs, client/src/module_bindings/types.ts, client/src/net/wireContract.json,
sim-harness/src/bin/mr_load_driver.rs and ops/observability. The judge names one change to measure
first: the intent write also inserts the interval row, which the opening tick replaces, so a failed
opening tick is followed by an interval tick a step later.

### lpw-27 — tactical content joins the rows it describes, and a test builds a content row in one place (design)

type: design · tier: hard
touches: docs/refactors/tactics-content.md, docs/DECISIONS.md
after: [lpw-25]

- Operator, 2026-11-22 (decision review, concern 4). "Tactical content lives in sidecar registries keyed by id" gives two reasons: a new field breaks about 100 hand-built struct literals in tests, and the 1v1 system was not yet retired. bt-17 retired it. The first reason is test brittleness shaping content, which `standards/decisions.md` no longer accepts as a reason.
- The design to judge, over at least two alternatives: one constructor per carried content struct that tests call, so a new field edits one place; then the tactical fields folded onto `SkillDef`, `Species`, `ItemDef`, `ZoneDef` and the encounter row, with the `encounter` table's schema change taken at the second consolidation (lpw-33). Alternatives: a test-only `Default` per carried struct, used as `..Default::default()`, with the sidecars kept; and keeping the sidecars as they are with a product reason recorded. The fold adds no column to a public content table (`species_row`, `skill_row`, `item_row`, `zone_def`, `encounter`) except through lpw-33.

- **lpw-27.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/tactics-content.md` the count of struct literals of each carried content type outside its constructor, the chosen home of each tactical field, what the fold changes in `CONTENT_VERSION`, the content tables and the client's wasm exports, and the slices that build it, each small enough to merge alone.

- **lpw-27.2:** WHEN the alternative kept is the sidecars, THE SYSTEM SHALL record in the game's `docs/DECISIONS.md` a reason that names no test, tool or file list.
- DoD: the record, a judge's scores, the `docs/DECISIONS.md` entry rewritten to the outcome, and the building slices named in this spec by a note.

Build note (lpw-27): lpw-27 chose the fold with the zone's two fields on the encounter table and the
encounter table, its columns and the grass trigger left as they are (the record's A with Z3; a judge
scored A 81.5, B 66.5, C 70 and Z0 37, Z1 77, Z2 79, Z3 86). The design is the game's
docs/refactors/tactics-content.md sections 4 and 5. It names eight slices, tc-1 to tc-8, each type:
refactor, each with its own note here. Order: tc-1 and tc-2 after nothing; tc-3 after tc-2; tc-4
after tc-1 and tc-3; tc-5 after tc-4; tc-6 after tc-5; tc-7 after tc-6; tc-8 after tc-7. Lines 5 to
8 each raise CONTENT_VERSION by one. The file lists in the notes are measured at game commit
26e1e085 and are measured again when each section is written; tc-1 edits two Cargo manifests and
tc-8 edits .cargo/mutants.toml, which a running slice cannot widen into, so their touches name them
from the start. tc-1 shares test files with lines 3 to 8 of docs/refactors/combat-carried-rules.md
and is not built at the same time as one of them.

Build note (lpw-27): lpw-27 names a new slice tc-1 (type: refactor, after nothing;
docs/refactors/tactics-content.md section 5 line 1): add game-core/src/fixtures.rs with
fixtures::skill(id, affinity, power, accuracy) -> SkillDef, compiled for game-core's own tests and
under a new game-core cargo feature fixtures that server-module enables on a dev-dependency only;
every test literal of SkillDef (48 in 12 files) becomes a call of it, with struct-update syntax for
any other field. Criterion: the suites pass with every assertion as it is, and the release module
and client-wasm are built without the feature (cargo tree -e normal,build -e features). Touches:
game-core/src/fixtures.rs, game-core/src/lib.rs, game-core/Cargo.toml, server-module/Cargo.toml,
game-core/src/content.rs, game-core/src/combat/ability_tests.rs, ai.rs, battle_0hp_tests.rs,
battle_core_tests.rs, damage.rs, resolve.rs, status_tests.rs, weather_tests.rs,
game-core/src/monster/battle_redteam_tests.rs, game-core/src/tactics/content_tests.rs,
resolve_tests.rs.

Build note (lpw-27): lpw-27 names a new slice tc-2 (type: refactor, tier hard, after nothing;
docs/refactors/tactics-content.md section 5 line 2): game_core::evolve, build_monster and
roll_starter take a species id and a &StatBlock where they take a &Species (they read nothing else);
rebuild_recruited keeps &Species and passes the two values on; the server passes the species_row
row's id and base stats, so marshal::species_from_row and the Species literal in
movement::join_with_kit go and no reducer changes which data it reads. Criterion: every existing
assertion passes unchanged; no production code builds a game_core::Species from a table row. 54 call
sites in 14 files. Touches: game-core/src/evolution/transform.rs, eligibility_tests.rs,
game-core/src/monster/rolls.rs, rolls_tests.rs, game-core/src/tactics/recruit.rs,
game-core/benches/hot_paths.rs, game-core/tests/pt_d3_tuning.rs, server-module/src/evolution.rs,
evolution_tests.rs, movement.rs, marshal.rs, marshal_tests.rs, tactics.rs, tactics_tests.rs,
tactics_settle_tests.rs.

Build note (lpw-27): lpw-27 names a new slice tc-3 (type: refactor, tier hard, after tc-2;
docs/refactors/tactics-content.md section 5 line 3): game_core::resolve_encounter takes an encounter
rate and a slice of entries, and roll_encounter the slice of entries, where they take a
&EncounterTable; marshal::table_from_encounter_row is replaced by entries_from_encounter_row (still
fallible through Level::new, so the tick keeps its encounter_table_error path); the grass trigger
passes the encounter row's rate and entries, and start_wild_tactical passes 1000 and the registry
table's entries, so its EncounterTable literal goes. The encounter table, its columns and what the
trigger reads do not change, and every test keeps the row it seeds. 34 call sites in 7 files.
Touches: game-core/src/taming/rules.rs, rules_tests.rs, game-core/src/grass_encounter_tests.rs,
game-core/benches/hot_paths.rs, game-core/tests/pt_d3_tuning.rs, server-module/src/marshal.rs,
marshal_tests.rs, movement.rs, tactics.rs.

Build note (lpw-27): lpw-27 names a new slice tc-4 (type: refactor, after tc-1 and tc-3;
docs/refactors/tactics-content.md section 5 line 4): fixtures::species(id, affinity, base_stats),
fixtures::item(id) and fixtures::encounter_table(zone_id, encounter_rate, entries) join
game-core/src/fixtures.rs, and the test literals of Species, ItemDef and EncounterTable that tc-2
and tc-3 left become calls of them (14, 10 and 11 before those slices, in 11, 4 and 5 files).
ZoneDef gains no field and gets no fixture. Criterion: the suites pass with every assertion as it
is. Touches: game-core/src/fixtures.rs and the test files that hold those literals, among them
game-core/src/content.rs, combat/ability_tests.rs, evolution/eligibility_tests.rs,
evolution/transform.rs, monster/battle_redteam_tests.rs, monster/rolls.rs, monster/rolls_tests.rs,
tactics/content_tests.rs, tactics/recruit_tests.rs, taming/rules.rs, taming/rules_tests.rs,
grass_encounter_tests.rs, server-module/src/marshal_tests.rs and raising_tests.rs.

Build note (lpw-27): lpw-27 names a new slice tc-5 (type: refactor, tier hard, after tc-4;
docs/refactors/tactics-content.md section 5 line 5): SkillDef gains tactics: TacticsSkillDef (the
type loses skill_id and keeps deny_unknown_fields; RON must spell the block); the 15 entries of
game-core/content/tactics_skills/ move into skills/ and the directory leaves build.rs; build_kits
loses its tactics_skills argument and TacticsRegistries its field; load_tactics_skills,
DuplicateSkillEntry, UnknownSkill, MissingSkillEntry and content_cache::cached_tactics_skills go;
dmg_ref and skill_def_of fill tactics from the SkillTactics they hold. It starts with a tester's
characterization test that holds the 20 shipped kits as literals, looked up by species id, and stays
green through the move. CONTENT_VERSION rises by one and evals/baselines/content-hash.json is
regenerated. No table, binding or wasm export changes. Touches beside game-core/src/content.rs,
fixtures.rs, tactics/content.rs, content_tests.rs, resolve.rs, tactics/mod.rs, lib.rs and build.rs:
game-core/content/skills/ and tactics_skills/, game-core/src/load_test_zones_tests.rs (a
TacticsRegistries literal that compiles only with the load_test_zones feature),
game-core/benches/hot_paths.rs, game-core/tests/tactics_pacing.rs, client-wasm/src/lib.rs and
tactics_tests.rs, server-module/src/lib.rs, content.rs, content_cache.rs, content_cache_tests.rs,
tactics.rs, tactics_tests.rs, tactics_settle_tests.rs, the test files whose RON texts spell a skill,
client/src/tactics/wasm.test.ts and queueStrip.test.ts (comments that cite the registry by line),
ARCHITECTURE.md and docs/DECISIONS.md.

Build note (lpw-27): lpw-27 names a new slice tc-6 (type: refactor, tier hard, after tc-5;
docs/refactors/tactics-content.md section 5 line 6): Species gains tactics: TacticsSpeciesDef (the
type loses species_id; movement, role, stance, kit, signature and footprint all move, and
DormantLever stays); the 20 entries of tactics_species/ move into the eight files of species/;
build_kits takes two slices and returns kits in the order of species/ (every reader looks a kit up
by species id); load_tactics_species, DuplicateSpeciesEntry, UnknownSpecies, MissingSpeciesEntry and
cached_tactics_species go, and client-wasm stops loading the registry. The characterization test of
tc-5 stays green. CONTENT_VERSION rises by one. No table, binding or wasm export changes. Touches:
as tc-5 with species/ and tactics_species/ in place of the skill directories, plus
client/src/tactics/provisionalBoard.test.ts (comments).

Build note (lpw-27): lpw-27 names a new slice tc-7 (type: refactor, after tc-6;
docs/refactors/tactics-content.md section 5 line 7): ItemDef gains battle_use:
Option<TacticsItemDef> with a serde default of None (the type loses item_id; RON spells a present
one Some((range: 1, target_filter: Ally))); the one entry of tactics_items/ moves into items/;
validate_tactics_items keeps the rule that an item has a battle_use exactly when it has a
cure_status (NotBattleUsable, MissingItemEntry); load_tactics_items, DuplicateItemEntry and
cached_tactics_items go and TacticsRegistries loses a field. It starts with a tester's
characterization test that holds the shipped item entry as literals. CONTENT_VERSION rises by one.
item_row gets no column. Touches: game-core/src/content.rs, fixtures.rs, tactics/content.rs,
content_tests.rs, tactics/mod.rs, lib.rs, build.rs, load_test_zones_tests.rs,
game-core/content/items/ and tactics_items/, game-core/tests/pt_d3_tuning.rs,
docs/economy-tuning.md, server-module/src/lib.rs, content.rs, content_cache.rs,
content_cache_tests.rs, tactics.rs, ARCHITECTURE.md and docs/DECISIONS.md.

Build note (lpw-27): lpw-27 names a new slice tc-8 (type: refactor, tier hard, after tc-7;
docs/refactors/tactics-content.md section 5 line 8): EncounterTable gains pack_weights and
battle_map_pool (RON must spell both; zone 0's rate, weights and entries stay as they are); the two
entries of tactics_zones/ move into encounters/; validate_tactics_zones checks the encounter tables
against the maps; start_wild_tactical reads the two fields from the registry's table, and
TacticsContent.zones and TacticsContent::zone go; TacticsZoneDef, load_tactics_zones,
DuplicateZoneEntry, UnknownZone, MissingZoneEntry, cover, cached_tactics_zones,
load_test_zones::tactics_zones! and generated_tactics_zones go; TacticsRegistries holds species,
skills, items, encounters, battle_maps and tuning. The encounter table keeps its three columns and
encounter_rows_from_table is unchanged. It starts with a tester's characterization test that holds
the two zones' pack weights and pools as literals. CONTENT_VERSION rises by one. It deletes
docs/refactors/tactics-content.md and brings ARCHITECTURE.md and the decision entry in line.
Touches: game-core/src/taming/types.rs, content.rs, fixtures.rs, tactics/content.rs,
content_tests.rs, tactics/mod.rs, lib.rs, build.rs, load_test_zones.rs, load_test_zones_tests.rs,
game-core/Cargo.toml (a comment), game-core/content/encounters/, tactics_zones/ and
battle_maps/000-core.ron (a comment), game-core/tests/pt_d3_tuning.rs, .cargo/mutants.toml (the
exclusion naming generated_(zones|zone_maps|tactics_zones) loses its third name; the one for
generated_tactics_zones goes), server-module/src/lib.rs, content.rs, content_cache.rs,
content_cache_tests.rs, tactics.rs, tactics_tests.rs, tactics_settle_tests.rs, the test files whose
RON texts spell an encounter table, docs/refactors/tactics-content.md, ARCHITECTURE.md and
docs/DECISIONS.md.

Build note (lpw-27): Found by lpw-27 and left as it is by its design
(docs/refactors/tactics-content.md sections 1.4 and 4.5): sync_content writes an encounter row for
every table in the registry and removes none (server-module/src/content.rs, the loop over
encounters), while the grass trigger reads that row and start_wild_tactical reads the registry. A
zone whose encounter table leaves the content keeps its row, the trigger keeps firing there, and
each start is refused with a logged error. Removing the rows of zones that are no longer in the
registry, as stale_zone_def_ids does for zone_def, closes it.

Build note (lpw-27): Spec text against the code, for lpw-27 and lpw-33: (1) lpw-27's section lists
encounter among the public content tables; it is private (server-module/src/schema.rs, the table has
no public), though the generated bindings declare its two row types. (2) lpw-33's sentence that it
takes the encounter table change of lpw-27's fold has nothing to take: the chosen design adds no
column to any content table and leaves the encounter table, its three columns and its one reader as
they are (docs/refactors/tactics-content.md section 4.3). (3) lpw-27.2's condition did not arise:
the alternative kept is not the sidecars, so its ledger gate checks that the scores put the fold
first, that the sidecar entry is gone from docs/DECISIONS.md and that the entry written in its place
gives a reason that names no test, tool or file list.

Build note (lpw-27): Seen while running lpw-27's gate, outside its touches:
client/src/ui/profileView.test.ts, the UIF16B.3 case (every claim phase x privacy phase x section),
ran 5136 ms and hit vitest's 5000 ms default timeout in one full just ci run at a load average of 12
to 15 with other slices building; alone it takes 1.2 to 1.4 s (three runs) and it passed in the two
other full runs on the same head. A test this close to the default timeout under load reds a gate
for a change that cannot affect it.

### lpw-29 — a PvP battle's anchor hides the opponent's roster until the battle is Active

type: feature · tier: hard
touches: server-module/src/schema.rs, server-module/src/battle.rs, server-module/src/battle_tests.rs, server-module/src/tactics.rs, server-module/src/tactics_tests.rs, server-module/src/privacy_enforcement_tests.rs, client/src/net/store.ts, client/src/net/store.test.ts, client/src/main.ts, client/e2e/tactics-pvp.spec.ts, docs/DECISIONS.md
after: []

- Operator, 2026-11-22 (decision review, concern 5). "Tactical battle privacy is structural…" records as an accepted reveal that `my_battle` returns the whole `Battle` row, so from Deploying each PvP player sees the opponent's species, levels, stats and known skills. No schema or bindings change and no data wipe: this is not the consolidation (lpw-32) and is not schema-serial.
- Contract: only for a `Pvp` battle whose `battle_tactical` phase is Deploying and whose two identities differ, `my_battle` returns the caller a copy of the row with the other side's `team` empty; a wild battle, a Practice battle and every Active or Finished battle are returned as stored. The stored row is unchanged, so settlement, forfeit and disconnect during Deploying write back as today. The client's own-perspective conversion and its DEV battle hook accept an empty opponent team. The e2e named in `touches:` is the tactical PvP spec; the slice confirms its path at the start and widens if it differs.

- **lpw-29.1:** WHEN a PvP battle between two players is Deploying, THE SYSTEM SHALL deliver to each participant, through every view, no species, level, stat or skill of the opponent's monsters.

- **lpw-29.2:** WHEN that battle becomes Active, THE SYSTEM SHALL deliver the opponent's side as it does today, and a wild or Practice battle SHALL be delivered whole in every phase.

- **lpw-29.3:** WHEN a participant forfeits or disconnects while the battle is Deploying, THE SYSTEM SHALL settle and write back HP as it does today.

- **lpw-29.4:** WHEN the client receives a battle row whose opponent team is empty, THE CLIENT SHALL show the deploy panel and report no error.
- DoD: lpw-29.1 to lpw-29.4 green; `just ci` and the e2e green; the "Accepted reveals" sentence of "Tactical battle privacy is structural…" reworded in place.

Build note (lpw-29): A PvP battle closed while Deploying (a disconnect, the deploy-window cancel,
the fallback close, or an account deletion whose cascade drops the tactical row) is Finished with
both rosters in the stored anchor, and my_battle returns every Finished battle as stored (the
contract), so each participant then reads the other's species, levels, stats and skills until the
anchor is collected. A scout can challenge, be accepted, disconnect (unrated) and read the roster.
Separately, the hidden copy keeps the other side's monster id list, and
battle_challenge.challenger_party_ids is public: with an id-to-species map from an earlier battle or
a trade card, a repeat opponent names the party. Both plan lenses rated the first HIGH against this
slice's goal; filed MED (competitive roster data, needs the target's accept, the scout's own roster
is shown too). Not built here: it changes the privacy posture beyond the stated contract
(spec-driven.md, Adapting the plan). Candidate fix: keep a Finished PvP anchor that never left
Deploying hidden (battle_tactical.initiative is empty until the reveal writes it), and zero the
other side's id list on the hidden copy.

Build note (lpw-29): lpw-29.1 says 'through every view'. The build reads that as the participant
views. The public player table's lead_level column (its own recorded decision in docs/DECISIONS.md)
still carries the level of each player's lead party monster at all times, in and out of battle, so a
Deploying opponent can read one level. It is not a view and is outside this slice's contract;
whether a battle should mask it is a spec call.

### lpw-32 — the schema is consolidated: the retired 1v1 tables, their reaper and a retired column go

type: feature · tier: hard
touches: server-module/src/schema.rs, server-module/src/battle.rs, server-module/src/battle_tests.rs, server-module/src/pvp.rs, server-module/src/pvp_tests.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/evolution.rs, server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/native_host_tests.rs, server-module/src/privacy_enforcement_tests.rs, game-core/src/lib.rs, game-core/src/combat/pvp.rs, game-core/src/combat/mod.rs, evals/battle-schema-snapshot.eval.mjs, evals/spacetime-type-snapshot.eval.mjs, evals/account-e2e.eval.mjs, evals/baselines/table-schemas.json, evals/baselines/spacetime-types.json, client/src/net/wireContract.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/player_table.ts, client/src/net/store.ts, client/src/net/store.test.ts, client/src/net/rowConvert.ts, client/src/net/rowConvert.test.ts, docs/DECISIONS.md, docs/runbooks/playtest-ops.md
after: [lpw-20, lpw-25, lpw-34]

- Operator, 2026-11-22 (decision review, concern 5): a wipe-and-consolidate pass now, and a second before early access (lpw-33). No database holds data worth keeping yet, so what "Schema changes are additive" has kept only for live data goes in one declared break.
- Contract: always-serial, and the one slice allowed a change the automatic migration refuses. It launches only when no unmerged slice touches `server-module/src/schema.rs`, `game-core/src/lib.rs` or `evals/baselines/table-schemas.json`, and a schema slice queued meanwhile waits on it. It removes: the tables `battle_action`, `battle_wild` and `pvp_deadline_schedule` with their manifest entries, exporters and cascade steps; the scheduled reducer `pvp_deadline_reaper` and `disarm_pvp_deadlines`; `player.last_input_seq` (`seed_intent` then reads `acked_seq` alone); `world_access`'s salt and hash columns (dead after lpw-20); and the game-core items left with no caller (`PvpAction`, `pvp_deadline_forfeit_side`). `battle_wild_unit` stays: it is live. It neither keeps nor removes anything of the world binding (lpw-15): lpw-35 decides that, and lpw-33 removes what it leaves dead. Both protocol numbers rise and the wire contract gains its entry. The two append-only evals skip their merge-base comparison only when the working baseline carries a top-level `consolidation` marker naming this slice that its merge-base copy lacks; the next schema change removes the marker. `evals/account-e2e.eval.mjs` stops querying the dropped tables. The data deletion is one step the runbook names: `just playtest-wipe` for the playtest database and a local `--delete-data` publish (the nightly republish check already starts from an empty in-memory host). "Schema changes are additive" is rewritten: additive between consolidations, and a consolidation is a slice the spec declares.

- **lpw-32.1:** WHEN the module's tables and reducers are listed from its generated definition, THE SYSTEM SHALL hold no `battle_action`, `battle_wild` or `pvp_deadline_schedule` table and no `pvp_deadline_reaper`, `player` SHALL have no `last_input_seq` column, and `world_access` no salt or hash column.

- **lpw-32.2:** WHEN an account is deleted, exported or claimed on the consolidated module, THE SYSTEM SHALL do as it does today for every table that remains.

- **lpw-32.3:** WHEN a later schema change removes or reorders a column, table or variant without a consolidation marker for its own slice, THE SYSTEM SHALL fail the two append-only checks as it does today.

- **lpw-32.4:** WHEN a client built before the consolidation connects, THE CLIENT SHALL be told to update the game, shown by lpw-4.1's test under the raised `MIN_CLIENT_PROTOCOL`.
- DoD: lpw-32.1 to lpw-32.4 green; `just ci`, the e2e and the nightly republish check green; `bindings-drift` clean; the wipe of the playtest database recorded in the PR; the `docs/DECISIONS.md` entries "Schema changes are additive" and "Battles run on one engine at a time…" rewritten.

Build note (lpw-32): lpw-32 parked at scope verification (2026-11-27, base fb5cea26, nothing built).
Its touches omits evals/client-surface-privacy.eval.mjs, which the slice must edit and mr-touches
refuses (a gate file is granted only by the spec). That eval's rule (C) fails a HIDDEN_TYPES row
whose type the generated types.ts no longer declares, and HIDDEN_TYPES lists BattleWild,
BattleAction, PvpAction and PvpDeadlineSchedule, the four types the Contract's removals take out of
the bindings. Measured on a sandbox copy of the bindings with those four declarations deleted: four
'[C liveness] hidden type ... is not declared in types.ts' failures; the untouched copy passes. The
edit needed there is to delete those four rows and re-label the individuality_seed row's source to
battle_wild_unit. Also outside touches and not grantable, but green either way:
scripts/verify-release-reducers.mjs keeps pvp_deadline_schedule -> pvp_deadline_reaper in
ALLOWED_SCHEDULES, and scripts/verify-release-reducers.test.mjs its fixture row; an allowlist entry
for a reducer the module no longer has would admit one added back. Plan, removal list and test
design: memory/projects/monster-realm-lpw-32-plan.md.

Build note (lpw-32): lpw-32 as built (2026-11-27), where the section is silent. (1) The marker rule
names its slice through a list in the table eval, DECLARED_CONSOLIDATIONS, holding this slice's id
alone: a marker outside the list is a violation and skips nothing, a declared marker skips the
merge-base layer only when the merge-base copy lacks it, and a declared marker the merge-base copy
already holds fails once the entries differ, which is how 'the next schema change removes the
marker' is held. The write mode never writes the marker; the consolidating slice adds the key by
hand. lpw-33 will have to put its own id in that list in place of this one, so its touches needs
both snapshot evals as well as evals/client-surface-privacy.eval.mjs. Until then a later slice that
writes this slice's id back into a baseline whose marker was removed would skip the layer again; the
per-table manual_migration note is an older hatch of the same strength. (2) wireContract.json holds
entry 7 alone: entries 4 to 6 sit below the raised floor and were deleted, as the wire-contract
rules allow. (3) evals/account-e2e.eval.mjs publishes its three databases with --delete-data: its
host keeps a database's definition between runs even with --in-memory, so without it every machine
that ran the eval before the consolidation fails it with 'publishing would require manual
migration'. (4) seed_intent lost its player parameter, which forced a one-line edit in
server-module/src/guards.rs. (5) The export's player row has six fields: last_input_seq went with
the column, so 'as it does today' in lpw-32.2 does not hold for that one field.

Build note (lpw-32): Text outside lpw-32's file set that still names what the consolidation removed,
left for a slice that holds the files: server-module/src/trading.rs:97 (a comment says the guard is
identical to pvp_deadline_reaper); client/src/net/connection.ts:1140 (a battle_action comment);
CONTRIBUTING.md:26 (the baseline table says table-schemas.json changes only for an additive change
and does not mention a consolidation marker);
ops/observability/rules/recording.rules.yml:192,236,239 and
ops/observability/grafana/provisioning/alerting/rules.yml:189 (the scheduled-function regex and its
comment list pvp_deadline_reaper); scripts/verify-release-reducers.mjs:139 and its test fixture
(ALLOWED_SCHEDULES keeps pvp_deadline_schedule to pvp_deadline_reaper; the list only admits, so a
reaper added back would pass); sim-harness/src/bin/mr_load_driver.rs:4060,7894 (player-row fixtures
with last_input_seq); game-core/src/taming/rules_tests.rs:889,1210,1212;
docs/refactors/combat-carried-rules.md rows for PvpAction and pvp_deadline_forfeit_side;
client/src/net/rowConvert.test.ts keeps a test and comments about PvpAction, a type the bindings no
longer hold. Also unused since lpw-20 and not on the Contract's list: the world_admission_attempt
table and the argon2 dependency of server-module.

Build note (lpw-32): lpw-32 finish (2026-11-27), from the lens batch on the built diff. (1) The
resume brief put evals/client-surface-privacy.eval.mjs in the slice's set for one edit: the four
HIDDEN_TYPES rows whose types the generated bindings no longer declare (BattleWild, BattleAction,
PvpAction, PvpDeadlineSchedule) are deleted and every other row is as it was. Left as that brief
ordered, and flagged by four lenses: the individuality_seed row of HIDDEN_FIELDS still carries
source 'battle_wild', a label printed only in failure messages; the field's home is now
battle_wild_unit. (2) Stale text outside the slice's set, beyond note n3's list:
docs/local-play.md:588 and :637-638 (world_access described as holding an empty salt and hash; a
test list naming a cleared salt and hash); server-module/src/playtest.rs:372 ('one of the cascade's
two accepted linear scans', one remains); comments in client/e2e/pvp-full.spec.ts that describe
submitPvpAction; client/src/main.ts:4342. (3) Correction to n3: client/src/net/rowConvert.test.ts is
in the slice's set, and its PvpAction test and comments were removed by the tester in this slice.
Other comments in that file's T4-6 block are stale for reasons older than this slice ('the 9
required keys' beside a 20-key pin). (4) movement_tick's two arms for a player character with no
move_intent row, and the seeding branch of guards::authorize_move, are reachable only through a
broken invariant, because join_game creates the two rows together and both deletes remove them
together: candidates for lpw-33's removal list. (5) The per-table manual_migration note still
exempts a table from the merge-base layer whatever its columns do (red-team probe: a dropped last
column under a new note returns no violation); that is the behaviour before lpw-32, and lpw-32.3
says 'as it does today'. (6) evals/spacetime-type-snapshot.eval.mjs repeats the table eval's marker
cases over its own appendOnlyViolations (about 180 lines); a reviewer judged it more than the
one-entry list needs. They are the tester's gating cases for lpw-32.3 and were left; lpw-33, which
replaces the declared list, is where they can be cut to the type eval's wiring cases.

### lpw-33 — the second schema consolidation: the attestation binding goes

type: feature · tier: hard · size: L
touches: server-module/src/schema.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/account_checks.rs, server-module/src/account_checks_tests.rs, server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/guards.rs, server-module/src/lib.rs, server-module/src/ranking.rs, server-module/src/native_host_tests.rs, server-module/src/privacy_enforcement_tests.rs, server-module/Cargo.toml, Cargo.lock, justfile, game-core/src/lib.rs, evals/battle-schema-snapshot.eval.mjs, evals/spacetime-type-snapshot.eval.mjs, evals/account-e2e.eval.mjs, evals/baselines/table-schemas.json, evals/baselines/spacetime-types.json, evals/baselines/client-visible-tables.json, evals/baselines/client-callable-reducers.json, client/src/net/wireContract.json, client/src/net/protocolCheck.test.ts, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, client/src/module_bindings/types/reducers.ts, client/src/module_bindings/my_bind_nonce_table.ts, client/src/module_bindings/my_world_binding_table.ts, client/src/module_bindings/request_bind_nonce_reducer.ts, client/src/module_bindings/request_bind_nonce_for_reducer.ts, client/src/module_bindings/bind_world_account_reducer.ts, client/src/module_bindings/bind_world_account_for_reducer.ts, docs/refactors/account-checks.md, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-32]

- Operator, 2026-11-22 (decision review, concern 5): a second wipe-and-consolidate pass is planned and made before early access. Elaborated 2027-01-01 at monster-realm `656aea9e` (`st-79`), when every slice of M-local-play, M-account-service and M-gamepad that changes the schema had merged; the ones still open (acs-5, acs-11, acs-15) change none. It is made in two slices, each a declared consolidation with its own id and its own rise of the protocol numbers: this one and lpw-51.
- Contract: a declared consolidation, always-serial as lpw-32 was. It removes what design B (lpw-35) left dead of lpw-15, the first table of `docs/refactors/account-checks.md` §5.8: the tables `world_binding` and `world_bind_nonce` with their manifest entries and cascade steps; the views `my_world_binding` and `my_bind_nonce`; the reducers `request_bind_nonce`, `request_bind_nonce_for`, `bind_world_account` and `bind_world_account_for`; `AttestationKey`, `BuildProfile::attestation_keys` and the three key constants; the crate `ed25519-dalek`, and `base64` as a dependency of the module build (a test that still uses it, or `sha2`, keeps it under `[dev-dependencies]`); and every function of `world_binding.rs` left with no caller (`verify_attestation`, `bind_identity`, `erase_world_binding`, `forget_binding`, `binds_nothing`, `require_binding_build` and their helpers).
- What stays: `world_name`, `world_allowlist`, `world_account`, `set_world_names`, `set_world_allowlist`, `unbind_world_account` and `drop_world_binding`, with their names, their refusals and the order of them. `keeps_no_account` becomes "the build names no account service to ask". That is the same answer for every build: each profile that holds a key today also has a `world_check_url`, and `world`, which has the URL and no key, already keeps accounts. The name check of `world_names` and the shared `reject` stay with their readers. The refusal text of `REJECT_BUILD_BINDS_NOTHING` and the name of `world_binding.rs` may stay: renaming either is not this slice.
- `holds_an_account` reads `world_account` alone. An identity that held only a binding no longer counts as holding an account, and after the wipe none exists. Each test of that state goes, by name in the PR, with its `world_account` twin named as the survivor or "none" and the reason.
- Both protocol numbers rise to the same new value and the wire contract gains its entry. `'lpw-33'` is appended to `DECLARED_CONSOLIDATIONS`, and both schema baselines carry `"consolidation": "lpw-33"` (the game's `ARCHITECTURE.md`, "Schema and privacy model").
- Amended 2027-01-01 (supervisor; `decision-defaulted:lpw-33-type-snapshot-eval-touches=declare-the-file`, monster-realm#1185's recommendation, the operator not yet having answered): the self-tests of both schema evals used `'lpw-33'` as their example of an undeclared marker, so declaring it turns them red. `evals/spacetime-type-snapshot.eval.mjs` joins the touches for that alone: its fixture id `'lpw-33'` becomes `'lpw-0'`, an id no slice will carry, as in `evals/battle-schema-snapshot.eval.mjs`. No check is removed or loosened, and nothing else in the file changes.
- The `encounter` table is not touched. lpw-27's design folded the tactical fields into content and took no change to that table, so the change reserved here for it has nothing to take.
- Access and ownership are a protected category: a test of admission, entitlement, the allowlist, the unbind, the drop, deletion or a character move is deleted only when the item it calls is gone. Otherwise it is re-pointed and its asserted outcome does not change. A test that reached a surviving rule through a bind reaches it through `check_account`'s path.
- No run wipes the playtest database or any database it did not create. The PR names the runbook's step (`docs/runbooks/playtest-ops.md`, "A schema consolidation") as due at the next publish, which is the operator's.
- `POST /attest` and the account service's key files stay until acs-15; nothing under `account-service/` changes here.

- **lpw-33.1:** WHEN the module's tables, views and reducers are listed from its generated definition, THE SYSTEM SHALL hold no `world_binding` or `world_bind_nonce` table, no `my_world_binding` or `my_bind_nonce` view, and none of `request_bind_nonce`, `request_bind_nonce_for`, `bind_world_account` and `bind_world_account_for`, and SHALL hold every other table, view, reducer and procedure it holds at the base.

- **lpw-33.2:** WHEN a player whose identity holds a `world_account` row unbinds it, is dropped by the owner, deletes the account, claims a guest or is moved by a check, THE SYSTEM SHALL answer and write as at the base for every table that remains.

- **lpw-33.3:** WHEN `unbind_world_account` or `drop_world_binding` is called on a build of each profile, THE SYSTEM SHALL refuse on `official`, `conflict` and `default` and run on `world`, `test` and `dev-enforcing`, as at the base.

- **lpw-33.4:** WHEN a client built before this consolidation connects, THE CLIENT SHALL be told to update the game (lpw-4.1's test under the raised `MIN_CLIENT_PROTOCOL`).
- DoD: lpw-33.1 to lpw-33.4 green; `just ci` (its `eval` step runs the account e2e) and the browser e2e green; `bindings-drift` clean; the `docs/DECISIONS.md` entries that state the binding as compiled or the attestation as what a world checks say what is built ("The attestation is signed with Ed25519…", "An attestation names the server…", "A browser binds a friends server…", "The official build holds no attestation key…"), keeping what acs-15 still has to remove; §5.8 of `docs/refactors/account-checks.md` and "The attestation binding is compiled beside it" of `ARCHITECTURE.md` brought in line.
- Confirmed in the diff at merge: `cargo tree -p monster-realm-module -e normal` names neither `ed25519-dalek` nor a direct `base64`; no column of a remaining table changed.

Build note (lpw-33): Spec gap: lpw-33's touches omit evals/spacetime-type-snapshot.eval.mjs. Its
self-test (lines 149, 339-341) and the one in evals/battle-schema-snapshot.eval.mjs (517, 753-755)
use 'lpw-33' as the example of an undeclared consolidation marker, so appending 'lpw-33' to
DECLARED_CONSOLIDATIONS fails both self-tests (measured at 656aea9e: pass=false, 'self-teeth failed:
the undeclared marker "lpw-33" ...'). mr-touches widen refused the file as a gate file. lpw-51 meets
the same trap if the fixtures are moved to 'lpw-51': its touches name evals/baselines/** but not
this eval.

Build note (lpw-33): For acs-15: account-service/src/keys.ts:175-179 (comment) says a game-module
build holds the attestation keys it accepts as data. After lpw-33 no module build holds an
attestation key or takes an attestation. lpw-33 changes nothing under account-service/, so the
comment is left for acs-15, which removes the attestation route.

Build note (lpw-33): Tests kept and re-pointed by lpw-33 keep their base names, and several now
describe the retired binding, e.g. in world_binding_tests.rs:
an_entitled_attestation_binding_entitles_nobody_on_an_enforcing_build_lpw23_7 (body: an identity
with no world_account row is not entitled, an entitled row entitles its own identity),
the_attestation_nonce_name_and_allowlist_bounds_hold_their_agreed_values_lpw15_2 (checks only the
name and allowlist bounds), the_owner_replaces_the_world_names_and_any_one_of_them_binds_lpw15_1,
a_non_owner_cannot_relay_or_set_the_names_or_the_allowlist_lpw15_2,
a_build_keeps_no_account_only_with_no_key_and_no_account_service_lpw23_10. A doc comment near
world_binding_tests.rs:734 says 255 bytes where the body tests 1024 (wrong at the base too). The
each_build six-profile table repeats binding_build's.

Build note (lpw-33): Measured by lpw-33's verifier at fab6846c: in both schema evals the case 'with
the merge-base list unreadable, the undeclared marker lpw-0 reports <break> and names it'
(evals/spacetime-type-snapshot.eval.mjs:339-341, evals/battle-schema-snapshot.eval.mjs:753-755) also
passes with a declared id in place of lpw-0, because plusMarker only tests that the violation text
includes the marker. The predicate is the same on master 656aea9e. Undeclared-marker detection is
held by the UNDECLARED list (line 149 / 517): with a declared id there, 8 cases fail. lpw-33 changed
the fixture id alone, as its amendment allows; mr-gates refuses a tracked row for this (checking
apparatus: wontfix).

### lpw-51 — the second schema consolidation: the legacy trade offer goes

type: feature · tier: hard · size: L
touches: server-module/src/schema.rs, server-module/src/trading.rs, server-module/src/trading_tests.rs, server-module/src/trading_session.rs, server-module/src/trading_session_tests.rs, server-module/src/guards.rs, server-module/src/guards_tests.rs, server-module/src/monster_mgmt.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs, server-module/src/privacy_enforcement_tests.rs, server-module/src/pvp.rs, server-module/src/lib.rs, server-module/src/*_tests.rs, game-core/src/lib.rs, game-core/src/trading/**, game-core/src/accounts/**, game-core/src/combat/pvp.rs, game-core/src/raising/rules_tests.rs, evals/battle-schema-snapshot.eval.mjs, evals/account-e2e.eval.mjs, evals/client-surface-privacy.eval.mjs, evals/baselines/**, scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, client/src/net/wireContract.json, client/src/net/*.test.ts, client/src/module_bindings/**, client/e2e/trade-*.spec.ts, ops/observability/**, .cargo/mutants.toml, .claude/skills/spacetimedb-client/SKILL.md, .claude/skills/spacetimedb-reducer/SKILL.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [lpw-33]

- The other half of the consolidation. `trade_offer` has had no writer since M-trade-sessions: `propose_trade`, `respond_trade` and `confirm_trade` return one fixed error, and the table, its reaper, `cancel_trade` and every guard that reads it exist to drain rows a wipe removes. It is also the one table whose public rows show part of a private balance.
- Contract: a declared consolidation, always-serial. It removes the tables `trade_offer` and `trade_offer_reaper_schedule` with their manifest entries, exporter and cascade steps; the reducers `propose_trade`, `respond_trade`, `confirm_trade`, `cancel_trade` and `trade_offer_reaper`; the offer half of each escrow guard in `guards.rs`, which leaves a confirmed trade session's side as the one source of a lock; and the game-core items left with no caller (`TradeStatus`, `authorize_respond`, `authorize_confirm`, `TRADE_OFFER_TTL_MS` and `is_offer_stale`; measured at the slice's base, and a type a session still uses stays). `set_trade_offer` and the rest of `trading_session.rs` are live and do not change. The touches were re-measured at the base, monster-realm `45e358c7` (lpw-33), by a search for the removed names. The client reads no offer row: the tests under `client/src` outside `net/` that name one assert its absence and stay as they are.
- Both protocol numbers rise, `'lpw-51'` joins `DECLARED_CONSOLIDATIONS`, and both baselines carry its marker. No run wipes a database it did not create, as in lpw-33. The self-tests of both schema evals use `'lpw-0'` as their undeclared id, so declaring `'lpw-51'` needs no fixture change, and `evals/spacetime-type-snapshot.eval.mjs` is not in the touches.
- Amended 2027-01-01 (supervisor; `decision-defaulted:lpw-51-client-surface-privacy-eval-touches=declare-the-file`, monster-realm#1187's recommendation, the operator not yet having answered): `evals/client-surface-privacy.eval.mjs` lists `'TradeOfferReaperSchedule'` in `HIDDEN_TYPES`, and its liveness check fails for a listed type the bindings no longer declare. The file joins the touches for that alone: a tester deletes that one row, and nothing else in the file changes. The type no longer exists, so no check is removed or loosened.
- `.claude/skills/spacetimedb-reducer/SKILL.md` joins the touches for its checklist item 5 alone, which names three guards this slice removes: it names `reject_if_monster_locked`, `escrowed_currency_of` and `escrowed_item_qty_of` instead.
- `MIN_CLIENT_PROTOCOL` rises with `PROTOCOL_VERSION` (both 18 at the base), as in lpw-33.
- Every comment, alert and recording rule in the touches that names a removed reducer, table or constant says what is built (the part of R-ts-4-STALECOMMENTS that lies there).
- Trading is a protected category: a test that a locked asset cannot be spent, released, trained or traded twice is re-pointed at a confirmed session where it uses an offer row, and goes only when a session test of the same rule is named as its survivor.

- **lpw-51.1:** WHEN the module's tables and reducers are listed from its generated definition, THE SYSTEM SHALL hold neither table and none of the five reducers, and SHALL hold every other one it holds at the base.

- **lpw-51.2:** WHILE a player's side of a trade session is confirmed, THE SYSTEM SHALL refuse every spend, release, party change or second trade of an asset in it that it refuses at the base.

- **lpw-51.3:** WHEN an account is deleted, exported or claimed, or a player disconnects, THE SYSTEM SHALL do as at the base for every table that remains.

- **lpw-51.4:** WHEN a client built before this consolidation connects, THE CLIENT SHALL be told to update the game.
- DoD: lpw-51.1 to lpw-51.4 green; `just ci` (its `eval` step runs the account e2e) and the browser e2e green; `bindings-drift` clean; the `docs/DECISIONS.md` entry that lists `trade_offer` among the tables public on purpose, and `ARCHITECTURE.md`'s trading and accepted-exposure paragraphs, say what is built. The supervisor then rewrites the M25 spec's S1, which has nothing left to close.

Build note (lpw-51): Spec gap: lpw-51's touches omit evals/client-surface-privacy.eval.mjs. Its
HIDDEN_TYPES row 'TradeOfferReaperSchedule' (line 100) fails the roster liveness check (lines
264-267) once the regenerated bindings lose the type, so just eval cannot be green inside the
touches (measured at 79d9a4d8: 14 of 15 evals pass, this one fails). mr-touches widen refused the
file as a gate file; decision issue monster-realm#1187 asks for it. The same refusal met
.claude/skills/spacetimedb-reducer/SKILL.md, whose line 60 names the removed
guards::reject_if_monster_in_trade (the surviving guard is reject_if_monster_locked); that line
fails no gate.

Build note (lpw-51): game_core::validate_proposal and ProposalSide
(game-core/src/trading/rules.rs:35-118) have no product caller, and TradeError::{SelfTrade,
EmptyOffer, AlreadyInTrade, DuplicateMonster, DuplicateItem} are constructed only there. They had
none at the base either (propose_trade was already a fixed error), so they are not among the items
lpw-51 leaves callerless and its contract does not list them; lpw-51 keeps them with their tests
(game-core inline tests and server-module/src/trading_tests.rs validate_proposal_*).

Build note (lpw-51): ops/observability/rules/recording.rules.yml states that every scheduled
function the module declares is in exactly one of two lists (the two function=~ selectors, or the
excluded bullets). Six are in neither: trade_session_reaper, tactical_deadline_fire,
tactical_advance, battle_gc, recheck_account, host_account_check. lpw-51 removed trade_offer_reaper
and pvp_deadline_reaper from the selectors (neither is declared any more) and classified nothing
new, so no trade reaper's dispatch delay is recorded.

Build note (lpw-51): Measured by lpw-51's security audit: evals/client-surface-privacy.eval.mjs
HIDDEN_TYPES names neither TradeSessionReaperSchedule nor TradeSessionSnapshot (the snapshot row
holds hidden genes). No client accessor reaches either type today; the roster predates lpw-51, and
the file is outside its touches.

### lpw-30 — the mutation gates judge rules, not log lines: game-core stays zero-tolerance nightly, the server is gated on a pull request's changed lines

type: feature · tier: hard
touches: .cargo/mutants.toml, justfile, .github/workflows/nightly.yml, .github/workflows/ci.yml, CONTRIBUTING.md, docs/DECISIONS.md
after: []

- Operator, 2026-11-22 (decision review, concern 6), on the condition that the gates do not grow. The harness standard reads mutation scores as reports; the game's nightly gates are a recorded exception, and the server gate also requires killing a mutant that changes only a log line, which is paid for in tests that assert log text.
- Contract: `mutation` (game-core, nightly, every shard zero-tolerance) is unchanged. On the server, the bodies of the logging functions (`guards::log_reject`, `observability::mr_log`, `mr_log_breadcrumb`, `json_escape`) are excluded from mutation by function name in `.cargo/mutants.toml`, with one line of reason. The server's zero-tolerance gate moves from the nightly full sweep to the pull request: CI runs `just mutate-diff origin/master` restricted to `monster-realm-module`, so its base is the merge base. The full server sweep runs weekly, sharded as today, and files its survivors as one report issue on the default branch; it fails nothing. Accepted in writing in the `docs/DECISIONS.md` entry: a diff gate does not see a test weakened or deleted with no source line changed, which the weekly report is read for. A test that asserts only a log line's text is deleted, under `standards/testing-tdd.md` §Deleting a check, only when no tool parses the line it asserts (the `mr_log` envelope and its `evt` keys are parsed and stay tested); the files are widened as the slice measures them.

- **lpw-30.1:** WHEN cargo-mutants lists the server's mutants (`cargo mutants --list`), THE SYSTEM SHALL list none that replaces the body of `log_reject`, `mr_log`, `mr_log_breadcrumb` or `json_escape`.
- Verified by run, not by a test (CI wiring is not tested): one pull-request run with a planted server survivor that is never committed fails the diff gate and passes without it; one workflow-dispatch run of the weekly sweep on the branch exits zero with survivors listed, its issue step dry-run. Both run ids are in the PR.
- DoD: lpw-30.1 green; the two runs recorded; `just ci` green; "The nightly mutation gates run sharded and both are zero-tolerance" and `CONTRIBUTING.md`'s survivor rule rewritten.

Build note (lpw-30): Docs outside lpw-30's touches still describe the old server mutation gate:
README.md:127 lists `just mutate-server` among 'The nightly checks' (it is now the weekly report
sweep); ARCHITECTURE.md:885 says 'server mutation survivor cap' (already stale before lpw-30; the
server is now gated on a pull request's changed lines by the ci.yml job mutation-diff);
.claude/agents/verifier.md:13 tells agents to run `just mutate-server` as a nightly gate (it now
exits 0 with survivors listed). A docs slice should rewrite the three lines.

Build note (lpw-30): Harness standards/testing-tdd.md (§The pyramid, the sentence 'monster-realm's
nightly game-core zero-miss run and server cap') still names a server survivor cap as the game's
recorded mutation exception. After lpw-30 the exception is: game-core zero-miss nightly, and the
server zero-miss on a pull request's changed lines (ci.yml mutation-diff), with the full server
sweep a weekly report. A harness doc edit should restate it.

Build note (lpw-30): The lpw-30 weekly-sweep dispatch (run 45027382574, at origin/master eb3cf06c
plus lpw-30) found three server survivors already on master, from code merged after the last Nightly
(11-21): server-module/src/access.rs:322:21 and :340:72 'replace && with || in set_world_access',
and server-module/src/world_binding.rs:401:5 'replace require_binding_build -> Result<(), String>
with Ok(())'. Under the old nightly gate they would red tonight's mutation-server; once lpw-30
merges they surface only in the weekly report issue. Each is a candidate under the access/ownership
rules: kill it with a test, or exclude it with an equivalence proof.

### lpw-38 — the native test host on SpacetimeDB 2.12.0 and later (design)

type: design · tier: hard
touches: docs/refactors/native-test-host.md, docs/DECISIONS.md
after: []

- Residuals: R-lpw-34-NOTE7A6229.
- Found when lpw-34 parked (2026-11-22, its note n2): from crate 2.12.0 on, `spacetimedb-bindings-sys`
  defines `native_link_stubs` on every non-wasm target (`src/lib.rs:990` at 2.12.0, 2.14.1 and 2.16.1),
  strong `no_mangle` definitions of the host ABI that answer NOT_IN_TRANSACTION, with no feature to turn
  them off. `server-module/src/native_host_tests.rs` implements the host by defining the same symbols, so
  the server-module test binary fails to link on 18 duplicates; forced with
  `-Wl,--allow-multiple-definition`, the vendor stubs win and 769 of 1311 tests fail. The vendor's own
  harness is the `test-utils` feature (2.12.0 on), which dispatches at the Rust level through a
  `TestDatastore` in the table handle, not at the ABI. Until the Fixture has a host on 2.12.0 or later,
  no hop of lpw-34 can go green.
- Contract: a design slice; it changes no code. Probes run in a throwaway target directory and are
  reverted. The workspace `cargo check` is already clean on crate 2.12.0 with no source change.

- **lpw-38.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/native-test-host.md`, for at least two alternatives (the vendor's `test-utils` feature among them), how the Fixture in `native_host_tests.rs` gets its host on crate 2.12.0 and later, what of the Fixture's API and of the server-module tests it changes, and what each costs a test run, each measured on crate 2.12.0.

- **lpw-38.2:** WHEN the design is recorded, THE SYSTEM SHALL name the chosen alternative, whether it lands on crate 2.11.0 or as lpw-34's first hop to 2.12.0 (CLI, host, crate and SDK in lockstep), the files lpw-39 touches, and each server-module test whose assertion it would change, with the reason; a test changed without a named reason SHALL NOT be in the plan.

- **lpw-38.3:** WHEN the design is recorded, THE SYSTEM SHALL show, by a throwaway probe on crate 2.12.0, that the chosen alternative links the server-module test binary, with the count of tests that pass and the name of each that does not.
- DoD: lpw-38.1 to lpw-38.3 met; the plan merged; a `docs/DECISIONS.md` entry for the test host's design; lpw-39's `touches:` and `moved-tests:` written into the PR body for the supervisor to copy here.

Build note (lpw-38): Under lpw-38's chosen design the crates spacetimedb and
spacetimedb-bindings-sys become path packages (vendor/, [patch.crates-io]), and cargo audit 0.22.2
(rustsec 0.33, query_vulnerabilities) skips every package not sourced from crates.io, so CI's
blocking SCA step stops covering those two crates once lpw-39 merges. No advisory exists for them
today (OSV and GitHub, 2026-11-22). A slice cannot edit .github/workflows/ci.yml; the step needed is
a cargo audit over a lockfile naming the two crates at their vendored versions with a crates.io
source. Until then the upgrade runbook checks their advisories at each hop (lpw-39 writes that
step).

Build note (lpw-38): lpw-39's DoD says the plan file is updated to the built state, while
standards/spec-driven.md says the slice that makes a design's last extraction deletes its plan file.
lpw-38's file list follows lpw-39's DoD (the plan, docs/refactors/native-test-host.md, is brought to
the built state), because the plan holds the measurements behind the docs/DECISIONS.md entry and
lpw-34's later hops re-apply its patch. The supervisor may settle which rule binds before copying
lpw-39's touches.

Build note (lpw-38): For lpw-35 (a world's server checks a player's account itself, by procedures):
under lpw-38's chosen test host the vendored spacetimedb keeps its native-only ProcedureContext
branches (2.12.0 src/lib.rs:1563, :1609, :1808 panic; src/http.rs:559 returns an error), so a native
test of a procedure needs the same kind of cfg edit in vendor/native-host.patch plus procedure_*
host functions in native_host_tests.rs. The docs/DECISIONS.md entry 'Server-module tests run on our
own host ABI, over the two vendor crates patched where they refuse a native host' allows exactly
that. lpw-35's design should count those files.

Build note (lpw-38): SDK 2.12.0's token-rejection message carries the HTTP status
(dist/index.mjs:5219: 'Failed to verify token: ${status} ${statusText}').
client/src/net/authToken.ts never deletes a stored token on one rejection because the 2.11.0 message
could not tell a 401 from a transient 5xx. That reason stops holding at 2.12.0. lpw-39 keeps the
behaviour, since it is a refactor. A later slice may let a 401 count differently from a 5xx.

### lpw-39 — the native test host moves to the host lpw-38 chose, with the Fixture's API kept

type: refactor · tier: hard
touches: Cargo.toml, Cargo.lock, vendor/spacetimedb/**, vendor/spacetimedb-bindings-sys/**, vendor/native-host.patch, vendor/PRISTINE.sha256, vendor/README.md, .gitattributes, server-module/Cargo.toml, server-module/src/native_host_tests.rs, evals/account-e2e.eval.mjs, scripts/ci-tools.sh, client/package.json, client/package-lock.json, client/src/module_bindings/index.ts, client/src/net/authToken.test.ts, client/src/net/authToken.ts, docs/runbooks/spacetimedb-upgrade.md, docs/DECISIONS.md, ARCHITECTURE.md, AGENTS.md, README.md, docs/PLAYTEST.md, docs/runbooks/playtest-ops.md, docs/e2e-flakes.md, docs/local-play.md, scripts/playtest-report.mjs, .claude/skills/spacetimedb-reducer/SKILL.md, .claude/skills/spacetimedb-client/SKILL.md, docs/refactors/native-test-host.md
after: [lpw-38]

- `moved-tests:` `client/src/net/authToken.test.ts :: SDK-DRIFT (nh4): the spacetimedb SDK still throws the exact token-rejection message string > BITES: dist/index.mjs contains the literal substring "Failed to verify token: ${response.statusText}"` -> `client/src/net/authToken.test.ts :: SDK-DRIFT (nh4): the spacetimedb SDK still throws the exact token-rejection message string > BITES: dist/index.mjs contains the literal substring "Failed to verify token: ${status} ${statusText}"`
- Unblocked 2026-11-22 when lpw-38 merged (monster-realm #858): `touches:` and `moved-tests:` copied from its PR body; the plan is `docs/refactors/native-test-host.md` (alternative B, the two vendor crates patched in `#[cfg]` attributes, landing as lpw-34's first lockstep hop to 2.12.0). No server-module test changes; the one moved test above is the SDK-drift needle.
- Supervisor, 2026-11-22 (lpw-38 note n2), decision-defaulted: plan-file-lifecycle=keep — lpw-39 brings `docs/refactors/native-test-host.md` to the built state rather than deleting it, because lpw-34's later hops re-apply its patch and the `docs/DECISIONS.md` entry rests on its measurements; it is deleted when lpw-34 closes the upgrade.
- Always-serial, like lpw-34: it rewrites `Cargo.lock`, the client lockfile and the bindings, so it launches only when no unmerged slice touches the module, the bindings or a lockfile. The 2.12.0 host runs only under an isolated `HOME` with the 2.12.0 binaries first on `PATH` (a newer host stamps the shared data directory one-way).
- Contract: the extraction lpw-38's plan names, done as a refactor: every server-module test that passes before it passes after it, unchanged except where lpw-38's plan names the test and the reason. If the plan lands it as a hop to 2.12.0, the CLI, the host, the crate and the SDK move together by `docs/runbooks/spacetimedb-upgrade.md` and that hop counts as lpw-34's first.

- **lpw-39.1:** WHEN the server-module tests run after the change, THE SYSTEM SHALL link and pass every test that passed before it, on the crate version lpw-38's plan names, with the Fixture's public API unchanged.

- **lpw-39.2:** WHEN the server-module tests are built against crate 2.12.0, THE SYSTEM SHALL link the test binary with no duplicate host-ABI symbol and no linker flag that permits one.
- DoD: lpw-39.1 and lpw-39.2 green; `just ci` green; `ARCHITECTURE.md` and the plan updated to the built state.

Build note (lpw-39): SCA cadence (reducer-security-auditor, lpw-39): with spacetimedb and
spacetimedb-bindings-sys as path packages, cargo audit no longer covers them on every CI run, and
the runbook's manual advisory read (docs/runbooks/spacetimedb-upgrade.md, 'Re-vendor the two patched
crates' step 6: OSV + GitHub advisories) runs only at a hop. An advisory published against the
vendored version between hops goes unseen until the CI step of R-lpw-38-NOTEF3FF74 lands (a cargo
audit over a generated lockfile naming the two crates at their PRISTINE.sha256 versions with a
crates.io source). Interim: run the step-6 OSV query on a schedule (weekly or at each merge touching
vendor/). OSV and GitHub returned none for both at 2.12.0 on 2026-11-22.

Build note (lpw-39): account-service/src/deployment.test.ts flakes on Docker Desktop port forwarding
(container Up, published port refuses for 60 s); reproduced on master; it red two of three just ci
runs during lpw-39 before a green one.

### lpw-34 — SpacetimeDB moves from 2.11.0 to 2.16.1, with every measured fact re-measured

type: feature · tier: hard
touches: Cargo.toml, Cargo.lock, server-module/Cargo.toml, scripts/ci-tools.sh, scripts/smoke-republish.sh, client/package.json, client/package-lock.json, client/src/module_bindings/index.ts, client/src/module_bindings/types.ts, game-core/src/lib.rs, evals/baselines/table-schemas.json, evals/baselines/spacetime-types.json, server-module/src/native_host_tests.rs, AGENTS.md, README.md, .claude/skills/spacetimedb-reducer/SKILL.md, .claude/skills/spacetimedb-client/SKILL.md, docs/runbooks/spacetimedb-upgrade.md, docs/runbooks/playtest-ops.md, docs/runbooks/account-service.md, docs/PLAYTEST.md, docs/DECISIONS.md, docs/local-play.md, docs/send-pipeline-depth.md, docs/spacetimedb-2.16.md, scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, justfile, server-module/src/privacy_enforcement_tests.rs, docs/e2e-flakes.md, scripts/playtest-report.mjs, .tool-versions, .npmrc, client/.npmrc, .github/workflows/ci.yml, .github/workflows/nightly.yml, .devcontainer/devcontainer.json, account-service/Dockerfile, vendor/spacetimedb/**, vendor/spacetimedb-bindings-sys/**, vendor/native-host.patch, vendor/PRISTINE.sha256, vendor/README.md, docs/refactors/native-test-host.md
after: [lpw-39]
- Parked 2026-11-23 (note n3; lpw-34.6 built on `slice/lpw-34` @ 2ca7d0a1): lpw-39 put the two patched crates under `vendor/` after this section was written, and the runbook re-vendors both at every hop, so `touches:` now declares `vendor/spacetimedb/**`, `vendor/spacetimedb-bindings-sys/**`, `vendor/native-host.patch`, `vendor/PRISTINE.sha256` and `vendor/README.md` (the 2.14.1 hop adds a file 2.16.1 replaces, hence the globs). It also declares `docs/refactors/native-test-host.md`, which this slice deletes when it closes the upgrade (lpw-39's plan-file-lifecycle default above).
- Unblocked 2026-11-23 (operator). All three park blockers are cleared: the native test host moved to a host that links on >= 2.12.0 (lpw-39, monster-realm #864); the operator raised Node to 24.22.3; and the operator approved installing SDK 2.16.1 ahead of the 7-day `min-release-age` cooldown, for that package only (`--min-release-age=0` for the one install; `.npmrc` keeps the rule). The operator also moved `happy-dom` to 21.0.4 for a security fix in 20.x. The starting point is the `wip:` commit `93643fa4` on `slice/lpw-34`: `.tool-versions`, `client/package.json` and `client/package-lock.json`. In that commit, five transitive versions the bypass let in younger than the cooldown were re-resolved under it, and everything else in the lockfile is at least 7 days old. Measured there, with the bindings still generated by 2.11: `npm ci` clean, client vitest 6694/6694, `tsc --noEmit` clean. Keep those three files as they are, except where a later hop needs a change. Any further npm install runs with the cooldown on, so no other package goes in younger than 7 days.
- Node 24.22.3 is pinned at every site on master (operator 2ade9cda, and #869: the account-service image digest, both `engines` ranges `>=24.22.1 <25`, and the cooldown-clean client lockfile). The client files are identical to `93643fa4`, so `slice/lpw-34` holds no diff from master (merged at 2705a5d5). Master is on crate, CLI and host 2.12.0 since lpw-39, with the npm SDK already at 2.16.1. The 2.12.0 hop is therefore built, and the hops left are 2.14.x and 2.16.1. lpw-34.2's "before" database is one the 2.12.0 host made. The harness gate CHECKs that put `nodejs/24.22.0/bin` on `PATH` still run, because `engine-strict` binds installs, not `npx` runs; say so in the PR body's list for the harness.
- Parked 2026-11-22 (no code shipped; `monster-realm-lpw-34-progress.md`): no version past 2.11.0 links the native test host (lpw-38, lpw-39 come first); and the SDK from 2.14.0 on declares `engines.node` `^22.23.4 || ^24.22.1 || >=26.12.1`, so under `engine-strict` the Node pin rises to 24.22.1 or later at every site note n1 lists (`.tool-versions`, both workflows, the `.npmrc` comments, the devcontainer, the account-service image digest, and the version named in `AGENTS.md`, `README.md` and `docs/PLAYTEST.md`). The marked hops: 2.12.0 (commit log), 2.14.0 (generated TS bindings' import extensions), 2.16.1 (old clients skip new columns; TS SDK callback errors fail the connection); 2.13.0 and 2.15.0 mark none.
- Operator, 2026-11-22: upgrade SpacetimeDB to its latest version, carefully and safely, bring every reference and document with it, and do it next: this slice launches ahead of every other queued slice of this spec, as soon as the slices in flight when it was written (lpw-19, lpw-21, st-13) have merged or parked with nothing left broken. The CLI, the host, the Rust crate and the npm SDK move together ("SpacetimeDB versions move in lockstep"), by `docs/runbooks/spacetimedb-upgrade.md`. Always-serial: it rewrites `Cargo.lock` and regenerates every binding, so it launches only when no unmerged slice touches the module, the bindings or a lockfile, and such a slice queued meanwhile waits on it.
- Contract: one hop per minor version the runbook or the vendor's release notes mark as changing the wire format, the commit log or the generated bindings, each hop green before the next; where none is marked, one hop. This slice turns on the crate's `unstable` feature (operator, 2026-11-22) in the workspace's `spacetimedb` dependency, with nothing using it yet, so that one slice measures and records what it does. The feature is not inert: at 2.11.0 it adds an exported entry point for HTTP handlers and two sections to the module definition whether or not a handler exists. The slice records the built module's export list, its imports and its size with the feature off and on, and proves the native test binary links with it on. The access design's guarantee that the module can declare no HTTP handler and no row filter rested on the feature being off; it is replaced here by a check of the generated module definition (no HTTP handler, no HTTP route, no row filter) that runs as a test on the default build and, through `scripts/verify-release-reducers.mjs`, on each artefact `just release-module` makes, since a declaration behind a release feature is invisible to the test build. The reducer census stays the one guard on procedures: it refuses every `procedure` attribute until a slice lists one there. Every statement in the game's documents that says "measured on 2.11.0" is measured again or removed: the host's HTTP routes run the connect reducer first (`docs/local-play.md` §3, the table the access design says is repeated at every host upgrade); a subscribed row that gained a column and an older SDK (lpw-25's premise); the commit log holding reducer arguments; the query sharing and pruning "World rows are subscribed by zone" rests on; the local-play budgets of §6. `docs/spacetimedb-2.16.md` records what changed between the two versions that this game uses or could use, each with its source: every API the `unstable` feature gates at 2.16.1 (the HTTP client, HTTP handlers, row filters and any other), and whether procedures, event tables, view arguments and the vendor's unit-test harness are stable; for each, whether the game uses it (none at merge), one concrete use here with what it would replace and what it would cost, and whether it could make the game better for a player (the hand-written test host in `native_host_tests.rs`, the host gate's door endpoint, a world's own account checks, stored battle transcripts and the idle tick's commits are the candidates to assess). It corrects any statement in the game's documents and skills that the vendor's "common misconceptions" page contradicts. The harness's own notes (`docs/research/spacetimedb.md`, `memory/spacetime-db-testing.md`, the SpacetimeDB documentation server's version) are outside a game slice: the PR body lists each statement there that is now wrong, and the supervisor ships them as a doc-only PR at merge. If lpw-25 has merged, the wire contract gains its entry when the bindings change (its file is then widened).

- **lpw-34.1:** WHEN the workspace is built and tested after the upgrade, THE SYSTEM SHALL use 2.16.1 for the CLI, the host, the crate and the SDK, with `just ci`, the e2e suite and the nightly jobs green and `bindings-drift` clean.

- **lpw-34.2:** WHEN a database created and played on by the 2.11.0 host with the module before this slice is opened by the 2.16.1 host and published over with the upgraded module, THE SYSTEM SHALL keep every row, and a returning player SHALL resume the same identity and position.

- **lpw-34.3:** WHEN a client built before the upgrade connects to the upgraded server, THE CLIENT SHALL either play or be told which side to update (lpw-4), never fail silently.

- **lpw-34.4:** WHEN the upgrade is recorded, THE SYSTEM SHALL hold no statement in the game's documents, skills or `AGENTS.md` that names 2.11.0 as the version in use, and each re-measured fact SHALL state the version it was measured on.

- **lpw-34.5:** WHEN a re-measured fact differs from the recorded one, THE SYSTEM SHALL amend the `docs/DECISIONS.md` entry that rests on it, and file a note for any slice of this spec whose contract it changes.
- **lpw-34.6:** WHEN the module's generated definition, on the default build or on an artefact `just release-module` made, holds an HTTP handler, an HTTP route or a row filter, THE SYSTEM SHALL fail (the test, or the recipe), watched failing once on a planted handler that is never committed.

- **lpw-34.7:** WHEN the module is built with `unstable` on, THE SYSTEM SHALL build for the module target, link its native tests, publish and run on the 2.16.1 host, and the record SHALL list what the feature added to the artefact.
- DoD: lpw-34.1 to lpw-34.7 green; the statements in `docs/local-play.md` §3 and `docs/DECISIONS.md` that rest on `unstable` being off rewritten; the live two-client e2e the lockstep entry requires for an SDK bump; `docs/spacetimedb-2.16.md` merged; the list for the harness in the PR body.

Build note (lpw-34): SPEC GAP (blocks launch, measured 2026-11-22): (1) the npm spacetimedb SDK from
2.14.0 on declares engines.node '^22.23.4 || ^24.22.1 || >=26.12.1' (npm view,
2.14.1/2.15.0/2.16.0/2.16.1; 2.11.0-2.13.0 declare none). The game pins Node 24.22.3 with
engine-strict=true in .npmrc and client/.npmrc; on Node 24.22.3, npm 11.19.1 refuses
spacetimedb@2.15.0 with notsup, and 2.13.0 resolves. So the lockstep SDK leg needs Node >=24.22.1
(24.22.1, 24.22.2 and 24.22.3 exist). The sites: .tool-versions:2,
.github/workflows/ci.yml:41,71,92,113,128,151, .github/workflows/nightly.yml:85,125 (mr-touches
REFUSED both workflows on 2026-11-22: loop-control), .npmrc:3 (comment),
.devcontainer/devcontainer.json:6, account-service/Dockerfile:10,18 (node:24.22.3-alpine digest);
AGENTS.md:12, README.md:56 and docs/PLAYTEST.md:12 are already in touches. Either lpw-34's touches
gains these files or a toolchain slice moves Node first. (2) client/.npmrc min-release-age=7: npm
refuses spacetimedb@2.16.1 (published 2026-11-20T03:14:38Z) with ETARGET ('no matching version ...
with a date before 11/15/2026') until 2026-11-27T03:14:38Z; 2.16.0 resolves from
2026-11-26T22:11:49Z. The runbook says a fresh release gates the whole lockstep hop until the SDK
ages, so lpw-34 cannot launch before 2026-11-27T03:15Z unless the operator rules a one-off cooldown
bypass (not taken here).

Build note (lpw-34): SPEC GAP (blocks lpw-34 at every target version, measured 2026-11-22): from
2.12.0 on, spacetimedb-bindings-sys defines a native_link_stubs module under cfg(not(target_arch =
"wasm32")), with no feature to turn it off (src/lib.rs:990-991 at 2.12.0, 2.14.1 and 2.16.1; the
crate's only feature is unstable). It holds strong #[unsafe(no_mangle)] extern "C" definitions of
the host ABI that answer NOT_IN_TRANSACTION. server-module/src/native_host_tests.rs implements the
host by defining those same 22 symbols. With spacetimedb = 2.12.0 (cargo update --precise; the
workspace cargo check is clean), the server-module test binary fails to link on 18 duplicate symbols
(table_id_from_name, index_id_from_name, datastore_* x9, row_iter_bsatn_advance/close,
bytes_sink_write, bytes_source_read/remaining_length, identity, get_jwt). Linked with
-Wl,--allow-multiple-definition, the vendor stubs win (bindings-sys binds its own safe wrappers to
them): 769 of 1311 server-module tests fail ('unexpected error from
datastore_index_scan_point_bsatn: ... error 1'). The vendor's replacement is the test-utils feature
(2.12.0 on: spacetimedb = { features = ["test-utils"] }, which pulls spacetimedb-test-datastore and
spacetimedb-auth). It dispatches at the Rust level (table.rs:18-73 carries an Arc<TestDatastore> in
the table handle), not at the ABI. So the upgrade first needs a design slice that chooses how the
Fixture in native_host_tests.rs gets its host on >= 2.12 (port it onto test-utils or another way)
and a refactor slice that does it with the Fixture API kept, before lpw-34 can go green at any hop.
lpw-34's spec names the vendor harness only as a candidate to assess in docs/spacetimedb-2.16.md,
and its touches omit everything such a port changes. The hops the release notes mark: 2.12.0 (commit
log: rollback-safe system-table additions), 2.14.0 (generated TS bindings: import extensions),
2.16.1 (old clients skip new columns; TS SDK callback errors now fail the connection). 2.13.0 and
2.15.0 mark none.

Build note (lpw-34): SPEC GAP (blocks every hop, measured 2026-11-23): lpw-34's touches omit
vendor/, which lpw-39 created after this spec was written. The runbook's re-vendor step
(docs/runbooks/spacetimedb-upgrade.md, 'Re-vendor the two patched crates') rewrites both copies at
each hop. Without it, cargo answers 'patch spacetimedb v2.12.0 (vendor/spacetimedb) was not used in
the crate graph', and the same for spacetimedb-bindings-sys: the registry crates come back, with the
native link stubs that break the native test host. mr-touches REFUSED vendor/spacetimedb/Cargo.toml
and vendor/spacetimedb-bindings-sys/Cargo.toml (basename Cargo.toml: 'gate or loop-control file:
never self-granted, the spec declares it'). The touches must declare, for the 2.12.0 -> 2.16.1 end
state (the crates.io packages, measured): vendor/PRISTINE.sha256; vendor/native-host.patch (it
applies at 2.14.1 and 2.16.1 with offsets only, up to 53 lines, so step 4 regenerates it; no hand
edit); vendor/README.md if its version text moves; and in vendor/spacetimedb-bindings-sys/:
.cargo_vcs_info.json, Cargo.toml. In vendor/spacetimedb/, changed: .cargo_vcs_info.json, Cargo.toml,
README.md, src/http.rs, src/lib.rs, src/rt.rs, src/table.rs, src/test_utils.rs, tests/test_utils.rs,
tests/ui/http_handlers.rs, tests/ui/http_handlers.stderr, tests/ui/tables.stderr,
tests/ui/views.stderr. In vendor/spacetimedb/, added: tests/cache_policy.rs,
tests/fixtures/idc_receiver/mod.rs, tests/pass/outbox_arg_columns.rs, tests/ui/outbox_mutation.rs,
tests/ui/outbox_mutation.stderr, tests/ui/outbox_receiver_typecheck.rs,
tests/ui/outbox_receiver_typecheck.stderr, tests/ui/outbox_table_shape.rs,
tests/ui/outbox_table_shape.stderr. The 2.14.1 intermediate hop also adds
tests/fixtures/idc_receiver/lib.rs, which 2.16.1 replaces with mod.rs (so declaring vendor/** is
simplest).

Build note (lpw-34): CONTRACT CHANGE for lpw-25 (measured 2026-11-23 on a 2.16.1 host, lpw-34.5):
lpw-25's premise, docs/DECISIONS.md protocol-number entry ('An appended column is breaking because
the 2.11.0 SDK decodes a row list back to back ... an older client throws inside the SDK'), no
longer holds for a client on SDK >= 2.16.1. Vendor 2.16.1 release notes (#6091): old TS clients skip
trailing added columns. Measured: module_info with an appended u32 (#[default(7u32)]) published over
a database the unmodified module created; a node client bundled from the unchanged bindings with SDK
2.16.1 received its applied callback and the row's known fields
({id:0,protocol:4,minClientProtocol:1}). Every client built since master's SDK reached 2.16.1 (#869)
has that reader. lpw-34 amended the DECISIONS entry (AMENDED 2026-11-23) and kept the bump rule
standing until lpw-25 rules whether an appended column still bumps the protocol number; lpw-25's
spec text that rests on the old SDK behaviour needs that ruling. Evidence:
memory/projects/gates/lpw-34.x2-upgrade-rehearsal.md, section 'A column appended to a subscribed
table'.

Build note (lpw-34): NOT RE-MEASURED at 2.16.1 (lpw-34 contract, 'every statement that says measured
on 2.11.0 is measured again or removed'): (1) the query sharing and value pruning 'World rows are
subscribed by zone' rests on (docs/DECISIONS.md: 50 clients share one zone query; 2 evaluations per
character write at 20 and 120 walkers; 8,400 compared sequences; ~20 us per subscribe/unsubscribe
pair) needs the load driver at 20-500 walkers with host metrics; (2) the local-play budgets of
docs/local-play.md section 6 (memory, idle CPU, start-up, disk growth) need the section-7 method
(systemd scopes, pinned cores); (3) the host's JWKS refresh/drop interval
(docs/runbooks/account-service.md, 300 s / 7,200 s read at 2.11.0); (4) the token rows of local-play
section 3's route table (the issuer rig). Each statement keeps the version it was measured on, and
docs/spacetimedb-2.16.md lists them under 'Not measured again'. Also measured: on a host holding ~25
databases /v1/metrics is 16.8 MB and mr_load_driver aborts with 'HTTP response exceeded 8388608
bytes' (a one-database host's is 479 KB; load-smoke passes there).

Build note (lpw-34): SECURITY FOLLOW-UP (security lens, lpw-34): with the crate's unstable feature
on, spacetimedb::volatile_nonatomic_schedule_immediate! is callable and nothing refuses it. It is a
host call, not a declaration, so findDefinitionViolations (extract-schema) cannot see it, and no
census names it. At v2.16.1 the host queues the call when it runs
(crates/core/src/host/scheduler.rs:262-267), so it runs even if the calling reducer then returns
Err, and runs the target as the database identity (function_to_reducer_call_params,
CallReducerParams::from_system, scheduler.rs:953-971), so it passes every 'ctx.sender() !=
ctx.database_identity()' scheduler-only guard (14 reducers). A client-callable reducer that called
it with a client-chosen argument before its own ownership check would run e.g. tactical_advance or
account_deletion_reaper as the module. The module calls it nowhere today; docs/DECISIONS.md ('The
crate's unstable feature is on...') rules a client-reachable call out and says review is the only
guard. Fix: in just module-definition and just release-module, refuse an artefact whose WebAssembly
imports include volatile_nonatomic_schedule_immediate, or pin the built module's import set (18 at
2.16.1) so any new host capability is a reviewed change.

Build note (lpw-34): LENS FINDINGS NOT FIXED IN lpw-34 (each outside its contract or touches): (1)
server-module/src/lib.rs:294 (outside touches) gives 'the vendor's insert_or_update is
unstable-gated' as the reason for delete-then-insert in open_player_session; with the feature on the
reason is the panic/no-fail contract (insert_or_update panics on a constraint violation;
try_insert_or_update is the same delete then insert), so the comment should say that. (2) just
release-module reads the artefact into bytes, then extract-schema re-reads the path, then writes the
bytes: a concurrent build into a shared CARGO_TARGET_DIR between the two reads would check another
build's definition (local-only race; fix: extract from the bytes written to a temp file, which the
justfile tests' 'exactly the built artefact' pin must then follow). (3) just publish,
playtest-up/-wipe and scripts/smoke-republish.sh publish a working-tree build without the definition
check; playtest-verify-release checks only dev-reducer names. (4) pre-existing: the procedure census
in privacy_enforcement_tests.rs matches an attribute path's last segment, so #[cfg_attr(all(),
spacetimedb::procedure)] escapes it (read, not compiled), and findDefinitionViolations passes a
non-empty Procedures section. (5) the two recipes' ~25-line definition-reading blocks are duplicated
(a readModuleDefinition(wasmPath) export would halve them and their tests).

### lpw-35 — a world's server checks a player's account itself (design)

type: design · tier: hard
touches: docs/refactors/account-checks.md, docs/DECISIONS.md
after: [lpw-34]

- Operator, 2026-11-22: the crate's `unstable` feature may be turned on for procedures, which can make HTTP requests and run from a schedule table. lpw-23 and lpw-24 carry every account re-check on the client, so a client that never asks is never re-checked; a server that asks for itself closes that. The operator also asks whether the server can ask by a token instead of by account, and how much of the attestation and identity machinery is still needed.
- Operator, 2026-11-22 (monster-realm#855): a player's character in a world follows their account, not their client: the same Steam-backed account joining the same world from the desktop app or from any browser continues the same character. At sign-in the account service supplies the identity the world authenticates and authorizes; the desktop client may keep it, a browser keeps nothing past its session and signs in again. Every alternative is judged on meeting this, with fork (c)'s relay still closed (a hostile host given that identity can reach no other world as the player). Correction, same issue: the once-a-day re-check is done by the server and covers only the hosting account; a joining player is checked at each connection only (a browser: once per browser session).
- The design to judge, over at least three alternatives. (A) Keep the attestation (lpw-15) and add a scheduled procedure that re-checks each binding through a handle the account service issued at bind: opaque, one per account per world, revocable, so the world never names an account to ask about it. (B) Replace the in-module signature check with a join ticket, as Minecraft's session check does: the client tells the account service which world it is joining and gets a one-use ticket, the world's procedure presents the ticket with its own name, and the service answers with the handle and the entitlement; no attestation key in any build, no verifier crate, no nonce table. (C) For the desktop build, the ticket is Steam's own: a Web API ticket whose identity string names the world, verified by the account service for the world's procedure; (B) for a browser. What lpw-15 and acs-3 already built is not a criterion (operator, 2026-11-22: only the best final design counts): the cost of removing it is reported, not scored. In every alternative the publisher key never leaves the account service, the world's name is still the one the player's own software authenticated (fork (c)), and a first bind needs the world's host online.

- **lpw-35.1:** WHEN the design is recorded, THE SYSTEM SHALL state in `docs/refactors/account-checks.md`, for each alternative: what the world, its host, the account service and a reader of the world's data directory each learn and keep about a player; what a hostile host can replay or relay and where it is refused; what happens to a first bind and to a re-check when the world's host, the player or the service is offline; and which tables, reducers, crates, build key lists and account-service routes it adds or removes against what lpw-15 and acs-3 built.

- **lpw-35.2:** WHEN the design is recorded, THE SYSTEM SHALL show by measurement on the pinned host: a procedure's HTTP request from a standalone host, its timeout and its behaviour with no network; that a scheduled procedure's failed run leaves the stored status unchanged and is tried again; and what it costs the reducer thread.

- **lpw-35.3:** WHEN the design is recorded, THE SYSTEM SHALL name each procedure the chosen design declares and what lpw-34's module-definition check and the reducer census must then allow, and nothing wider.

- **lpw-35.4:** WHEN the design is recorded, THE SYSTEM SHALL list the changes it makes to lpw-2, lpw-23, lpw-24, lpw-19, lpw-22, lpw-36, acs-3 and acs-12, the slices that build it, and every table, view, reducer and crate of lpw-15 the chosen design leaves dead, which lpw-33 removes, by a note in this spec.
- **lpw-35.5:** WHEN the design is recorded, THE SYSTEM SHALL state, for the chosen design, how a world maps a signed-in account to one player identity whatever the client, what the desktop client keeps and where, that a browser keeps nothing past its session (lpw-2's `localStorage` for `local` and `private` targets in a browser removed), what a player who signed in at one client sees on joining from another, and the test that proves each.
- **lpw-35.6:** WHEN the design is recorded, THE SYSTEM SHALL state, for the chosen design, how the server's own daily check of its hosting account runs (no client involved) and that no joining player is re-checked within a connection, and how it narrows the two cases where an address changes hands: a friend's page served with no persistent cache and no service worker, and the daily check confirming the server's public address so a moved server stops accepting its old one within a day; each with the test that proves it, or the measured reason it cannot.

- DoD: the record, a judge's scores over the alternatives, the `docs/DECISIONS.md` entries "A private world verifies an account by a per-world attestation our account service signs" and "The official build holds no attestation key…" amended to the outcome, and the building slices named.

Build note (lpw-35): lpw-35 chose design B (docs/refactors/account-checks.md §5): a one-use join
ticket the world redeems with its own procedures, a per-account-per-world handle, the world's own
re-check by handle at each connection, and a daily interval check of the hosting account that also
confirms the world's public address. Changes to the module and client slices (§5.7): lpw-23 is
rewritten as the module half (procedures check_account, check_account_for, recheck_account,
host_account_check; reducer set_host_identity; tables world_account, world_move, world_egress,
recheck_schedule, host_check_schedule; the character move; the check address per build profile; the
definition-check and census allow-lists; the address check), a schema slice after lpw-41 and acs-14.
lpw-24 is rewritten as the client half (a ticket only when the world does not know the identity;
lpw-24.3's daily re-check moves to the server; the 'playing on another client' message). lpw-2: in a
browser, local and private targets keep their token per tab; lpw-2.1 and lpw-2.5 hold for the
desktop shell only.

Build note (lpw-35): lpw-35 (docs/refactors/account-checks.md §5.7) also changes: lpw-19, whose
browser bind redeems its one-use code for a ticket instead of an attestation, posts no nonce, and
asks at every browser session; lpw-22, whose unbind_world_account deletes the caller's world_account
row and its admission row; lpw-36, whose exempt list loses the four nonce and bind reducers and
gains set_host_identity (check_account and check_account_for are procedures and are not gated);
lpw-21, whose is_admitted and allowlist seeding read world_account handles; lpw-14, whose door
relays a joiner's ticket through check_account_for; lpw-18, whose gate serves the page and assets
with Cache-Control: no-store and a CSP holding worker-src 'none'. acs-3 is superseded (acs-14 adds
POST /ticket and POST /world/check; acs-15 removes POST /attest and the attestation keys); acs-12's
shell sends its ID token to POST /ticket for each world; acs-13 is dead.

Build note (lpw-35): lpw-35 for lpw-33: the chosen design leaves dead, from lpw-15, the tables
world_binding and world_bind_nonce with their data-lifecycle manifest entries, the views
my_world_binding and my_bind_nonce, the reducers request_bind_nonce, request_bind_nonce_for,
bind_world_account and bind_world_account_for, the crates ed25519-dalek and base64, the key lists
AttestationKey, BuildProfile::attestation_keys, DEV_ATTESTATION_KEYS, PRODUCTION_ATTESTATION_KEYS
and LOCAL_DEV_ATTESTATION_KEY, and the functions verify_attestation, trusted_binding,
bound_entitled, bound_accounts, erase_world_binding and binds_nothing. It keeps world_name,
set_world_names, world_allowlist (entries become handles), set_world_allowlist and
unbind_world_account (both rewritten to read world_account), serde and serde_json
(docs/refactors/account-checks.md §5.8).

Build note (lpw-35): lpw-35 rests on an operator-owned default changing:
decision-defaulted:bundled-host-module-http=disabled (lpw-12) must become enabled, because a host
with [module-http] enabled = false refuses every procedure HTTP request (measured,
docs/refactors/account-checks.md row P7), so a shell world would check nobody. The judge's result (B
73, A 69) reverses if the operator keeps it off: the attestation (A), which a world verifies
offline, then wins. The default is reversible; the operator may overrule it.

Build note (lpw-35): Spec gap: lpw-35.5 (how a world maps a signed-in account to one player
identity, what the desktop keeps, that a browser keeps nothing, what a player sees at a second
client) sits inside the lpw-26 section of M-local-play.spec.md, after lpw-26.3, not in lpw-35's
section, so the acceptance ledger seeded no gate for it. The record answers it in
docs/refactors/account-checks.md §5.4. Also for lpw-23: the docs/DECISIONS.md entry 'Observability:
the module never times itself or calls out' states that reducers cannot make outbound calls; the
procedures make account-service calls, so lpw-23 amends that entry when they land.

Build note (lpw-35): lpw-35 names a new slice acs-14: the account service's POST /ticket (bearer ID
token, {world}; a 32-byte one-use ticket kept 60 s under its SHA-256) and POST /world/check (ticket
form: spends the ticket, refuses a ticket whose world is not among the presented names, answers
handle, entitled, address and name; handle form: answers handle under the current key, entitled and
address, with a gone account answered entitled false), the deterministic handle key with a key id
and kept retired keys, the limits per source address and per handle-and-source pair, one IPv4-only
and one IPv6-only name, and fork (f)'s code redemption returning a ticket
(docs/refactors/account-checks.md §5.2).

Build note (lpw-35): lpw-35 names a new slice lpw-41: the native test host runs procedures with the
HTTP answer stubbed. The vendored crate's native branches panic for a ProcedureContext at 2.16.1
(vendor/spacetimedb/src/lib.rs:1614, 1661, 1865; src/http.rs:573-576 returns an error), so it needs
a cfg edit in vendor/native-host.patch and procedure_* host functions in
server-module/src/native_host_tests.rs, which the entry 'Server-module tests run on our own host
ABI…' allows. lpw-23's tests (server-module/src/account_checks_tests.rs) need it.

Build note (lpw-35): lpw-35 names a new slice acs-15, after lpw-33: remove POST /attest, the
attestation key files (attestation-keys.json, the local-dev fixed key) and
account-service/attestation-public-keys.json with its generation, once no build accepts an
attestation.

Build note (lpw-35): lpw-35 for lpw-23, completing the table list above: the module half also adds
world_check_budget, one private row counting the current minute's first-contact redeems (at most 30,
then check_account refuses without sending), and set_host_identity clears the host mark from any
other row (docs/refactors/account-checks.md §5.1, §5.3).

### lpw-36 — a caller who is not entitled is refused by every reducer, not only at the join

type: feature · tier: hard
touches: server-module/src/access.rs, server-module/src/access_tests.rs, server-module/src/accounts.rs, server-module/src/accounts_tests.rs, server-module/src/privacy_enforcement_tests.rs, docs/DECISIONS.md, server-module/src/lib.rs, server-module/src/movement.rs, server-module/src/movement_tests.rs, server-module/src/world_binding.rs, server-module/src/world_binding_tests.rs, server-module/src/privacy.rs, server-module/src/privacy_tests.rs
after: [lpw-43]

- Residuals: R-acs-6-NOPLAYERROWREDUCERS.
- Operator, 2026-11-22 (decision review, concern 1). `accounts::require_entitled` is called by `join_game` alone, so on an enforcing build an identity that has joined keeps moving, battling and trading after its account stops being entitled (lpw-23 can store that), and the five reducers that need no player row never ask. "Ownership is enforced unless a dev feature switches it off" records the gap.
- Contract: on an enforcing build the ownership rule is made where the admission rule is: one shared gate at the head of every client-callable reducer, never a call copied into each. `check_account` and `check_account_for` are procedures and are not gated. The reducers it does not gate are the ones a player who is not entitled must still reach: `unbind_world_account`, `set_host_identity`, the account's own deletion, export and claim reducers, and the owner-only ones. The roster comes from the generated bindings, as the admission roster does, so a reducer added later is gated or fails the test. What "entitled" means stays inside `entitled(ctx)`; lpw-23 changed it without touching this gate. A build that does not enforce gates nothing.

- **lpw-36.1:** WHEN an identity that is not entitled calls any client-callable reducer on an enforcing build, other than the ones the contract exempts, THE SYSTEM SHALL refuse it with acs-6.1's error and write nothing, whether or not it has joined.

- **lpw-36.2:** WHEN an identity that is not entitled calls an exempt reducer, THE SYSTEM SHALL run it as it does today.

- **lpw-36.3:** WHEN a build does not enforce ownership, THE SYSTEM SHALL run every reducer for an identity with no token and no binding as it does today.
- DoD: lpw-36.1 to lpw-36.3 green, on the dev-enforcing build and on the test build; `just ci` green; the `docs/DECISIONS.md` entry rewritten.

Build note (lpw-36): After lpw-36 every gated reducer answers `ownership required` to a caller that
is not entitled, not only join_game: an identity whose world_account row turns not entitled while it
is connected gets it from enqueue_move, set_move and the rest. The client matches that error from
join() only (client/src/net/connection.ts:844); from any other reducer it reaches the generic error
path, and the client goes on sending input, one refused call and one server log line per input. The
client has to treat the error from any reducer as the sign-in refusal (onOwnershipRefused) and stop
sending.

Build note (lpw-36): lpw-36 as planned, for whoever merges to adjudicate: lpw-36.1 is met in part on
the four profiles that hold no attestation key (official, world, conflict and the no-feature
default). There request_bind_nonce and bind_world_account answer 'this server takes no world
binding' to every caller before the gate and write nothing, not acs-6.1's error: lpw-15.3 asks for
that build refusal first with nothing read (the_build_refusal_comes_before_every_other_check_lpw15_3
in server-module/src/world_binding_tests.rs), and both orders cannot hold. On the dev-enforcing
build, which holds a key, both answer acs-6.1's error to a caller that is not entitled. lpw-33
removes both reducers.

Build note (lpw-36): lpw-36 as planned, where the section is silent. (1) The exempt list is read as
the contract's text: request_bind_nonce and bind_world_account are gated; request_bind_nonce_for and
bind_world_account_for are owner-only and are not. The account's own reducers are delete_account,
cancel_account_deletion, request_data_export, start_guest_claim and complete_guest_claim: they open
with the access rule alone (access::require_rule_admits). (2) The gate reads stored state: the
connection's token as it opened, and the world_account row, which changes only when a check of the
account lands (first contact, a later connection), when the owner drops it, when the player unbinds
or when the character moves. (3) An identity that stops being entitled while connected is refused by
clear_queue, cancel_queue, forfeit, cancel_trade, cancel_trade_session, cancel_challenge,
decline_challenge and dismiss_dialogue like every other gated reducer, since the exempt list names
none of them. Its character stands until its socket closes, steps it queued drain on the movement
tick, a battle it is in runs to its deadlines, and a trade session it confirmed is executed by the
other side's confirm. Closing the connection resolves every live interaction; the deadline and
reaper schedules end the rest. Whether those eight reducers belong on the exempt list is the
operator's to say. (4) Reading is not gated: a connection that is not entitled subscribes to what
any admitted connection reads. (5) A refused call logs one line with no limiter, as join_game's
ownership refusal does today.

Build note (lpw-36): Stale text lpw-36 leaves outside its files: ARCHITECTURE.md:235 and :249 call
access::require_admitted the admission check that opens every non-owner-only client reducer (it is
now the access rule and the ownership check, and five account reducers open with
access::require_rule_admits), and ARCHITECTURE.md:798 says a server that admits only owners refuses
join_game (it refuses every gated reducer). docs/local-play.md:555 says every non-owner-only reducer
makes the same check through access::require_admitted; :945 names join_game alone in the proof
table; :953-954 says 'join_game is the only reducer that asks whether the caller is entitled';
:971-973 says the ownership rule gates join_game.

Build note (lpw-36): Note n1's client line moved when lpw-24 merged: the match of 'ownership
required' is in the joinGame catch at client/src/net/connection.ts:957 (it was :844). What the
client has to do is unchanged.

Build note (lpw-36): lpw-36 at its close. (1) Not measured: on an enforcing build every gated call
reads the connection's token and, where the token does not entitle and the build names an account
service, the caller's world_account row by identity. That includes set_move and enqueue_move. The
nightly load smoke publishes the default build, which does not enforce, so nothing measures the gate
on the movement path of an official or world build. (2) The contract's 'never a call copied into
each' is held by reading, not by a test: a reducer that repeats accounts::require_entitled after the
gate behaves the same for every caller (the gate's refusal returns first), and a count of call sites
in the source is a test shape the standard forbids. accounts::require_entitled has one caller
outside tests, access::require_admitted_under. (3) Both refusals of the gate are logged once under
the reducer's own name; the two tests that pin it install a process-wide logger and so run under
nextest only, as the module's other log tests do.

### lpw-37 — a build that names no feature enforces ownership

type: feature · tier: hard
touches: server-module/Cargo.toml, justfile, justfile.test.mjs, scripts/smoke-republish.sh, .github/workflows/nightly.yml, .github/workflows/ci.yml, .cargo/mutants.toml, client/e2e/global-setup.ts, evals/bindings-drift.eval.mjs, README.md, docs/PLAYTEST.md, docs/runbooks/playtest-ops.md, docs/runbooks/spacetimedb-upgrade.md, docs/local-play.md, docs/DECISIONS.md, evals/account-e2e.eval.mjs
after: [lpw-34, lpw-30, lpw-36]

- Residuals: R-acs-6-DEFAULTOPEN.
- Operator, 2026-11-22 (decision review, concern 1). `default = ["open_join"]`, so the module cargo builds when nobody says anything admits anonymous players and trusts the dev keys; "Ownership is enforced unless a dev feature switches it off" states the aim as the opposite and lists the sites. acs-6 could not make the change: the files are ones a run is never granted, so this section declares them.
- Contract: `open_join` leaves `default`. Every site that builds, tests, publishes or generates for anonymous play names it: found by listing every `spacetime build`, `spacetime publish`, `spacetime generate`, `cargo build`, `cargo check`, `cargo nextest` and `cargo mutants` invocation in the repository (recipes, scripts, workflows, e2e set-up, evals, documents), each one named in the PR as changed or as needing no change. Whether a feature given through `--build-options` reaches cargo on a `--module-path` publish is measured first; where it does not, the site builds the module itself and publishes the artefact. The generated bindings are the same for every feature set, so `just gen` and `bindings-drift` are unchanged in result.

- **lpw-37.1:** WHEN the module is built with no feature named, THE SYSTEM SHALL refuse an anonymous `join_game` with acs-6.1's error and trust no login issuer and no attestation key.

- **lpw-37.2:** WHEN `just test`, `just ci`, the e2e suite, the nightly jobs and the README's first-run steps are run after the change, THE SYSTEM SHALL pass, each joining anonymously only through a build that names `open_join`.
- Verified by run for the wiring (CI wiring is not tested): one full `just ci`, one e2e run and one workflow-dispatch nightly on the branch, their run ids in the PR.
- DoD: lpw-37.1 green; the runs recorded; the `docs/DECISIONS.md` entry and `docs/local-play.md` §3 fork (e) rewritten to the built state.

Build note (lpw-37): Text lpw-37 makes false outside its own files and its own DECISIONS.md entry
(the brief limits the slice to that entry while st-18 reshapes the range from 'Accounts, guest
identity' to 'Observability'). docs/DECISIONS.md 'Dev-only reducers never ship': 'default holds
open_join and no dev-reducer feature' (default is empty after lpw-37), 'The playtest recipes publish
the default build, which is the test build' (they publish a build that names open_join), and 'The
committed client bindings are generated from the default build' (still true: the bindings are the
same for every ownership feature set, measured). docs/DECISIONS.md 'Load is measured at the client's
scope': 'The nightly load-smoke job publishes the default module build' (it publishes a build that
names open_join). docs/spacetimedb-2.16.md:48 labels its size table 'Default build, cargo build
--release ... -p monster-realm-module': the table was measured while default held open_join, and the
same command now builds the enforcing profile.

Build note (lpw-37): After lpw-37 the module's test suite needs a feature named: 'cargo nextest run
-p monster-realm-module' with none builds the enforcing default profile, where 488 of 1589 tests
fail (they join anonymously; measured on a scratch tree). A ledger CHECK, a tester brief or a spec
line that runs the module's tests must name '--features open_join' ('-p monster-realm-module') or
'--features monster-realm-module/open_join' ('--workspace'), or go through 'just ci-fast
monster-realm-module'. Of the ledgers under memory/projects/gates, 54 hold CHECKs that run the
module's tests and 19 of those name a feature; a slice in flight when lpw-37 merges whose CHECK
names none goes red at verify. cargo refuses a module feature for another package ('-p game-core
--features monster-realm-module/open_join': 'the package game-core does not contain this feature'),
so the flag cannot be added blindly.

Build note (lpw-37): just playtest-up and just playtest-wipe publish a build that names open_join to
whatever STDB_SERVER names, with no check that the host is loopback; just load-host refuses a
non-loopback host unless MR_LOAD_ALLOW_REMOTE=1. That build admits anyone and holds the local-dev
attestation key, which can be derived from the repository. The recipes behaved the same before
lpw-37 (the default was the test build); lpw-37 only names the feature. Whether the playtest recipes
should refuse a host that is not loopback is the operator's to say: a playtest for friends on
another machine is a use the recipes may be meant to allow.

Build note (lpw-37): More text lpw-37 makes false outside its own files, beyond n1 (found by the
finish phase's red-team and doc lenses; line numbers at master 3236c7a9): ARCHITECTURE.md:491
'`default` holds `open_join` and no dev-reducer feature' (default is empty); ARCHITECTURE.md:495
'The playtest recipes publish the default build' (they publish a build that names open_join);
sim-harness/src/bin/mr_load_driver.rs:260 'it publishes the default module build to a fresh
in-memory host' (the nightly load-smoke publishes the open_join build; the bots join anonymously,
which the build that names no feature refuses).

Build note (lpw-37): Nothing reads the profile of the artefact a no-feature build makes in the real
tree. lpw-37.1's proof builds the no-feature artefact from the account-e2e eval's copy of the tree
(the workspace members, vendor and three root files, so no .cargo directory), and just
module-definition, which builds the no-feature artefact in the real tree on every CI run, reads only
its definition (justfile:275). A committed .cargo/config.toml whose build.rustflags pass --cfg
feature="open_join" would make every in-repo no-feature build the test profile while that proof
stays green. A module to ship is not affected: just release-module empties every rustflags source
(justfile:200-204) and checks its artefact's profile. Smallest fix: just module-definition reads its
artefact with just module-profile and requires profile=default and enforces_ownership=true.
