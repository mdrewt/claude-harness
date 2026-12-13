# st-18 plan (type: docs, routine)

Base: origin/master 814b8ada. Range: docs/DECISIONS.md lines 941-1488, twelve entries:
Accounts/guest claim; Starter marker; Player tag; Account deletion and export; One engine;
Dev-only reducers; Lockstep; `unstable` feature; Own host ABI; Schema additive; Module
publishes protocol numbers; Client checks protocol numbers; Observability.
(13 headings: Observability is the 13th.)

Entries left for another open slice: none. Checked: lpw-23 (#900), lpw-25 (#875), lpw-32 (#903),
lpw-34 (#870), lpw-3 (#829) all merged; lpw-33 is reserved/blocked and names no entry; lpw-37
rewrites "Ownership is enforced…" (outside range).

Method (st-17 precedent #902): titles unchanged (code cites them); Decision states the claim in
prose; Why and Rules out keep every held clause or the PR names its removal; mechanics
(functions, tables, files, tests, constants) -> ARCHITECTURE.md (Accounts lifecycle;
Layout; Lifecycle; Battles, trades and the rest; Schema and privacy model; Observability;
Verification layout; Working with SpacetimeDB); one pointer line per entry; second pointers
to other entries replaced by words; reasons naming a test/file/baseline/hash rewritten.
Measurements: `unstable` byte delta (lpw-34) -> docs/spacetimedb-2.16.md if it holds it, else
one dated sentence.

Known stale facts found in planning: "four procedures" vs unstable's "three account checks"
(ALLOWED_PROCEDURES has four, host_account_check added by lpw-43); 25 require_not_deleting
call sites (28 now) -> drop the count.

Gates: both MANUAL, reviewer answers Q1/Q2/Q3 per entry in gates/st-18.review.md.
Lenses: reviewer (two passes if pass 1 finds blockers). No tester (type: docs).
Gate: just ci.
