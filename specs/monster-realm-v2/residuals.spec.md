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

### rb-194 — a start whose telling of names fails leaves a dns: or ip: name listed (from lpw-49 NOTE18E910, deferred 2026-12-26)
`touches: desktop/electron/src/acme.ts, desktop/electron/src/acme.test.ts, desktop/electron/src/server.ts, desktop/electron/src/server.test.ts, desktop/e2e/acme.spec.ts, docs/hosting.md, docs/local-play.md, docs/DECISIONS.md`
`after:` — · source: lpw-49 · residual: R-lpw-49-NOTE18E910
`category: security-privacy · severity: LOW`

type: feature · tier: routine · size: S
closes: R-lpw-49-NOTE18E910, R-lpw-49-NOTE311899, R-lpw-49-NOTEA4D96B, R-lpw-48-NOTE0A86E9, R-ci-fix-20261226T1710-NOTE47DC19, R-ci-fix-20261226T1710-NOTE364348
Evidence: read at game `2ff5fe8b`; lines are at that commit.

**What is at stake.** Six small faults in how the standalone server looks after its certificate and the names its world
lists. None has been seen in play; each was found in review.
- A world whose names could not be told at a start opens with a warning and is never told again while it runs, unless a
  certifier runs beside it (`server.ts`, the `named(issued?.named === true)` call). A start without `--domain` or
  `--public-address` after a run with one can so go on listing a `dns:` or `ip:` name with no certificate behind it.
- A start whose new certificate cannot be written to `tls/acme/` is refused (`acme.ts` `keepIssued`, called by `started`),
  though a renewal in the same state serves it. A server restarted in a loop spends a certificate each time, of the 5
  that Let's Encrypt gives one name in 7 days.
- `dnsNamesOf` splits Node's subjectAltName text on `, ` and heeds no quoting, and a domain's leaf whose dates cannot be
  read is neither expired nor ever due (`certificateRefusal`; an address's leaf is refused for that).
- A clock ahead by just under two thirds of a certificate's life makes each new one fall due soon after it is issued: an
  order an hour, with no warning. Only one due already when asked for is held back (`dueWhenAsked`).
- The expiry warning says the world no longer lists the name before the world has answered (`wake`).
- `stop()` does not wait for a wake's write of the record (`settleClock`, awaited by the wake alone).

**Design notes**
- .1: keep the world open and try again; do not refuse the start. Where a certifier runs, its wakes already tell the world
  again within `WAKE_MAX_MS`: do not add a second teller beside it. `nameWorld` (`worlds.ts`) needs no change: it drops
  `tls/named` before it calls the host when a further name may be listed, so a second call is sent.
- .2: serve it as `renew` does, with the same warning. An unwritten certificate is still lost at the next start, and the
  15 minutes between the asks of starts stay. Dropping the kept certificate when the domain, address or authority changes
  is documented behaviour and stays.
- .3: `X509Certificate.checkHost` with wildcards and the common name switched off reads the names as the address arm's
  `checkIP` does.
- .4: one rule for both: due already, or due within a tenth of its life, when it was asked for. The wait and the warning are
  those `dueWhenAsked` gives today; say in the warning what is true of both. A certificate issued under a right clock has
  two thirds of its life before it is due, so the e2e's short ones are not caught by it.
- .5: two lines: the expiry at once, and that the world no longer lists the name once the world has answered.
  `acme.spec.ts:1714` and `acme.test.ts:3649` pin today's one line; they change with it.

- **rb-194.1:** WHEN a start could not tell the world its names and no certifier runs, THE SYSTEM SHALL tell it again at
  least once a minute until the world has answered, and not after `stop` or `abort`, which SHALL leave no timer.

- **rb-194.2:** WHEN an order of a start gives a certificate that can be served and `cert.pem` or the record cannot be
  written, THE SYSTEM SHALL warn and serve that certificate instead of refusing the start.

- **rb-194.3:** THE SYSTEM SHALL refuse as not for the domain a leaf with no DNS name equal to it, also when the text of
  another name holds `, DNS:<domain>`, and SHALL refuse a leaf for a domain whose dates cannot be read or end before they
  begin.

- **rb-194.4:** WHEN a certificate falls due within a tenth of its life of the time it was asked for, THE SYSTEM SHALL
  warn once that the clock may be wrong and place the next order no sooner than for one that was due when asked for.

- **rb-194.5:** WHEN the certificate held expires, THE SYSTEM SHALL say once that it has expired and is still served, and
  SHALL say that the world no longer lists the name only after the world has answered that telling without an error.

- **rb-194.6:** WHEN `stop()` is called while a wake is writing the record, THE SYSTEM SHALL resolve it only after that write
  has settled.

Documents, in the same PR: `docs/hosting.md` ("Renewal", "When it fails", the clock sentence under "A certificate for a
public address"), the two certificate entries of `docs/DECISIONS.md` (the spacing; "Not defended" says an unwritten
certificate is asked for again and a fast clock renews too often), and `docs/local-play.md` only where a line becomes false.

Tests: unit tests in `acme.test.ts` (.2 to .6) and `server.test.ts` (.1) over the rigs there, each failing before the fix.
.3 needs a made-up leaf: reuse the test file's own certificate writer. The e2e change is the pinned expiry line alone; run
`just desktop-e2e electron e2e/acme.spec.ts` once.
Lenses: `reviewer`, `red-team`.
