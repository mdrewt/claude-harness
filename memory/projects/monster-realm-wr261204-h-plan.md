# wr261204-h — plan (the client checks the server's content version)

Base: `origin/master` @ 5d4a109c. Worktree `.claude/worktrees/wr261204-h`, branch `slice/wr261204-h`.
Spec: `M-weekly-review-2026-12-04.spec.md` §wr261204-h (design §7, ruling R13). `type: feature · tier: hard`.
Declared touches: `game-core/src/lib.rs`, `server-module/src/lib.rs`, `client-wasm/src/lib.rs`,
`client/src/net/protocolCheck.ts`, `client/src/net/protocolCheck.test.ts`, `client/src/net/connection.ts`,
`evals/content-version.eval.mjs`, `scripts/smoke-republish.sh`.

## Measured at the base

- `CONTENT_VERSION` is `pub(crate) const … = 29` at `server-module/src/lib.rs:78`; 15 other
  server files read it as `crate::CONTENT_VERSION`. Only `evals/content-version.eval.mjs` and
  `scripts/smoke-republish.sh` read the number out of the source file.
- `config` is a PUBLIC table (`schema.rs:125`, columns `id`, `content_version`, `owner_identity`),
  already in the generated bindings (`conn.db.config`, row `{ id, contentVersion, ownerIdentity }`)
  and in `evals/baselines/client-visible-tables.json`; the client subscribes it nowhere today. Its
  shape is held by the wire contract, so it is decodable exactly when the protocol check admits.
