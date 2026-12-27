# Spec-driven development (SDD)

The spec is the primary artifact; code is regenerable output. SDD is the main
defense against code that drifts from intent.

## Tooling
GitHub Spec Kit (Specify CLI), which supports Claude Code natively.
Flow: **Spec → Plan → Tasks → Implement** (`/spec`).

## Where specs live
- Greenfield bootstrapping: `specs/` at the workspace root.
- Per project thereafter: `docs/specs/` inside the project repo.

## Acceptance criteria — EARS notation
Write testable criteria using EARS so each becomes a test case:

```
WHEN <trigger/condition> THE SYSTEM SHALL <observable behavior>
WHILE <state> THE SYSTEM SHALL <behavior>
IF <error condition> THEN THE SYSTEM SHALL <handling>
```

## Canonical spec skeleton
Heading **tokens** are the contract — consumers (the supervisor, fan-out
eligibility, close-out) match the token, not a section number; numbering is
optional. Omit empty sections — never fill with filler.

```
# Spec: <id> — <title>
**Status:** … · **Owner:** … · **Stack:** … · **Project:** … · **Depends on:** …
## Problem / intent
## Acceptance criteria (EARS)
## Touches            (declared path-set for fan-out eligibility)
## Non-goals          (optional — untestable scope exclusions only; see below)
## Notes              (weight/sizing, investigation guidance, research slugs)
## Delivered / Parked (closure — written at slice close, with evidence)
```

- **Non-goals:** an *enforceable* exclusion belongs in the criteria as negative
  EARS (`WHEN … THE SYSTEM SHALL NOT …`) so the tester encodes it; the prose
  Non-goals section is only for untestable scope fences — the explicit no-s
  that stop scope drift and "fixing" deliberate omissions.
- **Investigation guidance, not prescription:** criteria may carry falsifiable
  hypotheses ("verify X already succeeds — confirm before assuming"), never a
  prescribed implementation — implementation has refuted a spec's implied cause
  before, and a prescribed mechanism would have shipped the wrong fix.
- **Closure:** each Delivered/Parked item carries evidence (root cause, measured
  blast radius). Every PARKED item ends with a disposition:
  `parked → <queued spec id | wontfix>` — parked work without a disposition is
  how carry-overs go unsized. (Disposition grammar + audit ownership:
  `docs/workflow-loops.md` §Disposition markers.)

## Rules
- No implementation task starts without an accepted spec + acceptance criteria.
- Tasks are small slices: a feature slice is one mergeable behavior; a refactor
  slice is one mergeable structural change with behavior unchanged (§Refactor
  slices). Every slice states its size at the end of its type line,
  `type: … · tier: … · size: S|M|L`, and its author sets `tier:` from the size
  by `docs/routing.md` §Model; the launcher uses `tier:` as written. A design
  slice and an interface or ownership refactor are `hard` and a docs slice
  `routine` whatever the size; a move or restructure refactor is `routine`
  unless its size is M or L. A slice with no `size:` is routed by the surface
  it touches.
- Acceptance criteria are the source for the `tester` subagent's tests.
- A slice that adds an interface another slice, its own tests or the client calls
  states that contract in its section (names, signatures, data shapes): the tests
  are written before the code, by a different author, and both work to it.
- An acceptance number is an absolute budget, or is set from a baseline the first
  slice measures. A relative figure names its absolute anchor.
- A spec section that pins a measured inventory (a count, or a list of names or
  keys) over a surface other open slices are changing states the base SHA it
  measured at. That slice's build re-measures at its own base as its first step
  and folds any difference in as `plan-delta:`, within the limits of §Adapting
  the plan during a build, never as a spec defect. A refactor slice's `touches:`
  list is the exception: a file it misses stays a hidden-dependency stop
  (§Refactor slices).
