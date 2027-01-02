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

### rb-193 — Package the host binary beside the Electron app (from lpw-12 NOTEB66D79, deferred 2026-12-24)
`touches: desktop/electron/package.mjs, desktop/electron/package.d.mts, desktop/electron/src/package.test.ts, desktop/electron/build.mjs, desktop/electron/licenses/**, desktop/e2e/package.spec.ts, scripts/shell-compare/package-electron.mjs, scripts/shell-compare/kit.test.mjs, scripts/shell-compare/README.md, justfile, justfile.test.mjs, docs/hosting.md, docs/local-play.md, docs/refactors/desktop-shells.md, ARCHITECTURE.md, README.md`
`after:` — · source: lpw-12 · residual: R-lpw-12-NOTEB66D79
`category: loop-ops · severity: MED`

type: feature · tier: routine · size: M
closes: R-lpw-12-NOTEB66D79
Evidence: read at game `63b863e9`; lines are at that commit.

**What is at stake.** The closed beta gives players the Electron app, and a player's own world needs the host that app
starts. The app looks for it beside its own files (`HOST_BINARY`, `desktop/electron/src/main.ts:158`) and refuses to host
without it (`assertBuildHosts`, `desktop/electron/src/worlds.ts`), and nothing puts it there: `just desktop-build` leaves
none, only `just server-package` takes one, and each e2e spec links the developer's own into `dist/host`. The one script
that lays the app out as installed (`scripts/shell-compare/package-electron.mjs`) belongs to a measuring kit, copies no
host, and has its tests in `kit.test.mjs`, which no recipe or CI job runs.

**Design notes**
- One new recipe, `just desktop-package module="world"`, beside `server-package` and shaped like it: it runs
  `desktop-build <module>`, finds the host as that recipe does, and leaves a plain tree (no archive, no installer) in
  `desktop/dist/monster-realm-desktop/`. The two recipes share how the host is found; do not write it a third time.
- One implementation of the layout. Move `packageElectron` and `bindingDirectory` to `desktop/electron/`, and have the
  kit's script call them, so the measured tree and the shipped one cannot drift. The kit measures an app with no host and
  takes another repository root: keep both working. The file names in `touches:` are a proposal.
- The app finds every part by its place beside `main.cjs`, so the tree keeps those places. Change no path in `main.ts`, and
  add no environment variable or switch that names one.
- `desktop/electron/dist` is copied whole today. After an e2e run it holds `host/spacetimedb-standalone` as a link to the
  developer's toolchain, and it holds `server.cjs`, which the app does not use. The package takes the host it was given,
  as a regular file, whatever `dist/host` holds.
- The output directory is emptied first, so refuse a directory of another name, as `assembleServerPackage` does, in the
  recipe's entry. The kit names its own directories.
- The `world` module enforces ownership. An app built with it and with no `MR_WORLD_ISSUER` makes worlds its own player
  cannot enter play in. The build already prints that no service is named; the recipe's comment and the document say what it
  means for a package. It is not refused here.
- The host is under the Business Source License 1.1, which asks that the licence be shown on each copy. Keep the licence
  file of the pinned version (`LICENSE.txt` at the tag `v2.16.1` of `clockworklabs/SpacetimeDB`, fetched once, committed
  unchanged) and put it beside the host in both packages.
- Not here: an installer, an archive, signing, a Steam depot, trimming Electron's files, macOS, a CI job that uploads the
  tree, and running it on Windows (`R-lpw-46-NOTEF19FB6` and the release work own those).

- **rb-193.1:** WHEN `just desktop-package` runs, THE SYSTEM SHALL leave in `desktop/dist/monster-realm-desktop/` a tree that
  holds Electron, the app, the embedded module and the host named to it, the host as a regular file with its execute bit at
  the place `main.ts` looks for it, also when `dist/host` already holds a link or another file.

- **rb-193.2:** WHEN the host is missing, the build embeds no module, or another part is missing, THE SYSTEM SHALL refuse,
  name the part, and leave an earlier package as it was.

- **rb-193.3:** WHEN the packaged program is started from a copy of the tree outside the repository, THE SYSTEM SHALL create
  a world from the launcher and show its page, with the world's host running from the tree's own binary, and quitting SHALL
  leave no host.

- **rb-193.4:** THE SYSTEM SHALL put the host's licence text beside the host in the app's package and in the server package.

Documents, in the same PR: how to build the package, what is in it and what was not run (a section in `docs/hosting.md` or
`docs/refactors/desktop-shells.md`, one home), `ARCHITECTURE.md`'s `desktop/` row in a few words, and every sentence that
says no step packages this app.

Tests: .1, .2 and .4 as unit tests of the layout over a made-up repository, as `kit.test.mjs` does it, in a file
`just desktop-test` runs (`desktop/electron/src/**/*.test.ts`); the kit's own cases for the moved functions move with them,
each assertion kept. The refusal and licence halves of the server package may run `build.mjs` as a child. .3 is one Electron
spec that `just desktop-e2e electron` runs with the `open_join` module, which starts the packaged program by its path with
Chromium's sandbox on and reads the host's `/proc/<pid>/exe`; it is skipped under Tauri. CI's `desktop` job took 25 minutes on
the last pull request: one created world is enough, and the tree is made once.
Lenses: `reviewer`.
