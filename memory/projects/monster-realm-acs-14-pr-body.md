## What & why

A friends or single-player world is to check a player's account itself (design B, `docs/refactors/account-checks.md` §5). This is the account service's half: two routes, and what they need.

- **`POST /ticket`** gives a signed-in player a one-use ticket for one world: 32 random bytes, kept 60 s under their SHA-256.
- **`POST /world/check`** is called by a world's server with no token. It redeems a ticket (`{ticket, names, world}` → `{handle, entitled, address, name}`), or re-checks an account the world already knows (`{handle, world}` → `{handle, entitled, address}`).
- **The handle** is the account and the world's database identity under AES-SIV (RFC 5297, Node's own `aes-256-siv`), with the key's `kid` in front. One account in one world has one handle under one key, and the service keeps no table of who joined where. Keys that have sealed stay in the file and still open.
- **The source address** (`address`, and what a limit counts) follows a trusted-proxy rule: the socket's peer, or, from a proxy inside `MR_ACCOUNT_TRUSTED_PROXY`, the last `X-Forwarded-For` entry.

No module calls the routes yet (lpw-23 does). `POST /attest` is unchanged and stays until acs-15.

## What to read first (choices the spec leaves open)

1. **Limits are this build's defaults.** Tickets: 10 a minute per account. Checks: 120 a minute per source address, counted before the body is read; 12 an hour per account, world and source address. An IPv6 source counts under its /64. lpw-23 sizes its re-check bursts against the 120.
2. **A handle key is never made twice.** Under another key every account has another handle, and a world takes a player it knows for a stranger. So only `local-dev` makes the file; `hosted-dev` and `production` refuse to start without it, and the runbook's `rotate` refuses to take a handle key out.
3. **`production` needs `MR_ACCOUNT_HANDLE_KEY_FILE`** (acs-14.9). Unset, or naming a path with no file, the start is refused naming it, before the existing "no external signer" refusal.
4. **The check names are derived**: `ipv4.<issuer host>` and `ipv6.<issuer host>`, no setting. They answer `/world/check` and nothing else. The runbook states the `A`-only and `AAAA`-only records.
5. **An answered handle re-check logs nothing.** Its caller is anonymous, and a line per call would let anyone holding a handle write log lines. A ticket issued and a ticket redeemed log one line each (account and time).
6. **A trusted proxy that wrote no address gets `400`**, never an answer carrying the proxy's own address: a world stores `address`.
7. **`ops/auth/docker-compose.yml` was widened** (below): without it the recipe reported Caddy's own address and served no check name.

## Acceptance

Acceptance: 9/9 met, 0 deferred, 0 unmet — acs-14 seed:b65a9735344c0d29
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- ops/auth/docker-compose.yml — red tests in account-service/src/deployment.test.ts on the unchanged recipe: a check through Caddy answers 172.20.0.3, the Caddy container's own address, because compose passes settings by name and MR_ACCOUNT_TRUSTED_PROXY reaches no container; a check under ipv4.localhost:4455 gets no answer because MR_AUTH_SITE names the issuer alone

Gate → tests: 14.1, 14.2, 14.8 in `worldTicket.test.ts` and `server.test.ts`; 14.3 in `worldTicket.test.ts` and `store/sqliteAdapter.test.ts`; 14.4 in `worldTicket.test.ts`; 14.5 in `worldTicket.test.ts` and `worldHandle.test.ts`; 14.6 in `worldHandle.test.ts`, `worldTicket.test.ts` and `keys.test.ts`; 14.7 in `worldTicket.test.ts` and `rateLimit.test.ts`; 14.9 in `config.test.ts` and `server.test.ts`. `deployment.test.ts` gained ungated tests of the recipe.

DoD: `docs/account-service.md` states both routes ("World tickets", "World checks", "Handles", "Source address").

## Test-first evidence

- Two testers (opus) wrote the tests from the criteria before any implementation; commit `2622d6aa` is the tests alone. Red run: 356 of 825 tests failing for the missing feature, two new files failing at import (`memory/projects/gates/acs-14.red-proof.log` in the harness).
- The recipe tests were run against the unchanged compose file first: a check through Caddy answered `172.20.0.3`, the Caddy container's own address, and a check under `ipv4.localhost:4455` got no answer. That is the measurement behind the widen.
- A second tester round followed the red-team: three start-up corners red first (32 tests), and pins for eight wrong implementations that had survived. Each of the eight was then applied to a scratch copy and is killed.
- No test file changed after a tester wrote it (verifier: `git diff 2622d6aa..04df22d0` over the test files is empty; round 2 is commit `ce0f6180`).
- Existing tests changed by the testers, from the spec: `config.test.ts` (`PRODUCTION` gains the handle key setting; three whole-config expectations gain the two new members), `server.test.ts` (two hosted-dev starts gain a handle key file; three production cases gain the setting), `deployment.test.ts` (the backup drill also asserts a restored stack answers the same handle). No assertion was removed.

## Local gate

