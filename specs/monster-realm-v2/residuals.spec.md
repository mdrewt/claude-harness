# Residuals — open follow-ups only

Open residuals only — a closed item's section is deleted; git history is the record;
categories/severity per standards/testing-tdd.md protected categories. When this file and the
append-only registry (mr-residuals.jsonl) disagree on category/severity, THIS file is the triage
record and wins.

New sections are written by `mr-gates residuals promote` from a DEFER that carried a
`[category/SEVERITY]` tag, and removed by `mr-gates residuals close` (or `residuals sweep
--apply`). Sections whose status says "carried by triage" descend from rb-* slices, so `promote`
refuses them by design (no follow-up chains): schedule them by HAND — fold into a milestone spec
or add a roadmap slice — and delete the section in that same doc-only PR. Every section carries
`EARS:` and `touches:` lines so a scheduled slice seeds a real acceptance ledger. Findings about
the checking apparatus are never tracked here.

<!-- PROMOTED SECTIONS APPEND BELOW THIS LINE -->

### rb-184 — a held key or touch stops acting when it should, and the battle hint follows a failed input back (rv-20261230t0545z cluster 2; from st-60 NOTE38C45F)
`touches: client/src/ui/screens/optionsScreen.ts, client/src/ui/screens/optionsScreen.test.ts, client/src/tactics/tacticsBattle.ts, client/src/tactics/tacticsBattle.test.ts, client/src/input/pointerSource.ts, client/src/input/pointerSource.test.ts, client/src/shell/inputState.ts, client/src/shell/inputState.test.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, desktop/e2e/overlay.spec.ts, ARCHITECTURE.md`
`after:` — · source: st-60 · residual: R-st-60-NOTE38C45F
`category: ux-a11y · severity: MED`

type: feature · tier: routine · size: S
closes: R-st-60-NOTE38C45F, R-st-60-NOTE48E3FF, R-sws-6-NOTE6B0BE2, R-sws-6-NOTEB9A01B, R-gp-2-NOTE025DE2

Measured at `a06ad15e` (review rv-20261230t0545z, cluster 2):

- **Reset all.** Reproduced with a scratch test at `a06ad15e`: the question opens on No, one repeat of a
  held Up moves it to Yes, and A then asks for the reset of every binding. The confirm branch passes
  repeats on to the cursor (`client/src/ui/screens/optionsScreen.ts:207-217`). The evolve and shop
  questions ignore a held arrow (`client/src/ui/screens/monstersScreen.ts:517-520`).
- **The battle hint.** An input that throws is undone, but the list of what is put back leaves out the
  hint (`client/src/tactics/tacticsBattle.ts:615-639`), which the paint writes
  (`client/src/tactics/tacticsBattle.ts:1690`).
- **A held Enter.** Letting go of everything also forgets which consumed keys are still down
  (`client/src/shell/inputState.ts:96`). The guard on repeats then no longer holds
  (`client/src/shell/input.ts:409`), and each repeat presses the focused button.
- **A held touch.** The long-press timer ends only through the pointer's own events
  (`client/src/input/pointerSource.ts:397`, `client/src/input/pointerSource.ts:457-462`), so it fires B
  500 ms later under the overlay.
- **Five assertions hold today's emptying of `navHeldCodes`** (`client/src/shell/inputState.test.ts:474`,
  `client/src/shell/inputState.test.ts:487`, `client/src/shell/inputState.test.ts:504`,
  `client/src/shell/inputState.test.ts:531`, `client/src/shell/inputState.test.ts:642`). Keep them:
  remember the codes let go this way in a set of their own.
- `inputState.ts` may import no shell module above it, so the pointer source's release has to be handed to
  it. `mountPointerSource` (`client/src/shell/input.ts:754`) already receives the source and can do that, so
  `main.ts` needs no change and st-68 can run beside this.

EARS:

- **C2.1** (R-st-60-NOTE38C45F) WHEN Up or Down repeats while the Reset all question is up, THE SYSTEM
  SHALL keep the answer where it is; a fresh Up or Down SHALL still move it.
- **C2.2** (R-st-60-NOTE48E3FF) WHEN an input of the tactical battle throws after the paint has begun,
  THE SYSTEM SHALL answer `hint()` as it did before that input.
- **C2.3** (R-sws-6-NOTE6B0BE2) WHEN a key whose press was consumed is still down after the focus went or
  the overlay opened, THE SYSTEM SHALL cancel its repeats until it is released or pressed afresh.
- **C2.4** (R-sws-6-NOTEB9A01B) WHEN the focus goes, the page is hidden or the overlay opens during a
  touch, THE SYSTEM SHALL remove its ring and press no B for it, whether by the timer, by the touch's own
  context menu or by its release.
- **C2.5** (R-gp-2-NOTE025DE2) WHEN the slice merges, THE SYSTEM SHALL have an `ARCHITECTURE.md` paragraph
  on `inputState.ts` that names `releaseOnFocusLoss` as what `main.ts` registers, every caller of
  `releaseAllInput`, and the pointer source among what `releaseAllInput` lets go.

