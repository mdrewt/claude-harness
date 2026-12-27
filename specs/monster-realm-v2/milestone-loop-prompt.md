# Loop prompt — author or elaborate a Monster Realm (v2) milestone spec

Run in the harness root; spec artifacts live in `specs/monster-realm-v2/`. This loop AUTHORS
SPECS — it writes no game code. As of the 2026-09 revision, M0–M25(S0) are built; this loop's
remaining work is elaborating the sketches (M-gamepad, M18, M19) and any future milestone the
operator adds to PLAN §9. M-postgate-console-controls and M-postgate-client-coverage are specced.

## Grounding — read before each milestone, fresh

- `PLAN.md` — the roadmap (§9) and live constraints. Authoritative for order and scope.
- **The game repo itself** (`projects/monster-realm/`): `ARCHITECTURE.md` and `docs/DECISIONS.md`
  are the current-state truth. Closed milestones have no spec: design against the code.
- `standards/` (principles, spec-driven, **testing-tdd — the verification SSOT**, decisions,
  security, contracts, observability, domain/game) and `docs/routing.md` for effort.
- `game-design.md` (design intent; fusion → catalyst evolution, Bond retired),
  `netcode-quality-review.md` (the smoothness contract), `security-threat-model.md`.
- Code intelligence: graph tools first, Read/Grep the fallback (harness `code-intel` skill); the
  `codegraph` CLI works without MCP.

## Per-milestone procedure

1. **Verify scope.** Re-read PLAN §9's line and the milestone's sketch. State what is IN, what
   is a **named deferral** (declared, not dropped), and confirm it fits the spine (functional
   core / imperative shell; rules live once in `game-core`; server authority; battles
   server-resolved). **Design for the known endpoint**: shape any new table/system so later
   extensions are additive, never a re-key (additive-schema discipline).
