# acs-8 — tester brief

You write the gating tests, and the Steam fake they run against, for slice `acs-8` of Monster
Realm's account service: the Steam Web API client, the ownership rule, the deny-list, the
per-profile entitlement decision, the configuration gate for Steam settings and three admin
commands. You do not implement the feature. Everything you write goes under the slice worktree:

`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/acs-8`

(`WT` below; paths in this brief are relative to `WT/account-service/` unless they start with `/`).
The package exists with `node_modules` installed (`oidc-provider` 9.15.1, `vitest` 4, TypeScript 7,
Node 24.22.3; no new dependency may be added, and `fast-check` is not installed). **`src/steam/`,
`src/denyList.ts` and `test-util/` do not exist, and `src/config.ts` and `src/admin/cli.ts` have
none of the new behaviour**, so new test files fail at import and appended tests fail on behaviour
until the implementer lands it. That is the expected red state. You have no shell: I run
everything, prove each red, and report back. Write code that typechecks under the package's
`tsconfig.json` (strict, `noUnusedLocals`, `noUnusedParameters`, `erasableSyntaxOnly`,
`verbatimModuleSyntax`: use `import type` for types; relative imports carry `.ts`) and is clean
under biome (single quotes, semicolons, 100 columns, 2 spaces; in test files a non-null `!` is
allowed; write it formatted).

## Doctrine (binding)

`/home/mdrewt/.claude/harness/standards/testing-tdd.md`. The parts that bind here:

- A test executes code. It never reads hand-written source, config, recipes or docs as text, never
  checks another check, never pins prose: do not assert the wording of an error message or a log
  line. Assert structure (a result's `kind`, `reason`, `status`; an error's `setting`; exit codes;
  `name=value` output lines), equality or inequality between two outputs, the presence of a datum
  that must be there (a setting's name, a call's name token, a status number), and the absence of
  a value that must not appear. Do not write tests whose subject is the stub itself.
- Deterministic: no fixed ports (the stub listens on port 0), no dependence on test order, no
  sleeping for a result. A timeout case is deterministic when the stub never answers: give the
  client a small `timeoutMs` (100 to 300) and assert the outcome, never the elapsed time. Temp
  files go under `mkdtempSync(join(tmpdir(), 'acs8-'))` and are removed in `afterEach` (as
  `src/admin/cli.test.ts` does). Every stub started is closed in `afterEach`.
- Test names lead with the behaviour they prove. **A gate id is the last token of the title of
  each test that carries a gate**, written exactly ` acs-8.N` (for example
  `test('a borrowed licence is not entitled acs-8.1', …)`): the acceptance ledger selects passed
  tests whose full name ends with that token, and fails a file with any failed, skipped or todo
  test. Every gate needs at least one such test in each file the table below lists for it. Tests
  that carry no gate get no id. With `test.each`, put the id at the end of the title template.
- Tests earn their place by protecting something: who is entitled, what reaches Steam, what
  reaches a log or an error, which settings start the service. No trivia.
- Write assertions that a wrong implementation fails, not only a missing one. For each rule ask
  what the cheapest wrong implementation is and make sure a test of yours fails on it. Examples
  for this slice: a rule that returns `ownsapp && permanent`; a rule that ignores `ownersteamid`;
  a decision that asks Steam on a dev profile, or reads the flag on `production`, or checks the
  deny-list after Steam; a client that puts the key in the request target, follows a redirect,
  retries a 403, omits `identity`, concatenates a value into the query, reads the body of an
  error answer into its error, logs the URL, treats an HTML `200` as success, treats a timeout as
  "not owned"; a config gate that compares `MR_STEAM_APP_ID` numerically (`0480`, ` 480`) or
  matches names case-insensitively; an admin command that prints an `email=` line for a Steam
  account or creates the data directory before refusing. One assertion per behaviour beats one
  long test whose first `expect` hides the rest.

### Two repository scanners read test files too

