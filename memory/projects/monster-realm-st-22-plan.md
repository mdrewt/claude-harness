# st-22 plan — M-gamepad close census rows (refactor, routine)

Base: origin/master 40bc7708. Worktree: projects/monster-realm/.claude/worktrees/st-22, branch st-22.
`mr-prune census --spec structure.spec.md` on the base lists exactly the two st-22 orphan rows
(+ a `source-text` signal on controlsView.test.ts: it reads `styles.css`, not a listed file — no pin).

## Row 1 — `client/src/input/glyphs.ts` :: resetLearnedKeys → KEEP (not confirmed for deletion)
- `learned` is a module-level Map; `learnKey` only adds. `resetLearnedKeys` is the only way to empty it.
- Reached only from test isolation: glyphs.test.ts beforeEach/afterEach (L24, L28), in-test resets
  (L97 — forgetting restores derived names; L143 — per-junk-key isolation inside one test);
  controlsModel.test.ts afterEach (L143); controlsView.test.ts afterEach (L291). No test reaches only it.
- Replacement would be `vi.resetModules()` + dynamic re-import of glyphs in three suites that import
  `glyph` statically (and through controlsModel/controlsView) — a larger rewrite, module-registry
  churn, no product gain. M-gamepad's judgement (a test-reset hook kept on purpose) is confirmed.
- `mr-prune keep --file client/src/input/glyphs.ts --test resetLearnedKeys` → `PRUNE-KEEP-FAIL missing`
  (keep records twin pairs only). Orphan row stays in the census; reason in PR body; spec note filed.

## Row 2 — `client/src/ui/controlsModel.ts` :: controlsRows → REMOVE (confirmed)
- No production file names it (optionsScreen enumerates VBUTTONS/ACCELS itself). `BUTTON_ROWS` /
  `ACCEL_ROWS` stay: `controlsModel.ts:155` uses them. `ControlsTab`/`CONTROLS_TABS` stay (optionsScreen).
- No pin: no .cargo/mutants.toml entry, no bench, no e2e/eval/doc names it; catalogParity reads
  controlsModel.ts as text for i18n keys only (no key removed).
- Production edit (implementer): delete `controlsRows` + its doc comment (controlsModel.ts:89-92).
- Test edits (tester; scaffolding move, `testing-tdd.md` §Behavior-preserving changes):
  - bindingStore.test.ts: drop the `controlsRows` import; build `ALL_ROWS` from `VBUTTONS`/`ACCELS`
    (already imported) inline. No assertion touched.
  - controlsModel.test.ts: drop the import; add a file-local `controlsRows(tab: ControlsTab)` helper
    with the deleted body, so every assertion line stays byte-identical. Import `type ControlsTab`.
- Tests deleted: none — every test that calls controlsRows also reaches rowLabel / capturePrompt /
  captureKey / padRow / padCapturePrompt etc., so none reaches only it.
- Residue reported (not fixed — assertions are frozen in a refactor): controlsModel.test.ts L152 and
  L154 now compare the file-local enumerator with its own definition; L153 (12 buttons) and the Y-row
  checks (L705-714) still pin VBUTTONS/ACCELS data. Follow-up note filed.

## Red run / seam
Delete the export first → `tsc --noEmit` red in exactly bindingStore.test.ts + controlsModel.test.ts
(the tests that reach it) → tester's scaffolding edits → tsc + full vitest green, same test count (6877).

## Gate
ST22.1 CHECK: node launcher running `npx tsc --noEmit` + full `npx vitest run --reporter=json` in
client/; EXPECT `st22-g1:GREEN tsc=0 tests=`. Baseline GREEN tests=6877 files=258. Then full `just ci`.
