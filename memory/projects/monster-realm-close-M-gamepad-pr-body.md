Closes **M-gamepad**, a game milestone (client only, no schema change). All six slices are merged on the game's `master`: `gp-1` #864, `gp-2` #865, `gp-4` #866, `gp-3` #867, `gp-5` #868 and `gp-6` #877, the last one (`40bc7708`, CI green). PLAN §9 names no unbuilt scope of the spec, so the spec is deleted.

## What changed
- **Notes folded, then harvested.** The 25 pending Build notes were folded into this branch's copy of the spec, one `wip` commit per slice: `gp-1` ×2, `gp-2` ×6, `gp-3` ×2, `gp-4` ×3, `gp-5` ×7, `gp-6` ×5. `mr-gates notes harvest` then passed on the folded spec (rc 0) before it was deleted: `NOTES-HARVESTED M-gamepad.spec.md (25 note(s), 4 follow-up row(s))`. The open `R-gp-*` rows carry those follow-ups, so nothing is lost with the spec: `R-gp-5-NOTE389633` (MED: a pad-only exit from a Controls key capture), `R-gp-spec-NOTE956108`, `R-gp-spec-NOTED8195D`, `R-gp-2-NOTE025DE2`, `R-gp-2-NOTEF47B2B`, `R-gp-6-NOTE170DBB`.
- **The spec's out-of-scope items keep a home.** The four that targeted the backlog are now residual rows: `R-close-M-gamepad-PADGLYPHS` (per-vendor pad glyphs, LOW), `R-close-M-gamepad-HOLDRING` (a fill ring on a held Y, LOW), `R-close-M-gamepad-TERMPAD` (pad control of the session terminal, MED) and `R-close-M-gamepad-BINDSYNC` (account-synced bindings, LOW). PLAN now names the two that targeted a milestone: M21b-3 gains Steam Input's on-screen keyboard, so a pad can type (renames and the box search), and M-battle-tactics depth keeps the tap-vs-hold B. The rest were wontfix in the spec (rumble, right stick and analog speed, pad F8/F9) or existing residuals (`R-ctl-TOUCHWALK`, `R-ctl-RUN`).
- **Build notes that describe a gap now have rows.** The review found Build notes that name unbuilt or wrong behaviour but have no harvested row. Each one is now a residual:
  - `R-close-M-gamepad-PADCELLEXIT` (MED): there is no pad exit from an empty Pad cell. This is distinct from `R-gp-5-NOTE389633`.
  - `R-close-M-gamepad-PADCLEAR` (LOW): Clear leaves a Shortcuts row's pad button bound.
  - `R-close-M-gamepad-HOLDHINT` (LOW): the Hold-Y hint names Y, not the keycap.
  - `R-close-M-gamepad-CAPTURECOMMENT` (LOW): two game comments still describe a capture as key-only.
  - `R-close-M-gamepad-SHELLPAD` (MED, target `lpw-11`): the shell's own screens get no pad input. `M-local-play.spec.md` says that would come "with M-gamepad", but the pad is polled only in the client's frame loop.

  Two notes stay as accepted risks with no row. With two tabs open, each tab's whole-record save overwrites the other's remaps (gp-5). There is no e2e for a swapped LB/RB, for cycling two own units, or for retargeting a multi-target aim (gp-3).
- **`specs/monster-realm-v2/M-gamepad.spec.md` deleted.**
- **PLAN.md**:
  - The M-gamepad item is removed from §9 and the items after it move up one. There are now 12 items, and M-local-play is still the head.
  - M-battle-tactics depth now says Hold Y already clears a READY plan, and that B skips at the press until the tap-vs-hold B lands there.
  - The closed beta no longer lists M-gamepad among the items it relies on.
  - The early-access gate names M-gamepad as required and built. The `lpw-33` trigger now names its milestones (M-local-play and M-account-service) instead of "those three", and says M-gamepad changed no schema. This keeps the set that `M-local-play.spec.md`'s `lpw-33` block names.
  - §Built's Client line gains **M-gamepad** (`gp-*`). It names the game's `docs/DECISIONS.md` entry that holds its rule.
