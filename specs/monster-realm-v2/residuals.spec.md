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

### rb-198 — a pad can delete a world, and read why a world closed or did not open (from m21b3-spec NOTEB02A8E, deferred 2026-12-26)
`touches: desktop/electron/src/main.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/channels.ts, desktop/electron/src/launcherPreload.ts, desktop/launcher/src/*.ts, desktop/launcher/src/style.css, desktop/launcher/index.html, desktop/e2e/worlds.spec.ts, desktop/e2e/tls.spec.ts, desktop/e2e/host.spec.ts, desktop/e2e/pad.spec.ts, docs/local-play.md, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` — · source: m21b3-spec · residual: R-m21b3-spec-NOTEB02A8E
`category: ux-a11y · severity: MED`

type: feature · tier: routine · size: M
closes: R-m21b3-spec-NOTEB02A8E
Evidence: read at game `d594d5fa`; symbols are at that commit.

**What is wrong.** The Electron app asks before it deletes a world (`confirmRemove` in `listedWorlds`) and says why a world
closed, did not open or could not be joined (`tellPlayer`) in message boxes of the operating system's
(`dialog.showMessageBox`, `desktop/electron/src/main.ts`), which a pad cannot answer. So the launcher does not press a world's
Delete button for a pad at all (`DELETE_NEEDS`, `desktop/launcher/src/padKeys.ts`), and a message leaves a player with only a
pad in front of a box they cannot close.

**Design notes**
- `decision-defaulted:launcher-boxes=the delete question and the messages become frames of the launcher's page`. The launcher is
  the app's own bundled page under its own content security policy, and its calls are still checked by sender, by listed id and by
  the one action in flight. What is given up: a launcher page that had been taken over could delete a listed world without the
  operating system's box. Record that in `docs/DECISIONS.md`, with what it rules out (the game page gets no way to delete a world
  or to answer the question).
- The question keeps what the box says today: the world's name, when it was last played or that it never was, that its saved
  game is removed from this computer and cannot be brought back, and its id. Cancel has the focus when the question opens, and
  Escape (B on a pad) is Cancel.
- A message is held by the main process until the launcher's page has taken it, because the launcher is often opened in order to
  say it: one that comes before the page has loaded, or while another is shown, is not lost. Each is shown once. The line on
  stderr stays, word for word: the e2e specs read it.
- While a frame is open, nothing behind it takes a key, a click or a pad press, and closing it gives the focus back to the control
  it came from, or to the page's first where that is gone. Names, ids and reasons are written as text.
- The launcher's pages and `padKeys.ts` are shared with the Tauri app, which hosts no world: it offers neither function and shows
  neither frame.
- Two boxes stay the operating system's. The app that cannot start has no page to say so in (`dialog.showErrorBox`). The save box
  of the game page asks for a path, which is its own question: R-m21b3-spec-SAVEBOX.

- **rb-198.1:** WHEN a player asks to delete a world, by pointer, key or pad, THE SYSTEM SHALL ask in a frame of the launcher's
  page that names the world and says what is lost, with the focus on Cancel.

- **rb-198.2:** WHEN the player confirms, by pointer, key or pad, THE SYSTEM SHALL delete that world and no other.

- **rb-198.3:** IF the player cancels, presses Escape or B, or the launcher closes while the question is open, THEN THE SYSTEM
  SHALL delete nothing.

- **rb-198.4:** IF a call to delete does not come from the launcher's page, names no listed world, or comes while another action
  is in flight, THEN THE SYSTEM SHALL refuse it and delete nothing.

- **rb-198.5:** WHEN a world closes under its player, does not open, or cannot be joined because its certificate is not the
  pinned one, THE SYSTEM SHALL show what happened and why in a frame of the launcher's page, once, and pointer, key or pad
  SHALL close it.

- **rb-198.6:** WHILE a frame is open, THE SYSTEM SHALL let no key, click or pad press act on what is behind it.

Documents, in the same PR: `docs/local-play.md` "The pad in the launcher, and the window in front" (the row on a world's Delete
button, B in a frame, the two boxes that stay); `docs/DECISIONS.md` as above; `ARCHITECTURE.md` only where a sentence becomes
false.

Tests: unit tests of the frames, the focus and the keys beside the launcher's modules, of the pad in `padKeys.test.ts`, and of
the refusals in `bridgeHandlers.test.ts`; in the Electron app, a world deleted and a deletion cancelled with the pad, the
deletions of `worlds.spec.ts` answered in the page in place of the stubbed box, and a message read and closed with the pad after
a world failed to open. .1, .2 (by pad) and .5 fail before the change. Existing tests that stub `dialog.showMessageBox` are
restated to answer in the page, never dropped; each is listed in the PR. Say in the PR that Big Picture mode itself, a Steam Deck
and Windows were not run.
Lenses: `reviewer`, `red-team` (A held as the question opens, two presses of Delete, a message while the question is open or
while the friends panel is shown, two messages at once, a launcher closed or reloaded with a message held, markup in a name or
a reason).
