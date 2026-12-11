# Structure — open refactor slices

The standing backlog of structural work on the game repo: moves, extractions and interface
changes that leave behaviour unchanged, and the design slices that decide how. Every section is
a `type: refactor`, `type: design` or `type: docs` slice bound by `standards/spec-driven.md` §Refactor slices,
in build order. This file is standing: it is never
deleted and never counts toward a playtest gate, and an empty `## Slices` means nothing is open.

- **Scheduled by** the supervisor's structural share: the first unbuilt, non-`blocked:` section
  whose `after:` slices are built and whose quiet window is clear. When no earlier PLAN §9 item
  has a launchable slice, sections launch in file order.
- **Written by** a milestone spec author's structure pass (`milestone-loop-prompt.md`, at most
  three sections per spec PR), by the supervisor from a merged design slice (the next three
  extractions a plan file under the game's `docs/refactors/` lists, written per that structure
  pass as a doc-only PR), by the supervisor when a parked slice or a spec author names an
  internal-design choice nobody has recorded (one `type: design` section, doc-only PR; the
  parked slice gains it in `after:`), by the supervisor at a milestone's close, from the section
  `mr-prune close` wrote for it (the bundle's `prune_close`; one section per close, appended in
  the doc-only PR that deletes the milestone's spec), or by the operator. Never by a build run,
  and never invented to fill the share. Structural findings are not residuals.
- **Built** means the game repo's `origin/master` carries a subject naming `<slice id> —`,
  whatever its type, that no later revert undoes. A built section is deleted by the next
  doc-only PR that edits this file. Ids are never reused.
- **Section shape:** heading `### st-<n> — <title>`; then the lines
  `type: refactor · tier: routine` (a move), `type: refactor · tier: hard` (an interface or
  ownership change) `type: design · tier: hard` or `type: docs · tier: routine`, each ending
  `· size: S|M|L` (`standards/spec-driven.md`; a refactor always takes its spec'd tier), `touches:`, `after: [...]`, and `blocked: <reason>` while an operator
  decision is open; then what moves (exported symbols, never line numbers), each pin with its
  disposition, the tests that already cover the moved behaviour, and id-led `SHALL` criteria
  whose checks are test-runner invocations (a `type: docs` section moves no code: its criteria
  are checked by reading, per `standards/spec-driven.md`).
- **`touches:`** names the source and destination files literally and test families as globs
  with a literal directory prefix (`client/src/main.*.test.ts`), never a bare directory. An
  extraction sectioned from a plan file also lists that plan file and `ARCHITECTURE.md`, and its
  confirm-at-merge line includes "its plan line is gone". A new section takes the id one above
  the highest `st-<n>` in this file or in a game-repo subject.
- **Design before dependence.** A slice that depends on an internal-design choice nobody has
  recorded lists, in `after:`, the `type: design` slice that makes it. The loop builds that
  slice itself. `blocked:` is only for the operator decisions `standards/spec-driven.md`
  §Refactor slices names.
- The doc set (`ARCHITECTURE.md`, `docs/DECISIONS.md`) never counts toward a quiet window.

## Slices

### st-23 — decision log: the desktop-shell entry left by st-20

type: docs · tier: routine
touches: docs/DECISIONS.md, ARCHITECTURE.md
after: [st-20, lpw-10]
- Supervisor, 2026-11-28 (st-20's section: an entry another open slice rewrites is left for that slice, then sectioned here `after:` it). st-20 (#913) left "The desktop shell is Electron; a preload script hands the client its connection" byte-identical, because lpw-10's DoD amends it. Once lpw-10 has merged, that one entry is brought to `standards/decisions.md` on st-20's terms: the claim, the reason and what it rules out, in 10 to 25 lines with one pointer; mechanics move to `ARCHITECTURE.md` under the subsystem's heading; a measurement moves to its record (`docs/local-play.md` §2) when one exists. The entry is not merged with another or deleted, and its title stays unless lpw-10's amendment changed it.

- **st-23.1:** WHEN the slice merges, THE SYSTEM SHALL state each reason and each "rules out" clause the entry held after lpw-10's amendment, or name its removal in the PR with the reason.

- **st-23.2:** WHEN the slice merges, THE SYSTEM SHALL hold every passage it moved out of the entry in the document the PR's `moved:` row names, and every fact kept in the entry SHALL match the code at the merge base.
- DoD: st-23.1 and st-23.2 answered by the reviewer with citations; no file but the two in `touches:` changed.

### st-39 — client platform: the DOM parts

type: refactor · tier: routine
touches: client/src/ui/domParts.ts, client/src/ui/domParts.test.ts, client/src/ui/claimView.ts, client/src/ui/controlsView.ts, client/src/ui/privacyView.ts, client/src/ui/sessionView.ts, client/src/ui/claimView.test.ts, client/src/ui/controlsView.test.ts, client/src/ui/privacyView.test.ts, client/src/ui/sessionView.test.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 16 of `docs/refactors/client-platform.md` §4, a move. `client/src/ui/domParts.ts` is
created and takes `ensureElement` and `frameAnchor`, which `client/src/ui/claimView.ts`,
`client/src/ui/controlsView.ts`, `client/src/ui/privacyView.ts` and
`client/src/ui/sessionView.ts` each declare at the top level; the four views import them and
their own copies are deleted. Every element id, tag, parent, starting `display` and the anchor a
frame mounts under stay as they are. The `ensureElement` of `client/src/ui/evolutionNotice.ts` is
another function (a required parent, no hidden start) and stays. Measured at `304ef93e`: each of
the four views declares both names as unexported `function`s, and the four `ensureElement`
bodies are byte-identical, as are the four `frameAnchor` bodies; no `client/src/ui/domParts.ts`
exists. The run measures them again at its base.

Pins: `claimView.test.ts` reads `claimView.ts` for HTML sinks, which the move cannot add;
`i18n-no-html-sink.test.ts`, `i18n/hardcodedStrings.test.ts` and `i18n/catalogParity.test.ts`
scan `client/src/`, and `domParts.ts` must pass all three unedited (it resolves no catalog key,
so `catalogParity.test.ts`'s roster is unchanged). The many test hits on `ensureElement` are
comments about its hidden start, which stays. `client/vite.config.ts` names `claimView.ts` and
`sessionView.ts` in its coverage list and is not edited. Covering tests:
`client/src/ui/claimView.test.ts`, `client/src/ui/controlsView.test.ts`,
`client/src/ui/privacyView.test.ts`, `client/src/ui/sessionView.test.ts`; the run adds
`client/src/ui/domParts.test.ts` for the two exports.

- **ST39.1:** WHEN the client is type-checked and linted and the four views' test suites run
  THEY SHALL pass with every assertion unedited.
- **ST39.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/ui/domParts.test.ts` passing.

Confirmed in the diff at merge, not by a criterion: `ensureElement` and `frameAnchor` are
declared in `ui/domParts.ts` and in none of the four views; `evolutionNotice.ts` is unchanged;
`domParts.ts` registers nothing on `store`, `window` or `document`; its plan line is gone.

### st-40 — client platform: the SDK row types

type: refactor · tier: routine
touches: client/src/net/rowConvert.ts, client/src/net/connection.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 17 of `docs/refactors/client-platform.md` §4, a move of types only.
`client/src/net/rowConvert.ts` exports `SdkPlayerConversation`, `SdkHealLocationRow` and
`SdkNpcRow`, the input types of `playerConversationRowToStore`, `healLocationRowToStore` and
`npcRowToStore`; `client/src/net/connection.ts` imports them, and the three local types
`wireTables` declares with the same fields (`SdkConversationRow`, `SdkHealRow`, `SdkNpcRow`) are
deleted, their casts re-pointed at the imported names. Nothing changes at run time: the emitted
JavaScript of both files is the same before and after. Measured at `304ef93e`: the three
`interface`s are declared unexported in `rowConvert.ts`, and the three local `type`s inside
`wireTables` in `connection.ts`. If a local type's fields differ from its `rowConvert.ts` twin at
the run's base, the run stops and reports it rather than choosing one. The run measures them
again at its base.

Pins: none in a source scan (`connection.test.ts` reads `main.ts` and `shell/account.ts`, not
`connection.ts`). `client/vite.config.ts` names `src/net/connection.ts` in its coverage list by
path, and the file does not move. Covering tests: `client/src/net/rowConvert.test.ts`,
`client/src/net/connection.runtime.test.ts`; types only, so no test is added.

- **ST40.1:** WHEN the client is type-checked and linted and its full vitest suite runs IT SHALL
  pass with every assertion unedited.

Confirmed in the diff at merge, not by a criterion: the three names are exported from
`net/rowConvert.ts`; `wireTables` declares no row type of those fields; no statement outside a
type position changed in either file; its plan line is gone.

### st-41 — client platform: the host access

type: refactor · tier: hard
touches: client/src/net/hostAccess.ts, client/src/net/hostAccess.test.ts, client/src/net/authToken.ts, client/src/net/claimCode.ts, client/src/net/oidc.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 18 of `docs/refactors/client-platform.md` §4, an interface change on an auth surface.
`client/src/net/hostAccess.ts` is created with four helpers, each holding no state: the storage
narrowing (today's private `storageMethod`, one copy each in `authToken.ts`, `claimCode.ts` and
`oidc.ts`, with the storage area as a parameter where `authToken.ts` takes one), the random-byte
draw (`drawRandomBytes`, in `claimCode.ts` and `oidc.ts`), the hex encoder (`toLowerHex` in
`claimCode.ts`, `toHex` in `oidc.ts`) and the target key (the
`<prefix>|<encodeURIComponent(uri)>|<encodeURIComponent(db)>` construction of `authToken.ts`'s
`storageKey`, `claimCode.ts`'s `claimCodeStorageKey` and `oidc.ts`'s `oidcFlowStorageKey`, with
the prefix as a parameter). The three modules call them. Each caller keeps its own `try`, its own
key prefix, its exported key function's name and signature, and its own answer on failure:
`authToken.ts` falls to anonymous, `claimCode.ts` to no code, `oidc.ts` to a transient error. No
fallback to `Math.random` is added anywhere; a missing, wrong-shaped or throwing `crypto` still
yields no bytes. `claimCode.ts`'s header gives a reason for keeping its own copy (a shared helper
would be a seam between modules that fail in different directions); the helpers hold no state
and return a bound method, bytes or nothing, so the reason does not apply, and the three headers
are rewritten to say so, and to drop the comments naming `authToken.ts:104-120`. Measured at
`304ef93e`: three `storageMethod`, two `drawRandomBytes`, two hex encoders and three key
constructions as above; no `client/src/net/hostAccess.ts` exists. The run measures them again
at its base.

Pins: `i18n-no-html-sink.test.ts` names `net/authToken.ts` in a list, which the row leaves as it
is; the `client/src/` scans of `i18n-no-html-sink.test.ts` and `i18n/hardcodedStrings.test.ts`
must pass over `hostAccess.ts` unedited. The exported key functions keep their names, and their
output for every input stays byte-identical, because a changed key would orphan a stored token,
claim code or OIDC flow. Covering tests: `client/src/net/authToken.test.ts`,
`client/src/net/claimCode.test.ts`, `client/src/net/oidc.test.ts`, which fake the host and run
unedited; the run adds `client/src/net/hostAccess.test.ts` for the four helpers, a throwing
storage property, a throwing and an absent `getRandomValues`, and a low byte's padding among
its cases.

- **ST41.1:** WHEN the client is type-checked and linted and `authToken.test.ts`,
  `claimCode.test.ts` and `oidc.test.ts` run THEY SHALL pass with every assertion unedited.
- **ST41.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/net/hostAccess.test.ts` passing.
- **ST41.3:** WHEN the client's full end-to-end suite runs IT SHALL pass with every spec
  unedited.

Confirmed in the diff at merge, not by a criterion: none of the three modules declares a storage
narrowing, a byte draw, a hex encoder or a key construction of its own; `hostAccess.ts` imports
nothing at run time, reads no ambient global (every host is passed in) and registers nothing on
`store`, `window` or `document`; no `Math.random` call appears in the four files (the comments
that name it as the fallback never taken stay); the three key
functions' prefixes are unchanged; its plan line is gone.