Tests: one vitest case for each of C2.1 to C2.4 in the test files above, each seen red first (C2.2's
must throw from the paint, as a throw from the rules comes before the hint is written); C2.5 by reading; and in
`overlay.spec.ts` a held Enter across the overlay in the Electron app. Lens: `reviewer`.

### rb-183 — the app's own world host is identified, stopped and upgraded on Windows, and between two real modules (rv-20261230t0545z cluster 1; from lpw-12 NOTE418609)
`touches: .github/workflows/ci.yml, justfile, scripts/ci-tools.sh, scripts/ci-parity.test.mjs, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/electron/src/worlds.ts, desktop/electron/src/worlds.test.ts, desktop/electron/src/windowsHost.test.ts, desktop/vitest.config.ts, desktop/e2e/worlds.spec.ts, docs/local-play.md`
`after:` — · source: lpw-12 · residual: R-lpw-12-NOTE418609
`category: security-privacy · severity: MED`

type: feature · tier: hard · size: M
closes: R-lpw-12-NOTE418609, R-lpw-13-NOTE6235C1, R-ci-flake-lpw-12.5-exe-after-removal

Measured at `a06ad15e` (review rv-20261230t0545z, cluster 1):

**What is at stake.** The Electron app runs a world's server as a child process and records it. At the
next open it decides from the record which process to stop. If it decides wrongly, it signals another
program, or leaves the old server holding the world. That decision, the file permissions of the owner
token and the upgrade have no automated test that runs on Windows.

**What is known**
- The app made and hosted one world on the operator's Windows machine (`docs/local-play.md:551-552`).
  That run records no stop of a leftover host and no upgrade.
- The Windows query (`desktop/electron/src/host.ts:354`) was run once for this review, on a live
  process of that machine. It printed the two lines `windowsIdentity` expects.
- CI already runs jobs on `windows-latest` (`.github/workflows/ci.yml:217-222`). The Windows archive of
  SpacetimeDB 2.16.1 is one download, `spacetime-x86_64-pc-windows-msvc.zip`, 47.8 MB, with the SHA-256
  `071b30b1a0609c3398b9ad5c78db29ca3c4737077369fce6cf0e9d362a6363f1` on its release page.
- The upgrade tests change only the recorded hash, so they publish a module over itself
  (`desktop/e2e/worlds.spec.ts:52-53`).

**Design notes**
- The Windows job needs no window: a Node suite (`windowsHost.test.ts`, new) can drive `openWorld` and
  the world steps with the real dependencies. The `desktop` job can hand it the built module and the
  rules crate's wasm, as it hands the bundles to `tauri-package`.
- On Windows a signal ends the process at once, so the host gets no clean stop. That is why C1.1 reads
  the world's data back.
- Two builds of the module whose definitions differ already exist as features: `open_join` and
  `dev_reducers` (`server-module/Cargo.toml:70-78`). They differ by two reducers and by no table, so C1.2
  proves an upgrade to another definition and not a table migration.
- `scripts/ci-tools.sh:14-15` pins the version and the Linux archive's hash. The Windows hash belongs beside
  them, so that one line holds the version.
- `linuxIdentity` reads `/proc` directly (`desktop/electron/src/host.ts:323-346`); C1.3's tests need the
  reads handed in. Two reads fail for good and must not wait the 2 s: those of another user's process, and
  those of a finished process its parent has not collected.
- macOS stays untested. No CI job runs there by the operator's ruling (`docs/DECISIONS.md:4606-4613`).
- `worlds.ts` is in `touches` because it holds the Windows permission step
  (`desktop/electron/src/worlds.ts:408-412`), which this run would be the first to test.
- `desktop/electron/src/main.ts` is not needed, so st-69 can run beside this.

EARS:

- **C1.1** (R-lpw-12-NOTE418609) WHEN, on a Windows CI runner, a world is opened whose recorded host was
  left running by a shell that died, THE SYSTEM SHALL stop that host, open the world with a new one, and
  still hold the data the old host had made durable; and WHEN the record names a live process with another
  start time, THE SYSTEM SHALL leave that process running.
- **C1.2** (R-lpw-13-NOTE6235C1) WHEN a world made with one build of the module is opened by an app that
  holds another build with a different definition, THE SYSTEM SHALL keep a copy, publish the new module
  and keep the world's data, in the end-to-end spec on Linux and in the Windows suite; and WHEN a world is
  made on Windows, THE SYSTEM SHALL leave its owner token readable by that user alone.
- **C1.3** (R-ci-flake-lpw-12.5-exe-after-removal) WHEN a read of a running Linux process of the same user
  fails and the process is not exiting, THE SYSTEM SHALL read again within the bound it already has for an
  exiting one, and SHALL log the error's code if it gives up; a process that is gone, finished but not
  collected, or another user's SHALL be answered at once.

Tests: `windowsHost.test.ts` on the Windows runner for C1.1 and the Windows half of C1.2; `worlds.spec.ts`
for the Linux half; for C1.3 `host.test.ts` with a reader that fails once, one that always fails, and one
for each of the three cases answered at once.
C1.1 must be seen red with the start-time comparison removed. Lenses: `reviewer`, `red-team`.