- A `blocked:` names the event that lifts it, who lifts it, and what happens if the
  event never comes. A wait lives only in `after:` (slice ids that exist) or
  `blocked:`, never in prose; a wait on a slice not yet written is a `blocked:`
  whose lifting edit writes that id into `after:` and deletes the line (a refactor
  slice's wait stays `after:`, bar a restructure's re-measure hold, §Refactor
  slices). A wait that a run's outcome
  decides is written into `after:` or `blocked:` by the supervisor when it merges
  that run.
- A slice that needs something no build can supply (a device connected, a program running, a
  person's sign-in) says so on a `needs:` line beside `after:`: what it is, and a read-only
  command that exits 0 only when it is there. The launcher runs it just before a launch and
  does not launch that slice while it fails: a build that finds it missing has already been paid for. A need no command can show is a `blocked:`.
- A follow-up is a tracked row (a residual, a DEFER or a spec section), never a
  sentence in a PR body, a commit message or a note. The one note that is acted
  on as filed is a build's `structure:` note on a function that holds several
  features' bodies or does several separately nameable jobs, which the slice
  added to or moved whole: whoever merges the slice sections it in the
  project's structural backlog or declines it.
- Changing intent means changing the spec first, then regenerating code. Changing
  the plan does not (§Adapting the plan during a build).

## Adapting the plan during a build

A spec fixes the intent and the acceptance criteria. Its plan (the API and table
sketches, the suggested mechanism, the task order inside a slice) is the best
guess of someone who had not built it yet. The agent building a slice adapts
the plan when it meets something the spec did not foresee, or sees a way that
is genuinely better, and says so.

- **Free to change:** how a criterion is met — the mechanism, the internal
  design, names not fixed by a stated contract, the order of work, an extra test
  or a simpler structure — as long as every criterion is still met and the diff
  stays inside the slice's `touches:` (widened by measurement where the tooling
  allows).
- **"Genuinely better"** means measurably so, or plainly simpler for the same
  behaviour: fewer moving parts, a defect the planned way would have had, a
  cheaper path to the same criterion. A preference is not a reason, and neither
  is scope the spec did not ask for.
- **A criterion that turns out wrong or unreachable** is not silently dropped
  or reinterpreted. The agent meets the intent another way and records the
  criterion as deferred with what it did instead, or parks if the intent itself
  is in doubt. Whoever merges adjudicates, and the spec is amended then.
- **Never the builder's to change:** persisted data, the schema or the wire
  format beyond what the spec states; gameplay or anything a player sees; the
  security or privacy posture; a cost ceiling; anything git cannot undo; a gate,
  a guard or the loop's own tooling. Those go to the operator or the supervisor
  as before.
- **An improvement outside the slice** is a tracked follow-up, not extra scope.
- **Every adaptation is recorded where the merge audit reads it:** a
  `plan-delta:` heading in the PR body with one line each — what the spec
  planned, what was built, and the evidence that it is better or that the plan
  could not work. An unrecorded departure is a defect even when the result is
  right.

## Refactor slices
A refactor slice changes where code lives, how modules reach each other, or
how one function is built inside its file, and nothing a user or a caller can
observe. Its section's first sentence names its kind where it is one of these:
a move (`touches:` names a source and a destination), an interface or
ownership change (callers change), or a restructure (one function reshaped in
one production file; its signature stays and no call to it is edited, inside
the file or outside it; a call it makes to itself moves with its part). A
removal the test census or a plan lists keeps its own opening.
The section carries, beside `touches:`, the line
`type: refactor · tier: … · size: S|M|L` (§Rules); `tier:` is the routing tier
its launcher uses: hard for an interface or ownership change whatever the
size, by size for a move or a restructure. Its PR title is
`refactor(<scope>): <slice id> — <what moved or was reshaped>`, so the squash
subject on the default branch identifies it. How it is verified is
`testing-tdd.md` §Behavior-preserving changes.

- **Behavior unchanged.** No production logic, public signature, or
  side-effect registration order changes, and no asserted expected value
  changes. A defect found on the way is reported in the PR, never fixed in the
  slice; one in a protected category is recorded as a tracked follow-up before
  the merge. A restructure may rewrite a part's control flow only where a test
  asserts that part's outcome (`testing-tdd.md` §Behavior-preserving changes);
  every other part is lifted into its helper statement for statement. The bar for a restructure is that no observable result, error
  value or order of side effects (registrations, writes, awaits, random draws)
  changes.
