## What & why

A browser player has no Steam ticket, so the account service now signs them in through Steam's own OpenID 2.0 sign-in and then asks the profile's entitlement source whether they own the game. From there it is acs-2's machinery unchanged: a code, PKCE, an ID token with `sub` `steam:<steamid64>`, a rotating refresh token, the account read again at every issuance.

- **`production`** (`signIn: 'steam'`): the sign-in step answers `303` to `https://steamcommunity.com/openid/login` with `return_to` exactly our callback and `realm` our origin.
- **A dev profile** keeps the password form. With `MR_STEAM_APP_ID=480` the page also holds one link to the same Steam step; without it the form's bytes are what they were. A Steam player there is entitled by the admin flag alone, and Steam is never asked about ownership.
- **Steam's reply** comes back to `/interaction/<uid>/steam`. `src/interactions/steamOpenId.ts` checks it: Steam answers `is_valid:true` to `check_authentication`; `op_endpoint`, `return_to` and the sign-in's state match exactly; `claimed_id` matches `^https://steamcommunity\.com/openid/id/(\d{17})$`; the nonce is within 300 seconds of our clock and was not seen before. A reply that fails any one ends the sign-in: no code, no grant, nothing stored.
- **A `steam:` subject is read from the entitlement source at every issuance**: the resume, the code exchange, every refresh, `/attest` and the world routes. Not entitled or denied → refused and the chain revoked. Steam giving no answer → a `500` that revokes nothing.
- **The same player gets the same `sub`** through the ticket grant and through the browser (`steamSubject`, one function).

## What to read first (choices the spec leaves open)

