# lpw-34 tester brief, increment 2 (gates lpw-34.1, .4, .7)

Worktree (write ONLY here): `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/lpw-34`.
Spec: `/home/mdrewt/projects/ai-apps/claude-harness/specs/monster-realm-v2/M-local-play.spec.md`, section `### lpw-34`.
You have no shell; the orchestrator runs every test and proves each red. Do not edit any file but the two below.

## State you are testing against

- The hops are built: CLI/host, crate, vendor copies, CI pin and bindings are at 2.16.1; the npm SDK is 2.16.1.
- NOT yet done (your tests must fail on these today): the workspace's `spacetimedb` dependency does not
  enable the crate's `unstable` feature; the documents below still name 2.12.0 as the version in use.
- The orchestrator also proves the lockstep test red against commit `2ca7d0a1`, where the crate, CLI and
  vendor copies were 2.12.0 while the npm SDK was already 2.16.1.

## EARS criteria

- lpw-34.1: WHEN the workspace is built and tested after the upgrade, THE SYSTEM SHALL use 2.16.1 for the CLI,
  the host, the crate and the SDK (with `just ci`, the e2e suite and the nightly jobs green and `bindings-drift` clean).
- lpw-34.4: WHEN the upgrade is recorded, THE SYSTEM SHALL hold no statement in the game's documents, skills or
  `AGENTS.md` that names 2.11.0 as the version in use, and each re-measured fact SHALL state the version it was measured on.
- lpw-34.7: WHEN the module is built with `unstable` on, THE SYSTEM SHALL build for the module target, link its
  native tests, publish and run on the 2.16.1 host, and the record SHALL list what the feature added to the artefact.

Your tests encode: the pins agree (any version, so the next hop reuses them); `unstable` is on; the version-in-use
statements name the pin. They do NOT hard-code 2.16.1: the gate's CHECK adds that.

## Contracts

### File 1 (new): `scripts/ci-tools.test.mjs`

`node:test` + `node:assert/strict`, ESM, in the style of `scripts/verify-release-reducers.test.mjs`. The repo root is
`new URL('..', import.meta.url)`. It runs in `just test`'s "scripts node suites" door (`node --test scripts/*.test.mjs`).
Put every parser INSIDE this file (no new non-test module). Every parser THROWS, naming the file and the
expectation, when its anchor matches zero times or more than once where the contract says "exactly one" — never
returns an empty or default value. Use exact equality, never `includes`, for every version comparison.