- `scripts/check-secrets.mjs` (in `just ci`) fails any line matching
  `/(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']/i`. So **never write a quoted literal of
  eight or more characters straight after `MR_STEAM_WEB_API_KEY:`, `apiKey =`, `secret:` and the
  like**. Bind the value to a variable first, or use a computed key
  (`{ [WEB_KEY_SETTING]: marker }`, `{ MR_STEAM_WEB_API_KEY: stub.key }`). A local named `password`
  or `secret` assigned a long literal trips it as well.
- Remote CI runs gitleaks. Fake secrets in tests use the allow-listed prefix `INTERNAL_SECRET_`
  (for example `INTERNAL_SECRET_publisher_key_acs8`), or come from `randomBytes`. Never write a
  quoted high-entropy literal (32 hex characters, base64) next to the words key, token or secret.
- `mr-comment-scan` flags, in comments: a slice or criterion id (`acs-8`, `acs-8.3`; ids are
  allowed only as the trailing token of a test title) and history wording (`no longer`, `used to`,
  `the old`, `was`, `before this`). Comments state what the code does now.

## The criteria (verbatim from the spec)

- **acs-8.1:** WHEN `entitled` is given each combination of `ownsapp`, `permanent`, `sitelicense` and an `ownersteamid` equal to or different from the player's, THE SYSTEM SHALL return true only for an owned, permanent, non-site licence held by the player.
- **acs-8.2:** WHEN Steam answers with an error, a timeout or a body that does not parse, THE SYSTEM SHALL treat the player as not entitled and SHALL put no Steam response text in the error it returns.
- **acs-8.3:** WHEN any request, response or error is logged, THE SYSTEM SHALL log neither the publisher key nor a ticket (a test captures every log line of a full exchange against the stub).
- **acs-8.4:** WHEN a SteamID is on the deny-list, THE SYSTEM SHALL treat it as not entitled whatever Steam answers.
- **acs-8.5:** WHEN a dev profile is configured with `MR_STEAM_APP_ID` other than `480`, or with `MR_STEAM_PUBLISHER_KEY`, THE SYSTEM SHALL refuse to start, naming the setting and never its value; with `480` and with or without `MR_STEAM_WEB_API_KEY`, it SHALL start and offer the Steam sign-ins beside the password form.
- **acs-8.6:** WHEN a dev profile decides a Steam player's entitlement, THE SYSTEM SHALL read only the admin flag on `steam:<steamid64>` (an account with none is not entitled) and SHALL never call `checkAppOwnership`; `production` SHALL call it and never read a dev flag.

Spec contract (verbatim): "`webApi.ts` is the only reader of the Steam Web API key (production's
publisher key; a dev profile's optional ordinary key), and the app id comes from the profile:
`authenticateTicket(ticket, identity)` and `checkAppOwnership(steamId)`, each with a timeout and no
retry on a 4xx. `ownership.ts` is the pure rule `entitled(ownership, steamId)` from the ownership
default. `denyList.ts` holds our own bans by SteamID. `steamStub.ts` is a local fake of the Steam
Web API and OpenID endpoints every phase-2 test uses; no test reaches Steam."