1. **Our callback and the state.** `return_to` is `<origin>/interaction/<uid>/steam?state=<state>`. The state is an HMAC-SHA256 of the sign-in's uid under a key the router makes at start: nothing is stored for it, a reload or a second tab gives the same one, and a restart ends it together with the cookies. Both halves of OpenID's return-address check are made: Steam signed that exact address, and the browser came back with that state.
2. **A reply that fails a check of its own sends Steam nothing.** Two checks the contract does not name run first: no `openid.` parameter may appear twice (Steam would be asked about one value and we would read the other), and `openid.signed` must list every field we read. `check_authentication` goes only to the configured endpoint, never to one the reply names, with one value per name.
3. **A refused reply, and Steam giving no answer, end the sign-in** (its record is destroyed; `400` ended page, `503` unavailable page), and **one reply is decided per sign-in at a time** (replies that arrive meanwhile get that decision's answer). Together they bound what a caller can make this service ask Steam: one check that does not end in a valid reply per sign-in started, and sign-ins started are capped. It also means a made-up reply from the holder of a sign-in's cookies ends that sign-in. A player who is not entitled gets the not-owned page and the sign-in stays open, as after a password's.
4. **The reset revocation and `steam:` subjects** (the question the brief asked this slice to settle). A Steam player has no password with this service, so there is nothing to reset: the account the Steam step answers carries no `passwordChangedAt`, and `findAccount` reads its absence as never reset. Every Steam sign-in still stamps its login time (the second the reply's check began), so every code and refresh token carries `authTime` and `findAccount`'s rule (a token with no `authTime` is refused) holds for every subject with no special case. What ends a Steam player's chain is the entitlement source at each issuance and the reuse of a spent token. The password branch and `provider.ts` are untouched: the base commit's reset tests pass unedited, and a test shows a dev account's reset ends that account's chain and leaves a Steam player's working.
5. **acs-10.3's "revoke any chain"** is built as: a player refused at sign-in is issued nothing, and a chain is revoked when it is next presented and the player is not entitled or is denied. The store has no index of chains by subject; acs-2.2 and acs-2.5 read the same way.
6. **`docs/account-service.md` was refused, then granted.** `mr-touches` first refused it (unmerged lpw-23 held it), and the slice went on without it, since no gate needs the file. lpw-23 merged (#900) while this slice was at its gate; the file was then granted, `origin/master` was merged into the branch (no file in common, clean), and the doc is corrected here: the three statements this slice made false are gone, Design has a "Steam browser sign-in" passage, and the Tokens passage says how a `steam:` subject is read and that it has no password to reset. A handoff note records both steps.
7. **Five files were widened** (reasons under Acceptance): the Steam fake needed its OpenID endpoint, `startServer` is the only caller that can wire the step, `steam/webApi.ts` gained two `export` keywords so the capped read and the timeout test are reused, not copied, and the doc above.

## Acceptance

Acceptance: 5/5 met, 0 deferred, 0 unmet — acs-10 seed:9533a484405c9c89
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- account-service/test-util/steamStub.ts — acs-10.1 runs 'against the stub' and test-util/steamStub.ts fakes no OpenID endpoint (acs-8 note n2, residual R-acs-8-NOTE20632A, names this file for acs-10); startServer builds the step as signInStepFor(config.signIn, store.adapter) at server.ts:77, its only caller (cbm callers + grep), and only startServer holds the profile's entitlement source and the Steam origin a test moves, so a running server cannot offer the Steam step (acs-10.5) without server.ts, proved at the process level in server.test.ts
- account-service/src/server.ts — acs-10.1 runs 'against the stub' and test-util/steamStub.ts fakes no OpenID endpoint (acs-8 note n2, residual R-acs-8-NOTE20632A, names this file for acs-10); startServer builds the step as signInStepFor(config.signIn, store.adapter) at server.ts:77, its only caller (cbm callers + grep), and only startServer holds the profile's entitlement source and the Steam origin a test moves, so a running server cannot offer the Steam step (acs-10.5) without server.ts, proved at the process level in server.test.ts
- account-service/src/server.test.ts — acs-10.1 runs 'against the stub' and test-util/steamStub.ts fakes no OpenID endpoint (acs-8 note n2, residual R-acs-8-NOTE20632A, names this file for acs-10); startServer builds the step as signInStepFor(config.signIn, store.adapter) at server.ts:77, its only caller (cbm callers + grep), and only startServer holds the profile's entitlement source and the Steam origin a test moves, so a running server cannot offer the Steam step (acs-10.5) without server.ts, proved at the process level in server.test.ts
- account-service/src/steam/webApi.ts — tsc: src/interactions/steamOpenId.ts(10) TS2459 Module '../steam/webApi.ts' declares 'isTimeout' and 'readCapped' locally, but they are not exported; the check of Steam's reply needs the same capped read and timeout test, and a copy would be a second implementation (plan review, reviewer 5). The edit is two export keywords
- docs/account-service.md — docs/account-service.md states three things this slice makes false: 'steam has no step in this build' (Design, Sign-in), 'no steam sign-in step' (Profiles) and 'the browser's Steam sign-in is not in this build' (Steam); the first request was refused while lpw-23 held the file, and lpw-23 has merged (#900, origin/master 791e0478)

Gate → tests: each CHECK runs five files whole (726 tests) and counts the passed tests whose title ends with the gate's id. `steamOpenId.test.ts` (the step against the Steam fake: each check alone, the nonce window, Steam's answers and faults), `router.test.ts` (the router with a scripted step: both answer tables, what ends a sign-in, one decision per sign-in), `pages.test.ts`, `flow.integration.test.ts` (the whole sign-in over HTTP with the SQLite store and the fake, on a dev and a `production` step) and `server.test.ts` (through `startServer` with the admin command). Tagged tests: acs-10.1 22, acs-10.2 250, acs-10.3 42, acs-10.4 5, acs-10.5 29.

## Test-first evidence

- Three testers (opus) wrote the tests and the fake's OpenID endpoint from the criteria before any implementation; commit `64bf599a` is the tests alone. Red run on it: `steamOpenId.test.ts` failed at import (the module did not exist); of the 200 tests appended to the other four files, 193 failed on behaviour (no step for the profile, no link on the page, no callback, no unavailable page) and 7 passed, each pinning something that already held (the form alone without Steam). All 198 earlier tests of those files passed.
- A second tester round followed the lenses (commit `b68805a4`): a slow store read under five parallel completions, a replay whose store read comes after Steam's answer, and a second load that read the sign-in before the first decision finished. Each was watched failing against the code without its fix, in a scratch copy, and nothing else failed there.
- One tester test caught a defect in the first implementation: the Steam step was asked for its login address on a password POST that signed in.
- No existing test was changed. The only removed lines in the four appended files are import lines that came back wider (verifier).

## Local gate

`just ci` green on `023d8c68` (the final head, with `origin/master` 791e0478 merged in): exit 0; account-service 21 files / 2,862 tests; client 258 files / 7,005 tests; the Rust suites 3,746 / 1,448 / 3,417 / 22 passed; all 15 evals PASS. It was also green on `b68805a4` (before the merge) and on the merged tree.

Two other `just ci` runs on the final head stopped at `account-test`, and two of three earlier full runs of the account suite did the same, each time with one failure in `deployment.test.ts` and a different test each time ("discovery is served through Caddy" acs-4.2, "a backup restored into fresh volumes" acs-4.3, "the database and the keys survive a restart" acs-4.2), always `discovery did not answer 200 within 60 s: connect ECONNREFUSED 127.0.0.1:<port>`. That is the known Docker Desktop port-forward flake (R-lpw-39-NOTE8318F6) in a file this slice does not touch; the file alone passed 14 of 14 on this tree, and the next run of the unchanged tree was green.

## plan-delta

- The callback path, the state, the two unnamed checks, the 300-second window and what ends a sign-in are this build's choices (items 1 to 3 above).
- After the plan review: one decision in flight per sign-in (reviewer and red-team both raised parallel replies); the forwarded parameters are a set, one value per name (Steam's own `signed` list names `signed` itself); the subject comes from `steamSubject`; the `endpoint` override has its own parsed-hostname check.
- After the lens batch: a decision reads the sign-in's record itself, inside the one decision in flight, so a load that read it earlier cannot end a sign-in another load completed (reviewer); a nonce's record outlives the window by the request timeout, since a replay admitted in the last second is looked up only after Steam answers (red-team); the page handler is split by step kind, with no cast.
- The state is compared with `!==`, not in constant time: it is no secret from the only party who can present it, and `return_to`, which holds it, is compared the same way (reviewer, `/simplify`).
- Tester findings answered: a password form refused beside Steam keeps the Steam link (the page offers both); `405` is answered before the cookie check on the callback; after a step that throws, the sign-in stays open; the nonce of a reply Steam vouched for stays recorded when the entitlement source throws.
- No `docs/DECISIONS.md` entry: the choices above are stated where they are made (`steamOpenIdStep`'s and the router's comments), and none constrains later work beyond the spec's defaults.
- The doc passage was written by the builder and checked sentence by sentence against the code by the verifier, in place of a doc-keeper draft: one false sentence (the browser sign-in "uses no key on any profile"; `production`'s ownership check after it does) and three that needed a qualifier were corrected, and a dated measurement was replaced by the present fact.
- `origin/master` (lpw-23 #900, st-16 #899) was merged into the branch before the final gate; the two share no file with this slice.

## touches-delta

- `account-service/test-util/steamStub.ts`, `account-service/src/server.ts`, `account-service/src/server.test.ts`, `account-service/src/steam/webApi.ts`, `docs/account-service.md`: widened with `mr-touches` (reasons in Acceptance above). The doc was granted on the second request, once lpw-23 had merged.
- Declared and unchanged: `account-service/src/claims.ts` (`accountClaims` already supplies both claims for any subject). `src/provider.ts` is not in the set and needed no change.

## boyscout-delta

- `docs/account-service.md`, the runbook's password paragraph (3 lines) — it said a reset does not end an account's sign-ins; since #898 a reset ends them, and the Tokens passage added here states the rule.

## comment-scan

CLEAN on `023d8c68`.

## Lenses

- **Plan:** reviewer and red-team. Both found that parallel replies for one sign-in each reached Steam and that a double load could end a sign-in that had succeeded: fixed in the plan before any test was written. Not taken, with reasons in the plan: a cap on checks in flight or a global budget (the operator's call, as for the ticket grant), an error redirect to the game client, a state per attempt in its own cookie (the game client's own `state` and PKCE verifier refuse a planted sign-in's code).
- **Reviewer (code):** no must-fix. One should-fix, taken: the decision used the copy of the sign-in its request had read, so a slow store could let a second load end a completed sign-in. Nits taken: the cast, the constant-time compare that protected nothing, a comment, a repeated condition. The reviewer re-read the lens-fix diff (about 180 lines) and found all six changes hold.
- **Red-team (built code):** attacked a running copy and wrote 36 wrong implementations into it. No way found to sign in as a SteamID Steam did not vouch for, or with one of the six checks failing; pollution, encoding, `signed`-list and prototype-name games, replays at the window's edges, 20 parallel callbacks with Steam refusing replays, and the refresh path under an outage all held. 35 of 36 wrong implementations were killed by the tests; the survivor (the step's in-process nonce guard removed) is now killed by a tester test. One LOW hole found and fixed: a nonce's record could expire while a replay admitted in the window's last second waited on Steam. Left as designed: a made-up reply ends its own sign-in (item 3).
- **`/simplify`:** the nonce's time is parsed once and must read back as written, replacing a six-field comparison; an exported combinator and a constant-time helper went.
- **Verifier:** PASS on `b68805a4`, before the doc edit and the merge. No test weakened, skipped or deleted; the diff was inside the set (`mr-touches scope`: IN-SCOPE, 11 files; the doc is the twelfth and is widened); each of acs-10.2's six failures has a test where it is the only thing wrong, at the step and end to end; `provider.ts` unchanged and the reset tests pass unedited.
- No `reducer-security-auditor` or `desync-guard`: the slice changes no module or game-core file.

## Follow-ups (residual rows)

- **R-acs-10-NOTE37DA4D** (loop-ops/MED): filed when `docs/account-service.md` was refused, and done in this slice once it was granted (note n9); it can be closed at merge.
- **R-acs-10-NOTE9F1CA5** (security-privacy/MED → acs-11): `production` only. Every issuance for a Steam player is one `CheckAppOwnership` with no bound per player, so one signed-in owner looping a refresh can spend the publisher key's daily allowance; and with a real HTTP call inside the account lookup, two refreshes of one token presented together can both pass the provider's consumed test. A dev profile never asks Steam, and `production` cannot start in this build.
- **R-acs-10-NOTE359BDB** (loop-ops/LOW → backlog): a live browser sign-in through Steam on `local-dev` (first item under not-verified).
- Note n4 links **R-acs-9-NOTEC62261**: no cap on `check_authentication` requests in flight, no global budget, no limit per source address on Steam replies.
- Closed by this slice: **R-acs-8-NOTE20632A** (the fake's OpenID endpoint) and **R-acs-9-NOTEE1079A** (a `steam:` subject is answered from the entitlement source at `/attest`, the world routes and a refresh).

Items: none

## not-verified:

- **A sign-in through Steam itself.** Every test uses the Steam fake. Measured live on 2026-11-27: Steam accepts our `checkid_setup` request (a `302` to its login form with `return_to` and `realm` kept) and answers `check_authentication` for a made-up assertion with `200 text/plain` and exactly the two lines the fake sends for `is_valid:false`. A positive assertion needs a person signed in at Steam, so its `signed` list, its nonce form and its `is_valid:true` answer are built from OpenID 2.0 and the fake. If Steam's valid answer has another shape, every sign-in ends `503` with `reason=malformed` in the log, never a wrong sign-in.
- **`production`.** It still refuses to start in this build, so its Steam-only step and its ownership path are tested through `signInStepFor` and `createAccountProvider` with a production-profile client against the fake, never through `startServer`.
- **A real browser.** The cookie that ties Steam's reply to its sign-in is the provider's `SameSite=Lax` cookie scoped to `/interaction/<uid>`; that a browser sends it on Steam's redirect back is by the cookie rules, not by a browser test. No Playwright spec drives the Steam link.
- **Behind the real proxy.** The compose recipe passes no `MR_STEAM_*` setting, so the Steam step was not run through Caddy.
- **Two instances on one store.** The nonce's parallel guard is in the process; the service is one instance by design.
- Mutation testing (`cargo-mutants` has no TypeScript side) beyond the red-team's 36 hand-written wrong implementations and the three reverted fixes.
- Remote CI (gitleaks, cargo-audit, the e2e job) has not run.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