2. **Research, then draft** `M{N}-{kebab-name}.spec.md` per `standards/spec-driven.md`:
   Problem/intent · Scope (in/out + named deferrals) · **Acceptance criteria (EARS)** — concrete,
   testable, security (`ctx.sender()`, reject-never-clamp) and determinism criteria where they
   apply, netcode-smoothness criteria for any movement/render surface · Plan (API/table/data
   sketches, version-sensitive SpacetimeDB flags, a "what the next milestone consumes" boundary
   preview; the contract of every interface a slice adds; numbers as absolute budgets or a
   first-slice baseline, per `standards/spec-driven.md` §Rules) · Tasks as small vertical slices (`M{N}a/b/…`), **each with an explicit `touches:`
   path-set** along natural module boundaries so disjoint slices can fan out; slice order follows
   the real dependency chain (rule → reducer → client), not just file-disjointness; every slice is a
   `### <id> — <title>` heading under one `## Slices` heading (the close census and
   `closable_milestones` read only that section) · Risks/decisions.
   Every slice's type line ends with its size, `type: … · tier: … · size: S|M|L`, the tier set
   by `docs/routing.md` §Model: hard only on `size:` M or L, netcode/predictor design or
   measurement-gated criteria, an open decision or cross-slice criterion conflict, or a type that
   fixes it (design, interface/ownership refactor); else routine, on any surface.
   A kill criterion labels each gate it names **SAFETY** (a regression nobody accepts: the slice
   merges switched off or parks) or **TRADE-OFF** (a cost the operator may accept). Each
   TRADE-OFF gate carries the operator's ruling on a miss, asked before launch: "accept the miss"
   (a build whose only misses are TRADE-OFF gates ships switched on) or "hold" (it merges switched
   off with the flip pushed on branch `<slice>-flip`, and the follow-up that lands it is a
   routine cherry-pick slice).
   A feature slice's `touches:` lists the files its design names and every file a sibling slice
   also edits, because fan-out reads it. The pins and callers that only a build-time measurement
   (a probe, a red test, a compile error) reveals are added by the build itself
   (`memory/projects/mr-touches widen`), so the list carries no guesses. It also lists the docs
   that describe the behaviour the slice changes (an `AGENTS.md` or `docs/<area>.md` section, a
   README), so the build can keep them true instead of filing their drift as a residual. A test or fixture that
   names a type, field or exported symbol the slice removes, renames or re-types is found by
   CodeGraph callers plus a grep for that name, not guessed: list it, so the tester adapts it and fan-out sees it.
   CI, hook, `justfile` and test-runner config files are never added that way: a slice that
   changes one declares it.
   **Structure pass** — do it before slicing; you and step 3's lenses judge it, never a script:
   - Read in full every production file two or more slices would touch.
   - New logic and state go in a named module. A file that already holds several
     responsibilities (`client/src/main.ts` is the standing case) receives wiring only: an import
     and a registration call.
   - When two or more slices would add to one production file, slice 1 is a `type: refactor`
     slice (`standards/spec-driven.md` §Refactor slices) that moves the existing code they extend
     into the module they land in and names the slices that depend on it; those slices list the
     new module in `touches:`. Where nothing existing moves, the first feature slice creates the
     module. It
     relocates no shared mutable state whose owner is unrecorded.
   - When a slice would add a feature's body (an arm, a loop step, a handler, a phase) to an
     existing function that already holds other features' bodies inline, read the function whole
     and the subjects of the commits that built it (`git log -s --format=%s
     -L<start>,<end>:<file>`, the span from the code graph; a function a move carried shows only
     that move: run it again at the move's parent commit, with the span the function had in the
     file it left).
     Where two or more slices of this milestone would add to it, or two or more earlier slices
     each added a body to it, a `type: refactor` slice that restructures it
     (`standards/spec-driven.md` §Refactor slices) comes before them (after the one-file rule's
     move when that rule also applies, with that move in its `after:`), and those slices list it
     in `after:`. It is a slice of this spec, not one of the three `structure.spec.md` sections
     below. Otherwise the slice's section
     says where the new body lands: a named function the existing one calls. `touches:` width,
     test edits and budget are never a reason to skip the restructure.
   - A slice that depends on an internal-design choice nobody has recorded (state ownership, a
     large file's seams, an extracted module's interface, dependency direction, which duplicate
     survives) waits on a `type: design` slice (`standards/spec-driven.md` §Refactor slices): add
     one to `structure.spec.md` and list it in `after:`. That is the loop's decision to make,
     never an operator question; a choice that affects one small move is one line in that
     slice's section instead.
   - A refactor slice moves code, changes an interface or restructures one function, never two
     of these (`standards/spec-driven.md` §Refactor slices). Mark each
     `type: refactor · tier: routine` (a move or a restructure of size S) or
     `type: refactor · tier: hard` (an interface or ownership change, a move of code that writes
     state its old file keeps, or size M or L) beside `touches:`. A move's section carries
     `Carried whole:` (that standard); a restructure it names is sectioned in this PR (it does
     not count toward the three-section limit below) with the `blocked:` line that standard
     asks for, lifted when its `touches:` are re-measured after the move merges.
   - For every slice that moves or restructures code, grep for the pins: tests that read the
     moved or reshaped source as text and assert on its lines (`readFileSync`, `include_str!`),
     `.cargo/mutants.toml` entries naming a moved or restructured function, or keyed by a line
     of a restructured file, and e2e helpers. List each in `touches:` and name it in the
     spec with its disposition per `standards/testing-tdd.md` §Behavior-preserving changes:
     replace, re-point, or delete with its named survivor. A mutants entry is re-keyed in that
     slice without the file name (`:\\d+:<col>: replace … in <function>`).
   - A refactor slice's `touches:` names its source and destination files literally and test
     families as globs with a literal directory prefix (`client/src/main.*.test.ts`), never a
     bare directory, which hides what the slice needs. A restructure's list is the narrower one
     that standard gives.
   - Before a slice adds a test or e2e helper, grep for its name; if two definitions exist, the
     slice imports or extends the shared util (`client/test-util/`, `client/e2e/controls.ts`).
   - For each mechanism a slice introduces (an overlay, a reducer guard, a converter, an error
     path, a store), its section names the existing module or pattern it follows, found in the
     code, or gives one line on why it diverges; when which way should survive is an unrecorded
     choice, a `type: design` section decides it (bullet above). When the milestone would add a
     third similar one-off with no shared module (`standards/principles.md`, generalize on the
     third copy), a `type: refactor` slice that extracts the existing copies into one module comes
     first, as in the one-file rule above, with a `type: design` section in its `after:` only when
     the module's interface is an unrecorded choice; the slice that introduces the mechanism then
     extends that module. This
     rule is about duplicated mechanisms; the one-file rule is about file ownership.
   - Structural work the read finds outside this milestone's scope goes to `structure.spec.md`:
     at most three `type: refactor` sections in this same PR, each anchored on symbols (exported
     ones for a move) and naming the tests that already cover the moved or reshaped behaviour.
     Never a residual row. When a plan file under the game's `docs/refactors/` lists extractions
     not yet sectioned there, those come first.
   - Run `memory/projects/mr-prune census --spec <this spec> --mem memory/projects --ci --record
     <milestone id>` against the game repo's `origin/master`. Its rows are candidates, never
     reasons (`standards/testing-tdd.md` §Deleting a check). A `duplicates` row whose pair you
     have read goes into the section of a slice that already lists the file, as a line
     `pruned-tests: <path> :: <test> -> <path> :: <surviving test>`, with "confirmed at merge:
     `mr-prune twin` on the PR base"; a pair kept on purpose is recorded with `mr-prune keep`. An
     `orphans` row becomes a `type: refactor` section in `structure.spec.md` that removes the
     symbol and its tests together, inside the three-section limit. `orphan-protected`, `signals`
     and `protected-churn` rows are named in the spec's Risks. A `duplicates` row never gets a
     slice of its own.
   **Residual pre-mortem** — so what the builds would leave behind is planned now, not filed later:
   - Run `memory/projects/mr-residual-history related --paths <the union of the slices' touches>`
     (globs are fine). Each OPEN `unpromoted` MED or HIGH row it lists, at most two per slice,
     becomes an EARS criterion of the slice that touches its paths and names the residual id (the
     supervisor dispositions the row `fixed` when that criterion's gate is met at merge); the rest
     are named in Risks and left to the residual review. A `targeted` or `promoted` row is named with
     the slice that already owns it, never folded twice. The CLOSED rows are the defect classes
     earlier work on these files produced; where this milestone could repeat one, a criterion says
     it does not.
   - Every user flow that spans two or more slices (an input source used end to end, each way to
     reach a screen, both locales, a refusal, a save that fails, a reconnect) gets a journey
     criterion on the last slice of the flow, tested end to end, so the close census does not find
     the gap.
   - For each slice, name what its build would most likely defer (a criterion too big for its
     `touches:`, a behaviour that needs a sibling's change) and resolve it now: resize the slice,
     add one, or name the deferral. Slice count is never a goal: size by dependency and
     reviewability, never to raise or lower the count.
3. **Review lenses**: reviewer + red-team + `/simplify` (where commands are disabled, as in the supervisor
   tick, apply `.claude/commands/simplify.md` inline) on the draft, against `standards/` and
   the M{N}→M{N+1} boundary. Apply real findings; note what changed.
   **Subtraction pass** — once, after step 3's findings are applied (run any earlier and the
   other lenses add back what it cut). One opus agent argues only for removing or merging slices,
   criteria, tunables, contingent work, duplicated rules and sections no build reads. Each
   proposal names what the cut loses (the player-visible behaviour or the risk it reopens), what
   still covers that loss or that nothing does, and its evidence; a cut is judged on what it
   loses, never on the slice count. These cuts are never accepted: a criterion protecting
   security, privacy, data integrity or determinism without cited coverage by another criterion;
   a cut that leaves an `after:`, a journey criterion or a residual criterion dangling; and a
   restructure the structure pass put before the slices that extend its function, or one a
   move's `Carried whole:` line names, cut or merged into another slice while its trigger still
   holds.
   Accept a cut, or reject it with a reason: the rejected cuts go together to one fresh `judge`
   (`.claude/agents/judge.md`), rubric: is the named loss real, does any cited coverage hold, is
   an uncovered loss worth its cost, and does the cut pass the refusals. Its verdict binds.
   An accepted cut that nothing covers becomes a named deferral with a target (Definition of
   done). List accepted cuts in the PR body as `cut: <item> (loses: …)`.
4. **Document.** A `docs/DECISIONS.md` entry in the game repo is the BUILD slice's job, not the
   spec's; the spec just names the fork it resolved. Update PLAN §9's one line. Reconcile any
   earlier live spec the design touched. Never mint numbered records.
5. **Verify & advance.** Check the Definition of done below, then present the spec with a tight
   summary and any flags for the operator.

## Definition of done for a spec

- Scope explicit; every out-of-scope item a named deferral with a target.
- EARS criteria each testable as an **ordinary colocated test** (`standards/testing-tdd.md`:
  no eval scripts, no source-text scans, no checks-of-checks, no coverage/mutation thresholds;
  user-facing criteria verified through the real UI, one e2e per flow).
- Tasks sliced with `touches:`; a **post-integration verification plan** (full `just ci` green,
  `bindings-drift` clean, the combined behavior satisfies the EARS end-to-end — not merely each
  slice green alone).
- Every slice adding to a production file that two or more slices touch names its destination
  module, or gives one line on why no seam exists yet; every slice that moves or restructures
  code is `type: refactor` with its tier, pins and measured `touches:`, a move with its
  `Carried whole:` line.
- Every open residual `mr-residual-history related` lists for the milestone's paths is a criterion
  or a named deferral; every flow that spans two or more slices has a journey criterion.
- Every new mechanism names the existing pattern it follows or why it diverges.
- Every slice that adds a feature's body to a function already holding others names the function
  that body lands in, or lists the restructure in `after:`.
- Every slice states `size:` and a `tier:` by `docs/routing.md`; every kill gate is SAFETY or
  TRADE-OFF, each TRADE-OFF gate with its ruled miss disposition; no player-visible or privacy
  "X or Y" left open in a criterion.
- Risks/decisions recorded; PLAN §9 line updated; no contradictions left in live files.
- Every slice that needs a device, a running program or a person's sign-in has a `needs:` line whose
  command was run once (`standards/spec-driven.md` §Rules).
- Every `blocked:` names its lifting event, who lifts it and a fallback; every follow-up is a
  tracked row: an edit this run cannot make (outside its `touches:`, or a loop-control file such
  as `structure.spec.md`) is `mr-gates notes add --followup`, never a bare note — an elaboration
  slice has no `### <id>` section, so a bare note never folds anywhere.

## Cross-cutting invariants (apply where the milestone adds the thing)

- **New world table** → indexed `zone_id`; **additive only**; stable ids append-only;
  `sync_content` + re-derive if content-derived; migration proven by publish-over-data.
- **New reducer** → identity only from `ctx.sender()`; intent-only; re-validate ownership and
  legality against authoritative state; **reject, never clamp**; structured fail-loud log on
  `Err`; a native-host or integration test that calls it wrong and asserts refusal.
- **New content** → RON in `game-core`, pure loader, `validate_content` integrity.
- **Owner-private data** → the private-table + owner-scoped-view pattern (DECISIONS.md "Table
  privacy"); RLS is unenforced at the pinned SpacetimeDB and is never the boundary. The client
  never receives hidden state; the `client-surface-privacy` machine-contract eval pins the
  visible surface (rely on it; never extend it).
- **Shared `game-core` change** → rebuild wasm + regenerate bindings; impact analysis across the
  marshaling boundary; a parity test if the rule is client-predicted.
- **Movement/render touch** → preserve the smoothness contract (decoupled slide clock,
  interpolation buffer, atomic reconcile snapshot, bounded prediction).
- **Concurrency/multiplayer surface** → a sim-harness load check within budget; RED metrics and
  structured logs on new reducers (observability seam, never in-module timing).

## When to ask the operator

Only at a genuine fork that is theirs (scope/ambition, contested game design, gameplay feel with no
disciplined default). An EARS line that offers "X or Y" where the choice changes what a player
sees or touches privacy is one: file it at once (`memory/projects/mr-ask-drew`, never `--blocking`) and spec only the
uncontested half, the rest `blocked: decision #N (fallback: X)`. Otherwise pick the disciplined default, state it in Risks/decisions, and
keep moving — flagged, so they can object. Internal code design is never theirs (step 2, structure
pass).

## Milestone notes

- **M18 co-op raids** (sketch): two allies vs an AI boss via
  an additive `resolve_coop_turn`; both-submit; shared XP; `is_raid` additive on the battle row;
  degrade gracefully to one ally. v1 precedent exists (the v1 tutorial's raid chapter is fair
  reference); post-gate provisional — spec only after the playtest-3 read.
- **M19 guilds/chat/social** (sketch): no precedent — extra care on the forks
  (chat model, moderation hooks, untrusted-content discipline, guild membership/roles; M23's
  social a11y retrofit un-defers with it). Post-gate provisional.
- **Controls model (all client milestones):** the client's primary interface is the virtual
  D-pad + A/B/X/Y/LB/RB/Start/Select defined by `console-controls-design.md` (operator directive
  `operator-feedback-2026-10-01-controls.md`). Any new screen is a frame on the context stack,
  navigable by D-pad + buttons; never add a mandatory single-purpose hotkey (accelerators are
  optional and remappable).
- **M-gamepad** (sketch): controller support as one more input source on the virtual-button
  layer; must land before early access. Elaborate after M-postgate-console-controls merges.
- **M-postgate-client-coverage**: specced and re-scoped 2026-10-01 (pgcc-b superseded by the
  controls milestone).

End condition: PLAN §9 lists no unspecced milestone the operator has greenlit. Summarize what
was produced and every flag awaiting the operator.
