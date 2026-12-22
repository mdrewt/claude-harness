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

### rb-169 — a browser page clears every reconnect token earlier builds left on the device (rv-20261222t0001z cluster 2; from lpw-24 NOTE42964F)
`touches: client/src/net/authToken.ts, client/src/net/authToken.test.ts, client/src/net/hostAccess.ts, client/src/net/hostAccess.test.ts, client/src/net/connection.ts, ARCHITECTURE.md`
`after:` — · source: lpw-24 · residual: R-lpw-24-NOTE42964F
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-24-NOTE42964F

Measured at `c16a1d41`:

- `forgetDeviceToken` (`client/src/net/authToken.ts:148`) removes the one key of its own target
  from `localStorage`. `connect()` calls it only for a `local` or `private` target kept per tab
  (`client/src/net/connection.ts:322`), which happens only outside the desktop shell
  (`client/src/net/authToken.ts:127-131`). Tokens that earlier builds left under other targets'
  keys (another world on the same origin, another spelling of the same uri) stay on a shared
  computer until that target is opened again.
- A token key is `mr.authToken.v1|<uri>|<db>` (`client/src/net/hostAccess.ts:79`). The kind marker
  uses its own prefix, `mr.authKind.v1`, chosen so neither prefix is a prefix of the other
  (`client/src/net/authToken.ts:270`).
- `storageMethod` (`client/src/net/hostAccess.ts:17`) exposes only `getItem`, `setItem` and
  `removeItem`, so listing the area's keys needs a new narrowed accessor there.
- In the desktop shell a `local` or `private` world keeps its token on the device, so the sweep must
  not run there: it would sign the player out of every other world.
- The test that pins "exactly this target's key and nothing else"
  (`client/src/net/authToken.test.ts:1475`, lpw-24.6) is reworded to the new criterion.
- `ARCHITECTURE.md:1836-1838` describes the one-key removal.

Criteria:

- **C2.1:** WHEN `connect()` runs for a `local` or `private` target whose token is kept per tab,
  THE SYSTEM SHALL remove from the origin's `localStorage`, once before its first build, every key
  that begins with `mr.authToken.v1|`, and no other key. It SHALL never read a token while doing so,
  SHALL return quietly when the area is blocked or missing, and in the desktop shell SHALL remove
  no key.

Tests:

- `client/src/net/authToken.test.ts`: with three `mr.authToken.v1|` keys (this target's, another
  db's, another uri's), an `mr.authKind.v1|` key and an unrelated key in `localStorage`, the sweep
  removes the three token keys only, reads no value and writes nothing. With the area blocked or
  missing, it returns quietly.
- `client/src/net/hostAccess.test.ts`: the new key-listing accessor is `undefined` for a missing or
  throwing area.
- `client/src/net/connection.runtime.test.ts` or `authToken.test.ts`: a desktop connect to a
  `local` world leaves another world's device token in place.

### rb-168 — the schema evals refuse a consolidation marker whose consolidation has already merged (rv-20261222t0001z cluster 1; from wr261204-r NOTEED9AA4)
`touches: evals/battle-schema-snapshot.eval.mjs, evals/spacetime-type-snapshot.eval.mjs, ARCHITECTURE.md`
`after:` — · source: wr261204-r · residual: R-wr261204-r-NOTEED9AA4
`category: data-integrity · severity: MED`

type: feature · tier: routine · size: S
closes: R-wr261204-r-NOTEED9AA4

Measured at `c16a1d41`:

- `DECLARED_CONSOLIDATIONS` (`evals/battle-schema-snapshot.eval.mjs:247`) lists `lpw-32` (#903) and
  `wr261204-r` (#957), and nothing ever drops an id from it.
- `consolidationOf` (`evals/battle-schema-snapshot.eval.mjs:257-260`) returns the marker whenever it
  is declared and differs from the merge-base copy's marker. Once a consolidation merges, the next
  schema change drops the key, so master's copy no longer holds it. A later branch that writes
  `consolidation: 'lpw-32'` back into a baseline then skips the append-only comparison again, and
  can drop or reorder a column unchecked.
- `mergeBaseViolations` (`evals/battle-schema-snapshot.eval.mjs:266`) already reads the merge-base
  baseline through `prevBaseline` (`evals/battle-schema-snapshot.eval.mjs:297`).
  `evals/spacetime-type-snapshot.eval.mjs:16-17` imports `consolidationOf` and calls it at
  `evals/spacetime-type-snapshot.eval.mjs:298`, so both evals change together.
- The eval's own checks live in `selfTeeth` (`evals/battle-schema-snapshot.eval.mjs:311`), with
  fixtures marked `lpw-32` (`evals/battle-schema-snapshot.eval.mjs:469-470`).
- The rule is stated at `ARCHITECTURE.md:1329-1333`.
- The `manual_migration` skip (`evals/battle-schema-snapshot.eval.mjs:214`) is a per-table note a
  migration slice writes on purpose. The row names it but proposes no change to it, so it is out of
  this cluster.

Criteria:

- **C1.1:** WHEN a working baseline's `consolidation` marker names an id that the merge-base copy
  of the eval's `DECLARED_CONSOLIDATIONS` already lists, THE SYSTEM SHALL run the merge-base
  comparison as for an unmarked baseline and report the marker as spent, in both schema evals. A
  marker that this branch newly adds to the list SHALL still skip the comparison.

Tests:

- `evals/battle-schema-snapshot.eval.mjs` `selfTeeth`: a baseline marked `lpw-32` against a
  merge-base whose list already holds `lpw-32` reports the dropped column and the spent marker. A
  marker added to the list on the branch still skips the comparison. The existing `lpw-32` fixtures
  are reworded to an id the merge-base list does not hold. `just eval` stays green on master.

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
