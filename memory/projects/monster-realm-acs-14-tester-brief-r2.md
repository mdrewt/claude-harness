# acs-14 — tester brief, round 2

A red-team pass over the built slice applied wrong implementations and found some that no test
fails on, and three start-up corners the code gets wrong. You add the missing tests. You do not
implement anything and you touch no non-test file. The first brief still binds in full (doctrine,
the two scanner rules, title conventions, formatting): read it first,
`/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-acs-14-tester-brief.md`.

Worktree `WT`: `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/acs-14`
(paths below are under `WT/account-service/`). The feature is implemented now; read the sources if
a contract detail is unclear (`src/worldTicket.ts`, `src/worldHandle.ts`, `src/keys.ts`,
`src/config.ts`, `src/rateLimit.ts`, `src/server.ts`), but test the contract, not the code's
accidents. Append to the existing test files, reusing their harnesses and helpers; change no
existing test.

## Part 1 — behaviour that exists and no test protects

Each of these passes against the current code. I prove each bites by applying the wrong
implementation named beside it to a scratch copy and watching your test fail, so write each
assertion so that exactly that wrong implementation fails it.

In `src/worldTicket.test.ts`:

1. **A ticket lives 60 seconds, as a number.** The existing boundary tests use
   `TICKET_TTL_SECONDS`, so a build that keeps tickets ten minutes passes them. Add a test that
   writes the number: a ticket presented 59 seconds after it was issued is redeemed, and one
   presented 60 seconds after is refused. (Wrong implementation: `TICKET_TTL_SECONDS = 600`.)
   Gate id: ` acs-14.3`.
2. **The documented numbers.** `docs/account-service.md` states the limits and bounds a world's
   server sizes itself against; a silent change to one makes a deployed world misbehave. One
   test, no gate id, asserts each exported constant against its number: `TICKET_TTL_SECONDS` 60;
   `TICKET_LIMIT` 10 per `TICKET_WINDOW_SECONDS` 60; `WORLD_CHECK_ADDRESS_LIMIT` 120 per
   `WORLD_CHECK_ADDRESS_WINDOW_SECONDS` 60; `WORLD_CHECK_HANDLE_LIMIT` 12 per
   `WORLD_CHECK_HANDLE_WINDOW_SECONDS` 3600; `MAX_WORLD_NAME_LENGTH` 512; `MAX_WORLD_NAMES` 16;
   `MAX_TICKET_BODY_BYTES` 1024; `MAX_WORLD_CHECK_BODY_BYTES` 16384. (Wrong implementations:
   `TICKET_LIMIT = 11`; `WORLD_CHECK_HANDLE_WINDOW_SECONDS = 36`;
   `WORLD_CHECK_ADDRESS_LIMIT = 12000`; `MAX_WORLD_CHECK_BODY_BYTES = 1638400`.)
3. **A body with no `Content-Length` is still bounded.** Send each route a chunked body
   (`transfer-encoding: chunked`, no `content-length`; the file's `send` helper sets
   `content-length` unless the caller's headers already hold one, so you need a small variant
   that writes chunks) that is one byte over the route's cap: `413`. And one of exactly the cap,
   well-formed JSON padded with spaces: not `413` (it is answered as the request it is). For
   `/world/check` the over-cap body must hold a valid ticket form in its first bytes, and the
   ticket must still be live afterwards. (Wrong implementation: `readBody` checks only the
   `Content-Length` header and never counts the bytes that arrive.) No gate id.
4. **A failed handle check keeps its place in the pair's count.** With the account read failing,
   present one handle `WORLD_CHECK_HANDLE_LIMIT` times (each `500`); the next presentation is
   `429`, and it is still `429` after the account read recovers, until the window passes. (Wrong
   implementation: the route gives the pair's hit back when the account read fails.) Gate id:
   ` acs-14.7`.
5. **A body with a member more than its form is refused.** `{ ticket, names, world, extra }`,
   `{ handle, world, extra }`, `{ ticket, names, handle, world }` (both forms at once) and, on
   `/ticket`, `{ world, extra }`: each `400`; the ticket in the first and third is not spent
   (present it properly afterwards: `200`). Check the existing malformed-body tables first and add
   only the rows they lack. (Wrong implementation: the form is recognised by
   `members.startsWith('names,ticket')`.) Gate id for the `/world/check` rows: ` acs-14.3`.

## Part 2 — three start-up corners (these tests fail until the implementer fixes the code)

New contract, in addition to the first brief's:

- **`loadConfig`**: `MR_ACCOUNT_HANDLE_KEY_FILE` that names the login key file (the value of
  `MR_ACCOUNT_KEY_FILE`, or its default `keys.json` in the data directory) or the database file
  (`account.sqlite` in the data directory) is refused with a `ConfigError` whose `setting` is
  `'MR_ACCOUNT_HANDLE_KEY_FILE'`, on every profile that has that other file (`production` has no
  key file; its database file still counts). The value is not repeated.
- **`loadConfig`**: an entry of `MR_ACCOUNT_TRUSTED_PROXY` that is an IPv4-mapped IPv6 address or
  block (`::ffff:192.0.2.7`, `::ffff:10.0.0.0/104`, `::FFFF:a00:1`) is refused, naming
  `'MR_ACCOUNT_TRUSTED_PROXY'`: a proxy at an IPv4 address is written as IPv4. (The first brief
  said not to test such entries; this replaces that sentence.)
- **`readHandleKeys`**: a symbolic link at the handle key path that points at nothing is refused
  with a `ConfigError` naming `'MR_ACCOUNT_HANDLE_KEY_FILE'`, on every profile, and nothing is
  written through it or beside it. (A link to a valid handle key file loads as that file does.)
- **`startServer`**, `local-dev`: with such a dangling link at the handle key path, or with
  `MR_ACCOUNT_HANDLE_KEY_FILE` set to the path of the login key file, the start is refused naming
  `'MR_ACCOUNT_HANDLE_KEY_FILE'`, nothing listens, and nothing is written: the directory holds
  exactly what it held before (the link alone, or nothing; in particular no `keys.json` and no
  `account.sqlite`).

Tests: `src/config.test.ts` (the two `loadConfig` rules, each profile; gate id ` acs-14.9` only
on rows about `production`'s handle key file), `src/keys.test.ts` (the dangling link, each
profile; no gate id), `src/server.test.ts` (the two `startServer` cases; no gate id). Skip the
symbolic-link tests on Windows as the file's other POSIX-only tests do (an early `return`, never
`test.skip`).

## Hand back

The files, and a short report: per file the tests added and their gate ids; for Part 1, which
wrong implementation each test is aimed at; any existing row you found already covered (and did
not duplicate); findings or questions, apart from the tests.
