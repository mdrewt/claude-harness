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

Build note (st-23): st-23 added 'No desktop shell is built yet.' to the Decision of 'The desktop
shell is Electron; a preload script hands the client its connection' (docs/DECISIONS.md). The slice
that first builds the desktop shell (the Electron shell, plan item LP2) makes that sentence false
and must remove it in the same change.

### st-45 — client platform: the tactics store map

type: refactor · tier: routine · size: S
touches: client/src/tactics/storeMap.ts, client/src/tactics/wasm.ts, client/src/tactics/wasm.test.ts, client/src/tactics/tacticsBattle.ts, client/src/shell/battleFrame.ts, client/src/shell/devHooks.ts, client/src/net/rowConvert.ts, client/src/net/rowConvert.test.ts, client/src/net/store.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 22 of `docs/refactors/client-platform.md` §4, a move, and the plan's last listed row.
`client/src/tactics/storeMap.ts` is created and takes `shellKind`, `activeUnitOf`, `statusTagOf`,
`intentKind`, `overlaySets` and `unitRowOf` from `client/src/tactics/wasm.ts`, with `copyTiles`,
the private helper only `overlaySets` calls. Measured at `fa12231c`: all six are exported
top-level functions of `wasm.ts` and `copyTiles` a private `const` beside `overlaySets`. Their
importers are re-pointed: `client/src/shell/battleFrame.ts` (`shellKind`, `activeUnitOf`,
`statusTagOf`), `client/src/shell/devHooks.ts` (`activeUnitOf`, for the DEV tactics hook),
`client/src/net/rowConvert.ts` (`unitRowOf`), `client/src/tactics/tacticsBattle.ts`
(`overlaySets`), `client/src/tactics/wasm.test.ts` and `client/src/net/rowConvert.test.ts`. The
comment at `client/src/net/store.ts` that names `unitRowOf` names its new home if it names a file.
Bodies change only by imports; the types they read stay where they are declared. The run
measures the symbols and importers again at its base.

Pins: none known; a test that reads `wasm.ts`'s source text for one of the moved names is
reported, never edited. Covering tests: `client/src/tactics/wasm.test.ts`,
`client/src/net/rowConvert.test.ts` (their imports re-pointed only).

- **ST45.1:** WHEN the client is type-checked and linted and `client/src/tactics/wasm.test.ts` and
  `client/src/net/rowConvert.test.ts` run THEY SHALL pass with every assertion unedited.
- **ST45.2:** WHEN the client's full vitest suite runs IT SHALL pass.

Confirmed in the diff at merge, not by a criterion: `wasm.ts` declares none of the seven moved
names; each importer imports them from `storeMap.ts`; `storeMap.ts` registers nothing on `store`,
`window` or `document`; its plan line is gone, and with it the last row of §4 (the plan lists no
extraction still to make).

Build note (st-45): docs/refactors/client-shell.md:7-8 says 'The extractions still to make … are
section 4 of docs/refactors/client-platform.md'; after st-45 section 4 lists none (it says every
extraction is made). The file is outside st-45's touches and a refactor slice cannot widen; also
spec-driven.md §Refactor slices says the slice making the last extraction deletes the plan file, but
st-45's spec says remove the row, and DECISIONS.md:2611 + ARCHITECTURE.md cite the plan for the host
seam, so the file was kept. Supervisor: reword client-shell.md:7 and decide whether the plan file
stays as the host-seam record.
