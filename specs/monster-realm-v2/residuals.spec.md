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

### rb-181 — a page in the Electron app reaches nothing over WebRTC, and the app asks the rules crate (rv-20261228t0021z cluster 1; from lpw-11 NOTEEE77E1)
`touches: desktop/shell-core/src/lib.rs, desktop/shell-core/tests/vectors.rs, desktop/shell-core/tests/properties.rs, desktop/shell-core/vectors/answer_request.json, desktop/shell-core-wasm/src/lib.rs, desktop/shell-core-wasm/src/lib_tests.rs, desktop/electron/src/core.ts, desktop/electron/src/core.test.ts, desktop/electron/src/appProtocol.ts, desktop/electron/src/appProtocol.test.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/bundleFiles.ts, desktop/electron/src/bundleFiles.test.ts, desktop/electron/src/main.ts, desktop/electron/src/host.ts, desktop/electron/src/host.test.ts, desktop/tauri/src-tauri/src/main.rs, desktop/tauri/src-tauri/src/lib.rs, desktop/tauri/src-tauri/tests/core.rs, desktop/e2e/shell.spec.ts, docs/local-play.md, docs/refactors/desktop-shells.md, docs/DECISIONS.md`
`after:` — · source: lpw-11 · residual: R-lpw-11-NOTEEE77E1
`category: security-privacy · severity: MED`

type: feature · tier: hard · size: M
closes: R-lpw-11-NOTEEE77E1, R-lpw-45-NOTEEB75C5

The two go together because the fix for the first is a response header. The crate writes the headers in
`answer_request` (`desktop/shell-core/src/lib.rs:142-180`), which the Tauri app calls, and the Electron
app writes them again (`desktop/electron/src/appProtocol.ts:30-47`). With one copy, the header is
added once.

Measured in Electron 45.8.2 on Linux, with no display, on a small page served by a custom scheme under
the game's `connect-src`. It was not tried on the real client, on Windows or on macOS. The page asked
for a relay (TURN) server over TCP at an address its policy does not name:

| What the page was served with | Relay server reached | World's WebSocket and HTTP |
|---|---|---|
| Today's settings (`disable_non_proxied_udp`) | yes | work |
| The policy directive `webrtc 'block'` | yes, so it does nothing | WebSocket works |
| A `Connection-Allowlist` header naming the page's origin and the world's two addresses | no | work |
| The same header with `webrtc=allow` | yes | work |
| A session proxy that leads nowhere, with the world's address exempt | no | work |

- Each header and proxy result held in every run (at least two each).
- **A page can also take `RTCPeerConnection` from an empty frame it makes.** Under the header, using it
  ended the page's process, and the app then closes that window (`desktop/electron/src/main.ts:424`).
  Nothing reached the relay. With the proxy, nothing reached it and the
  page lived on. So removing the function from the page alone would not be enough.
- Under the header and the proxy, the page could still fetch from its own origin and start a `blob:`
  worker, both of which the client needs.
- **The header is the first choice**: it is the same kind of rule as the policy. Its list must name the
  telemetry endpoint where the policy does: a world with telemetry on
  (`desktop/electron/src/host.ts:153-160`) and the official server
  (`desktop/electron/src/main.ts:452-455`). `host.ts`, `properties.rs` and the Tauri files are in
  `touches` for the case where the list travels beside the policy. A header Chromium cannot read blocked the world too, so an error fails closed.
- **The Tauri app would send it too**, since it calls the same function. A page can open a peer connection
  under WebView2 as well (`docs/local-play.md:1527`), and the header's effect there is not measured: the
  slice measures it, or sends the header from Electron only.
- UDP is already blocked by today's setting: none reached a listener, and some did with the setting off.
- A later Electron may change the header's form, so the test must watch a real listener, not the header.
- The proxy is the fallback. It would have to be set on the default session and on each pinned one
  (`desktop/electron/src/main.ts:351-359`).
- **Overlap:** sws-8 and sws-11 both edit files in `touches` (`desktop/electron/src/main.ts` among them), so
  this slice cannot run beside either. It needs nothing from them.

EARS:

