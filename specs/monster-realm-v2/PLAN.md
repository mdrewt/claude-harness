# Monster Realm v2 — Plan

> **Status (2026-10-24):** the game is BUILT through its launch-adjacent milestones. Phases A–D
> (M0–M17.5, the playtest replan, and M20–M24) are closed; the console-controls redesign and
> client-coverage milestones are merged. **Playtest-3 returned PASS WITH CHANGES**
> (`playtest-feedback-2026-10.md`, episode pt3-2026-10: 186 ledger items, dispositioned
> 2026-10-24) and reshaped this queue: a quickfix wave first, then the tactical-combat overhaul
> (the operator's top priority), then the remaining feedback milestones. **All seven Playtest-3
> decision batches were ANSWERED 2026-10-24** (monster-realm #583–#588 + harness #160; verbatim
> answers under `memory/projects/decisions/`, rulings folded into each spec): battle cutover is
> BIG-BANG (wild+PvP at once) with the operator's new action-queue/idle-clock mechanic; next
> playtest = ONE strict §10 gate after everything; recruit pays nothing; trade/UI/econ/identity
> recommendations accepted with small additions. Still open: the two 2026-10-15 corrective
> milestones (queued first), the M25 security sign-off (blocked), controller support before
> launch, and residual fill-work.
> This file describes only what is true and open today. A closed milestone's spec is deleted once
> its lasting decisions are recorded (the game repo's `docs/DECISIONS.md`; the harness's for loop
> tooling); git history holds the rest. §Built names what the closed milestone ids refer to.

## What this is

A cozy 2D monster-taming game played three ways — a single-player world, a private server for
friends, or the one official server (`game-design.md` §14; the same module, rules and client in all
three): a pure deterministic Rust `game-core` shared by the SpacetimeDB `server-module` and the wasm
client-prediction layer, a PixiJS/TS client, and a headless sim harness. Design intent: `game-design.md` (as amended by the essence-graph redesign —
fusion was replaced by catalyst evolution; the Bond stat was retired). The spine, determinism
rules, privacy model, and all live decisions are the game repo's own docs: `ARCHITECTURE.md` and
`docs/DECISIONS.md` (title-keyed, supersede-in-place — the single decision log).

- Per-slice `touches:` + EARS criteria live in each milestone's `M*.spec.md`, never here.
- §9 lines are one-line summaries + status only.
- Verification doctrine: `standards/testing-tdd.md` (harness-wide SSOT). No eval-script gates,
  no coverage/mutation thresholds (except the grandfathered mutation config: game-core zero-miss
  nightly, server zero-miss on a pull request's changed lines — that project decision stands), no
  proof-of-teeth ceremony.
- The standing residual file is `residuals.spec.md` (open items only; 29 sections as of
  2026-10-15 — the 25 triage survivors plus 4 LOW rows the 21r-a run disclosed; 0 HIGH/CRITICAL
  among its sections, but ONE HIGH ledger row is open:
  R-ci-fix-20261002T0901Z-RAISINGVIEWREBUILD (ux-a11y; verified fixed by ctl-7b GAME #550,
  operator ACCEPTED the fixed disposition 2026-10-24 by closing issue monster-realm#580 without
  comment — row closable in the acceptance ledger). The HIGH S-overlay-anchor
  item lived only in an archived catalogue and was delivered by the console-controls slices
  ctl-7a/ctl-7b, GAME #549/#550). Residuals
  fill idle capacity and never preempt this roadmap; triage-carried rows are scheduled by hand
  (mr-gates promote is closed to follow-up chains).

## §9 Roadmap (build order — first unfinished, non-`blocked:` item wins)
1. **M-account-service** (`M-account-service.spec.md`, authored 2026-11-16, 12 `acs-` slices in
   two phases): **every player must own the game on Steam, for now** (operator, 2026-11-16),
   browser players included, in every way to play. Our own small OIDC issuer (`oidc-provider`).
   **Phase 1 (acs-1 to acs-7), now:** the dev and test service (email-and-password sign-in, a
   per-account entitlement flag, the per-world attestation route, which acs-14's ticket has since
   replaced) on `localhost:4455` and at
   `auth.monster-realm.spookyowltech.com` (acs-5 `blocked:operator-dev-host`), the module's trusted
   issuers per build and its ownership rule in `join_game`, and the client's sign-in screen.
   **Phase 2 (acs-8 to acs-12):** Steam ticket and Steam OpenID sign-in, the `CheckAppOwnership`
   rule, production deployment and the shell's Steam sign-in. acs-8, acs-9, acs-10 and acs-12 build
   now against App ID 480 in the dev profiles (operator, 2026-11-23: the Steamworks account exists,
   and Valve's identity check takes about four weeks), with acs-12 following the shell (lpw-11).
   acs-11, production, is `blocked:operator-steamworks` until the operator supplies the game's
   own app id and publisher key. **Nothing here is open to
   build now**: acs-5 and acs-11 wait on the operator (a browser's sign-in at a friends server, open
   or with a password, is built: acs-16 to acs-19). A world under `Allowlist` waits
   until a host can open one (`R-lpw-19-BUILD`). **Early access is gated on it** (every world checks its players' accounts with it).
2. **M25 Security audit & launch sign-off** (`M25-security-audit.spec.md`, respecced 2026-09;
   S0 done) — `blocked:checkpoint-2-ratification`: S2 changes a frozen schema and waits for the
   operator's ratification at the harness-revision Checkpoint 2, which lifts this block. S1 is
   done: the legacy trade offer and its reducers are gone (`ts-4`, lpw-51), and the spec names the
   session tests that meet its criteria.
   **Opening the official server is gated on its completion.**
3. **M-battle-tactics depth** (unspecced) — `blocked:playtest-4-read`: the operator-deferred tactical
   features, specced after the Playtest-4 read. Obstacles/cover blocking movement and ranged/AoE
   (pt3-2026-10-138; the `blocks_los` tile column and LoS(blockers) signature are already in place),
   tile elevation with attack bonuses (-139; `elevation` column, default 0), line/cone AoE (-141;
   reserved `Line`/`Cone` shape variants), and the depth re-enable waves (D583.1, each re-running
   the Playtest-4 gates): D1 entry abilities on deploy + 4-AP Swap/reserve, D2 weather/field
   (upkeep slot 3), D3 signature wave + one 2×2-footprint line. Design SSOT:
   `M-battle-tactics-design.md`. Hold Y already clears a READY plan (M-gamepad); a distinct
   tap-vs-hold B (a tap undoes during playback, only a hold skips) comes here; until then B skips
   at the press, from every source.
4. **Residual fill-work** (`residuals.spec.md`): MED items first when a fan-out slot is idle. A
   row a pt3 milestone absorbs is marked in its spec.
5. **Structural work** (`structure.spec.md`, standing): open `type: refactor` slices
   (`standards/spec-driven.md` §Refactor slices). The supervisor's structural share schedules it
   ahead of this position; when no earlier item has a launchable slice, its slices launch in
   file order. Its `type: design` slices decide internal-design questions; those are not operator
   decisions. An empty file is a finished item once no plan file under the game's
   `docs/refactors/` lists an extraction still to make. With no section open and a plan file
   listing extractions, the tick's action is to section the next three.
6. **⛩ Closed beta** (operator, 2026-11-23) — `blocked:operator-closed-beta`: an operator release
   step, not a milestone. It has no spec, nothing in it launches, and no spec is authored for it. It
   relies on every item above it: M-account-service (acs-11 gives it the game's own
   Steam app), M25, M-battle-tactics depth, the residual fill-work and the structural work.
   It also relies on M-local-play and M21b-3 (§Built). Invited
   players play the Steam build on the game's own app. The block lifts when the operator records the
   closed beta as shipped; that is also the lifting event for M-steam-features's
   `blocked:closed-beta-release`.
7. **M-steam-features** (`M-steam-features.spec.md`, sketch, 2026-11-23) —
   `blocked:closed-beta-release`. Steam lobbies and invites, P2P networking over Steam's relay, and
   achievements, in the desktop shell (operator, 2026-11-23: after the closed beta, before early
   access). Elaborated via `milestone-loop-prompt.md` once the closed beta has shipped. Its P2P
   question (can a Steam relay carry the client's SpacetimeDB connection?) opens with a
   `type: design` slice. **Early access is gated on it.**
8. **M19 Guilds/chat/social** (`M19-social.spec.md`, sketch) — `blocked:early-access-release`
   (operator, 2026-11-23: deferred until after early access, with M18). Its friend requests and
   chat show players through the tag helpers M-identity-handles built (`formatTag` and
   `taggedName` in the game's `client/src/ui/playerTag.ts`); the player's own tag on the Profile
   screen is built (M-local-play `lpw-40`; operator, 2026-11-23). Ordered AHEAD of M18 —
   operator-CONFIRMED (#588 D4, 2026-10-24). M23's social a11y retrofit scope un-defers with it.
9. **M18 Co-op raids** (`M18-coop-raids.spec.md`, sketch) — `blocked:early-access-release`
   (operator, 2026-11-23: deferred until after early access, with M19). The playtest-3
   read did NOT confirm it as next content; its 1v1 "additive resolve_coop_turn" premise dies
   with the tactical overhaul. Re-sketch on the tactical engine (M-battle-tactics P2 is built; tactical sides natively support
   allies).
10. **M-modding** (`M-modding.spec.md`, sketch) — `blocked:early-access-release`: host-moddable
   private worlds, part of the official release. Until it opens, its standing constraint binds
   every slice: content is loaded data, one seam per kind of extension, no content id named in
   rules or views.

Milestone specs for the items through M-battle-tactics depth, and for M-modding, are sketches or
ceremony-pending where marked: elaborate via `milestone-loop-prompt.md` when reached, against the CURRENT game repo. ⛩ **Playtest-4 gate** is DECIDED (#583 D5, 2026-10-24 — strict §10, alternative A):
ONE gate after every coverage milestone closes. No interim playtest.

## Gates and constraints (live)

- **Release order** (operator, 2026-11-12; `game-design.md` §14; the closed beta added 2026-11-23):
  a closed beta (invited players, on the game's own Steam app) → early access = the Steam build
  with single-player worlds and friends hosting → the official server opens → official release adds
  modding. The closed beta (operator, 2026-11-23) comes after §9's structural work and relies on every
  §9 item before it and on M-local-play and M21b-3 (§Built). M-steam-features (`blocked:closed-beta-release`, lifted
  when the operator records the closed beta as shipped) builds between the closed beta and early access. M19 and
  M18 rely on early access (`blocked:early-access-release`) and come after the closed beta and
  before modding. **Early access** is gated on M-account-service (every player must own the game on Steam, operator
  2026-11-16) and on M-steam-features (operator, 2026-11-23), both open. What else it is gated on is
  built (§Built): M-local-play, M-gamepad (operator, 2026-10-01 and 2026-11-13), and the second
  schema consolidation, `lpw-33` (the attestation binding) and `lpw-51` (the legacy trade offer).
  `acs-15` removed the account service's half of the attestation (monster-realm#1189). One ruling
  is revisited first: counting a trailing added column as a protocol break (monster-realm#873; the
  game's DECISIONS.md, "The module publishes its protocol numbers…").
  **Opening the official server** is gated on M25 completion (human sign-off checklist,
  operator-approved) and on M-scale-readiness's 1,000-client run of record meeting the
  official-server budgets (the milestone is built; the run is residual
  `R-close-M-scale-readiness-X8`).
- **Three ways to play, one codebase** (`game-design.md` §14): every slice must work with one player
  and nobody else online, must not assume we operate the server (no fixed server address, no
  hand-run upgrade step, no telemetry leaving the machine without consent), and must hold at the
  official server's population. Client code is shared across shells, never forked. The
  `M-modding.spec.md` standing constraint binds now.
- **Playtest-4 includes a single-player pass:** one player, nobody else online, from a new world to
  the end of the available content, checked against the solo rule in `game-design.md` §14.
- **Playtest-3** completed (PASS WITH CHANGES, 2026-10). **Playtest-4** = strict §10: ONE gate
  after all coverage milestones close (operator ruling 2026-10-24, #583 D5 — no interim gate).
- **No row filter (RLS) is used.** Privacy is enforced by the private-table + owner-scoped-view
  pattern (DECISIONS.md "Table privacy"). SpacetimeDB 2.16.1 does enforce a one-table filter (the game's
  `docs/spacetimedb-2.16.md`); some specs here still say it does not. The check of the built module refuses one.
- Frozen surfaces: `client/src/module_bindings/` is generated-only (game repo AGENTS.md) and
  schema changes are additive-only (DECISIONS.md "Schema changes are additive"); any schema
  change needs bindings regen + a publish-over-data proof (docs/debloat/REPORT.md §maintainer).
- Toolchain: SpacetimeDB 2.16.1 CLI/host + 2.16.1 module crate; 2.x syntax
  (`#[table(accessor = x)]`, `ctx.sender()`); upgrade runbook in the game repo's
  `docs/runbooks/spacetimedb-upgrade.md`.

## §Built (what the closed milestone ids name)

Open specs and code comments name closed milestones by id. The record of a closed milestone is
the code plus the game repo's `ARCHITECTURE.md` and `docs/DECISIONS.md`.

- Core loop: **M0** foundation · **M1** movement · **M2** server module · **M3** client
  prediction · **M4** frontend · **M5** integration/e2e · **M6** monsters & individuality ·
  **M7** battles · **M8** encounters/recruit · **M8.9** server-module modularization · **M9**
  raising · **M10** evolution (fusion since replaced by catalyst evolution) · **M11** authored
  world · **M12** NPCs/dialogue/quests · **M13** economy · **M14** deeper battle · **M15**
  trading · **M16** PvP · **M17** ranked ladder.
- Platform & compliance: **M20** observability/performance · **M21** accounts/auth (Steam login
  is M-account-service's `acs-12`; Steam in the desktop shell is M21b-3, below) · **M22**
  privacy/deletion/export · **M23** accessibility · **M24** i18n (en/fr) · **M25 S0** threat-model
  consolidation.
- Client: **M-postgate-console-controls** (`ctl-*`; the virtual-button controls — one binding
  table, the context stack, D-pad screens, face-to-face interaction, remapping, the generated
  hint bar, pointer and touch; design SSOT `console-controls-design.md`) · **M-postgate-client-coverage**
  (`pgcc-*`; decisions that sat inline in the game client's `main.ts`, as tested pure cores under
  `client/src/ui/`: the one outcome line of a care, shop or rename call in `careAction.ts`, the
  battle and ranked event latches in `battleEmitModel.ts`, the bait list in `battleModel.ts`, and
  what a To Party request sends, the first free slot or a party-full refusal, in `boxModel.ts`) ·
  **M-pre-playtest-polish** · **M-ui-foundation** (`wf-1`, `uif-*`; the shared menu kit — tokens,
  one scale authority, TabBar/ContextSheet/EmptyState/RowCard, four feedback channels — and the
  flattened menu IA; design SSOT `M-ui-foundation-wireframes.md`) · **M-gamepad** (`gp-*`; a
  controller as one more source of the virtual-button edges: every polled pad's buttons, and a
  standard-mapping pad's left stick as the D-pad, pad defaults with LT for Party and RT for the Bag, pad
  remapping in Controls saved as a `pad` key of the same `mr.controls` record, Xbox-layout pad
  glyphs on the hint bar and interaction chip by the last-used source, and the router's hold
  edge, so Hold Y clears a READY tactical plan while B keeps its press-time skip; the game's
  `docs/DECISIONS.md` "A hold gesture is a router edge: the top frame lists its hold-capable
  buttons") · **M-world-art-pass** (`wap-*`;
  the provenance art registry and style guide, the ten-class terrain kit and renderer, the hero
  atlas, data-drawn landmarks and warps, the two larger zones, and the `pixi-filters` world post
  stack — off in the live game; style SSOT the game's `docs/art/style-guide.md`).
- Combat: **M-battle-tactics** (`bt-*`; the tile-grid tactical battle engine, wild and PvP, and
  the big-bang cutover that removed the 1v1 system; design SSOT `M-battle-tactics-design.md`).
- Trading: **M-trade-sessions** (`ts-*`; trade sessions opened face to face — each side edits its
  own offer, confirms the revision it reviewed, locks its assets at confirm, and the last confirm
  executes — with auto-cancel, the older propose path since removed (`lpw-51`), and server range
  checks on trades, challenges, shops and heals; the `ts-6` sweep triaged every open residual and
  fixed the survivors).
- Local play: **M-local-play** (`lpg-*`, `lpw-*`; `lpw-28` and `lpw-31` were never used). The same
  module, rules and client run as a single-player world, a world opened to friends and a standalone
  server. The connection target is a run-time shell document whose kind keeps account sign-in to
  servers we operate, and telemetry to them and to a single-player world whose player turned it on.
  The Electron app creates, opens, upgrades (from a copy it can go back to) and deletes worlds, runs
  the bundled host behind a gate that is its only door, and opens a world to friends under the
  world's own certificate, which the invite names and the joining app pins, and a password the gate
  checks. The Tauri app joins a world by address and stays as the compared alternative
  (monster-realm#1085). The server package does the same hosting with no window, and certifies a
  domain or a public IPv4 address by ACME (run against Pebble, a test authority, only; for an
  address, with its validation switched off). A world checks each player's account itself, by a one-use
  ticket at first contact and a handle after it, keeps one character per account and, on a build
  that enforces ownership, refuses a caller who is not entitled in every gameplay reducer. Under it:
  protocol numbers with a contract test that fails a change an older client cannot read, a solo
  audit of the content, SpacetimeDB 2.16.1 with the native test host, mutation gating on a pull
  request's changed server lines, tactical content in the rows it describes, and two schema
  consolidations. Open, as residuals: a browser cannot join a friends server that enforces ownership
  (`R-lpw-19-BUILD`; since acs-18 it can sign in at an open one and at one with a password; `Allowlist` is left), no packaged Electron app carries the host binary (`R-lpw-12-NOTEB66D79`), and
  an NPC's step is written twice (`R-lpw-26-NOTE575048`). The desktop flows are proved end to end on
  Linux only, in separate specs: no run went from a clean install to a friend's visit in one flow,
  and none has had a world redeem a ticket the desktop app got. The records are the game's
  `docs/local-play.md`, `docs/hosting.md` and `docs/refactors/account-checks.md`, and its
  `docs/DECISIONS.md` "The connection target is run-time configuration: a shell document set before
  the client module runs", "The desktop shell is Electron; a preload script hands the client its
  connection", "The host gate is the only door to a bundled host; its rules are TypeScript in the
  shell that runs it", "Private servers carry their own encryption: a real certificate for a domain,
  a pinned self-signed one otherwise; plaintext only on loopback", "A private world checks an
  account itself: a one-use ticket at first contact, then the account's handle" and "Ownership is
  enforced unless a dev feature switches it off".
- Steam in the desktop shell: **M21b-3 Steamworks in the shell** (`sws-*`; `sws-3` was never
  used). In the Electron app the opening of Steam's overlay lets go of held input, heard through
  the project's own build of `steamworks.js` on Linux x64 and Windows x64 (macOS keeps the
  published binding, which reports no overlay); only the window in front acts on the pad; the
  launcher works on the pad alone, but for the operating system's own boxes, such as the one
  before a world is deleted (`R-m21b3-spec-NOTEB02A8E`), and the friends invite that a full-screen
  game covers in Big Picture mode (`R-sws-7-NOTE-FRIENDS-FULLSCREEN`); and under Steam Input the
  pad is read through the browser's Gamepad API, one press counted once. A pad types in every text
  field of the game and the launcher: on Steam's keyboard where Steam draws it, which is not in
  desktop mode, and on the page's own elsewhere, a browser and the Tauri app included. The
  overlay, Steam's keyboard and what a page reads from a pad were measured on the operator's
  Windows host as App ID 480, with one pad model; the launcher and the page's own keyboard were
  worked with that pad in one sitting, in desktop mode, and are otherwise proved with a mocked pad.
  The records are the game's `docs/local-play.md` section 2 and its
  `docs/DECISIONS.md` "The Steam overlay's state comes from Steam's callback, through the
  project's own build of the binding", "Under Steam the game reads the pad through the browser's
  Gamepad API, and the app calls no Steam Input API" and "Where Steam draws no keyboard, a pad
  types on the page's own". The operator's
  second pad sitting (monster-realm#1164, 2026-12-30) finished Steam's keyboard over Name. Started
  from the library in Big Picture mode, Steam accepted the request and drew nothing: where no
  overlay is reported open within a second of the request, the page's own keyboard opens (`rb-185`,
  proved against a stand-in for Steam). Not measured: a pad's A that makes Steam draw its keyboard,
  a start from the game's own library entry, and a Steam Deck.
- Netcode: **M-netcode-presence** (`np-*`; one snapshot per position in the store and a
  bounded continued walk for remote players, slewed at walking speed; `MoveInput::Face`, so a
  press of a direction you do not face turns and a press you face steps; a battle start drops
  the battlers' queued moves; the reconnect backoff climbs one rung per failed attempt; and the
  send-depth study that keeps one step in flight, the game's `docs/send-pipeline-depth.md`).
- Scale: **M-scale-readiness** (`sr-*`; the party read through an `(owner_identity, party_slot)`
  index; owner views rebuilt only when dirty, in the client's `net/viewReconcile.ts`;
  `battle_summary` capped at its newest 100,000 rows by an on-demand reaper; `player_quest`
  owner-only behind `my_player_quest`; a bounded leaderboard, the public `leaderboard_top`
  membership table of the top 100 that the client joins, plus its own row; terrain chunks baked at
  resolution 1; and the load tooling: `mr_load_driver` reporting per-client download at the
  client's scope, a nightly 20-client load smoke, the per-reducer `mr:reducer_thread_share:rate5m`
  rule, and a load-only build that spreads 1,000 clients over 100 zones. The population target is
  `game-design.md` §14; the rules are the game's `docs/DECISIONS.md` "Table privacy: private
  tables plus owner-scoped views", "The leaderboard is a membership table that the client joins",
  "`battle_summary` keeps the newest 100,000 battles", "World rows are subscribed by zone", which
  holds the budgets, and "Dev-only reducers never ship").
- Economy: **M-econ-onboarding** (`eo-*`; a first join grants the starter kit, data in the game's
  `game-core/content/starter_kit.ron`, and the starter monster once per identity, behind the
  `sys:starter_claimed` marker in the owner's dialogue state, with a tombstone left to the retired
  guest of a claim; then one tuning pass: healing is free, quest_001 is the recruit loop's faucet,
  and the relations between the numbers are tests in the game's `game-core/tests/pt_d3_tuning.rs`,
  explained in its `docs/economy-tuning.md`).
- Identity: **M-identity-handles** (`ih-*`; a minted, never-reissued tag per identity, private
  at rest and mirrored onto the public `player` row while online, carried by the guest claim,
  erased at deletion and exported to its owner; the lead monster's level kept live on `player`;
  the Players tab, the request banners and the Trades-tab row show the tag, battles show the name
  alone and the world draws no player name; Sign In shows only where `connect` receives an issuer
  (a server we operate, on a build that has one), labelled with its provider; the game's `docs/DECISIONS.md` "A player's tag is a minted sequence value: private at
  rest, mirrored on the public player row while online" and "A target's kind gates telemetry and
  account sign-in: servers we operate get both, and a single-player world's telemetry is its player's choice").
- Playtest-3 fixes: **M-pt3-quickfix** (`qf-*`; the playtest-3 bug-fix and
  low-hanging-fruit wave).
- Corrective: **M-test-truth** (`ttd-1`; one whole-tree i18n scan replaces the per-file
  scans) · **M-stack-ownership** (`so-*`; the context stack owns player-opened frames).
- Follow-up rounds: an `N.5` milestone, an "Nth review residuals" milestone, an
  `M-weekly-review-<date>` milestone and an `NNr-*` slice id each name a review follow-up.
  **M-weekly-review-2026-11-27** (`wr261127-*`): a guest claim erases the retired guest's world
  rows; an account's deletion delists it from the world's allowlist when its own world row still
  stands and no other identity's carries it; the owner's `drop_world_binding` brings the bound
  accounts under the list's bound; the rename overlay's "(unnamed)" comes from the catalog; the
  turn-bar Surge and Retreat badges lead the tuning they warn about; a `my_account` row that
  lands after the first snapshot still completes the guest claim; a dev password reset refuses
  the codes and refresh tokens of earlier sign-ins (an ID token already issued lives out its TTL);
  and the harness `standards/testing-tdd.md` rule that a slice's suite assumes a loaded, shared
  host; the game's `docs/DECISIONS.md` "A world that is not open refuses an unadmitted identity
  at connect and in every reducer; the owner relays the door".
  **M-weekly-review-2026-12-04** (`wr261204-*`; `-n`, `-q` and `-s` were never merged): movement
  rebuilt so that the server applies and dates a step when it accepts it, publishes each change of
  input as a `move_event` row, and learns of a let-go key from the client's release; the client sends
  a held walk's steps at the end of its own slide and draws every remote through one watcher, on one
  server clock, with an 80 ms buffer; the move queue, the ack-paced sender and the ring renderer are
  gone. A wild encounter is a countdown the client's walk stops on, with a rate per tile kind (grass,
  sand, and shallow water, which a character wades); a battle start lets the steps already sent
  finish; a party with nothing conscious whites out to the healer; a client of another content
  version is refused; confirmed reads are off. Also: a guest claim is refused for a guest that holds
  the starter marker and no monster; a set profile name outlives the session; the dev sign-in counts
  failures per email and source address; a grant of bait that cannot be made whole is refused, never
  cut down; a second computer gets no SSH forward to a loopback server; local runs use an identity
  their own host issued; the overnight network experiment, its link traces and its replay tool; and
  the harness `standards/spec-driven.md` rule on a spec's measured inventory. On the build that ships
  no night has walked the encounter rows (`R-wr261204-m-wr261204-m.4`, `-m.6`) or the crowd (the
  game's `docs/remote-timeline.md` "The deletion's night"). Design records: `movement-design.md` and
  `encounter-countdown-remote-timeline-design.md`; the game's `docs/DECISIONS.md` "Movement is
  public; only the input guard and the walk state are private", "Held keys: commit threshold and warp
  continuity", "The server clock: write stamps, `Delta` and the offset", "The watcher: remotes drawn
  from dated moves", "A wild encounter is a countdown the server spends, not a roll per step",
  "Shallow water is waded: the water clips a character's lower body, and NPCs keep off it", "A
  fainted party whites out: a free heal, and a relocation only the tick applies" and "A second
  computer gets no SSH forward to a loopback server; the game does not encrypt its own messages".
  **M-weekly-review-2026-12-11** (`wr261211-*`): a PvP roster and its monster-id list stay hidden
  until the reveal, through a close during Deploying; a player's unlink from a private world erases
  their character there with the account-deletion cascade's own sweep, while the owner's drop of a
  character owner keeps its `world_account` row and deletes no character; and the harness
  `standards/testing-tdd.md` Determinism line, so a millisecond bound on drawn motion is proved on
  an injected clock and an e2e asserts the flow; the game's `docs/DECISIONS.md` "One character per
  account in a world: a check under a handle another identity holds moves the character" (the
  unlink's sweep defaults stay open on monster-realm#997).
  **M-weekly-review-2026-12-25** (`wr261225-*`): a world last played on a newer release is refused,
  by a release ordinal, before the opening writes in its directory or stops a process;
  `set_party_slot` is refused while the caller is in an ongoing battle; a lost battle's results stay
  on screen across the zone change its whiteout causes; and the results panel says that the player
  whited out and names the zone, from a value the other participant is never sent; the game's
  `docs/DECISIONS.md` "A world's upgrade is undone from a copy, by one file's say" and "A fainted
  party whites out: a free heal, and a relocation only the tick applies". **M-playtest-a…d**
  prepared the 2026-07 playtest and the other **M-postgate-\*** / **M-evolution-essence-\***
  milestones acted on it.
- Test health: **M-test-health** (`th-*`; the CI `e2e` job lists each test that passed only on
  a rerun, as a job-summary table and one warning annotation per test, and passes or fails as
  before; the dev-only `dev_expire_tactical_window` reducer, callable by the module owner alone,
  so the PvP AFK e2e takes one strike in real time and three through it; the game's
  `docs/e2e-flakes.md` register of e2e flakes with no merged fix; the low-end frame-time record,
  `docs/art/style-guide.md` §Low-end frame times; the game's `docs/DECISIONS.md` "The e2e job
  lists the tests that passed only on a rerun; a flake stays in `docs/e2e-flakes.md` until its fix
  merges", "Dev-only reducers never ship" and "The world post stack is `pixi-filters`, on the
  world layer only, planned from injected time", which holds the software-rasteriser rule).
- Infra: **M-infra-a** CI caching · **M-stdb-2x** module SDK 2.8.1 · **M-loop-infrastructure**
  (the supervisor tooling, `memory/projects/mr-*`) · **M-test-pruning** (`tp-*`; the `mr-prune`
  test census: run at milestone close from `mr-record`'s MERGED-row hook and shown to the close
  tick by `mr-situation`'s `prune_close`, run at elaboration by the structure pass of
  `milestone-loop-prompt.md`; a row is a candidate, never a reason; harness `docs/DECISIONS.md`
  "The test census is a report: recorded at milestone close, acted on at elaboration").

## Risks (live)

- Free healing (the game's `docs/DECISIONS.md`) and the PvP side-B reward gap are OWNER
  decisions, not bugs — do not "fix" them without an operator directive.
- M18/M19 build cost is speculative until the playtest-3 read; treat their sketches as intent.
- Any schema change re-opens migration risk: publish-over-data proof required, always.