- **structure.spec.md**: appended the close section as **`st-22`** (`type: refactor · tier: routine`). The highest id is `st-21` in this file, and `st-13` in the game's subjects. The section is `mr-prune close`'s `prune_close` section, verbatim. The stored record was taken at `40bc7708`, the game's freshly fetched `origin/master`, so it is current. It routes two orphans: `resetLearnedKeys` in `client/src/input/glyphs.ts` and `controlsRows` in `client/src/ui/controlsModel.ts`. One note line is added under `resetLearnedKeys`. It carries the deleted spec's judgement that this is a test-reset hook kept on purpose (it clears the `learnKey` map in the `beforeEach`/`afterEach` of three suites), so the builder confirms it or records `mr-prune keep`. The section's generated title says "twin tests" although it lists only orphans. That is generator text, left as written. The `controlsRows` row covers the same ground as the open residual `R-gp-spec-NOTED8195D`. The supervisor can close that row as `fixed` once `st-22` merges.
- **$MEM records deleted** (no live file cites them; gate X4): the tracked `monster-realm-gp-{2,4,5}-*` records (gp-2 plan, pr-body and tester-brief; gp-4 plan; gp-5 plan, pr-body and tester-brief) are deleted in this diff. The untracked gp-6 plan, pr-body and tester-brief are deleted from `$MEM`. The run did no git operation in the main checkout. The seven tracked files stay in its working tree until it fast-forwards past this merge.

### Census rows reported, not sectioned
The close record has two `orphan-protected` rows with route `report`. They are not in `st-22`, because their tokens (i18n, privacy) protect them from automatic removal:
- `client/src/ui/i18n/plural.ts` :: "cldr" (token `i18n`)
- `client/src/ui/privacyBanner.ts` :: "PRIVACY_PSEUDONYMIZATION_DISCLOSURE" (token `priv`)

Neither was introduced by a `gp-*` slice. They are listed here so that a reviewer of the census sees them.

### Citations of the deleted spec
One live harness file still cites `M-gamepad.spec.md`, and it is outside this slice's `touches:`. `mr-touches widen` was REFUSED for it, because it is a spec file that the slice scope does not declare. The supervisor should ship the following two-line repoint with this merge:
- `specs/monster-realm-v2/console-controls-design.md`
  - line 280: replace ``**Controller readiness.** `M-gamepad.spec.md` owns the pad design (W3C map, `stickToDpad`, pad glyphs).`` with ``**Controller readiness.** The pad is built (M-gamepad, PLAN §Built): the W3C standard map, `stickToDpad` and the pad glyphs.``
  - line 371: replace ``| Gamepad support; Steam Input | **M-gamepad** (`M-gamepad.spec.md`, PLAN §9); Steam Input in M21b-3 |`` with ``| Gamepad support; Steam Input | **M-gamepad** (built, PLAN §Built); Steam Input in M21b-3 |``

Two more lines in those files still describe M-gamepad as future work, though they do not cite the spec file. They are for the same supervisor pass:
- `specs/monster-realm-v2/console-controls-design.md` line 245: "M-gamepad decides how a `pad` entry joins". The answer is now a `pad` key of the v1 record (`bindingStore.ts`).
- `specs/monster-realm-v2/M-local-play.spec.md` line 291: "gamepad input reaches them with M-gamepad". It should point at `R-close-M-gamepad-SHELLPAD` instead.

No game file on `origin/master` cites the spec.

The loop prompt `specs/monster-realm-v2/milestone-loop-prompt.md` (lines 5 and 156) still calls M-gamepad a sketch to elaborate. It does not cite the spec file. This slice may not edit loop prompts, so that text is for the supervisor too.

## Post-integration verification (the spec's DoD)
- **Full CI on `40bc7708`**: run 45226961750, success. The rust, client, eval (with `bindings-drift`), e2e and all five e2e shards are green (gate X7).
- **Pad e2e beside the keyboard e2e it mirrors**: `pad-menu-flow`, `pad-battle` (with its `padHold` Hold-Y case) and `pad-controls` are on `40bc7708` with `menu-flow`, `battle-dpad` and `remap`. All of them passed in that run's e2e job.
- **A manual pass on one real pad in Chromium and Firefox: not done.** It is the operator's playtest, and no slice PR recorded one. DEFERred as X9 → backlog [loop-ops/LOW], due at the next operator playtest.