`just ci` green on `10527d36`: exit 0, account-service 19 files / 2,213 tests, client 258 files / 6,970 tests, 15 evals PASS. One earlier run on the same commit stopped at `deployment.test.ts` "discovery is served through Caddy" (acs-4.2) with `discovery did not answer 200 within 60 s: connect ECONNREFUSED`, the known Docker Desktop port-forward flake (R-lpw-39-NOTE8318F6); the verifier saw the same failure on an export of `origin/master`. The next run was green with no change.

## plan-delta

- Limits, the derived check names, and `world` as 64 lower-case hex digits are this build's choices (items 1 and 4 above).
- A malformed body (`400`) and a request over its address's limit (`429`) spend no ticket; a well-formed request spends its ticket whatever follows, a `500` included.
- After the plan review: `production` is also refused for a handle key file that is not there; `400` for an unknown source address; /64 limit keys and a key bound on the limiters; stated bounds for `names`, `handle`, `ticket` and the body; no log line for a handle re-check.
- After the lens batch: the limiter key bounds are 1,000,000 source addresses and 250,000 pairs (at 100,000 a modest flood of new /64s refused every new caller); a handle key path that is a link to nothing, or that names the key file or the database, is refused before anything is written; an IPv4-mapped IPv6 entry in `MR_ACCOUNT_TRUSTED_PROXY` is refused, since it would match nothing.
- `attest.ts` imports its ID-token check, body reader and JSON answer from `worldTicket.ts`, so acs-15 can delete it without touching the new module.
- `jose` 6.2.18 is declared in `account-service/package.json` (it was imported by production code and resolved only through `oidc-provider`); the lock changes by one line.
- No `docs/DECISIONS.md` entry: the design record holds the design, and lpw-23 rewrites the private-world entries to the built state.

## touches-delta

- `ops/auth/docker-compose.yml`, widened with `mr-touches` (reason in Acceptance above). It passes `MR_ACCOUNT_TRUSTED_PROXY` to the three account containers and lists the check names in `MR_AUTH_SITE` for `local-dev` and `hosted-dev`.
- Declared and unchanged: `account-service/src/provider.ts`, `account-service/src/provider.test.ts`. The routes sit in front of the provider's handler, as `/attest` does.

## boyscout-delta

none

## comment-scan

CLEAN on `10527d36`.

## Lenses

- **Plan:** reviewer and red-team, no blocker; their findings are the "after the plan review" items above.
- **Reviewer (code and docs):** no blocker. Two should-fix, both taken (the key bound, and a runbook line listing what a restart clears); ten nits, eight taken. Left: the source-address rule lives in `rateLimit.ts` (a file of its own was outside `touches:`), and `interactions/router.ts` keeps its own body reader (outside `touches:`).
- **Red-team (built code):** no critical or high finding; every route attack held (targets and hosts, bodies, handle malleation, 60 concurrent issues and 5-way concurrent redemptions, log contents). Taken: eight unprotected behaviours (tests added), a refused start that left `keys.json` behind, a mapped-IPv6 proxy entry that never matched. Accepted: a private address a trusted proxy reports is answered as it is (Docker Desktop shows Caddy every caller as the gateway); `SQLITE_BUSY` on a spend when several processes write one database file.
- **Verifier:** APPROVE. Scope, test ownership, no weakened test, no forbidden test shape, nine ledger checks, lint and scanners, docs DoD, the dependency change.
- No `reducer-security-auditor` or `desync-guard`: the slice changes no module or game-core file.

## Follow-ups (residual rows)

- **R-acs-14-NOTECA4411** (security-privacy/LOW → acs-11): the compose network has no IPv6, so a hosted deployment reports an IPv6 caller as a docker gateway address until its network has IPv6; `production`'s recipe has no handle key file mount and serves no check name.
- **R-acs-14-NOTE210B78** (security-privacy/LOW → backlog): no body timeout of the routes' own; no per-address limit on `/ticket`; no route-level test of the limiter key bound; the design record §5.2 does not state the limits this slice added.
- Notes n4 to n6 link R-lpw-19-BUILD (the redemption issues through `createWorldTickets(...).issue`), R-lpw-35-NOTEEB32F8 (built here) and R-acs-2-NO-PER-ADDRESS-LIMIT (its trusted-proxy rule now exists).

Items: none

## not-verified:

- **A hosted deployment.** No hosted host exists. The check names' certificates, the `A`-only and `AAAA`-only records, and `address` for a real public caller were not run; on Docker Desktop Caddy sees every caller as the gateway, so the recipe test proves only that `address` is neither Caddy's own nor a forged header's.
- **IPv6 end to end.** The unit tests cover IPv6 spellings and /64 keys; no request arrived over IPv6.
- **A world's procedure calling the route.** The caller is lpw-23's; nothing in this repository calls `/world/check` yet, and the 3 s budget (§5.9) was not measured over the internet.
- **`production`.** It still refuses to start in this build, so its handle key file is checked by `loadConfig` and `readHandleKeys` tests only.
- **The runbook.** The hosted-dev key-making command and the handle-key `rotate` steps were run by hand against scratch compose projects (the service started on the three files; a handle under the first key came back under the promoted one; `retire` on a handle key was refused). The DNS, certificate and source-address steps were not run.
- **The limiter key bounds at the route.** `rateLimit.test.ts` covers `maxKeys`; no test sends a million sources.
- Remote CI (gitleaks, cargo-audit, the e2e job) has not run.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
