# Testing & verification

The single source of truth for how work is verified in this workspace. Agent
roles (`tester`, `verifier`, `reviewer`), loop prompts, and briefs point here —
they do not restate or extend these rules. Written for capable models: these
are principles to apply with judgment, not an exhaustive rulebook.

## The cycle
Red → Green → Refactor. Write a failing test from an acceptance criterion,
watch it fail **on the real defect it targets**, make it pass minimally, then
refactor with tests green.

That red run is the only "proof of teeth" a check ever needs, and it happens
**once per invariant, never recursively**. Never create a check whose subject
is another check, a test suite, CI wiring, or a gate script — no tests of
tests, no gate-of-gates, no follow-up task auditing whether a test has blind
spots. (That recursion once consumed 20+ consecutive work items here while
real bugs shipped.)

## What counts as a check
- An **ordinary test in the language's own runner** (cargo test/nextest,
  vitest, pytest, Playwright), colocated with the code it protects — or a
  compiler/type/lint rule that makes the bad state unrepresentable.
- **Machine-contract checks** against *generated artifacts* are legitimate
  and first-class. A generated artifact is **output a tool emits** — generated
  bindings (`spacetime generate`), compiler/`cargo metadata` output, a built
  bundle, serialized program output — or a data file the product itself
  loads, read through the product's own loader. Regenerate and diff it: the
  artifact is the contract. **A parse of hand-written source is never a
  generated artifact**, whatever the check is named.
- **Forbidden shapes** (each one produced measurable damage here):
  - Reading the text of any hand-authored file (code, config, manifests, CI
    recipes, docs) to assert what it contains — whatever the runner. A check
    proves what code *does* (execute it) or what a generated artifact *is*
    (regenerate and diff it); a config is consumed only through the tool
    that consumes it.
  - Pinning prose: doc/spec/comment wording, recipe bodies, line numbers, or
    counts of **process artifacts** (checks, steps, files — "exactly 9 CI
    steps", coverage floors). Asserting domain values (an inventory count, a
    damage number) is ordinary testing, not pinning.
  - A check that exists to prove another check wasn't deleted or weakened.
    (Tooling that *is* a security or ownership boundary — a guard hook, a
    code generator — is product code and is tested like any other; the ban
    targets checks whose purpose is proving another check exists, runs, or
    bites.)
  - A bespoke "lint" is inside these rules, not around them. A lint is a
    configured rule of an established linter operating on the AST (clippy,
    biome/eslint, cargo-deny, dependency-cruiser); a project-authored script
    that reads source text is a scanner no matter what it is called, and a
    genuinely new lint rule needs a `docs/DECISIONS.md` entry.
- **Golden cases are just tests.** A standalone "eval" category earns no
  separate machinery for new work; when a `/compete` or `/debate` scorer is
  worth keeping, it lands as an ordinary test. **monster-realm's `evals/`
  set is closed**: its 15 surviving files are maintained in place as
  grandfathered exceptions, never precedents — the three that still parse
  source (`battle-schema-snapshot`, `spacetime-type-snapshot`,
  `content-version`) protect real live-DB migration contracts and are
  replaced with generated-artifact equivalents when next touched, not
  imitated. New machine-contract checks are ordinary tests in the language's
  runner, not new eval files.

## What earns a check
A check earns its place only by protecting something that matters:
**gameplay/domain correctness, user-data security and privacy, data
integrity, determinism/netcode contracts, and critical user flows through
the real UI**. Not theoretical edge cases, not
hypothetical future refactors, not the checking apparatus itself. **When
genuinely unsure whether a check is worth adding, don't add it** — ship the
change and let review catch what a mechanical gate wouldn't.

**User-facing acceptance criteria are verified through the user-facing
surface.** An e2e test that drives internals directly (calling a reducer the
UI was supposed to call) can stay green while the real flow is broken — that
exact failure shipped here. The grain is **one e2e per user-facing flow**,
not per criterion (unit tests carry the criteria); and an e2e is redundant
only with another e2e driving the *same flow through the same surface*,
never with unit tests underneath it.

## Test ownership (anti reward-hacking)
The agent implementing a change does **not** author or edit the tests that
gate it in the same loop. The `tester` writes tests from the spec; the
builder implements; the `verifier` runs and judges. A wrong expected
value is corrected by the tester *from the spec as it stood at the RED
checkpoint*, never retargeted to match the code — and relaxing a
protected-category acceptance criterion mid-slice is a deletion under the
rule below, not a correction. **Deleting a test that gates the current
change counts as editing it**: only the tester may do it, from the spec,
never the implementer in the same loop.

## Deleting a check is legitimate
The verifier's question is **"is the behavior still protected?"** — not "did
any test change?". Removing a check is allowed when it is redundant with a
stronger check, tests implementation detail rather than behavior, reads
source text, pins prose, or is superseded — under these conditions:
- The removal **names its reason and the surviving check(s) by path and test
  name**; "redundant" with nothing named is not a reason.
- A test that is *failing against the current change* is never a deletion
  candidate for the change's author (that's the ownership rule).
- For a **protected-category** behavior, someone other than the deleter
  adjudicates (reviewer, supervisor, or a human), and the named survivor is
  demonstrated: re-create the scenario the deleted check guarded and show
  the survivor catches it. A forbidden-shape check that is the *only*
  protection of a protected behavior is **replaced first, deleted second** —
  the executing replacement lands and is watched failing on the real defect
  before the old check dies.
- Quarantining, `skip`ping, or `#[ignore]`-ing a protected-category test is
  a deletion under this rule, not a lesser act.
