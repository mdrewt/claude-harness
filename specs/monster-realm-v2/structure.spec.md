# Structure — open refactor slices

The standing backlog of structural work on the game repo: moves, extractions, restructures and
interface changes that leave behaviour unchanged, and the design slices that decide how. Every section is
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
  the doc-only PR that deletes the milestone's spec), by the supervisor when a slice merges,
  from each `structure:` note that slice filed (next bullet), or by the operator. Never by a
  build run, and never invented to fill the share. Structural findings are not residuals.
- **A build's `structure:` note** (`build-loop-prompt.md` step 9) is answered when its slice
  merges. The supervisor lists the slice's notes (`mr-gates notes list --slice <id> --json`),
  reads each named function whole at `origin/master` and, in the doc-only PR that folds that
  slice's notes (a slice with no section to fold into: a doc-only PR of that tick), writes one
  restructure section, or one interface-change section (`type: refactor · tier: hard`) when the
  reshape needs what a restructure may not change (`standards/spec-driven.md` §Refactor slices;
  a `type: design` section in its `after:` only when that standard gives the choice a design
  slice), or declines the note (a function an open section or a `docs/refactors/` plan row
  already reshapes is declined with that section or row named). Each note gets one line in that
  tick's handoff entry, `structure-note: <slice> :: <function> ->` then `st-<n>` or
  `declined: <reason from the read>`, so an answered note can be told from a skipped one. A
  `carried:` row in a move's PR that names a function its section does not is answered the same
  way, and does not hold the move's merge.
- **Built** means the game repo's `origin/master` carries a subject naming `<slice id> —`,
  whatever its type, that no later revert undoes. A built section is deleted by the next
  doc-only PR that edits this file. Ids are never reused.
- **Section shape:** heading `### st-<n> — <title>`; then the lines
  `type: refactor · tier: routine` (a move or a restructure of size S),
  `type: refactor · tier: hard` (an interface or ownership change, a move of code that writes
  state its old file keeps, or size M or L),
  `type: design · tier: hard` or `type: docs · tier: routine`, each ending
  `· size: S|M|L` (`standards/spec-driven.md`; a refactor always takes its spec'd tier), `touches:`, `after: [...]`, and `blocked: <reason>` while an operator
  decision is open or a restructure's re-measure hold applies; then what moves, or which function is reshaped and the shape it leaves
  (symbols, never line numbers), a move's `Carried whole:` line, each pin with its
  disposition, the tests that already cover the moved or reshaped behaviour, and id-led `SHALL` criteria
  whose checks are test-runner invocations (a `type: docs` section moves no code: its criteria
  are checked by reading, per `standards/spec-driven.md`).
- **`touches:`** names the source and destination files literally and test families as globs
  with a literal directory prefix (`client/src/main.*.test.ts`), never a bare directory. An
  extraction sectioned from a plan file also lists that plan file and `ARCHITECTURE.md`, and its
  confirm-at-merge line includes "its plan line is gone". A move `st-<n>` whose `Carried whole:`
  line names a restructure `st-<m>` is sectioned in the same PR as `st-<m>`, which does not
  count toward that PR's three sections. The move's confirm-at-merge line includes "`st-<m>` is open
  with this slice in `after:`". `st-<m>` carries `blocked: its touches are re-measured once
  st-<n> has merged (by whoever merges st-<n>, in the doc-only PR that follows; retired with
  st-<n> if st-<n> is)`, and that PR deletes the line. A restructure's `touches:` name its one production
  file and no test family (`standards/spec-driven.md` lists what else; one sectioned from a
  plan row also lists that plan file, with "its plan line is gone"), and its confirm-at-merge
  line states the shape it leaves. A new section takes the id one above the highest `st-<n>` in
  this file or in a game-repo subject.
- **Design before dependence.** A slice that depends on an internal-design choice nobody has
  recorded lists, in `after:`, the `type: design` slice that makes it. The loop builds that
  slice itself. `blocked:` is only for the operator decisions `standards/spec-driven.md`
  §Refactor slices names and a restructure's re-measure hold.
- The doc set (`ARCHITECTURE.md`, `docs/DECISIONS.md`) never counts toward a quiet window.
- **Plan order (operator decision claude-harness#410, 2026-12-22: the recommendation taken).**
  When several `docs/refactors/` plans list extractions, sectioning keeps file order after the
  `client/src/main.ts` rule: `combat-carried-rules.md` next (its extractions that depend on
  nothing first), then `test-pins.md`. Three plans listing extractions asks no further ranking
  question while this order holds.

## Slices

### st-47 — host gate: `listenBeyond` is an outline of its named parts

type: refactor · tier: routine · size: S
touches: desktop/electron/src/hostGate.ts
after: []

A restructure of `listenBeyond`, the function inside `startGate` (`desktop/electron/src/hostGate.ts`),
from `lpw-14`'s structure note. It does four separately nameable jobs in one body: it checks the
options and makes the TLS server; it counts connections by source, plain and upgraded, from accept
to close; it keeps the two time limits (the handshake, then the first whole request head), handing
a connection's count from the socket that connected to the socket that shook hands; and it opens
and closes the listener. A reader who wants the cap rule has to read the timers, and the reverse.

The shape it leaves: private functions in the same file, outside `startGate`, each taking what it
reads: one that checks the options and returns the server, the names and the page's real path, or
throws as today; one that makes the connection counts (take a plain place, move a connection to
the upgraded ones, release it once at its close); and one that sets the accept, handshake and head
listeners and their timers on the server over those counts. `listenBeyond` keeps the
two early refusals, the wrapped error that never holds the key, the call to `serve`, and the
listener's opening and closing with `beyond`, `giveUp` and `stopping`, whose bindings do not change
owner. The order in which listeners are registered on the server is as at the base. The door's
body read, which the note also names, is in `serve` and is not this slice's.

Pins: none reads the function's body as text, and no mutation exclusion names this file. Covering
suites, green before it starts: `desktop/electron/src/hostGate.test.ts` (options, caps, timers,
closing while opening), `desktop/electron/src/openToFriends.test.ts`, and under Electron
`desktop/e2e/tls.spec.ts` and `desktop/e2e/friends.spec.ts`. `just ci` runs none of them.

- **ST47.1:** WHEN the desktop app is type-checked and linted and its whole unit suite runs
  (`just desktop-test`) IT SHALL pass with no test file edited.
- **ST47.2:** WHEN `just desktop-e2e electron e2e/tls.spec.ts e2e/friends.spec.ts` runs IT SHALL
  pass with no test file edited.

Confirmed in the diff at merge, not by a criterion: each named part is a function in `hostGate.ts`
that `listenBeyond` calls; `listenBeyond`'s signature and the file's exports are as at the base; no
other production file changes.