Scope notes: this slice fakes the Web API only (the OpenID endpoints are a later slice's). The
"offer the Steam sign-ins beside the password form" clause of acs-8.5 is met here as
configuration (`Config.steam` beside `signIn: 'dev-password'`); no page changes in this slice, so
do not test a page.

## Contracts

The names, signatures, data shapes, orderings and case tables are fixed in the plan's
**"Contracts"** section:

`/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-acs-8-plan.md`

Read that section in full, and "What is measured" and "Design" above it (the live Steam shapes,
and why each rule exists). Call exactly those exports. Where the contract gives a result, a
reason, a status, a count of requests or of log lines, a setting name or an output line, assert
it; where it is silent, do not invent a requirement: report the gap under Findings. Spec values
(app id `480`, the four ownership members, `steam:<steamid64>`) are asserted as literals from the
criteria and the contract, and also against an exported constant where one exists.

## Files and gates

| File | New or existing | Gates it must carry | What goes there |
|---|---|---|---|
| `test-util/steamStub.ts` | new | none (not a test) | the fake of Steam's Web API |
| `src/steam/ownership.test.ts` | new | acs-8.1, acs-8.2, acs-8.4, acs-8.6 | the rule, the SteamID parsers, the decision over fakes |
| `src/steam/webApi.test.ts` | new | acs-8.2, acs-8.3, acs-8.6 | the client over real HTTP against the stub; the decision over the real client, store and stub |
| `src/denyList.test.ts` | new | acs-8.4, acs-8.6 | the deny-list and the dev flag over a real store |
| `src/config.test.ts` | existing, append and two edits | acs-8.5 | the Steam settings; one in-process start |
| `src/admin/cli.test.ts` | existing, append | acs-8.4, acs-8.6 | `set-entitlement steam:…`, `deny`, `allow` |

Read each existing test file before you touch it: reuse its helpers and its style, add `describe`
blocks at the end, and leave existing tests as they are except for the edits named below.

### `test-util/steamStub.ts`

Build it to the plan's stub contract (surface and behaviour). It is imported by tests in `src/`
(`../../test-util/steamStub.ts` from `src/steam/`, `../test-util/steamStub.ts` from `src/`), so it
is typechecked with them. Only `node:` built-ins. The response shapes are the ones the plan's live
run recorded; keep them exact, because the client is parsed against them. Document every fault
knob you add in the file (later slices' testers read this file, not this brief). Keep the fake
honest: it must not be more lenient than Steam where that would let a broken client pass (it
serves only the exact paths, answers `400`/`403` for a missing/wrong key, `400` for a repeated
parameter, and treats `appid` and `identity` as the contract says). It records every request,
including the raw `target` and the headers, so tests can assert what the client sent.

### `src/steam/ownership.test.ts`

No network and no store: every effect of the decision is a function you pass.

- **acs-8.1.** All sixteen combinations of `ownsapp`, `permanent`, `sitelicense` and
  `ownersteamid` (the player's, or another's), from a generated table, exactly one true. Also: a
  member that is truthy but not the boolean (`1`, `'true'`), `undefined` members, and
  `sitelicense` as `0`/`null`/`undefined` with everything else in the player's favour, never
  entitle; `ownersteamid` equal but for a leading zero, a trailing space or a different letter case
  of nothing (it is digits: use a prefix/suffix variant and a number-typed value) is not the
  player's; a `steamId` cast from `'0'` with `ownersteamid: '0'` and all else true is not entitled.
- **`parseSteamId`, `steamSubject`, `steamIdOfSubject`** (no gate id, a few focused tests): 17
  ASCII digits only (16, 18, a trailing newline, a leading space, full-width or Arabic-Indic
  digits built with `String.fromCharCode`, a number, `null`, an array are all `undefined`); the
  subject round-trips; `steamIdOfSubject` refuses `Steam:…`, `steam:` alone, `steam:<16 digits>`,
  `dev:<uuid>`, `steam:<17 digits>` followed by anything.
- **acs-8.4.** On each of the three profiles, a denied id is `{ entitled: false, reason: 'denied' }`
  when the flag says entitled and Steam (a fake `checkAppOwnership`) says owned, and when Steam
  fails; neither `devFlag` nor `checkAppOwnership` is called for a denied id.
- **acs-8.6.** Dev profiles (both): the flag alone decides, in both directions, and the
  `checkAppOwnership` fake is never called, including when it would have said "owns". Production:
  Steam's answer under the rule decides (owner entitled; each single-member defect not entitled,
  `not-owned`), and the `devFlag` fake is never called, including when it would have said
  entitled. An unknown profile (`undefined`, `'production '`, `'staging'`, cast) throws
  `TypeError` at construction.
- **acs-8.2.** Production: a `failed` answer gives `{ entitled: false, reason: 'unavailable' }`
  carrying the very same error object; a rejection of `denied`, of `devFlag` (dev) and of
  `checkAppOwnership` (production) rejects the decision (it does not resolve entitled).

### `src/steam/webApi.test.ts`

The real client over real HTTP against the stub: `createSteamWebApi({ config, env, log, baseUrl:
stub.url, timeoutMs })`, with `config` from `loadConfig` (dev: a dev profile with
`MR_STEAM_APP_ID=480`; production: a production env with `MR_STEAM_APP_ID` set to another id and
a stub started with that id) or the equivalent `{ profile, steam }`, `env` holding the key under
the profile's setting name (the stub's key, from a variable), and `log` pushing into an array.