Deleting the only protection of a protected-category behavior fails
verification. Deletions are reviewable events, never silent ones.

## Behavior-preserving changes
A refactor slice (`spec-driven.md` §Refactor slices) has no defect to fail on.
Its proof is that the existing checks keep passing while the code moves or is
reshaped under them.
- **For a move or an interface change, the red run is the seam.** A test
  reaches the moved behavior through its destination module and fails until
  the move lands: an existing test re-pointed there, or one the tester adds. A
  test that only asserts the symbol exists proves nothing.
- **A restructure has no seam and none is invented.** Nothing moves, so no
  test is re-pointed bar a pin the spec names (below), no helper gets a test
  of its own and no visibility is widened for one. The tester still runs
  first: it reads the function's parts against the tests that reach them
  through its unchanged entry point, shows, for each part whose control flow
  the reshape rewrites, a test that fails against a deliberate local break of
  that part (never committed), and adds what the characterization rule and the mutation rule below earn.
- **The whole gate passes with every assertion as it was**, across the diff,
  not only in the suites the spec names. No module mock is added or widened: a
  mock of the destination module is the moved code not running.
- **Test edits are the tester's**, limited to import paths, existing mock
  paths, the pins the spec names, and comments the move made false (a
  comment still naming the moved code's old home is corrected, never left
  for a follow-up). A test file may be renamed whole; test bodies are not
  cut from one file into another in the same change.
- **A pin** is a check that names the moved or reshaped code by where it lives: it reads
  the source file as text, or keys on its path. Pins fall under §Deleting a
  check. One that is the only protection of a protected behavior is replaced
  by an executing test first, or, where no executing test can carry it yet,
  re-pointed with its assertions unchanged. Any other is deleted with its
  reason and named survivor. None is left reading the old location.
- **Characterization only where a check is earned.** Moved or reshaped
  behavior in a protected category that no test reaches at any level gets the
  tester's characterization tests before the first production edit. Each is
  watched failing once against a deliberate local break that is never
  committed, then committed green. Other untested moved code, and reshaped code
  lifted statement for statement, is proved by the type checker and the named
  suites.
- **A move of test scaffolding** (helpers, fixtures) is the tester's edit end
  to end; its proof is the affected suites passing with assertions unedited.
- **Where a project's gate fails on a surviving mutant in the lines a diff
  changes,** a restructure puts its whole function in that diff, so the
  function's old survivors become the slice's to settle, with any its new
  helpers add. Each is killed by a tester's test through the unchanged entry
  point that also passes at the slice's base, or excluded under the project's
  own rule for exclusions. To have them before the first production edit,
  mutate the function or its file alone with the project's mutation tool: a
  diff-scoped run sees no diff at the base and measures nothing.

## The pyramid and techniques
Many fast unit tests (pure logic, contracts) · fewer integration tests · few
e2e tests on critical user paths. **Property-based testing** for logic-heavy
code (proptest, Hypothesis, fast-check). **Determinism**: seedable RNG,
injected clocks; no wall-clock or unseeded randomness in tests (a millisecond
bound on drawn motion is proved on an injected clock; the flow's e2e asserts
only its outcome); flaky tests are quarantined loudly, not silently retried.

**Test names lead with the behavior they prove**; a slice/criterion tag may
appear only as a trailing token, and only while a live ledger CHECK selects
on it.

**Coverage and mutation scores are reports, not gates.** Run them to find
gaps worth judging (an uncovered privacy branch matters; an uncovered log
line doesn't); never wire a threshold, floor, or ratchet — a gated number
gets stuffed, and stuffed assertions hide real gaps. A mutation run on a
security/economy module before merge is a good report to read. A surviving
mutant or uncovered line is a *candidate*, never automatically a work item:
act only when the missed behavior is protected and a plausible real failure
exists. A project's existing, deliberately adjudicated mutation config
(e.g. monster-realm's nightly game-core zero-miss run and server cap) is
that project's recorded decision and stands until re-adjudicated.

## A loaded, shared host
A slice's suite runs beside other slices' suites on one machine, under
whatever load the fan-out makes. A tester writing or running it assumes that
host, never an idle one.
- **Scope every sweep to the run's own resources.** A process kill, port
  probe or database discovery acts only on what this run started: its own pid
  tree, database and directory. It never matches a pattern across the host (a
  process name, a shared marker file, a well-known port). A host-wide sweep
  kills or waits on a sibling's run, and the sibling reads it as a flake.
- **A case whose honest runtime approaches the framework's default timeout
  declares its own budget**, sized for a loaded host, instead of inheriting
  the default (vitest's 5 s `testTimeout`); a hand-written wait, such as a
  60 s bring-up deadline, is sized the same way. The budget bounds a hang; it
  is not a retry, and the work is never cut to fit it.

(Each rule answers a recorded failure: a case over vitest's 5 s default at
load average 12–15, `R-lpw-27-NOTEDC3D77`; an orphan sweep and a shared
marker file killing sibling runs, `R-ts-6b-8-NOTEB33FB3` and
`R-acs-6-EVALKILLSSIBLING`; deployment discovery missing its 60 s bring-up
wait, red mostly during parallel runs with the cause unconfirmed,
`R-acs-7-DEPLOYFLAKE` and `R-lpw-39-NOTE8318F6`.)

## Definition of done
The project's `just ci` green, honestly: no test weakened or quarantined to
pass, deletions adjudicated, new behavior covered by a test that was watched
failing first.
