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

### rb-165 — the release and CI checks look at what they claim to (rv-20261213t1116z cluster 2; from lpw-37 NOTE06009C)
`touches: justfile, justfile.test.mjs, evals/client-surface-privacy.eval.mjs, ARCHITECTURE.md, docs/local-play.md`
`after:` — · source: lpw-37 · residual: R-lpw-37-NOTE06009C
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-37-NOTE06009C, R-wr261127-a-NOTE5623D1, R-lpw-43-NOTE4D9A1A

Measured at `38920c20`:

- `module-definition` (`justfile:293`, in `just ci` at `justfile:14`, and run by CI at
  `.github/workflows/ci.yml:80`) builds the no-feature module and reads only its definition.
  `module-profile` (`justfile:162`) already prints an artefact's `profile=` and
  `enforces_ownership=` lines from its `mr_build_profile` section. `release-module` already checks
  its artefact's profile, but nothing checks the profile of the no-feature build in the real tree.
  `justfile.test.mjs` runs `module-definition` end to end over hand-made artefacts
  (`justfile.test.mjs:1043`).
- The `official_build` tests compile only under `official` without `world`
  (`server-module/src/world_binding_tests.rs:2758`). `test` (`justfile:32-48`), which CI runs as
  `just test` (`.github/workflows/ci.yml:51`), runs the `open_join`, `dev_reducers`,
  `load_test_zones` and `dev_issuers` sets only. `ARCHITECTURE.md:968-971` gives the command that
  runs them and says that no run of `just ci` includes it.
- `HIDDEN_TYPES` (`evals/client-surface-privacy.eval.mjs:81`) lists neither `WorldEgress` nor
  `HostCheckSchedule`, the two private row types lpw-43 added. The module's own tests already prove
  both tables private.
- `docs/local-play.md:592` describes what `just ci` checks of the no-feature build.

Criteria:

- **C2.1:** WHEN `just module-definition` builds the no-feature module, THE SYSTEM SHALL refuse an
  artefact whose build profile is not `profile=default` with `enforces_ownership=true`, naming the
  profile it found, and SHALL pass master's build as it does today.
- **C2.2:** WHEN `just test` runs, THE SYSTEM SHALL also run the `official_build` tests of
  `server-module/src/world_binding_tests.rs` on a build with only the `official` feature.
- **C2.3:** WHEN the client-surface privacy eval runs, THE SYSTEM SHALL treat `WorldEgress` and
  `HostCheckSchedule` as hidden types, so that a binding exposing either fails the eval.

Tests:

- `justfile.test.mjs`: `module-definition` over an artefact whose `mr_build_profile` says
  `profile=open_join` or `enforces_ownership=false` exits non-zero and names the profile. Over a
  default-profile artefact it passes.
- C2.2 adds no test over the recipe's text (a source-text scan protects no category,
  `standards/testing-tdd.md`): `just test`'s own output names the `official_build` tests it ran, and
  the review reads the recipe diff.
- `evals/client-surface-privacy.eval.mjs`: `just eval` stays green with both names in
  `HIDDEN_TYPES`, and a fixture binding that names `WorldEgress` from a public surface makes the
  eval fail.