## For the supervisor: the lpw-33 trigger and M-steam-features
The PLAN gate now names the `lpw-33` trigger set explicitly as M-local-play and M-account-service, which is the set `M-local-play.spec.md`'s `lpw-33` block names. The meaning is unchanged: the old "those three" could only mean those two and M-gamepad. However, M-steam-features is also an early-access gate. Its sketch lets an achievement unlock follow a server-owned row, which could add schema after the "last" consolidation. Either add it to both the PLAN line and the `lpw-33` `blocked:` line, or record that it adds no schema. That is an operator or spec-author call, so this slice does not make it.

## Decision check
Two of the spec's eight defaulted decisions met `standards/decisions.md`'s bar. Both are title-keyed in the game's `docs/DECISIONS.md` at `40bc7708` as "A hold gesture is a router edge: the top frame lists its hold-capable buttons": `hold-y=router-hold-edge` and `hold-b=press-time-skip`. Its text includes the tap-vs-hold B deferral flagged to the operator.

The other six fall below the bar. Each one's reason is in the header of the code that owns it on `master`, so a maintainer reads it where they would undo it (gate X5):
- `pad-storage`: `client/src/input/bindingStore.ts` (a `pad` key in the v1 record, not v2)
- `pad-glyphs`: `client/src/input/padGlyphs.ts` (one Xbox-letter family)
- `pad-slots`: `client/src/ui/controlsModel.ts` (one pad button per row)
- `pad-accels`: `client/src/input/padBindings.ts` (LT Party, RT Bag, stick clicks unbound, 16 reserved)
- `pad-all-pads`: `client/src/input/gamepadSource.ts` (a non-standard pad's axes ignored)
- `pad-focus`: `client/src/main.ts`, the `pollPad` comment

The slice PRs drew the same line: #864, #865, #866 and #868 each declined an entry, and #877 wrote the hold entry. **Nothing is missing, so there is nothing for the supervisor to ship as a game doc PR.**

## Apparatus finding (wontfix by policy, for the supervisor)
`mr-gates lint` rejects `DEFER: … [ux-a11y/LOW] — …` as unparseable. `DEFER_TAG` admits only letters and hyphens, so `ux-a11y`, a category the ledger template itself lists, can never tag a DEFER. X9 is therefore tagged `loop-ops`. `residuals add` refused to track this finding, since it is about the checking apparatus (OUT-OF-BOUNDS).

## Gate
- `memory/projects/mr-selfcheck`: **SELFCHECK-OK**. This is the gate, since no `mr-*` tool was touched or added.
- Harness `just ci`: rc 0. It is not the gate, because it lints only `scripts/`.
- `mr-comment-scan`: CLEAN.
- The acceptance gates are checked by `$MEM/gates/close-M-gamepad.probe.mjs`, run from `mr-gates check`. That probe reads git refs, `gh` and `$MEM`.

```
Acceptance: 8/9 met, 1 deferred, 0 unmet — close-M-gamepad seed:e3b0c44298fc1c14
Deferred: X9 -> backlog — the real-pad pass in Chromium and Firefox is the operator's; the mocked-Gamepad e2e (pad-menu-flow, pad-battle, pad-controls) is green on master 40bc7708; due at the next operator playtest
```

comment-scan: CLEAN

touches-delta:
- `memory/projects/monster-realm-gp-{2-plan,2-pr-body,2-tester-brief,4-plan,5-plan,5-pr-body,5-tester-brief}.md` (deleted). The slice scope declares "delete … any uncited memory/projects/monster-realm-gp-*-* files". `mr-touches widen` REFUSED them as not self-grantable (gate/loop-control class), so they are declared here.

boyscout-delta: `specs/monster-realm-v2/PLAN.md` M-local-play item: "builds on item 2's attestation route" now reads "builds on M-account-service's attestation route". It names the milestone, not an item number, which renumbering would rot.

Items: none

🤖 Generated with [Claude Code](https://claude.com/claude-code)
