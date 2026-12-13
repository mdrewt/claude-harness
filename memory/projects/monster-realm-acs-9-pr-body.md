## What & why

The desktop shell has no browser to sign in with, but it has Steam. This adds the grant it will use (acs-12 is the caller): a Steam ticket goes in, an ID token comes out.

- **`POST /token`** with `grant_type=urn:monster-realm:steam-ticket`, `client_id` and `steam_ticket` (the hex of `GetAuthTicketForWebApi("monster-realm-account")`) answers `{ id_token, expires_in: 3600 }`. The token has exactly the claims `claims.ts` names, with `sub` `steam:<steamid64>` and `aud` the client that asked. There is no refresh token, no access token and no stored record.
- **Who gets one** is decided by acs-8's pieces: Steam says whose ticket it is, then the profile's entitlement source decides about that SteamID (the dev flag under App ID 480, `CheckAppOwnership` on `production`, the deny-list first on both).
- **Every refusal the ticket or its player causes is one `invalid_grant`** with one description: the same bytes whether Steam rejected the ticket, it was made for another identity, or the player is denied or does not own the game.
- **Two limits**: 60 exchanges a minute per source address and 30 an hour per SteamID. They reuse acs-14's limiter, trusted-proxy source address and /64 key; nothing is forked.
- **A running server offers it** when `MR_STEAM_APP_ID` is set. A deployment with no Steam setting is unchanged.

## What to read first (choices the spec leaves open)

1. **acs-9.3's "without calling Steam" cannot hold in full for a SteamID.** Only Steam says whose ticket a ticket is, and a SteamID the caller names (or one read out of the ticket) would let anyone spend another player's window. Built:
   - an address over its window is refused before anything is asked;
   - a ticket Steam has authenticated before is remembered with its SteamID, and is refused with no request to Steam while that SteamID's window is full;
   - a ticket seen for the first time costs one `AuthenticateUserTicket` and is then refused before the entitlement source (no `CheckAppOwnership`).

   Note n2 proposes the amended wording for the spec.
2. **A limit and an outage are not `invalid_grant`.** A full window is `429 rate_limited` with `Retry-After`; Steam giving no answer is `503 temporarily_unavailable`. The spec names neither; acs-12.2 needs to tell "refused" from "try again".
3. **An outage does not spend a player's window.** A SteamID's window counts exchanges that were decided (issued or refused, so thirty refusals fill it too). One that Steam failed to answer gives its hit back. An address's hits are never given back, so the address window bounds every request to Steam a caller can cause.
4. **`server.ts` was widened** (below). `startServer` builds the Steam client right after it loads the configuration, so a Steam key the client refuses now refuses the start with nothing written. It also takes a third argument, `{ steamBaseUrl }`, so a test can point the client at the Steam fake; no setting reaches it and the entry file passes none.
5. **A dev profile with `480` and no Web API key** starts and offers the grant, which answers `503` to every well-formed ticket and sends Steam nothing (acs-8.5 says it starts and offers the sign-ins with or without the key).
6. **Any registered client may use the grant.** The shell sends the game client's id, so `aud` is the audience the module already allows.

## Acceptance

Acceptance: 3/3 met, 0 deferred, 0 unmet — acs-9 seed:f863c5c28d74eeac
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- account-service/src/server.ts — createAccountProvider's only non-test caller is startServer (cbm callers + grep), and the grant needs what only startServer holds: the env record createSteamWebApi reads its key from, the store's deny-list and dev flag, config.trustedProxies. Probe: a local-dev server started with MR_STEAM_APP_ID=480 answers the grant unsupported_grant_type and discovery lists no such grant. acs-8 note n3 and acs-14 note n3 name the file.
- account-service/src/server.test.ts — createAccountProvider's only non-test caller is startServer (cbm callers + grep), and the grant needs what only startServer holds: the env record createSteamWebApi reads its key from, the store's deny-list and dev flag, config.trustedProxies. Probe: a local-dev server started with MR_STEAM_APP_ID=480 answers the grant unsupported_grant_type and discovery lists no such grant. acs-8 note n3 and acs-14 note n3 name the file.
- docs/account-service.md — docs/account-service.md states 'No sign-in step calls them in this build, so a running service never reaches Steam' and that a client has 'the code and refresh grants'; wiring the ticket grant into startServer makes both statements false, and the grant's request, answers and limits have no other description.

Gate → tests: all three gates are carried in both `account-service/src/grants/steamTicket.test.ts` (the exchange against fakes with an injected clock, and the grant over HTTP against the Steam fake) and `account-service/src/server.test.ts` (the wiring through `startServer`). Tagged tests: acs-9.1 nine, acs-9.2 sixteen, acs-9.3 thirty-five; each CHECK runs both files whole (150 tests).

## Test-first evidence

- Two testers (opus) wrote the tests from the criteria before any implementation; commit `b8320755` is the tests alone. Red run: `steamTicket.test.ts` failed at import (the module did not exist) and 16 of the 17 appended server tests failed on behaviour (`unsupported_grant_type`, the grant not listed, a bad Steam key not refusing the start). The seventeenth pins that a server with no Steam setting does not offer the grant.
- A second tester round followed the red-team (commit `0452f227`): eleven tests of the entitlement the server wires, red first (`steamEntitlement is not a function`), and four tests that an error asking to be shown still gets the fixed `500`. Those four pass on the built code; they were watched failing against the wrong implementation (the handler rethrowing) in a scratch copy.
- No test file changed after a tester wrote it (verifier: `git diff 0452f227 HEAD` over the two test files is empty). No existing test was changed.

## Local gate

