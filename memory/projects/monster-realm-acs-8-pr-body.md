## What & why

The Steam checks the Steam sign-ins will call, built against App ID 480 and a local fake (M-account-service acs-8). Nothing here is wired into the running server: acs-9's grant and acs-10's sign-in step do that.

- **`steam/webApi.ts`**, the only reader of a Steam key: `authenticateTicket(ticket, identity)` and `checkAppOwnership(steamId)`. One `GET` per call with a five-second limit over the whole exchange, never retried, no redirect followed, at most 64 KiB read. The key travels in the `x-webapi-key` header and in no request target. `production` calls the partner host with the publisher key; a dev profile calls the public host with its optional ordinary key, and never sends an ownership check.
- **`steam/ownership.ts`**: the rule `entitled(ownership, steamId)` (owned, permanent, not a site licence, held by the player) and the profile's entitlement source. Our deny-list is read first on every profile; after it a dev profile reads only the admin flag on `steam:<steamid64>`, and `production` asks Steam and never reads a flag. The answer is entitled, or not entitled as `denied`, `not-owned` or `unavailable`.
- **`denyList.ts`**: the deny-list and the dev flag, each a store record under the SteamID.
- **`config.ts`**: `MR_STEAM_APP_ID` (a dev profile takes exactly `480`; `production` takes the game's id, never `480`), `MR_STEAM_WEB_API_KEY` (dev only, with the app id), `MR_STEAM_PUBLISHER_KEY` (production only). The loaded configuration gains `steam: { appId }` and holds no key.
- **`admin/cli.ts`**: `set-entitlement steam:<steamid64> entitled|not-entitled`, `deny steam:<steamid64>`, `allow steam:<steamid64>`.
- **`test-util/steamStub.ts`**: a fake of the two Web API calls with the shapes a live run recorded. No test reaches Steam.
- **`docs/account-service.md`**: section "Steam" (what is asked, what Steam answers per Valve's documentation and per the live run, the rule, the decision, the fake), the three settings, the refusals, the admin commands.

## What to read first (choices the spec leaves open)

1. **`identity` is always sent and its alphabet is closed** (letters, digits, `. _ : -`). Measured live: with no `identity` parameter Steam authenticates a ticket made for any identity, and App ID 480 is shared by every developer.
2. **A ticket is replayable while it lives** (measured live). acs-9 inherits that; note n4 says what a per-attempt identity would change.
3. **An ownership answer is read unevenly.** "Owns it" needs every member, each of its type. "Does not own it" needs only `ownsapp: false` and is reported as one fixed value, so a real "no" is never taken for a failure (a failure must not revoke a refresh chain in acs-10; a "no" must). An answer whose `result` is not `OK` says neither. The `appownership` envelope is not in Valve's documentation; if production's first live answer differs, the client fails closed.
4. **No retry at all**, where the contract says "no retry on a 4xx": a failure of Steam's is the player's to retry by signing in again, and the partner host rate-limits an address that keeps sending refused requests.
5. **`production` refuses `MR_STEAM_APP_ID=480`**, and the client refuses an app that is not its profile's (the ordinary key goes out only as 480, the publisher key never as it). Not in the section.
6. **A name beginning `MR_STEAM_` that is not one of the three settings is refused** in every profile, as a misspelt `MR_ACCOUNT_` name is: a Steam key under another spelling is never taken for "no key".
7. **`deny` and `allow` admin commands** give the deny-list a writer on the dev profiles. The command still refuses `production`, so nothing can be denied there (follow-up below).
8. **The deny-list is read first on a dev profile too**; acs-8.6's "read only the admin flag" is kept between the flag and Steam.
9. **`docs/DECISIONS.md` is amended in place** ("Every player must own the game on Steam, for now"): the dev rule from the operator's 2026-11-23 ruling (App ID 480 only, entitlement by an admin flag an account lacks until set, no ownership check, no publisher key), its reason and what it rules out.

## Acceptance

Acceptance: 6/6 met, 0 deferred, 0 unmet — acs-8 seed:a7c1e6b56a7e6aa1

```
acs-8.1:GREEN tagged=42 files=1 tests=130 of 130
acs-8.2:GREEN tagged=188 files=2 tests=467 of 467
acs-8.3:GREEN tagged=6 files=1 tests=337 of 337
acs-8.4:GREEN tagged=56 files=3 tests=262 of 262
acs-8.5:GREEN tagged=110 files=1 tests=258 of 258
acs-8.6:GREEN tagged=68 files=4 tests=599 of 599
```

Recorded by `mr-gates check` at head `56d76212`.

**acs-8.5 is met as configuration.** "Offer the Steam sign-ins beside the password form" is the member `Config.steam` beside `signIn: 'dev-password'`, and a start that reports it. No page changes: `router.ts` and `pages.ts` are outside this slice and nothing exists yet to offer. The page is acs-10.5; the residual row `R-acs-8-NOTE20632A` tracks it.

## Test-first evidence

The tester (opus) wrote the stub and every test from the EARS criteria and the plan's contracts; the implementation edited none of them.

- **Red before any implementation** (`f263e2e0` on base `26e1e085`): the four new test files failed at import; `config.test.ts` failed 87 of 255. 20 tagged tests there passed at red: they pin rows that already held (key-shaped names refused, a web key alone refused, no `steam` member without the setting).
- **Teeth, by mutation** in a sandbox copy with the worktree untouched: 80 hand-written wrong implementations, each killed by at least one test. Among them: a rule that ignores a member or the holder; a dev decision that asks Steam; a production decision that reads the flag; the deny-list unread or read late; an unknown profile decided by the flag; the key in the query; a followed redirect; a retry; `identity` omitted; the URL in a log line; the status text, the body or a cause in the error; a timeout read as unreachable; no body cap; lenient ownership parsing; the app id compared as a number; names matched case-insensitively; `production` taking 480; the flag read by truthiness; one record model for both stores; an `email=` line for a Steam account; a malformed target refused after the store opens. One deliberate no-op control survived, as it should.
- **Three tester rounds after the first**: a lost type narrowing in one helper (same assertions); tests for the guards the artifact review added, with two lines removed (below); one lint fix.
- **Test lines removed, adjudicated by the verifier**: a loop that stringified each member of the client object (it read function source; the `JSON.stringify` and `util.inspect` assertions of the same test survive); the exemption `if (setting !== 'MR_STEAM_APP_ID')` in a CLI test (a strengthening). One pre-existing test replaced by the tester: `production does not read Steam settings in this slice` (its claim stopped being true; `production loads MR_STEAM_APP_ID %s as its Steam app, with or without a publisher key` and `production without MR_STEAM_APP_ID loads with no steam member, with or without a publisher key` protect what it protected).
- 1543 tests in the package at head (885 before the slice).

## The live run (DoD)

Done on 2026-11-26, recorded in `docs/account-service.md` ("What Steam answers"), with no key, ticket or SteamID in the record. A ticket from `GetAuthTicketForWebApi("monster-realm-account")` (steamworks.js 0.4.0 run as app 480 beside the Steam client on the operator's Windows host), the key sourced from `~/.config/monster-realm/steam-dev.env` and never printed:

- raw, against `api.steampowered.com`: authenticated with the key as a header and as a parameter; error 105 for another identity; **authenticated with no identity**; error 3 for an unknown ticket; error 102 for another app id; `400` with no key; authenticated a second time;
- through this slice's client on `local-dev`: `authenticated` (lower and upper case), `rejected` for another identity and for an unknown ticket, `unconfigured` with nothing sent for `checkAppOwnership`, nothing logged.

The first ticket request timed out in steamworks.js's default ten seconds; the second, with a longer limit, answered in 1.3 s.

## Local gate

`just ci` on `56d76212`: exit 0 (`/tmp/acs-8-ci.log`), 6.5 minutes: account-service 17 files / 1543 tests; Rust 3653 tests; client 258 files / 6952 tests; evals, `security`, `observability-validate` green. `gitleaks` over the branch's commits and over a simulated squash: no leaks. `mr-comment-scan`: clean.

## plan-delta

- `ownership.ts` "is the pure rule" -> it also holds the SteamID type and the profile's entitlement source, with every effect handed in (no runtime import): the section's file list names no home for acs-8.6's decision.
- `denyList.ts` "holds our own bans" -> it also holds the dev flag record, so `ownership.ts` stays free of the store.
- `sqliteAdapter.ts` and its test are in `touches:` -> unchanged: both records are ordinary store records.
- `steamStub.ts` "a local fake of the Steam Web API and OpenID endpoints" -> the Web API alone. The OpenID endpoints have no consumer here, and a fake that refused a replayed assertion itself would hide a missing nonce check in acs-10 (`R-acs-8-NOTE20632A`).
- "offer the Steam sign-ins beside the password form" -> `Config.steam` (see Acceptance).
- "SHALL read only the admin flag" -> the deny-list first on every profile (acs-8.4), then the flag alone.
- "no retry on a 4xx" -> no retry at all.
- acs-1's contract calls production's key a "key reference" -> `MR_STEAM_PUBLISHER_KEY` holds the key itself, as acs-8.5 names it.
- Added beyond the section: `production` refuses 480; unknown `MR_STEAM_` names refused; `deny`/`allow`; the client's app/profile pairing check; `STEAM_SUBJECT_PREFIX`, `MAX_STEAM_APP_ID`.
- Tester's questions, answered: an error's message is fixed by its reason, so the status number is a property and never in the message; `status` is undefined for every other reason; a log line holds the reason word; a refused Steam target and a refused configuration both exit 1 and their order is not pinned beyond "target first"; an upper-case ticket authenticates (measured live).

## touches-delta

- `docs/DECISIONS.md` — one entry amended in place (item 9 above).

Declared and untouched: `account-service/src/store/sqliteAdapter.ts`, `account-service/src/store/sqliteAdapter.test.ts`.

## boyscout-delta

none

## comment-scan

CLEAN

## Lenses

- **Plan** (reviewer, red-team with measured Node `fetch` behaviour): adopted the closed identity alphabet, the uneven ownership parse and the `result` rule, `production` refusing 480, the as-written name rule, first-row-wins ordering in the client's case tables, the `deny`/`allow` commands, and moving the OpenID fake to acs-10.
- **Artifact, reviewer**: no blocker; no path found by which a key, a ticket or Steam's text reaches a log, an error, an object or a request target, and none that entitles a player who should not be. Fixed: the retry reason in the comment and the doc; one spelling of the `steam:` prefix; a comment that said sign-ins are offered; three doc sentences; refusal messages that held `480`; the `unconfigured` wording. Not done: one shared constant for the store's "no expiry" cast (its two other copies are outside this slice).
- **Artifact, red-team** (scripts run against the snapshot): fixed with tests: a `log` that returns a rejecting promise crashed the process; an ownership result of an unknown kind was read as an answer; the decision took a `steamId` that is not a SteamID on a dev profile; the client trusted a hand-built app/profile pairing. Answered, not built: a ban that commits while a decision waits on Steam does not change that decision (entitlement is re-read at every issuance; documented). Left as measured: `baseUrl` sends the key to any `https:` origin (a code option, never fed from a setting; note n4 says a setting for it must be refused on `production`); a setting name with a zero-width character loads and is ignored (the key is then unread, so `production` refuses to build the client and a dev profile answers `unconfigured`); a locked database surfaces as an uncaught error with exit 1 in every admin command (not new).
- **`/simplify`**: one app-id bound instead of two, one type alias.
- **Verifier**: APPROVE (scope, test ownership and removals, forbidden shapes, gates, package, DoD items by reading).
- **reducer-security-auditor, desync-guard**: not run; the slice changes no reducer, table, `game-core` or client code.

## Follow-ups (residual rows)

- `R-acs-8-NOTE20632A` -> acs-10: the stub's OpenID endpoints and the page's Steam step; acs-10 needs `test-util/steamStub.ts` in `touches:`.
- `R-acs-8-NOTE19B191` -> acs-9: `server.ts` is outside acs-9's and acs-10's `touches:` and is where the client must be built; the compose recipe passes no `MR_STEAM_*` setting.
- `R-acs-8-NOTEEED1F9` -> acs-11: `production` has no admin path (no client registered, no SteamID denied).

Six build notes are filed (`mr-gates notes list --slice acs-8`): the slice as built, and measured facts for acs-9, acs-10 and acs-11.

Items: none

## not-verified:

- `CheckAppOwnership` against Steam: only the publisher key of the game's own app may call it (acs-11). Its `appownership` envelope is from the API's known shape, not Valve's documentation.
- The key as a header on `partner.steam-api.com` (confirmed on the public host only).
- The client's default origin for `production` and its five-second default: no test reaches a real host or waits five seconds; the dev default origin is covered by the live run.
- The stub's fidelity beyond the shapes measured live (statuses for a wrong key, `CheckAppOwnership` answers).
- Remote-only gates: Semgrep and the e2e job. gitleaks was run locally.
- `deployment.test.ts` failed once in the verifier's full-package run on Docker's port forwarding (a known flake) and passed alone and in the gate run.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
