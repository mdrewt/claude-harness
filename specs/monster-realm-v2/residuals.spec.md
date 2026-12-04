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

### rb-142 — the dev-only reducers stay on dev targets, and every list of them is current (rv-20261204t1505z cluster 1; from th-4 E2E-DEV-PUBLISH-TARGET)
`touches: client/e2e/global-setup.ts, client/src/e2eGlobalSetup.test.ts, scripts/verify-release-reducers.mjs, scripts/verify-release-reducers.test.mjs, docs/runbooks/playtest-ops.md`
`after:` — · source: th-4 · residual: R-th-4-E2E-DEV-PUBLISH-TARGET
`category: security-privacy · severity: LOW`

type: feature · tier: routine
closes: R-th-4-E2E-DEV-PUBLISH-TARGET, R-st-18-NOTE195993, R-sr-9b-NOTE080424

Measured at `371fa265`:

- `client/e2e/global-setup.ts:41-44` publishes `MR_DEV_MODULE_WASM` (a `dev_reducers` build) with
  `--delete-data` to whatever `STDB_SERVER` and `VITE_STDB_DB` name. It checks only their character
  sets (`:14-19`). There is no loopback check and no refusal of the playtest database. The `justfile`
  already refuses the reverse case, a playtest publish to the dev default (`justfile:617-618`).
- The `server-module/Cargo.toml` half of R-th-4 is done: #844 rewrote the `dev_reducers` comment.
- `scripts/verify-release-reducers.mjs:145` still allows `pvp_deadline_schedule`, and the pin test
  repeats it (`scripts/verify-release-reducers.test.mjs:526`). The module has no such table: the
  privacy enforcement tests list it as gone (`server-module/src/privacy_enforcement_tests.rs:4482`).
- `docs/runbooks/playtest-ops.md:86-87` names only `start_wild_battle` and `grant_bait` as refused,
  but `FORBIDDEN_REDUCERS` holds four names (`scripts/verify-release-reducers.mjs:28-33`).
- Vitest runs only `client/src/**/*.test.ts`, so the global-setup guard's test lives under
  `client/src/` and imports `../e2e/global-setup`. Other `client/src` tests already import from
  `e2e/`.

Criteria:

- **C1.1:** WHEN e2e global setup is about to publish a module built with `dev_reducers` (the
  `MR_DEV_MODULE_WASM` path), and the target server is not a loopback host or the `local` alias, or
  the target database is the playtest database (`MR_PLAYTEST_DB`, default `monster-realm-playtest`),
  THE SYSTEM SHALL refuse with an error that names the target, before any `spacetime publish` runs.
  The guard is a pure exported function of the server, database and wasm values.
- **C1.2:** WHEN the release definition check judges a published module's schedules, THE SYSTEM SHALL
  allow exactly the scheduled tables the module defines. `ALLOWED_SCHEDULES` SHALL NOT name
  `pvp_deadline_schedule`, and its pin test SHALL match.
- **C1.3:** WHEN the playtest runbook says which dev reducers `just playtest-verify-release` refuses,
  THE SYSTEM's runbook SHALL name every entry of `FORBIDDEN_REDUCERS`, or point at that list instead
  of copying it.

Tests:

- `client/src/e2eGlobalSetup.test.ts`: the guard refuses a dev publish to a non-loopback server and
  to the playtest database, and allows `local` and `127.0.0.1` with the default database. The
  non-dev `--module-path` publish is not affected.
- `scripts/verify-release-reducers.test.mjs`: the `ALLOWED_SCHEDULES` pin without
  `pvp_deadline_schedule`, plus a module definition carrying that table, which the check refuses.
- C1.3 is prose. The slice's PR cites the runbook line.

### rb-143 — owner views never refill from a dropped connection, and the reconcile is described as dirty-only (rv-20261204t1505z cluster 2; from sr-6b NOTED05E1F)
`touches: client/src/net/connection.ts, client/src/net/connection.runtime.test.ts, client/src/net/store.ts, client/src/net/store.test.ts, .claude/skills/spacetimedb-client/SKILL.md`
`after:` — · source: sr-6b · residual: R-sr-6b-NOTED05E1F
`category: data-integrity · severity: LOW`

type: feature · tier: routine
closes: R-sr-6b-NOTED05E1F, R-sr-6b-NOTE28D488, R-sr-6b-NOTE854814

Measured at `371fa265`:

- `handleDrop` resets the store and marks every owner view dirty, but leaves `current` naming the
  dead build (`client/src/net/connection.ts:380-388`). The batcher reconciles the owner views from
  `current.db` whenever `current` is defined (`client/src/net/connection.ts:269-271`). So a flush
  queued in the drop window rebuilds the views from the dead connection's cache.
- The sr-6b drop tests assert only that the reconciles run on the first batch after a drop
  (`client/src/net/connection.runtime.test.ts:2800-2806`). A fix that reconciles nothing while no
  build is live re-points them, and the slice records that as its own change.
- The cadence claims are false: the store says the reconciles run on EVERY flush
  (`client/src/net/store.ts:786`, `client/src/net/store.ts:1515`), but `viewReconcile.ts` rebuilds
  only dirty views (`client/src/net/viewReconcile.ts:146-147`). The same claim is repeated in
  `store.test.ts` prose and in two assertion messages (`:1060`, `:1095`, `:4253`, `:5023`, `:5171`,
  `:5332`, `:5568`, `:6419`).
- The game skill still places the rebuild in `connection.ts` and lists only a converter and store
  wiring for a new view (`.claude/skills/spacetimedb-client/SKILL.md:63`, `:97-98`). It never names
  the `RECONCILE` entry and `TRY_GROUPS` slot (`client/src/net/viewReconcile.ts:66`, `:123`).
- `connection.ts` is also in rv-20261128t1052z's Cluster 1 and in wr261204-b's `touches:`, so these
  slices run serially.

Criteria:

- **C2.1:** WHEN a batch flushes after a drop and before the next build is live, THE SYSTEM SHALL NOT
  rebuild any owner-view collection from the dropped connection's cache. Each view stays empty, and
  stays marked dirty, until a live build's batch reconciles it.
- **C2.2:** WHEN `store.ts` or `store.test.ts` says how often an owner-view reconcile runs, THE
  SYSTEM's text SHALL say that it runs on a batch where that view is dirty. That means its rows
  changed, or a snapshot, rebuild, reset or handler throw marked every view. No comment or assertion
  message SHALL say it runs on every flush.
- **C2.3:** WHEN the spacetimedb-client skill describes the per-transaction reconcile and what a new
  owner view needs, THE SYSTEM's skill SHALL name `net/viewReconcile.ts`, the dirty-only rebuild, and
  the `RECONCILE` entry and `TRY_GROUPS` slot.

Tests:

- `client/src/net/connection.runtime.test.ts`: a drop, then a queued batch that carries owner-view rows
  in the dead cache, reconciles nothing from it; the next live build's first batch reconciles every
  view. The sr-6b drop tests are re-pointed to match.
- C2.2 and C2.3 are prose. Its reviewer greps `store.ts` and `store.test.ts` for `every flush` and
  `EVERY batcher flush`, and the result must be empty.