`just ci` green on `0f403075`: exit 0, account-service 20 files / 2,312 tests, client 258 files / 6,970 tests, the Rust suites 3,675 / 1,377 / 3,346 / 21 passed. Across eight full runs of the account suite (the builder's, the verifier's and the two inside `just ci`), three had one failure. Two were captured and are `deployment.test.ts` "discovery is served through Caddy" (acs-4.2), `discovery did not answer 200 within 60 s: connect ECONNREFUSED`: the known Docker Desktop port-forward flake, in a file this slice does not touch; that file alone passed 14 of 14. The first of the three was not captured (the run was re-run with a report and passed).

## plan-delta

- The answers for a limit (`429`) and an outage (`503`), the remembered ticket, and what a SteamID's window counts are this build's choices (items 1 to 3 above).
- After the plan review: an outage gives the SteamID hit back (both the reviewer and the red-team raised the lock-out); a request with no noted source address answers `400` and never falls back to the provider's idea of the caller; the remembered-ticket step reads the window and never takes from it.
- After the lens batch: the entitlement source the server wires is one exported function, `steamEntitlement(profile, adapter, steam)` in `server.ts`, so the `production` wiring is tested although `production` cannot start in this build; a dead empty-string check went.
- The doc passage was written by the builder and checked claim by claim by the verifier, in place of a doc-keeper draft.
- No `docs/DECISIONS.md` entry: the issuer entry already states the ticket grant and "no refresh tokens for the desktop", and nothing here constrains later work beyond the spec's defaults.

## touches-delta

- `account-service/src/server.ts`, `account-service/src/server.test.ts`, `docs/account-service.md`: widened with `mr-touches` (reasons in Acceptance above).
- Declared and unchanged: `account-service/src/claims.ts`, `claims.test.ts`, `rateLimit.ts`, `rateLimit.test.ts`. `accountClaims` already supplies the two claims, and the limiter, `createSourceAddress` and `addressLimitKey` are used as they are.

## boyscout-delta

none

## comment-scan

CLEAN on `0f403075`.

## Lenses

- **Plan:** reviewer and red-team, no blocker. Taken: the items under plan-delta. Not taken, with reasons in the plan: a global budget on Steam calls (filed as a follow-up for the operator), one shared call for parallel exchanges of one ticket (the address window already bounds calls per address, and made-up tickets are all different), a coarser key when a limiter's key bound fills (acs-14's rule stands).
- **Reviewer (code):** no blocker and no should-fix. Four nits: a clearer name and a comment on what is given back, taken; a doc sentence about the no-key profile, taken in the doc; the logged time is the exchange's start, left as the other routes have it.
- **Red-team (built code):** wrote about seventy wrong implementations into a scratch copy and attacked a running service. No critical or high finding; the attacks held (100 parallel exchanges from 100 addresses issued exactly 30; forged, malformed and missing forwarding headers; odd targets, methods and bodies; log and body contents; a client that disconnects while Steam hangs). Survivors that mattered are now killed by round 2 (a hard-coded dev profile and an always-owns check in the server's wiring; the handler rethrowing). Survivors left, in follow-up R-acs-9-NOTE4057C1: the key and remembered-ticket bounds, the one-second floor on `Retry-After` when a key bound is full, and the error code of the `503` body. Four more change nothing a caller can observe.
- **`/simplify`:** twice, on the implementation and on the lens fixes. Dropped a redundant re-parse of the SteamID and an unneeded type import.
- **Verifier:** PASS with two low findings, both taken (ledger evidence refreshed to 150 tests; a doc phrase that named an error code no test pins).
- No `reducer-security-auditor` or `desync-guard`: the slice changes no module or game-core file.

## Follow-ups (residual rows)

- **R-acs-9-NOTEE1079A** (gameplay/MED → acs-10): a `steam:` subject is not yet entitled at `/attest`, `/world/check` or a refresh, because those ask the dev password step. A Steam player can sign in to the official server but a private world's check answers "not entitled" until acs-10 routes `steam:` subjects to the entitlement source.
- **R-acs-9-NOTEC62261** (security-privacy/MED → backlog): no global budget on calls to Steam. One address can cause 86,400 ticket checks a day with made-up tickets under the spec's 60 a minute. A global cap would refuse every player at once when one caller fills it, so the choice is the operator's.
- **R-acs-9-NOTE4057C1** (security-privacy/LOW → backlog): the lens leftovers above.
- **R-acs-9-NOTE46867B** (loop-ops/LOW → backlog): the `docs/DECISIONS.md` issuer entry still says the Steam sign-in steps wait for the operator's app id.
- Note n3 links **R-acs-8-NOTE19B191**: the server wiring is done here; the compose recipe still passes no `MR_STEAM_*` setting.

Items: none

## not-verified:

- **A live exchange.** Every test uses the Steam fake. The grant was not run against Steam with a real ticket; acs-8 recorded a live `AuthenticateUserTicket` under App ID 480, and acs-12.1 records the shell's live run.
- **`production`.** It still refuses to start in this build, so its ownership path is tested through the grant with a production-profile client against the fake and through `steamEntitlement`, never through `startServer`.
- **Behind the real proxy.** The source address for the grant was tested with a trusted `127.0.0.1` and a forwarded header, not through the compose recipe's Caddy (which passes no `MR_STEAM_*` setting).
- **IPv6 end to end.** The tests cover /64 keys and IPv6 spellings; no request arrived over IPv6.
- **The key bounds.** No test sends a million addresses or remembers 100,000 tickets.
- Remote CI (gitleaks, cargo-audit, the e2e job) has not run.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