- The protocol gate lives in `connection.ts` `onConnect` (`:1345-1383`): `module_info` alone,
  `judge` → `refuse(c, side)` or `openBaseSet()`, re-judged from the cache on row insert/update/delete,
  only toward refusal. `refuse` ends the page's last connection and calls `opts.onProtocolMismatch(side)`;
  `main.ts:990` shows `chrome.status.serverNewer` ("This server runs a newer Monster Realm. Update the
  game to join.") or `chrome.status.serverOlder` ("…older… Its host must update it."), until reload.
  Both lines say exactly what h.1 asks for a content mismatch, so they are reused unchanged.
- The client's protocol number reaches `connect()` as an injected option:
  `shell/config.ts` `PROTOCOL_VERSION = protocol_version()` → `main.ts:844` `clientProtocol`.
- `evals/content-version.eval.mjs` has no self-test today (three sibling evals have a `selfTeeth()`).
- `just ci` runs `eval` before `wasm`, so the eval cannot read the number through the built wasm pkg.

## Design

### One definition (Rust)

- `game-core/src/lib.rs`: `pub const CONTENT_VERSION: u32 = 29;` beside `PROTOCOL_VERSION`, with the
  doc comment saying what bumps it, who stamps it and who compares it.
- `server-module/src/lib.rs`: the const becomes `pub(crate) use game_core::CONTENT_VERSION;` so every
  `crate::CONTENT_VERSION` reader compiles unchanged and there is one definition.
- `client-wasm/src/lib.rs`: `#[wasm_bindgen] #[must_use] pub fn content_version() -> u32` beside
  `protocol_version()`.

### The verdict (pure, `client/src/net/protocolCheck.ts`)

```ts
/** What the `config` subscription gave: row 0's content version, no row, or a refused query. */
export type ServerContent = number | 'missing' | 'refused';
export function checkContent(server: ServerContent, client: number): ProtocolVerdict;
export function serverContentFrom(
  rows: Iterable<{ readonly id: number; readonly contentVersion: number }>,
): Exclude<ServerContent, 'refused'>;
```

- `'missing'` / `'refused'` → `'update-server'` (a database with no `config` row 0, or one that
  refuses the query, is its host's to repair — as the protocol check rules).
- server `<` client → `'update-server'`; server `>` client → `'update-game'`; equal → `'ok'`.
- Written as two admissions (`!(server >= client)` then `!(server <= client)`), so a `NaN` on either
  side never admits (`'update-server'`), as `checkProtocol` does.
- `serverContentFrom`: the `contentVersion` of the row whose `id` is 0, wherever it sits; else `'missing'`.

### The wiring (`client/src/net/connection.ts`)

- New required option `clientContentVersion: number` (client-wasm's `content_version()`), injected
  as `clientProtocol` is. `onProtocolMismatch(side)` is reused for a content refusal (same two lines).
- Staged gate per connection: `module_info` alone → protocol verdict → `SELECT * FROM config` alone
  → content verdict → the base set. Until the content verdict nothing else is subscribed and no
  reducer is called. A content refusal goes through the same `refuse(c, side)`: terminal until reload.
- h.2: once admitted, `config` row insert/update/delete re-judges from the cache, only toward refusal
  (a refused page is never admitted; an admitted build is not admitted twice).
- A cache read that throws, or a refused `config` query before the verdict, is `'refused'`
  (`'update-server'`); an error of the set after admission decides nothing — the protocol gate's rules.
- Both stages run through one local helper inside `onConnect` (subscribe one table alone, judge on
  applied, re-judge on row change, refuse or continue), so "the protocol check's semantics" is the
  same code, not a second copy. The existing lpw-4 tests hold the protocol stage's behaviour.

### The number's route to `connect()` (outside declared touches — widen by measurement)

`shell/config.ts`: `export const CONTENT_VERSION = content_version();` → `main.ts`
`clientContentVersion: CONTENT_VERSION`. Proofs to measure before `mr-touches widen`:
`tsc` TS2741 at `main.ts` `connect({...})` once the option is required; then every `vi.mock` of the
wasm pkg that lacks `content_version` reds its file at `shell/config.ts` module scope.
Expected set (re-measured at the step): `client/src/main.ts`, `client/src/shell/config.ts`,
`client/test-util/mainBootHarness.ts`, the four `client/src/ui/screens/*Screen.boot.test.ts` with an
inline pkg mock; siblings by rule: `main.protocolCheck.test.ts`, `main.frameErrorWiring.test.ts`,
`main.input.test.ts`, `shell/config.test.ts`, `net/connection*.test.ts`.
Rejected: `connection.ts` importing the wasm pkg itself (no widening of `main.ts`, but an ambient
dependency in a shell whose every other input is injected, and tests could not choose the client's number).

### The eval and the script

- `evals/content-version.eval.mjs`: reads `game-core/src/lib.rs`, declaration
  `^pub const CONTENT_VERSION: u32 = N;` (exactly one, else fail); the regen command and messages name
  the new path. The verdict moves into an exported pure `judgeContent(version, hash, base)` →
  `{ pass, detail }` that the default export calls; a `selfTeeth()` (house shape) builds a scratch
  tree under `os.tmpdir()` and proves, through `readContentVersion` + `hashContentDir` + `judgeContent`:
  clean control passes; a changed byte, an added file and a renamed file each fail as "changed without
  a CONTENT_VERSION bump"; a bump with a stale baseline fails; a bump with a re-recorded baseline
  passes; zero or two declarations (and the old `pub(crate)` spelling) fail. PASS detail ends
  "(teeth verified)".
- `scripts/smoke-republish.sh`: the sed read/patch, the `grep` and the EXIT-trap restore point at
  `game-core/src/lib.rs` and the `pub const` spelling; comments follow.

### Docs (same PR)

- `docs/DECISIONS.md`: amend "Content is data compiled into game-core" (the number lives in game-core,
  the server module and the client's wasm read it, the client checks it; rules out a second
  definition and a hand-kept "rules content" subset counter) and "A client checks the server's
  protocol numbers before anything else…" (the content verdict follows on `config` alone; same
  refusal; still nothing else before both verdicts).
- `ARCHITECTURE.md`: content pipeline steps 3–4 (where the constant lives), the wasm accessor list,
  Lifecycle (constants), "Connection and store" (the second stage).
- Lines the move makes false elsewhere: `CONTRIBUTING.md:28`, `docs/economy-tuning.md:144` (widen,
  prose). `AGENTS.md:38` and `.claude/skills/spacetimedb-reducer/SKILL.md:88` are not grantable:
  filed as a follow-up note now.

## Tests (tester-authored, red first; the orchestrator runs them)

1. `client/src/net/protocolCheck.test.ts` — `checkContent` (lower/higher/equal, boundaries ±1, u32
   edges, `'missing'`, `'refused'`, NaN, a fast-check property over u32 pairs, totality over doubles),
   `serverContentFrom` (no row, other ids only, id 0 first/middle/last, generator input), and the
   published number (`clientWasm.content_version()` admits itself, refuses ±1 with the right side).
2. `client/src/net/connection.runtime.test.ts` (+ the fakes of `connection.test.ts`) — the fake SDK
   gains a `config` cache and a content gate list; new describe: nothing but the two gate subscribes
   before the content verdict; lower → `update-server`, higher → `update-game`, no row / refused query
   / throwing read → `update-server`; refusal is the lpw-4 refusal (said once, socket closed, no
   reducer, no rebuild ever); admitted → the 30-query base set, join, onReady; h.2 insert/update/delete
   re-judge toward refusal only, and never re-admit; the protocol gate refusing first never opens `config`.
3. `client/src/main.protocolCheck.test.ts` (+ pkg mocks) — real `main.ts` + real `connect()`: a lower
   server content shows the "host must update" line, a higher one the "update the game" line, until
   the page is gone; an equal one boots as today.
4. Rust: `client-wasm` `content_version_matches_game_core_const`; `server-module/src/lib.rs` inline
   test that the module's `CONTENT_VERSION` is game-core's (one definition).
5. The eval's `selfTeeth()` above.

Red proofs: 1–3 fail on the missing exports / option / gate; 4 fails to compile until the constant
exists in game-core; 5 fails on the old `pub(crate)` reader.

## Gates

- h.1, h.2: vitest JSON report over `protocolCheck.test.ts` + `connection.runtime.test.ts`, tagged
  `[wr261204-h.1]` / `[wr261204-h.2]`, exact tagged counts, zero failed/pending/todo.
- h.3: `node evals/content-version.eval.mjs` → `eval PASS: content-version … (teeth verified)`.

## Expected not met / left for later (challenged in the plan review)

- `AGENTS.md:38` and the `spacetimedb-reducer` skill still name `server-module/src/lib.rs` as where
  to bump (ungrantable paths) → follow-up note filed in the plan phase.
- No Playwright spec drives a content mismatch against a live server: the refusal is the protocol
  refusal's flow (one e2e per flow), and the unit tier drives real `main.ts` + `connect()`. A scratch
  live probe (module published with the number bumped, real browser) is run once and reported; not committed.
- `scripts/smoke-republish.sh` is nightly-only: run once by hand against a scratch SpacetimeDB 2.16.1.
- The eval still parses hand-written source (`testing-tdd.md` asks for a generated-artifact
  replacement "when next touched"); the spec orders the in-place repoint, and `eval` runs before
  `wasm` in `just ci`. Recorded as a spec note; stated under PR `decisions:`.

## Risks

- One more subscribe round trip before the base set on every (re)connect.
- A stale `client-wasm/pkg`, or a publish not followed by the owner's `sync_content`, now refuses the
  page ("host must update") instead of mispredicting silently — intended; hosting docs already order
  publish → sync → serve the bundle.
- A content bump synced under connected players ends every open page with "Update the game to join"
  (h.2) — the ruling's accepted consequence (design §7).

## Plan review (reviewer + red-team, 2026-12-04) — what changed

- **No `selfTeeth()` and no `judgeContent` extraction** (reviewer blocker: a check whose subject is
  another check, and an imitation of the grandfathered evals). The eval change is the path, the
  declaration spelling and its messages. h.3 is shown by its CHECK: the real eval run over a scratch
  copy of the tree (passes), then over the same copy with one content byte appended (fails with
  "changed without a CONTENT_VERSION bump"). Red run: the eval after the constant moves and before
  the repoint. Spec note n2 records it.
- **No server-module inline test** (true by construction through the re-export).
- **Fakes first**: the tester's first step in each connection-driving test file is the `config`
  stage in the fake SDK (its own gate list apart from `gate`/`subs`, a `db.config` cache, auto-apply
  unless held), so `ts-4.4`'s "exactly one module_info gate" stays true and the 30/32 counts hold.
- **Smoke script**: the EXIT trap restores `game-core/src/lib.rs` from a backup copy, not
  `git checkout` (which would discard a developer's uncommitted game-core edits), and the patch is
  confirmed by an anchored whole-line match.
- **Risk reworded**: after a publish with a bump and before the owner's sync, a NEW bundle is refused
  ("host must update") and an OLD bundle is still admitted (stored number = its own) while the module
  already runs its compiled content — the same publish→sync window the protocol numbers have; the
  sync ends it (h.2 refuses the old bundle). Stated in the DECISIONS amendment and the PR risks.
- **Not taken**: a source scan in the eval for a second definition (forbidden shape; the re-export
  makes one a compile error or a visibly separate constant); length-framing the eval's hash (a file
  split whose first half ends with the second file's path line hashes the same — a property of the
  hash at the base, reachable only by constructing it; recorded as a note, not fixed here because it
  re-records the baseline `wr261204-i` also edits); comment-stripping in the eval's reader.
- The `'protocol-mismatch'` report label in `main.ts` carries a content refusal too (said in the
  DECISIONS amendment). The `wasm-boundary` skill's accessor list joins follow-up note n1.

## Widened (measured)

`client/src/main.ts`, `client/src/shell/config.ts` (tsc TS2741 at `main.ts:835`);
`client/test-util/mainBootHarness.ts` and the four `ui/screens/*Screen.boot.test.ts` (177/177 red in
three boot files once `config.ts` reads `content_version()` under a mocked pkg);
`CONTRIBUTING.md`, `docs/economy-tuning.md` (a line the move makes false).