- **Move or interface, never both; a restructure never with either.** A move
  relocates existing code to a named module and deletes it from the old one. A
  moved body changes only in how it reaches its former same-file neighbours: an
  import, or one explicit parameter object. A move never reshapes what it
  moves. When it relocates whole a function that holds several features'
  bodies, or that does several separately nameable jobs, a restructure is
  owed: whoever sections the move writes the restructure's section in the same
  PR with the move in its `after:`, and the move's section says
  `Carried whole: <function> -> <slice id>` (else `Carried whole: none`). That
  restructure section is the record. Its `touches:` name the move's
  destination file and are measured again once the move has merged; until
  whoever merges the move has done that, the section carries a `blocked:` line
  that says so (the re-measure hold), so it cannot launch on a list measured
  before the move. A
  routine move never relocates code that writes a mutable
  binding the old file keeps, and never hands such a binding over as a copied
  value. That move, like changing an existing interface or deciding which
  module owns shared mutable state, is a `tier: hard` slice whose spec records
  the decision.
- **A restructure reshapes one named function where it stands.** Its parts (a
  dispatch's cases, a sequence's phases, a loop's per-item step, a repeated
  block) become private functions in the same file, each named for what it
  decides or does and taking what it reads; where there is a dispatch it
  stays: an exhaustive match stays exhaustive, an arm that held several
  statements becoming one call, and a branch tree over a closed set may become
  a constant table with an entry for every member, checked by the compiler
  where the language can. It changes no signature, no call to the function, no
  export and no owner of a mutable binding, and adds no file, trait, class,
  registry (a collection other code adds entries to) or default arm. A reshape that needs one of those is an interface
  or ownership change. Its section names the function, the shape it leaves and
  the suites that already reach it; a line, branch or complexity count is
  never its reason. Those suites are green before it starts, so they cannot
  show the reshape was made: the section ends with a confirm-at-merge line
  stating the shape (each named part is a function in this file that the
  reshaped function calls; its signature and exports as at the base; no other
  production file), and whoever merges reads the production diff against it.
- **`touches:` is measured, not estimated.** Before the spec is accepted,
  search for everything that reads the moved code and list: the source and
  destination files by name; test families as globs that keep a literal
  directory prefix, never a bare directory; every pin with its disposition;
  affected e2e helpers; and any config keyed on the moved file's path (a
  mutation-test exclusion is re-keyed in the same slice). A file the move
  needs that the list misses is a hidden-dependency stop: a refactor slice
  never widens its own list in-run, because every pin needs a disposition the
  spec records. Text the move makes false is not a missed file: a comment
  anywhere in the code (a comment-only edit) or a line of `ARCHITECTURE.md` or
  `docs/DECISIONS.md` that still names the old location is corrected in the
  slice and listed under `touches-delta:`, never filed as a follow-up. A
  restructure lists its one production file; every pin with its disposition (a
  test that reads the function's body as text; any mutation-test exclusion
  keyed on the function's name or on a line or column of that file, re-keyed
  in the same slice to match the mutant it matched before and nothing else);
  the file that holds the project's mutation exclusions, where the project's
  gate mutates the function's code; and a test file outside the function's
  sibling tests only where the section names it as the place the tester adds.
  The suites that reach the function are named in the section, not in
  `touches:`.
- **Criteria are id-led SHALL bullets whose checks are test-runner
  invocations**: for a move or an interface change the test that reaches the
  moved behavior through its destination module; the suites that already cover
  it; and the full e2e run when the slice moves or reshapes boot wiring or
  debug hooks that only e2e exercises. A source-text read or a line count is
  never a criterion.