Cover, each as its own test (group with `describe`; `test.each` for the tables):

- **What is sent** (no gate id unless noted). For each call: exactly one request; method `GET`;
  the exact path; the query has exactly the contract's parameters, each once, with the app id of
  the config; the key equals `x-webapi-key` and appears nowhere in `target`; the ticket is sent
  as given (both letter cases). `identity` values using every allowed punctuation mark arrive as
  one parameter with the same value. A production client asks the partner-shaped paths with the
  publisher key and never sends a `MR_STEAM_WEB_API_KEY` that is also in `env`; a dev client never
  sends a `MR_STEAM_PUBLISHER_KEY` that is also in `env`.
- **Results.** Every row of both case tables in the plan, each alone, asserting the result, the
  number of requests the stub received and the number of lines logged. For `authenticateTicket`:
  success (the SteamID returned is the one the ticket was issued for); each Steam refusal
  (another identity, another app id, an unknown ticket) is `rejected`; a `200` whose `response`
  holds both `params` and `error` is `rejected`; local refusals (empty, odd length, non-hex, one
  byte over `MAX_TICKET_BYTES`) are `rejected` with no request, and a ticket of exactly
  `MAX_TICKET_BYTES` bytes is sent; each bad `identity` rejects with `TypeError` and sends
  nothing. For `checkAppOwnership`: an owner's answer comes back with exactly the four members;
  a non-owner's answer (the stub's default, and hand-made bodies with `ownsapp: false` and the
  other members missing or of other types) is `answered` with the fixed not-owned value; `result`
  present and not `OK` is `malformed` even with `ownsapp: false`; an owner's answer with one member
  missing, of another type, or `ownersteamid` as a JSON number is `malformed`; a `steamId` cast
  from a non-17-digit string rejects with `TypeError` and sends nothing.
