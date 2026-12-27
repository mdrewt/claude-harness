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

### rb-174 — a player in a battle cannot open or complete a trade (rv-20261226t1139z cluster 1; from wr261204-j NOTE8D5F7E)
`touches: server-module/src/trading_session.rs, server-module/src/trading_session_tests.rs, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` [rb-171] · source: wr261204-j · residual: R-wr261204-j-NOTE8D5F7E
`category: gameplay · severity: MED`

type: feature · tier: routine · size: S
closes: R-wr261204-j-NOTE8D5F7E, R-wr261225-b-NOTE658E57

Measured at `dc66a3ea`:

- The rule at a battle's end reads the party as stored: a player with one conscious party monster is
  not whited out (`server-module/src/raising.rs:473-486`). A traded monster arrives in the lowest free
  party slot (`server-module/src/trading_session.rs:1247-1267`). So a trade that completes during the
  receiver's battle can put a healthy monster into the party, and the lost battle costs nothing.
- **Two honest clients can reach it,** and a host test at this commit showed it: B's confirm put a
  healthy monster into the party of A, who was in a battle, and A was not whited out. A offers items and confirms, then starts a wild battle. B's
  confirm completes the trade. The client refuses every trade command only for the player who is in
  the battle (`client/src/ui/battlePolicy.ts:96-100`), and B is not.
- The server asks about battles only for each offered monster
  (`server-module/src/trading_session.rs:915`). `open_trade_session` never asks at all
  (`server-module/src/trading_session.rs:967-989`).
- `guards::is_in_ongoing_battle` answers for a player in either role, wild or PvP
  (`server-module/src/guards.rs:695`). Buying and selling already use it
  (`server-module/src/economy.rs:204`, `server-module/src/economy.rs:292`).
- **The partner's battle stays private.** Opening reads nothing of the partner's account, wallet,
  monsters or sessions (`server-module/src/trading_session.rs:964-965`), and a test holds it to that
  with a partner who is in a battle (`server-module/src/trading_session_tests.rs:1840-1842`). So
  opening checks the caller only.
- **A confirm already has a way to fail for the other side:** it clears that side's confirm, records the
  caller's, logs the reason and answers Ok (`server-module/src/trading_session.rs:1153-1168`). A
  battle on the other side is one more reason for that path.
- **Tried in a scratch copy:** a check in `open_trade_session`, one in `confirm_trade_session` after
  the caller's own side check, and one for the other side before the swap. All 2,018 module tests
  still pass, so no existing test changes. The place after the own side check
  (`server-module/src/trading_session.rs:1136-1138`) keeps the answer "monster in battle" for an
  offered monster that is fighting (`ts2_execute_rechecks_battle_both_sides`,
  `server-module/src/trading_session_tests.rs:3676`).
- **The drift reset stays first.** When an offered monster has changed since it was reviewed, a confirm
  refreshes the cards, clears both confirms and answers Ok
  (`server-module/src/trading_session.rs:1129-1134`). It runs before the new check, moves no asset
  and needs no exception for a battle.
- Setting an offer and cancelling stay allowed in a battle: neither moves an asset.
- Text to amend: the two reducers' ordered lists (`server-module/src/trading_session.rs:957-965`,
  `server-module/src/trading_session.rs:1074-1092`), the Trade sessions item (`ARCHITECTURE.md:566`)
  and the DECISIONS entry on trade sessions (`docs/DECISIONS.md:1240`).
- `after: [rb-171]`: it changed both `trading_session` files and is built (monster-realm#1143).
  `open_trade_session` now judges range before `"moving"`, and the line numbers here are those
  before it: find each place by symbol.

EARS:
- **C1.1** WHEN a player in an ongoing battle calls `open_trade_session` or `confirm_trade_session`,
  THE SYSTEM SHALL refuse the call and write nothing, except that a confirm over a changed monster
  resets the session as it does now; WHEN the caller is in no battle and the partner
  is in one, THE SYSTEM SHALL open the session and tell the caller nothing of the battle; and WHEN a
  confirm would complete the trade while the other side is in an ongoing battle, THE SYSTEM SHALL
  move nothing, clear the other side's confirm, record the caller's, log the reason and answer Ok.
  Tests, each for a wild battle and for a PvP battle in either role:
  - a caller in a battle: opening and confirming are refused, and every row is unchanged;
  - a caller in a battle confirming over a changed monster: Ok, both confirms cleared, nothing moved;
  - a partner in a battle: opening gives the same answer and rows as without the battle;
  - the other side confirmed an offer of items only and is in a battle: the completing confirm answers
    Ok, moves nothing and clears only that side's confirm;
  - the same trade completes once the battle is over and both sides confirm.
Tests: `server-module/src/trading_session_tests.rs`. Lenses: `reducer-security-auditor`.
