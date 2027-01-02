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

### rb-191 — a token minted for another application is refused on the host's HTTP routes, on every run (from lpg-0 HTTPAUDIENCE, deferred 2026-11-14)
`touches: evals/account-e2e.eval.mjs, client/src/evals/accountE2eDriver.test.ts, docs/local-play.md, docs/spacetimedb-2.16.md, docs/testing-facts.md, docs/refactors/client-shell.md`
`after:` — · source: lpg-0 · residual: R-lpg-0-HTTPAUDIENCE
`category: security-privacy · severity: MED`

type: feature · tier: routine · size: S
closes: R-lpg-0-HTTPAUDIENCE
Evidence: `memory/projects/residual-reviews/rv-20270102t0432z.md` (kept open at its merge); lines are at game `a72eb93e`.

**What is at stake.** The host does not read a token's audience. The module's connect reducer does, and it is the only
check (`server-module/src/accounts.rs`, `audience_allowed`). A player can skip the WebSocket and call a reducer or read
tables with a plain HTTP request, so the refusal has to hold there too. It held when measured by hand on 2.11.0
(`docs/local-play.md:3108-3129`). At the pinned 2.16.1 that token was not sent over HTTP again
(`docs/local-play.md:3157-3162`), and no test in the repository sends it there: `evals/account-e2e.eval.mjs` sends it over
a WebSocket only. A host upgrade that stopped running the connect reducer on those routes would go unseen.

**Design notes**
- `evals/` is closed to new files (`standards/testing-tdd.md`); this extends the live phase of one that stays. No new
  host, build, publish or driver process.
- `runOwnershipPhase` has what is needed: the dev-enforcing database, `mintJwt`, `callReducer`, and an entitled token
  with the right audience whose `join_game` is accepted. Mint one more token that differs from that one in its subject and
  its audience (`WRONG_AUDIENCE`) alone, so that nothing but the audience can be the reason for a refusal.
- Use that database, not the driver's: a right-audience token sent to the driver's provisions a third `account` row, and
  `checkSqlTruth` requires exactly two.
- `sqlTable` reads as the owner through the CLI. The `/sql` request here carries the token under test, so it needs a
  request of its own.
- No product code changes. If a route does not refuse the token, stop: that is a security defect. Report it in the PR
  and park; do not loosen the criterion.

- **rb-191.1:** (R-lpg-0-HTTPAUDIENCE) WHEN a token of the listed issuer, signed with its key and entitled, but minted for
  another audience, is sent to `POST /v1/database/<db>/call/join_game`, THE SYSTEM SHALL answer 403 with the body
  `unrecognized audience`, and the database SHALL hold no `account` row and no `player` row more than before.

- **rb-191.2:** (R-lpg-0-HTTPAUDIENCE) WHEN the same token is sent to `POST /v1/database/<db>/sql` with a query on a
  public table, THE SYSTEM SHALL answer 403 with that body and no row. WHEN the entitled token with the listed audience
  sends the same query to the same database, THE SYSTEM SHALL answer 200.

Documents, in the same PR: `docs/local-play.md` (its two places that say the token was not sent again over HTTP or runs
over a WebSocket only) and the row of `docs/spacetimedb-2.16.md` on the connect reducer say what the run now shows. Two
corrections owed from earlier merges: `docs/testing-facts.md`'s "No rollback" holds for reducers only, since the native
host's procedure transactions restore rows and write counts on `Err` (rb-189 relies on it); and
`docs/refactors/client-shell.md` line 3 calls `main.ts` the entry module, which has been `client/src/entry.ts` since acs-19.

Tests: both criteria in the live phase of `evals/account-e2e.eval.mjs`. The behaviour is expected to hold already, so show
that the check can fail: run it once on a scratch copy whose module accepts any audience, and put that red output in
the PR. If the verdict is a pure function, its cases go in `client/src/evals/accountE2eDriver.test.ts`.
Lenses: `reviewer`.
