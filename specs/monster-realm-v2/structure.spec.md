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
  way.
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
  st-<n> if st-<n> is)`, and that PR deletes the line. A `carried:` row in the move's PR that
  names another function does not hold the merge: whoever merges sections that function the
  same way or declines it with the reason. A restructure's `touches:` name its one production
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

### st-46 — client platform: the bug bundle saves through the hand-off port

type: refactor · tier: hard · size: S
touches: client/src/shell/bugReport.ts, client/src/shell/bugReport.test.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Sectioned from `lpw-44`'s build note "One client change, to section before lpw-11" (the plan
`docs/refactors/desktop-shells.md` §8; rows D8 and F3 of `docs/refactors/client-platform.md`), an
interface change: `downloadBugBundle` (`client/src/shell/bugReport.ts`) saves through `saveFile`
(`client/src/platform/handoff.ts`) and loses its own Blob, object URL and anchor. It calls
`saveFile({ name: bugBundleFilename(BUILD_INFO.sha, capturedAtMs), mimeType: 'application/json',
text: json }, onBlocked)`, where `onBlocked` runs today's console fallback (`console.log('[bug-bundle]',
…)` and `reportError('download-blocked', …)`). Serializing keeps a `try` of its own that runs the same
fallback, since `saveFile` takes text. `saveFile` and `SavedFile` do not change. Why before lpw-11:
both desktop shells refuse every download and take saves through the bridge's `saveFile` alone, and
a refused download does not throw, so without this the F9 bug bundle saves nothing under either
shell and says nothing.

The one stated exception to behaviour preservation: finding F3's recorded fix. The anchor is removed
and the object URL revoked when a step after the URL is made throws (today both are left behind);
this is residual `R-st-21-NOTED582FF` (LOW), which closes with this slice. No other observable
behaviour changes: one `application/json` file, the same name, one click, the same fallback text.

Pins: none in a source scan. Covering tests: `client/src/shell/bugReport.test.ts` (it captures the
download at the globals: `URL.createObjectURL`/`revokeObjectURL`, the anchor, `Blob`, so its
assertions hold through the move), `client/src/platform/handoff.test.ts`. One test is added for the
exception.

- **ST46.1:** WHEN the client is type-checked and linted and its full vitest suite runs IT SHALL
  pass with every existing assertion unedited.
- **ST46.2:** WHEN a step after the object URL is made throws during a bug bundle save, THE SYSTEM
  SHALL remove the anchor, revoke the URL and run the console fallback (a new case in
  `client/src/shell/bugReport.test.ts`, red at the slice's base).

Confirmed in the diff at merge, not by a criterion: `bugReport.ts` calls no `URL.createObjectURL`,
`createElement('a')` or `Blob`; `handoff.ts` is unchanged; rows D8 and F3 and §1.5's sentence about
the bug bundle in `client-platform.md` say it is done; `ARCHITECTURE.md`'s line that the bug bundle
saves through its own blob download says it saves through `saveFile`.

Build note (st-46): The section's sketch (serializing in a try of its own, saveFile called outside
it) contradicts its own 'No other observable behaviour changes': saveFile releases in a finally, so
with the sketch a throw from anchor.remove() or URL.revokeObjectURL after a good click escapes to
the caller, where the base ran the console fallback (bugReport.ts base lines 54-69). Built: one try
over serializeBugBundle and the saveFile call, with onBlocked still the fallback itself; a flag
passes on a throw that arrives after the fallback started, so the fallback runs once. Evidence: the
two release-throw tests in client/src/shell/bugReport.test.ts fail against the sketch and pass at
base and at head.

Build note (st-46): touches: omits docs/refactors/desktop-shells.md, the plan file the section was
drawn from. Its section 8 (lines 392-403) lists the bug bundle save as a row to make and describes
serializing as 'inside a try of its own'; at this slice's head the row is made and the try covers
the saveFile call too. A refactor slice does not widen, so the plan file is unedited by st-46.
