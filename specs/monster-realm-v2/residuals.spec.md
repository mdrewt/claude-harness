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

### rb-197 — a host in Big Picture sees the friends invite and gets back to the game (from sws-7 NOTE-FRIENDS-FULLSCREEN, deferred 2026-12-27)
`touches: desktop/electron/src/main.ts, desktop/electron/src/bridgeHandlers.ts, desktop/electron/src/bridgeHandlers.test.ts, desktop/electron/src/windows.ts, desktop/electron/src/windows.test.ts, desktop/electron/src/channels.ts, desktop/electron/src/launcherPreload.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/main.ts, desktop/launcher/src/worldSettings.ts, desktop/launcher/src/worldSettings.test.ts, desktop/launcher/src/padKeys.test.ts, desktop/e2e/bigPicture.spec.ts, desktop/e2e/friends.spec.ts, docs/local-play.md, ARCHITECTURE.md, docs/DECISIONS.md`
`after:` — · source: sws-7 · residual: R-sws-7-NOTE-FRIENDS-FULLSCREEN
`category: ux-a11y · severity: MED`

type: feature · tier: routine · size: S
closes: R-sws-7-NOTE-FRIENDS-FULLSCREEN
Evidence: read at game `72ca12ca`; symbols are at that commit.

**What is wrong.** "Play and open to friends" starts the world and keeps the launcher open beside the game as its friends
window (`openGame` with `keepLauncher`, `desktop/electron/src/main.ts`). Where Steam's Big Picture mode started the app, both
windows are full screen (`onScreen`, `windows.ts`), so the game covers the launcher. The invite, and the reason when the world
started but could not be opened to friends, are shown in a window the player cannot see, and a pad has no way to it.

**Design notes**
- `decision-defaulted:friends-window-full-screen=the launcher comes to the front once, when the opening has settled, and its
  panel has a button back to the game`. The game page gets no new verb: the operator limited its bridge (#892). The new
  function is the launcher's. It takes no argument and only brings this app's own game window forward.
- The main process decides, from the same environment `onScreen` reads; the page is not told how the app was started.
- The launcher comes forward only after `friends.open` has settled, and only when this press started the world or the world is
  being played; a refusal before anything started leaves the launcher in front already.
- The pad acts in the window with the focus alone (`padGate.ts`, `padKeys.ts`), so a window brought forward must have the focus
  too. Measure first, in the real app, what brings one full-screen window over another and gives it the focus; on Linux say
  what the display of the e2e run (no window manager under `xvfb`) can and cannot show.
- The button stands in the panel whenever its world is being played, open to friends or closed again, in every start: with a
  mouse it is useful too. `hosted()` already says which world is played.
- Accepted limit, to be stated in the document: from the game, a pad has no way back to the friends window. Leaving the world
  ends the opening to friends, as today.

- **rb-197.1:** WHEN a world has been opened to friends from the launcher of an app that Big Picture mode started, THE SYSTEM
  SHALL bring the launcher, showing the invite, in front of the game's window with the focus.

- **rb-197.2:** IF in such a start the world is being played and opening it to friends fails, THEN THE SYSTEM SHALL bring the
  launcher to the front in the same way, showing the reason.

- **rb-197.3:** WHILE the world of the friends panel is being played, open to friends or not, THE SYSTEM SHALL offer a button
  back to the game in the panel; pressed by pointer, key or pad, it SHALL bring the game's window to the front with the focus
  and SHALL leave the world open to friends if it was.

- **rb-197.4:** IF the call behind that button does not come from the launcher's page, or no game window is open, THEN THE
  SYSTEM SHALL do nothing.

- **rb-197.5:** WHILE the app was not started by Big Picture mode, THE SYSTEM SHALL leave the order of the windows and the focus
  after an opening as they are today.

Documents, in the same PR: `docs/local-play.md` "Opening to friends" (the front window, the button, the limit); `ARCHITECTURE.md`
and `docs/DECISIONS.md` only where a sentence becomes false.

Tests: unit tests of the handler (.2, .4, .5) in `bridgeHandlers.test.ts` and of the panel's button (.3) in
`worldSettings.test.ts`; in the Electron app, a start with `SteamTenfoot=1` opens a world to friends, reads the invite in the
window that has the focus, and goes back to the game with the pad (.1, .3), and a start without it (.5). .1, .2 and .3 fail
before the change. Say in the PR that Big Picture mode itself, a Steam Deck and Windows were not run.
Lenses: `reviewer`, `red-team` (a press while the opening is pending, a game window closed as the launcher comes forward, a
button held across the change of window, a quit during the opening).