Test titles are exact (the gate's CHECK matches them as `ok N - <title>` in TAP output); each must appear once:

1. `SpacetimeDB pins agree: CLI, crate, vendor copies, lockfile, npm SDK and bindings (lpw-34.1)`
   The pin `V` is the one `^SPACETIME_VERSION=(\d+\.\d+\.\d+)$` line of `scripts/ci-tools.sh` (exactly one such line,
   and exactly one `^SPACETIME_SHA256=[0-9a-f]{64}$` line). Each of these must equal `V`:
   - root `Cargo.toml`, inside the `[workspace.dependencies]` table (from that header to the next `[` header): exactly
     one `spacetimedb` entry, in either form `spacetimedb = "=V"` or `spacetimedb = { version = "=V", ... }` (the
     leading `=` is required: cargo uses a `[patch]` entry only when the exact version matches);
   - `Cargo.lock`: every `[[package]]` whose `name` is `spacetimedb` or starts with `spacetimedb-` has `version = "V"`;
     the set of such names includes at least `spacetimedb`, `spacetimedb-bindings-sys`, `spacetimedb-bindings-macro`,
     `spacetimedb-lib`, `spacetimedb-sats`, `spacetimedb-primitives`; `spacetimedb` and `spacetimedb-bindings-sys`
     carry no `source` line (they are the path packages under `vendor/`), every other one carries
     `source = "registry+https://github.com/rust-lang/crates.io-index"`;
   - `vendor/PRISTINE.sha256`: exactly one `crate spacetimedb V <64 hex>` line and exactly one
     `crate spacetimedb-bindings-sys V <64 hex>` line (no other `crate ` line);
   - `vendor/spacetimedb/Cargo.toml` and `vendor/spacetimedb-bindings-sys/Cargo.toml`: the `[package]` table's
     `version = "V"` (exactly one in that table);
   - `client/package.json`: `dependencies.spacetimedb === '^V'`;
   - `client/package-lock.json`: `packages['node_modules/spacetimedb'].version === V` and
     `packages[''].dependencies.spacetimedb === '^V'`;
   - `client/src/module_bindings/index.ts`: exactly one line
     `// This was generated using spacetimedb cli version V (commit <40 hex>).` and exactly one `cliVersion: "V" as const`.
   The failure message names each disagreeing source and its version.

2. `the pin readers refuse a missing, a repeated or a malformed pin (lpw-34.1)`
   Unit tests of the parsers above on inline fixture strings: zero matches throws, two matches throws, a
   `spacetimedb = "2.16.1"` (no `=`) or `"^2.16.1"` Cargo entry throws, a `spacetimedb` entry outside
   `[workspace.dependencies]` is not read, and a well-formed fixture of each source yields its version. Include at
   least one fixture per source family (shell, Cargo.toml, Cargo.lock, PRISTINE, package.json/lock, bindings header).

3. `the workspace's spacetimedb dependency enables the crate's unstable feature (lpw-34.7)`
   The `[workspace.dependencies]` `spacetimedb` entry is the table form and its `features` array holds the string
   `"unstable"` (exact element equality). Fails today (the entry is the plain string form).

4. `each document that names the SpacetimeDB version in use names the pin (lpw-34.4)`
   Read each file, collapse every run of whitespace (newlines included) to one space, then each anchor below must
   match EXACTLY ONCE in its home file and capture `V`. `<V>` is `(\d+\.\d+\.\d+)`; markdown backticks are literal.
   - `README.md`: the table row `| SpacetimeDB CLI | <V> |`, and in that same row both `` `spacetimedb = "=<V>"` ``
     and `` `^<V>` ``;
   - `AGENTS.md`: `| spacetime CLI / host + \`spacetimedb\` crate + npm SDK | <V>, always equal`;
   - `docs/PLAYTEST.md`: `the \`spacetime\` CLI <V>`;
   - `docs/runbooks/playtest-ops.md`: `The \`spacetime\` CLI <V> on PATH`;
   - `docs/runbooks/spacetimedb-upgrade.md`: `The current pin is <V>.`;
   - `.claude/skills/spacetimedb-reducer/SKILL.md`: `\`spacetime\` CLI/host <V>`, `Rust \`spacetimedb\` crate <V>`,
     `npm \`spacetimedb\` <V>`, `https://docs.rs/spacetimedb/<V>`;
   - `.claude/skills/spacetimedb-client/SKILL.md`: `npm \`spacetimedb\` all <V> (\`^<V>\``,
     `The committed bindings are <V>-generated`;
   - `docs/DECISIONS.md`: `pinned to the same version (<V>: root \`Cargo.toml\``.
   Each captured version must equal the `SPACETIME_VERSION` pin. The failure lists every (file, anchor, version)
   that disagrees, and separately every anchor with zero or several matches.

5. `no game document, skill or AGENTS.md uses a version-in-use phrase for another SpacetimeDB version (lpw-34.4)`
   Scope: `AGENTS.md`, `README.md`, `ARCHITECTURE.md`, every `*.md` under `docs/` (recursive), every `SKILL.md` under
   `.claude/skills/` (recursive), `vendor/README.md`. Whitespace collapsed as in 4. Over the WHOLE text of every
   file in scope, each of these phrase shapes, wherever it occurs, must capture the pin:
   `the \`spacetime\` CLI <V>`, `\`spacetime\` CLI/host <V>`, `npm \`spacetimedb\` <V>`, `npm \`spacetimedb\` all <V>`,
   `spacetimedb = "=<V>"`, `The current pin is <V>`, `docs.rs/spacetimedb/<V>`, `bindings are <V>-generated`,
   `\`SPACETIME_VERSION\` <V>` and `SPACETIME_VERSION=<V>`. The failure lists file, shape and version of each
   offender. A file in scope that cannot be read fails the test (no silent skip); the file list is built by walking
   the directories, and the test fails if it finds fewer than 40 markdown files (the tree holds far more today), so
   a broken walk cannot pass vacuously.

6. `the document scan sees a version-in-use phrase in prose, in a table and across a line break (lpw-34.4)`
   Unit tests of 4 and 5's matcher on inline fixtures: a phrase split across a newline is found; a phrase inside a
   markdown table cell is found; a phrase inside a fenced code block is found (fences are NOT stripped); a wrong
   version is reported with its file and shape; a correct one is not.

### File 2 (existing): `server-module/src/privacy_enforcement_tests.rs`

Add ONE test, in its own `mod lpw34_7_unstable` at the end of the file (read the file's head for its `#[cfg(test)]`
arrangement and follow it):

- `fn the_crates_unstable_api_is_compiled_into_the_native_test_build()` — names two items the crate defines only
  under its `unstable` feature, in type position, e.g. `std::any::type_name::<spacetimedb::http::HandlerContext>()`
  and `std::any::type_name::<spacetimedb::Filter>()`, and asserts each returned name ends with its item's name.
  Verify both items exist only under `#[cfg(feature = "unstable")]` in `vendor/spacetimedb/src/lib.rs` and
  `vendor/spacetimedb/src/http.rs` (2.16.1 sources) before you name them. It does not compile today; that is its red.
  It is the proof that the native test binary links with the feature on. The module itself still uses nothing the
  feature gates; the doc comment says so.

## Repo rules that bite tests

- Comments state current behaviour, never history (no "was", "now", "used to", "previously", no dates of edits).
  `mr-comment-scan` runs over the diff.
- `scripts/check-secrets.mjs` flags `secret:`/`token:`-style keys with 8+ character literal values in any file.
- Biome formats `.mjs` (2-space indent, single quotes, trailing commas, 100-column lines): match the neighbours.
- No `describe.sequential`, no `.only`, no `.skip`, no `todo`.

## Report back

The two files and test names; anything in the contract you could not honour and why (a **defect** you found in
the repo, or a **question**); for each test, what it fails on today.