- **`moved-tests:` in the PR body**, one row per re-pointed, renamed, replaced
  or deleted test: `old path :: test name -> surviving path :: test name`, or
  `none`. The rows are claims; whoever merges confirms each survivor exists. A
  move's PR body also carries `carried:`, one row per function the move
  relocated whole that holds several features' bodies or does several
  separately nameable jobs (`<function> -> <slice id>` from its section, else
  `<function> -> none`), or `none`. These rows are claims too; the
  restructure's section is the record.
- **Whole or parked.** A refactor slice fits one run and one squash commit. A
  criterion it cannot meet is a park with the reason, never a deferral into
  the backlog. A default branch left red by its merge is reverted, not fixed
  forward.
- **One at a time, in a quiet window.** It launches only when no open work
  overlaps its `touches:`; nothing overlapping starts until it merges; it
  merges before its siblings.
- **The Boy Scout bound** (`principles.md`) limits incidental cleanup, never
  the declared work.

**A design slice answers a design question before code moves.** When refactor
slices depend on an internal-design choice nobody has recorded, that choice is
itself a slice the loop builds: which module owns shared mutable state, where
a large file's seams fall, what an extracted module exposes, which way a
dependency points, which of several near-duplicates survives, the order of a
migration. It is never escalated for sign-off, because it stays reversible
until the first slice built on it merges. It is for a question several slices
depend on or where sound designs differ; a choice that affects one small move
is one line in that slice's spec section.

A design slice is marked `type: design · tier: hard` (hard whatever its
`size:`). It changes no code, so it
has no red run, no tester and `moved-tests: none`. Its `touches:` are
`docs/DECISIONS.md` and one plan file, `docs/refactors/<topic>.md`. It reads
the affected code in full and has a `judge` score at least two alternatives,
one of them the smallest design that answers the question (often: keep what
exists).
It records the choice and what it rules out in `DECISIONS.md`, and in the plan
file the target module map, who owns what, and the extraction slices still to
make, in order, each named by the symbols it moves; a row that moves a
function whole names the row that restructures it, or `none`. Its PR title is
`docs(design): <slice id> — <question>`, and the PR body carries `decided:`
rows, `question -> choice (over: alternative)`. Its gate is the repository's
own; whoever merges reads the plan against the code. Slices that depend on it
list it in `after:`. Each extraction or restructure slice deletes its own line
from the plan file, and an extraction brings `ARCHITECTURE.md` in line with
the structure it leaves; the slice that deletes the plan's last line deletes
the plan file.

**A docs slice rewrites documentation and nothing else.** It is marked
`type: docs · tier: routine`, and exists so that documentation work is a
section the loop builds, never a sentence that waits to be remembered. It
changes no code, test, recipe or generated file, so it has no red run, no
tester and `moved-tests: none`. Its `touches:` are documents, and it runs alone
against any document it rewrites: its `after:` names every open slice whose
section says it rewrites an entry or section in its range; any other edit to
the same document is left to that slice and absorbed when the docs slice
rebases on the default branch before its PR opens. A `reviewer` reads the whole diff against the code and
answers three questions for every entry or section changed: is each reason and
each "rules out" clause still stated, or its removal named in the PR with the
reason; does every fact kept match the code today; is everything moved out
present where the PR says it went. Its PR title is `docs(<scope>): <slice id> —
<what was rewritten>`, and the PR body carries a `moved:` row per relocated
passage (`from -> to`). Its criteria are checked by reading, recorded as
citations, never by a script that measures prose. Whoever merges reads the
reviewer's answers against the diff.

**What still goes to the operator:** a change to persisted data, the schema or
the wire format; to gameplay or anything a player sees; to the security or
privacy posture; to a cost ceiling; or anything git cannot undo. A refactor
slice is blocked only by an `after:` slice, by one of those, or by a
restructure's re-measure hold (§Refactor slices).

**An extraction too large for one slice** runs expand → migrate → contract as
consecutive refactor slices. The spec names the final contract slice, which
deletes the old export or binding so the compiler proves the migration
complete; the chain stays open until it merges. Only an expand slice may leave
the old definition in place. While the chain is open, every new slice touching
the module uses the new seam, and its spec section says so.
