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

### rb-196 — a player's key bindings and text size follow them into a pinned friends server (from lpw-18 NOTEA9B9E4, deferred 2026-12-25)
`touches: desktop/electron/src/main.ts, desktop/electron/src/gamePreload.ts, desktop/electron/src/channels.ts, desktop/electron/src/windows.ts, desktop/electron/src/windows.test.ts, desktop/electron/src/settings.ts, desktop/electron/src/settings.test.ts, desktop/e2e/tls.spec.ts, desktop/e2e/driver.ts, desktop/e2e/electronDriver.ts, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` — · source: lpw-18 · residual: R-lpw-18-NOTEA9B9E4
`category: ux-a11y · severity: MED`

type: feature · tier: routine · size: S
closes: R-lpw-18-NOTEA9B9E4
Evidence: read at game `871958d6`; lines are at that commit.

**What is wrong.** The client keeps the key and pad tables in `localStorage['mr.controls']` (`client/src/input/bindingStore.ts:31`)
and the text size in `localStorage['mr.display']` (`client/src/ui/displayPrefs.ts:10`). The Electron app opens every pinned
server in a session partition of its own (`pinnedSession`, `desktop/electron/src/main.ts:363`), and a partition has its own
storage. A player who remapped a key or made the text larger finds the defaults again in each friend's server with a pin.

**Design notes**
- The shell carries the two records; the client does not change and the page gets no new verb. The bridge holds only the
  verbs the operator allowed (#892), and the game's `docs/DECISIONS.md` ("The client reaches its host through ports")
  gives storage no port. `decision-defaulted:settings-carry=the game preload and a file of the shell's`.
- The game preload runs in the page's origin before any page script (`gamePreload.ts`). At the start it puts the shell's kept
  records into the page's storage; when the page goes it hands the two records to the main process. Measure which events
  are seen when the window is closed, the app quits and the page is loaded again. A page loaded again must not get an older
  record than the one it had: the window's arguments are fixed when it is made.
- The partition is a boundary between worlds. What crosses it is these two records and nothing else of the page's storage:
  no reconnect token, no address, no notice. The main process takes them only from the game window (`senderIs`), bounds their
  length, reads them with the client's own total parsers (`parseBindings`, `parsePadBindings`, `parseTextStep`) and keeps what
  those answer, written again, never the text it was sent.
- One file in the app's data folder, written whole (`writeWholeSync`, `host.ts`). A kept record wins over the page's own;
  with none kept, the page's own stands and is taken when the page goes, so nobody loses a table made before this change.
- The Tauri app refuses a pinned address, and its worlds share one storage: no change. A browser tab: no change.

- **rb-196.1:** WHEN the Electron app opens a world, pinned or not, and the shell holds the player's key and pad tables or text
  size, THE SYSTEM SHALL have them in the page's storage before the client reads it, so the first frame uses them.

- **rb-196.2:** WHEN a player has changed a key, a pad button or the text size in a world and its page goes (the window closed, the
  app quit, the page loaded again), THE SYSTEM SHALL keep the change, and the next world opened, pinned or not, SHALL have it;
  a page loaded again SHALL have it too.

- **rb-196.3:** WHILE the shell holds no record of a kind, THE SYSTEM SHALL leave the page's own record of that kind as it is.

- **rb-196.4:** THE SYSTEM SHALL carry nothing of a page's storage but the two records: a reconnect token or any other key of one
  world's storage SHALL reach neither the shell's file nor another world's storage.

- **rb-196.5:** IF what the page hands over does not come from the game window, is too long, or is not a record the client's
  parsers know, THEN THE SYSTEM SHALL keep what it had; an unknown member inside a valid record SHALL not be kept.

- **rb-196.6:** IF the shell's file is missing, damaged or cannot be written, THEN THE SYSTEM SHALL open the world as it does today,
  and play SHALL go on.

Documents, in the same PR: `ARCHITECTURE.md` (the shell's row or the client's line on `mr.controls`, one sentence), and in
`docs/DECISIONS.md` the entry "A pinned world gets a browser session of its own": what crosses between sessions, and why.

Tests: unit tests of the store and the hand-over beside their module (.3 to .6), and the Electron driver for .1, .2 and .4: an
unpinned world, then a pinned one (`e2e/tls.spec.ts` has the rig), a remap and a text size made in each and seen in the other.
.1, .2 and .5 fail before the change. Say in the PR what was not run on Windows or macOS.
Lenses: `reviewer`, `red-team` (a page that writes its own text into the record, a close during the load, a second window on
the same origin: the door's hidden one).