- **C1.1** (R-lpw-11-NOTEEE77E1) WHEN a script in the game page of the Electron app opens an
  `RTCPeerConnection`, from the page or from a frame the page makes, THE SYSTEM SHALL let nothing reach
  the relay or STUN server it names, over TCP or UDP; the page's process may end.
  WHILE no script opens one, the client SHALL still join its world, keep its reconnect token and, where
  the policy names a telemetry endpoint, reach it.
- **C1.2** (R-lpw-45-NOTEEB75C5) WHEN the Electron app answers a scheme's request, decides whether a
  link follows the last one too soon, or checks the names of a bundle, THE SYSTEM SHALL take the answer
  from the crate's `answer_request`, `external_open_allowed` and `bundle_file_refusal` through its wasm
  build, and hold no copy of those rules.
Tests: `desktop/e2e/shell.spec.ts` for C1.1, with a TCP listener the test owns, once shown to be
reached without the fix, and a UDP one, which today's setting already keeps unreached; the e2e specs that join a pinned world and a world with telemetry stay green. The vector
files `answer_request.json`, `external_open.json` and `bundle_file.json` run against the wasm build for
C1.2. Lenses: `reviewer`, `red-team`.

### rb-180 — Retry and Continue as guest work on the session terminal (from close-M-postgate-client-coverage TERMINALFROZEN)
`touches: client/src/main.ts, client/src/ui/sessionModel.ts, client/src/ui/sessionModel.test.ts, client/src/ui/sessionView.test.ts, client/src/main.input.test.ts, client/src/main.sessionTerminal.test.ts`
`after:` — · source: close-M-postgate-client-coverage · residual: R-close-M-postgate-client-coverage-TERMINALFROZEN
`category: ux-a11y · severity: HIGH`

type: feature · tier: routine · size: S
closes: R-close-M-postgate-client-coverage-TERMINALFROZEN

When the stored session has expired, or the account service does not answer, the client shows the
session terminal with two ways on: Retry, and Continue as guest with its Yes. Neither works. Read at
game `414c3e09`, not run in a client:

- `attemptBuild` sets the link to `reconnecting` before it asks for the credential
  (`client/src/net/connection.ts:1619`). On either terminal it returns with no build and no timer
  (`client/src/net/connection.ts:1643-1657`), so the link stays frozen.
- The terminal's Retry and Yes ask for a link that is not frozen (`client/src/main.ts:673-683`), so
  `sessionStep` answers each press with the disconnected line and no effect
  (`client/src/ui/sessionModel.ts:95`, `client/src/ui/sessionModel.ts:109`).

Both actions start a new attempt (`reconnectNow`, `continueAnonymously`), and neither needs a link.
What they need is a connection object. The default: `main.ts` passes `conn !== undefined` and the
event's field is renamed for what it now says; the model keeps its answer for a page with no
connection. Leave the same check in `client/src/shell/commands.ts` alone: a claim's join and decline
and the privacy actions do need a live link.

Why the tests are green: the `main.*` suites stub the connection with `linkFrozen: () => false`, which
the real connection never answers under the terminal. The new tests stub it as the connection is, or
use the real one.

EARS:

- **C1.1** (R-close-M-postgate-client-coverage-TERMINALFROZEN) WHILE the session terminal shows and the
  link is frozen, WHEN the player chooses Retry, THE SYSTEM SHALL start one new connection attempt and
  show no disconnected line.
- **C1.2** (R-close-M-postgate-client-coverage-TERMINALFROZEN) WHILE the session terminal shows and the
  link is frozen, WHEN the player chooses Continue as guest and then Yes, THE SYSTEM SHALL start one
  guest connection attempt; WHEN the player chooses only Continue as guest, or No, THE SYSTEM SHALL
  start none.
- **C1.3** (R-close-M-postgate-client-coverage-TERMINALFROZEN) WHEN an attempt started from the terminal
  connects, THE SYSTEM SHALL close the terminal; WHEN a Retry finds the session still expired or the
  service still silent, THE SYSTEM SHALL keep the terminal up, and a second Retry SHALL start another
  attempt.
Tests: boot `main.ts` over the real `connection.ts` with the credential's answer and the SDK faked, for
both terminals (expired, unreachable) and both actions; each must fail before the fix. The model's own
tests keep the page with no connection. It cannot run beside sws-10, which edits `client/src/main.ts`.
Lens: `reviewer`.