- **acs-8.2.** Each failure against the stub, for both calls: statuses 400, 401, 403, 404, 429,
  500, 503 (`reason: 'status'` and the number); a redirect (302 to a second listener you start:
  that listener receives nothing, and the result is `status` 302); no answer (`timeout`); `200`
  headers then a body that never ends (`timeout`); the connection closed with no answer and
  closed part-way through a body (`unreachable`); bodies that do not parse (empty, HTML, `null`,
  an array, truncated JSON, a JSON string, an object without the envelope) and a body one byte
  over `MAX_STEAM_ANSWER_BYTES` (`malformed`). For each: the result is `failed` with a
  `SteamApiError` (`toBeInstanceOf`), never a rejection, and exactly one request was made (no
  retry). Put a long distinctive marker (an `INTERNAL_SECRET_…` string) in the fault's body, its
  status text and a response header, and assert it is absent from `error.message`,
  `String(error)`, `error.stack`, `JSON.stringify(error)`,
  `util.inspect(error, { depth: null, showHidden: true })`, that `error.cause` is `undefined`,
  and that two errors of one reason have equal messages. A `rejected` ticket result holds nothing
  but its `kind` (Steam's `errordesc` is not carried). Then the same failures through the
  decision on `production` (`steamEntitlementSource` over this client): not entitled,
  `unavailable`.
- **acs-8.3.** One test that runs a full exchange against the stub and captures every line: a
  success, each kind of Steam refusal, and every failure above, for both calls, with a long
  random ticket (the stub's, and its upper-case form) and the stub's key, and with the stub
  echoing the key and the ticket back in the body, status text and a header of its fault answers.
  Assert: no captured line contains the key, the ticket in either letter case or percent-encoded,
  or the request target; every `failed` exchange with reason `timeout`, `unreachable`, `status`
  or `malformed` logged exactly one line (so the test cannot pass by logging nothing), and that
  line contains the call's name token (`AuthenticateUserTicket` or `CheckAppOwnership`) and, for
  a status failure, the status number; successes, refusals and `unconfigured` logged none. For
  the whole test, spy on `console.log`, `console.error`, `console.warn`, `console.info`,
  `console.debug`, `process.stdout.write` and `process.stderr.write`: the module calls none of
  them. A second test: a `log` that throws changes no result. A third: the client object shows no
  key through `JSON.stringify` or `util.inspect(api, { depth: null, showHidden: true })`.
- **Construction** (no gate id): each `ConfigError` row with its `setting`, and the key's value
  (an `INTERNAL_SECRET_…` marker with a space or a line break in it, for the malformed-key row)
  absent from the message, `String(error)` and stack; a key that is only on the env object's
  prototype is not read (production then refuses for the missing key; restore the prototype in
  `finally`); each bad `baseUrl` (a path, a trailing slash, userinfo, a query, `http:` on a host
  that is not loopback, not a URL) and each bad `timeoutMs` (0, -1, 1.5, `NaN`, `Infinity`,
  2147483648) throws `TypeError`.
- **acs-8.6.** A dev client's `checkAppOwnership` is `failed` with `reason: 'unconfigured'`, the
  stub receives no request and nothing is logged, with and without a key in `env`; a dev client
  with no key answers `authenticateTicket` the same way. Then the decision end to end, with the
  real store (`openAccountStore(':memory:')`), `denyList`, `steamAccounts`, this client and the
  stub: on a dev profile a flagged id is entitled and an id with no flag is not, with the stub set
  to "owns" for the unflagged one and to "does not own" for the flagged one, and the stub's
  request list holds no `CheckAppOwnership` request afterwards; on `production` an owner with no
  flag is entitled and a non-owner whose flag is set entitled is not (`not-owned`), each decision
  made exactly one `CheckAppOwnership` request, and no record of the flag's model was read
  (wrap the store's `adapter` function so you can see which model names had `find` called).

### `src/denyList.test.ts`

A real store (`openAccountStore(':memory:')`, and a file-backed one in a temp directory for the
reopen cases; see `src/store/sqliteAdapter.test.ts` for the store's API and its injected clock).

- **acs-8.4.** `has` is false before `add`, true after, false after `remove`; `add` twice then one
  `remove` leaves it absent; `remove` of an absent id resolves; ids are matched exactly (an id
  differing in one digit, and a SQL-pattern-looking neighbour, are untouched); an entry survives
  close and reopen, and `purgeExpired()` with the clock far in the future. Then the decision with
  the real list: a denied id is not entitled on a dev profile (its flag set entitled) and on
  `production` (a fake `checkAppOwnership` saying it owns), and is entitled again after `remove`.
- **acs-8.6.** `steamAccounts`: an id with no flag is not entitled; set true then entitled; set
  false then not; ids independent; survives reopen and purge; a stored record whose flag is not
  the boolean `true` (write one through `store.adapter('SteamAccount')` only if the contract names
  that model: it does, in the plan's Design item 5; otherwise skip this case) reads false. The
  two stores are separate: flagging does not deny, and `add`/`remove` leave the flag as it was.

### `src/config.test.ts` (append, plus two edits)

- **Edit 1.** The test `production does not read Steam settings in this slice` states something
  that stops being true (production reads `MR_STEAM_APP_ID`). Replace it with the production rows
  of the contract table (e, f, i, j).
- **Edit 2.** None of the other existing tests should need a change: the row `MR_STEAM_WEB_API_KEY`
  of "%s refuses a Steam key setting %s, named as written" still holds (it sets the key alone:
  row d). If you find another existing test that the contract table contradicts, change only that
  test, from the contract, and tell me which.
- **acs-8.5.** Append a `describe` for the Steam settings covering every row a to j of the table
  on both dev profiles and on `production` as the row says: the refusals with `setting` and the
  name in the message (reuse `expectRefused`); the value never in the refusal for an app id (use a
  distinctive number such as `1234567`), a publisher key and a web key (`expectNoLeak`, values from
  variables); the accepted rows with `toEqual` on the whole config (today's config plus `steam`),
  and `'steam' in config === false` for rows h and j; the order rules the contract pins (a
  publisher key beside a valid `480` and web key is refused for the publisher key; an unknown
  `MR_STEAM_` name is refused before a missing profile); `STEAM_DEV_APP_ID` is `480`; empty and
  `undefined` Steam settings are unset; a polluted `Object.prototype` supplies no Steam setting
  (follow the existing pollution tests, and restore in `finally`).
- **acs-8.5, the start.** One `test.each` over "with a web key" and "without": `startServer` (from
  `./server.ts`) on `local-dev` with a temp `MR_ACCOUNT_DATA_DIR`, `MR_ACCOUNT_PORT: '0'` and
  `MR_STEAM_APP_ID: '480'` resolves; `server.config.steam` equals `{ appId: 480 }` and
  `server.config.signIn` is `'dev-password'`; discovery answers `200` (request it over
  `node:http` at the bound port with the header `Host: localhost:4455`, as `src/server.test.ts`
  does); close it in `afterEach`. And one test that `startServer` rejects with a `ConfigError`
  naming `MR_STEAM_APP_ID` for `481`, leaving the data directory absent.

### `src/admin/cli.test.ts` (append)

Use the file's `admin()` helper and temp directories.

- **acs-8.6.** `set-entitlement steam:<id> entitled` exits 0 and prints exactly the two lines of
  the contract (no `email=` line); afterwards `steamAccounts` over the same database says
  entitled, and the decision on that profile (real store, a `checkAppOwnership` fake that throws
  if called) says entitled; `not-entitled` turns it off; an id never flagged is not entitled; it
  works on `hosted-dev` too (see how the file builds a hosted env, or build one with a temp data
  directory) and with `MR_STEAM_APP_ID=480` set; with `MR_STEAM_APP_ID=481` it exits 1 naming the
  setting. Each malformed Steam target of the contract exits 1 with one line on stderr, nothing on
  stdout, and `existsSync(dataDir)` false. `production` still refuses it naming
  `MR_ACCOUNT_PROFILE`. An email target still behaves as before (one control).
- **acs-8.4.** `deny steam:<id>` exits 0 with its two lines and `denyList` over the same database
  has the id; a second `deny` is the same; the decision then says `denied` even with the flag set
  entitled by the command; `allow` exits 0 with its two lines and the id is entitled again; `allow`
  of an id never denied exits 0. Each malformed target (and a bare 17-digit id without the
  prefix) exits 1, one line, nothing written. Usage errors (no argument, two arguments, a flag)
  exit 2 with nothing on stdout and nothing created. `production` refuses both.

## What to hand back

1. The files, written into `WT`.
2. A list of every test title carrying each gate id, per file (so I can check the ledger counts).
3. For each file, the mutations you expect each key test to catch (the "cheapest wrong
   implementation" list), so I can run them.
4. **Findings, apart from the tests**, in two lists:
   - **Defects**: a place where the contract is wrong, self-contradictory or cannot be met as
     written (say which row, and what you tested instead, if anything).
   - **Questions**: a place where the contract is silent and you did not invent a requirement.
5. Any existing test you changed, with the reason.
6. As your very last action, create the empty file `/tmp/acs-8-tester.done`.
