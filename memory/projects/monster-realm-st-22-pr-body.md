## st-22 — M-gamepad close census rows

`mr-prune close` listed two orphan rows for M-gamepad at `40bc7708`. `mr-prune census` on the PR base (`origin/master` 40bc7708) lists both under `orphans`. This PR removes one of them and keeps the other.

### Row: `client/src/ui/controlsModel.ts` :: `controlsRows` — **removed**
- No production file names it. `ui/screens/optionsScreen.ts:110-117` builds its tabs from `VBUTTONS` and `ACCELS` directly, and both code graphs and `git grep` find only test callers.
- `BUTTON_ROWS` and `ACCEL_ROWS` stay, because `holderOf` (`controlsModel.ts:150`) uses them. `ControlsTab` and `CONTROLS_TABS` stay, because `optionsScreen.ts` uses them.
- Red seam: deleting the export first made `tsc --noEmit` fail only in `input/bindingStore.test.ts` and `ui/controlsModel.test.ts`, the two files that reach the symbol.
- The tests now build the row list themselves (the tester's scaffolding move, per `testing-tdd.md` §Behavior-preserving changes):
  - `bindingStore.test.ts` builds `ALL_ROWS` inline from `VBUTTONS` and `ACCELS`, in the same order and shape.
  - `controlsModel.test.ts` gets a file-local `controlsRows(tab)` helper with the deleted semantics, so every assertion line stays byte-identical.
- Pins: none. No `.cargo/mutants.toml` entry, bench, e2e, eval or doc names it. `catalogParity.test.ts` reads `controlsModel.ts` as text for i18n keys only, and no key was removed.
- `mr-prune census --at HEAD` no longer lists the row and adds no new orphan.

### Row: `client/src/input/glyphs.ts` :: `resetLearnedKeys` — **kept (not confirmed for deletion)**
- `learned` is a module-level `Map`, and `learnKey` only adds to it. `resetLearnedKeys` is the only way to empty it.
- It is reached from test isolation only, and no test reaches it alone:
  - `glyphs.test.ts` uses it in `beforeEach`/`afterEach` (L24, L28) and resets inside two tests (L97: forgetting restores the derived names; L143: isolation for each junk key).
  - `controlsModel.test.ts` uses it in `afterEach` (L148).
  - `controlsView.test.ts` uses it in `afterEach` (L291).
- Replacing it would mean `vi.resetModules()` plus a dynamic re-import of glyphs in three suites that import `glyph` statically, directly and through controlsModel/controlsView. That is a larger rewrite that changes how the suites load modules, with no product gain. This confirms M-gamepad's judgement that it is a test-reset hook kept on purpose.
- `mr-prune keep --file client/src/input/glyphs.ts --test resetLearnedKeys` returns `PRUNE-KEEP-FAIL missing`, because `keep` records twin pairs only. The orphan row therefore stays in the census. Spec note `st-22 n1` was filed for the supervisor.

moved-tests:
- none. No test was deleted, added, renamed or skipped. Per-file test counts match the base: bindingStore 26/26, controlsModel 34/34, glyphs 5/5, controlsView 45/45, and the full client suite has 6877 tests at both base and head.

Residue, not fixed because assertions are frozen in a refactor (follow-up in note n1):
- In `controlsModel.test.ts` "lists the two tabs, the twelve button rows…", two expectations compare the file-local helper with its own definition: `toEqual(VBUTTONS.map…)` and `toEqual(ACCELS.map…)`. The deleted export was their only subject.
- `toHaveLength(12)` and the Y-row checks (L710-718) still pin the `VBUTTONS`/`ACCELS` data.
- That test's `WRONG IMPL KILLED` comment still names mutants of the deleted function.
- A test-health slice may drop the two expectations.

touches-delta: none
boyscout-delta: none
plan-delta: none
comment-scan: CLEAN

Lenses:
- reviewer: clean, with one minor fix applied: the helper's comment now uses the `›` breadcrumb.
- verifier: PASS. No changed `expect(`/`it(`/`describe(`/`.skip`/`.only`/`vi.mock` line.
- /simplify: no change. An optional `BUTTON_ROWS`+`ACCEL_ROWS` → single `ALL_ROWS` collapse in production was left alone, because this slice does not change production logic.
- reducer-security-auditor and desync-guard: not applicable (no server-module or game-core change).

Local gate: `just ci` is green, and `mr-gates check --slice st-22` gives 1/1 met.

Acceptance: 1/1 met, 0 deferred, 0 unmet — st-22 seed:f4efa3862e33507d
- [x] ST22.1: WHEN the client is type-checked and its vitest suites run THEY SHALL pass. — EVIDENCE: `st22-g1:GREEN tsc=0 tests=6877 files=258`

Items: none

not-verified:
- Remote-only CI jobs (gitleaks, cargo-audit, e2e) were not run locally.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
