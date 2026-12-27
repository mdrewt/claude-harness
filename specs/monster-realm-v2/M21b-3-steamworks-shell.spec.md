# Spec: M21b-3 — Steamworks in the desktop shell: the overlay, the pad and the on-screen keyboard

**Status:** authored 2026-12-26 against game `master` `20a5f8dc`; the slices are the `### sws-`
sections under "Slices" · **Project:** monster-realm (`desktop/`, `client/src/`) · **Depends on:**
M-local-play's Electron app (built), rb-176 (built, monster-realm#1127) · **Doctrine:**
`standards/testing-tdd.md`. **Anchors are symbols and files, never line numbers.**

Slice ids use the `sws-` prefix (sws-3 is not used). Everything here runs under App ID 480
(Spacewar), Valve's development app, until the game's own app exists (M-account-service acs-11).

> **Ways to play (`game-design.md` §14):** the browser client is the same bundle. Every Steam
> capability reaches the client through a host port whose default is the browser's behaviour, so a
> browser, a shell without Steam and the Tauri app play as they do now.

## Problem / intent

The Electron app starts Steam and its overlay draws over the game. Three things are missing for a
player who holds a pad or opens the overlay:

1. **The game cannot tell that the overlay opened.** The page gets no `blur` and no `keyup`, so a
   direction held when Shift+Tab opens the overlay stays held and the character walks on
   (measured, `docs/local-play.md` §2, "What the page sees when the overlay opens").
2. **Nobody has measured what a pad does under Steam.** The client reads pads through the
   browser's Gamepad API. Steam Input presents a pad to a game as an Xbox pad. Whether the page
   sees that pad, or sees it beside the physical one, is unmeasured, and two pads that report one
   press count as two presses today (`gamepadSource.test.ts`, "two pads").
3. **A pad cannot type**, and it cannot work the launcher at all: the launcher's pages read keys
   only, so a player on the pad never reaches a world.

## What exists, and what the pinned binding offers

Read 2026-12-26 at game `master` `20a5f8dc`, in the published `steamworks.js` 0.4.0 package (its
hash matches `desktop/package-lock.json`), in its source at `fa6c6af` and in the `steamworks-rs`
revision that source pins (`fbb79635`), and corrected from sws-1's runs on the Windows host
(monster-realm#1132; the records are in `docs/local-play.md` §2). 0.4.0 is the newest release, and
the binding's `main` branch adds no overlay callback either.

| Capability | In the binding we ship | What the source shows |
| --- | --- | --- |
| Overlay opened or closed | **No.** `SteamCallback` has ten members, none of them the overlay's | The Rust crate under it has `GameOverlayActivated`, in the revision the binding pins too, and the binding does not expose it. sws-9 builds the binding with it. The Tauri app gets it from the same crate, 0.13.1 (measured) |
| On-screen keyboard | **Yes:** `utils.showFloatingGamepadTextInput(mode, x, y, width, height)`, and `utils.showGamepadTextInput(…)`, which Valve documents as needing Big Picture | Valve says the floating keyboard sends OS key presses to the game window, so no text would cross the binding; not measured. Started outside Steam it draws only while Steam is in Big Picture mode (measured): in desktop mode Steam declines, and the promise settles `false` within 1 ms. A shown keyboard's promise stayed unsettled for the 10.2 s it was watched, until Big Picture mode was left. A second call rejects the first (`Error: Panic in async function`) and the app stays up. After a decline the callback stays registered with nobody listening, so by the source a later dismissal panics (`tx.send(true).unwrap()`) in the main process, which also hosts the player's world; not reproduced, and sws-9's patch removes it. The binding has no call that dismisses the keyboard |
| Steam started again | **With a fault** | When `init` is called again after Steam has gone, the callback pump runs with no client and the process aborts (measured in a script under Node, not in the app). `steamTickets` makes that call after a failed ticket. sws-9's patch removes it |
| Steam Input actions | **In part:** `input.init`, `getControllers`, `getActionSet`, `getDigitalAction`, `isDigitalActionPressed` and the analog pair | No `SetInputActionManifestFilePath`, no button glyphs, and `init` drops its result. `getControllers` reads its handles through a pointer to an array that has already gone out of scope, so what it answers cannot be relied on |

Valve's documentation, read the same day: a game that calls no Steam Input API gets an emulated
Xbox pad. On Windows the overlay hooks XInput, DirectInput, RawInput and Windows.Gaming.Input and
injects it; on Linux and macOS a driver provides it. The pages read do not say whether a game then
also sees the physical pad, nor what a pad does while the overlay is open.

**Already built, and not repeated here:** `initSteam` with the overlay enabled before the first
window; the Steam sign-in (acs-12); the pad's virtual buttons, glyphs and remapping (M-gamepad).

**Corrections to earlier text.** The client has no box search field, though PLAN §9 named one. Its
two text fields are the name on Profile (`renameView.ts`) and the nickname row on Monsters
(`boxView.ts`). The launcher has five: the server address, its world name and its password
(`addressForm.ts`), a new world's name (`worldList.ts`) and the friends password
(`worldSettings.ts`). This spec covers those seven; a later field joins by calling the same
function.

## Steam Input: one route at a time

**The route is the browser's gamepad path.** The app never calls `input.init()`, so Steam treats
it as a game without native support and presents an Xbox pad. `GamepadSource` reads that pad
through `navigator.getGamepads`, and the player's pad table maps it to the virtual buttons. Steam's
own remapping sits in front of the table.

**If App ID 480 cannot load an action set of ours, the player loses nothing:** no action set is
used. That is the expected case, though unmeasured: the binding cannot name an action file, 480's
configuration is Spacewar's, and Valve's development route is a file in Steam's own
`controller_config` directory, which no player has. No slice tries it: the first deferral below
holds it.

**One press must never count twice**, in two parts:

- _Two pads, one press._ Today each pad's press counts. sws-2 measures whether Steam shows the
  page two pads for one press. If it does, the table's second row builds the fix, and this milestone
  stays open until that slice has merged.
- _Two routes, one press._ The client reads pads from one place. If a bridge read is ever built
  (the table's fourth row), it replaces `navigator.getGamepads` in both the game's `getPads` and the
  launcher's; the two are never merged.

sws-2 measures the route and decides by this table. The start from the Steam library with Steam
Input on decides; the other starts are recorded beside it. sws-2 writes the section of any slice
the table asks for as a spec note, and the supervisor sections it.

| What sws-2 finds under Steam | Outcome |
| --- | --- |
| One press gives one press | The browser path is Steam Input's route. Nothing more is built |
| The same control arrives from two pads | One slice in `gamepadSource.ts`: a pad's press of a control that another pad pressed within the window is an echo. It emits nothing, owes no release and is never itself echoed; `capture()` and `rebind()` follow the same rule, and a control held longer than the window blocks no other pad. The window is set from the largest measured gap, up to 200 ms; beyond that, the next row. The slice rewrites the first three "two pads" tests ([gp-1.14]) |
| A press arrives twice as different controls (a raw pad with another button order), or as a pad press and a key | One slice that drops the duplicate by what the record shows tells them apart |
| The page sees no pad while Steam Input is on | One slice for the bridge read, over the action API, once a binding that reads controllers soundly is chosen; until it merges the player turns Steam Input off for the game, and `docs/local-play.md` §2 says so |
| The emulated pad is missing only because 480's own configuration is a native one | Nothing is built against 480; the check is repeated on the game's own app id (named deferrals) |

## The Tauri app

Electron is the primary shell (operator, 2026-12-24, monster-realm#1085: "Keep electron as the
primary shell for now. This decision may be revisited later if solutions can be found for the Tauri
issues"). The Tauri app is owed nothing new here, and no slice edits `desktop/tauri/`. Its page
already gets `blur` when its overlay opens. It offers none of the verbs below, so the client's
browser defaults run in it. sws-5's launcher and focus rules are in the shared bundle, so they
reach it with no code of its own; its desktop e2e must stay green.

## Contracts

Shared by the slices that name them. Each follows an existing pattern.

- **`client/src/input/padGate.ts`** (sws-5, monster-realm#1130, merged; pure, no import of a shell module): given
  the reasons the pad may be elsewhere, each a `() => boolean`, it answers whether any holds now
  and whether that has just begun. The game and the launcher each make their own. Both hold one
  reason, a window without the focus (the game in the desktop shell only); sws-6, sws-7 and sws-8
  each add one.
- **What a window does with it.** Every frame it asks the gate before anything else reads the pad.
  When the pause begins it lets go of everything held (`releaseOnFocusLoss` in the game). While it
  lasts it reads the pad and calls `releaseAll()`, so a button held as it ends acts only once
  pressed again. That is what `pollPad` already does at a session-terminal phase change.
- **The window gaining the focus lets go too.** A covered or minimised window runs no animation
  frames, so the gate cannot see that the pad was away. `padWindowFocused` (`shell/input.ts`,
  desktop shell only, on `window`'s `focus`) and the launcher's `windowFocused` (`padKeys.ts`) let
  go of everything held. The launcher also acts on nothing for its first 30 pad reads
  (`SETTLE_READS`, a guess that sws-2 checks). The game's page has no such rule: a direction
  already held when A is let go on a world is a press there once the page lists the pad.
- **The bridge verbs** follow `openExternal`: a port under `client/src/platform/` holds the
  browser's answer, `readShellHost` lists the verb, `gamePreload.ts` implements it, and the check
  behind it is in `desktop/electron/src/`. They are Electron's alone, as `accountToken` is, so
  their checks are TypeScript and not in `shell-core`.

| Verb | Shape | Browser default | Slice |
| --- | --- | --- | --- |
| `overlayOpen` | `() => boolean`: the overlay's state as the shell last told this window; also on `LauncherBridge` | `false` | sws-6 |
| `showKeyboard` | `(field: {x, y, width, height}) => Promise<'closed' \| 'unavailable'>`, in CSS pixels of the page; also on `LauncherBridge` | `'unavailable'` | sws-7, the launcher's half sws-8 |

## What each check can prove

| Proved by | Covers |
| --- | --- |
| Unit tests | The launcher's key mapping, the gate, the shell's argument checks, and the rule that only the window in front acts: Playwright emulates focus in every page, so no hosted e2e can show a window without it (sws-6.6 reads the real answer once) |
| The hosted e2e, on Linux with the Steam fake (`desktop/e2e/steamFake.cjs`) and a mocked `navigator.getGamepads` | The launcher and the game on the pad alone; the overlay's state reaching the page and stopping the player; the keyboard being asked for with the right field; typed text being saved |
| The operator's Windows host only | That Steam posts the overlay's state in the app; that its keyboard draws and types into the page; what a real pad looks like to the page. These are sws-1 (built), sws-2, sws-6.6 and sws-7.7 |

**The host.** A slice that needs the operator's Windows host has lpw-10's allowance
(M-local-play): the run drives it from WSL through interop, builds in a scratch directory under
`C:\dev\`, uses App ID 480 in `steam_appid.txt`, sends keys and clicks, takes screenshots, and
commits nothing of the Steamworks SDK. The allowance does not cover a write into Steam's own
directories or a change to its library or settings; a step that needs one goes into the script the
operator runs. If the host cannot be driven, Steam is not signed in, or a pad is needed and none is
connected, the run leaves its probe and a script on the host and parks with
`blocked: operator-steam-machine`. The operator lifts it by running the script and recording what
was seen in `docs/local-play.md` §2. If that never happens, the capability stays as it is today:
no other milestone waits on it but the closed beta.

## Named deferrals (declared, not dropped)

| Deferred | Target | Why |
| --- | --- | --- |
| An action set of the game's own (per-action rebinding in Steam, Steam's glyphs), an official controller configuration, and the pad check repeated on the game's own app id | Follow-up row `R-m21b3-spec-NOTE3AE36C` | Each needs the game's own app (acs-11) and a page of the Steamworks site only the operator can edit |
| The overlay, the pad and the keyboard on Linux, the Steam Deck and macOS | The same row | No such machine is available; `docs/local-play.md` §2 lists them as unmeasured |
| Answering the shell's native windows with a pad: the box that asks before a world is deleted, the save dialog, and the box that says why a world closed or did not open | Follow-up row `R-m21b3-spec-NOTEB02A8E` | They are the operating system's windows, and moving them into the pages is work of its own. sws-5.3 keeps the pad from opening the first |
| The pad's keycaps staying up while Steam's keyboard types | None, by design | Its key presses look like any keyboard's, so the hint bar shows key names until the next pad press puts it right |
| Glyphs per pad vendor | `R-close-M-gamepad-PADGLYPHS` (open) | Presentation only; Steam's emulated pad is an Xbox pad, whose glyphs are the ones shown |
| An on-screen keyboard where Steam offers none (a browser) | None, by design | PLAN §9 asks for Steam's keyboard. A browser player on a pad keeps today's behaviour |
| Lobbies, P2P, achievements | M-steam-features | PLAN §9 |

## Post-integration verification

On `master` once the last slice has merged: `just ci`, `just desktop-test`, `just desktop-e2e
electron` and `just desktop-e2e tauri` are green; the bindings are unchanged (no slice touches the
module); the e2e journeys of sws-5 to sws-8 pass in one run; `docs/local-play.md` §2 holds a row
for each live criterion; and any slice sws-2's table asked for has merged.

## Risks and decisions

- `decision-defaulted:sws-steam-input-route=browser-gamepad-path`. Reversed by sws-2's table.
- `decision-defaulted:sws-two-pads=each-pad-counts-until-measured`. Reversed by the second row of
  sws-2's table.
- `decision-defaulted:sws-unfocused-window=pad-ignored`, in the desktop shell only. The launcher
  can stand beside a game window, and one press would otherwise act in both. A browser tab is
  unchanged.
- `decision-defaulted:sws-launcher-b=escape`. B does what Escape does in the launcher, which on its
  first page ends the app. It is the keyboard's rule there (M-local-play, Notes).
- `decision-defaulted:sws-keyboard-trigger=explicit`. Steam's keyboard appears when the player
  presses A on a field or opens the nickname row, never because the cursor passed over a field:
  Profile puts the focus on Name as it opens.
- **A pad left dead.** Two pauses end only when Steam says so. The overlay's also ends on any key or
  pointer press, which the page does not get while the overlay is open (sws-6.4). The keyboard's
  also ends when the field loses the focus (sws-7.3). Steam's answer to a shown keyboard cannot be
  counted on (sws-1), so sws-7's pending request ends on the overlay's `closed` and on a bound too.
- **The published binding can take the app down** ("What exists", the last two rows). sws-9 ships a
  build without the two faults, and sws-7.4 never asks twice. The build's keyboard fix has been read
  and never run, and nobody has seen the patched build outlive Steam inside the app.
- `decision-defaulted:sws-overlay-signal=patched-binding`: sws-1's judge put it at 85 of 105 against
  81 for a native module of our own. What reopens it is in the game's `docs/DECISIONS.md`, "The Steam
  overlay's state comes from Steam's callback, through the project's own build of the binding".
- **A desktop layout.** Started outside Steam, or with Steam's desktop layout active, a pad may
  also send keys and mouse moves. The page cannot tell those from a real keyboard. sws-2 records
  whether it happens.
- **The bridge grows.** The operator allowed it for the verbs the plan names (#892). PLAN §9 asks
  for both capabilities; neither verb hands the page a Steam object, and the page sends four
  numbers at most.
- **Structure pass.** Read whole: `shell/input.ts`'s `pollPad`, `gamepadSource.ts`,
  `inputState.ts`, `steam.ts`, `shellHost.ts`, `gamePreload.ts`. Five earlier slices each added a
  body to `pollPad` (gp-2, gp-4, gp-5, rb-138, rb-140) and sws-5 added another, so sws-4
  (monster-realm#1126, merged) made it a dispatch over named parts first. `desktop/electron/src/main.ts` and `client/src/main.ts` receive wiring
  only. No `structure.spec.md` section is needed.
- **Residuals on these paths.** `R-lpw-18-NOTEA9B9E4` (MED, key bindings do not follow a player
  into a pinned friends server) concerns `bindingStore.ts`, which no slice touches.
  `R-wr261225-a-NOTE8A4EC2` (MED) concerns the release ordinal. Both stay with the residual review.
  `R-lpw-14-QUITFLAKE` (MED, a friends-server test) is rb-178's. `R-sws-1-NOTE9F3936` (MED, the abort above) is sws-9's.
  `R-sws-1-NOTE60B5D7` (LOW, Shift+Tab types a tab into a focused field on Windows) stays with the
  review. The rest are LOW.
- **Test census** (2026-12-26): no duplicate, orphan or protected-churn row on these paths.

## Slices

### sws-9 — the Electron app ships our own build of the Steam binding

type: feature · tier: hard · size: M
touches: desktop/electron/steamworks/**, justfile, .github/workflows/ci.yml, desktop/electron/build.mjs, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [sws-1]

- The mechanism sws-1 chose (monster-realm#1132): the source of `steamworks.js` at `fa6c6af` with one
  patch, kept under `desktop/electron/steamworks/`. The patch adds `GameOverlayActivated` to the
  `SteamCallback` list, makes `run_callbacks` do nothing while there is no client, and makes the
  keyboard's dismissal closure ignore a receiver that has gone. As measured it is two diffs on the
  operator's host, `C:\dev\mr-sws1\patched\overlay-callback.patch` and
  `C:\dev\mr-sws1\hardened\hardening.patch` (from WSL under `/mnt/c/dev/mr-sws1/`; the second applies
  over the first). Only the Hardened build has all three edits.
- A `justfile` recipe fetches the pinned commit, applies the patch, builds with
  `cargo build --release --locked` and puts the binary where `require('steamworks.js')` loads it, over
  the published one. It runs when that binary is absent or older than the patch, and again after an
  `npm ci`, which brings the published one back. `desktop-build` runs it, so an app built on Linux or
  Windows holds our build. macOS keeps the published binary. Measured cost: about 20 s once the crates
  are fetched.
- No npm dependency is added: `desktop/package.json` and its lock file stay as they are. The fetched
  source and the built binary are gitignored or outside the tree, and nothing of the Steamworks SDK is
  committed. Steam's own library beside the binary stays the published package's.
- CI runs the recipe and sws-9.2's check on a Linux and a Windows runner, in a job of its own or in one
  that has both. `cargo audit` reads the binding's own lock file; an advisory it already carries is
  ignored by id with the reason, as the `rust` job does.
- The hosted e2e loads the Steam fake and never this binary, so sws-9.2 is what covers it. No Windows
  host and no Steam client are needed: Steam absent is the case under test.
- It registers no callback and changes nothing a player sees: that is sws-6. It closes
  `R-sws-1-NOTE9F3936`. The decision entry says "None of it is built yet": this slice corrects it, and
  the binding rows of `docs/local-play.md` §2.

- **sws-9.1:** WHEN the recipe runs on Linux or Windows, THE SYSTEM SHALL build the binding from the pinned commit with the patch and its lock file, and leave it as the binary the built app's main process loads.
- **sws-9.2:** WHEN the built binary is loaded with no Steam client running, THE SYSTEM SHALL list `GameOverlayActivated` among its callbacks, throw from `init`, and still be running half a second after the callback pump is called once; the same check run on the published binary on Linux SHALL fail.
- **sws-9.3:** IF the pinned source cannot be fetched, the patch does not apply or the build fails, THEN THE SYSTEM SHALL fail the recipe with the cause and not leave the published binary to pass for ours.
- **sws-9.4:** WHEN CI runs, THE SYSTEM SHALL check the binding's lock file with `cargo audit`.
- DoD: sws-9.1 to sws-9.4 green on both runners; `just ci`, `just desktop-test` and
  `just desktop-e2e electron` green.

### sws-2 — what a pad looks like to the page under Steam (design)

type: design · tier: hard · size: M
touches: docs/local-play.md, docs/DECISIONS.md, docs/refactors/client-platform.md
after: [rb-176]

- The decision rule is fixed above, before the measurement, so no judge scores alternatives here.
- Needs the operator's Windows host with a physical pad connected ("The host").
- Three starts: outside Steam with Steam running, which the run makes itself; and from the Steam
  library with Steam Input on for the game, and with it off. A library entry is the operator's
  step, so the run records what it can and then parks for those two unless the entry is there.
- One press cannot set a window, so every kind of press is made ten times, slow ones included.
- Three readings the launcher takes from the pad source unchanged (sws-5), to confirm or reverse
  from the record: each pad's press counts, so two pads that report one press move the focus two
  controls, and with two worlds listed Down never rests on the second; a pad that goes away with a
  button down has let go of it, so its A presses the focused control and its B is Escape; and B
  let go while a join is pending closes the launcher, as the Escape key does.
- Record how many reads after a page opens it first lists a pad whose button is already down. That
  number checks the launcher's `SETTLE_READS`: listed later than that, a held B closes the
  launcher when it is let go. A wrong value is a spec note.

- **sws-2.1:** WHEN the probe has run, THE SYSTEM SHALL state in `docs/local-play.md` §2, for each kind of start: every pad `navigator.getGamepads()` lists (its `id`, `mapping` and count); the pad edges, key events and mouse events that ten presses of A, ten D-pad presses and ten stick pushes gave the page, with the pad each edge came from and the largest gap between two edges of one press; and whether a new page sees the pad before its first press.
- **sws-2.2:** WHEN the record is complete, THE SYSTEM SHALL name the outcome row of this spec's table "Steam Input: one route at a time" that the record supports, record the route in `docs/DECISIONS.md` and in the pad's row of `docs/refactors/client-platform.md` §1.4, and give the section text of any slice that row asks for as a spec note.
- DoD: sws-2.1 and sws-2.2, checked by reading; `just ci` green.

### sws-6 — the overlay opening lets go of everything held

type: feature · tier: hard · size: M
touches: desktop/electron/src/overlaySignal.ts, desktop/electron/src/overlaySignal.test.ts, desktop/electron/src/steam.ts, desktop/electron/src/steam.test.ts, desktop/electron/src/windows.ts, desktop/electron/src/windows.test.ts, desktop/electron/src/channels.ts, desktop/electron/src/gamePreload.ts, desktop/electron/src/launcherPreload.ts, desktop/electron/src/main.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/padKeys.ts, desktop/launcher/src/padKeys.test.ts, desktop/launcher/src/main.ts, client/src/platform/shellHost.ts, client/src/platform/shellHost.test.ts, client/src/platform/overlay.ts, client/src/platform/overlay.test.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, desktop/e2e/steamFake.cjs, desktop/e2e/steamRig.ts, desktop/e2e/overlay.spec.ts, docs/refactors/client-platform.md, docs/refactors/desktop-shells.md, docs/local-play.md, ARCHITECTURE.md
after: [sws-9, sws-5, rb-176]

- Contract: `overlaySignal.ts` turns the binding's `GameOverlayActivated` into one state, open or
  closed. `steam.ts` registers for it with `callback.register(SteamCallback.GameOverlayActivated,
  handler)`, whose payload is `{ active: boolean }`, after every `init` that returned a client, the one
  `steamTickets` makes through `connect` included: a registration made before a second `init` reports
  nothing afterwards (measured). With no client the overlay is closed. A window gets
  the state of the moment it is created through its arguments, as the shell document reaches it
  (`windows.ts`), and every change after that as a message. The preload answers `overlayOpen()`
  from the newest. `platform/overlay.ts` answers `false` where there is no verb. The game's gate and
  the launcher's each gain it as a reason, so the release and the pause are the ones sws-5 built.
- The Steam fake (`desktop/e2e/steamFake.cjs`) keeps the binding's shape. It gains
  `SteamCallback.GameOverlayActivated` and `client.callback.register(id, handler)`, which returns a
  handle with `disconnect()`. Its control file gains an `overlay` field, read on a timer; a change
  calls each registered handler. Each `init` forgets every registration, as the binding does, so a test
  that drops the re-registration fails.
- `docs/refactors/client-platform.md` (the row "the overlay opened") and `docs/local-play.md` (near "The
  comparison questioned") say the binding has no such callback: correct both.
- From rb-176's notes: no test imports `desktop/electron/src/main.ts`, so a handler's wiring there
  (its caller check included) is checked by the e2e or by reading. And
  `docs/refactors/desktop-shells.md` lists the game page's bridge as `openExternal` and `saveFile`
  only: add `accountToken`, `worldTicket` and this slice's verb there.
- In `client/src/shell/input.ts` the gate's question is the first line of `pollPad`. Suites that
  reach it: `client/src/shell/input.test.ts`, `client/src/shell/inputState.test.ts`,
  `client/src/main.input.test.ts`, `client/src/main.remap.test.ts`,
  `client/src/main.hintBar.test.ts`, `client/src/main.dispatch.test.ts`, and the e2e specs
  `pad-controls`, `pad-menu-flow` and `pad-battle`.
- Four of that file's lines have no test that fails without them (sws-4's note): the `capturing`
  argument of `pressEdges`, the release in the `finally` after a capture began, the `syncStack`
  after the accelerators, and the focus guard of a waiting Pad cell. An edit to one of them, here
  or in sws-7, is checked by a test the slice adds, or by reading.
- With sws-6.6, record whether the first `navigator.getGamepads()` after a covered window is shown
  again holds the pad's state of that moment, if a pad is connected. On Linux, under each app's
  test driver, `document.hasFocus()` read true in the launcher and in the game at once.
- Record with it too what the app does when Steam is shut down while a game is open, and whether it
  stays up through the next sign-in. sws-1 saw its one-window probe close and did not learn why.

- **sws-6.1:** WHEN Steam's overlay opens while the player holds a direction on the keyboard or the pad, THE SYSTEM SHALL let go of every held input within two animation frames of `overlayOpen()` turning true, so the character stops, shown in the desktop e2e with the Steam fake.
- **sws-6.2:** WHILE the overlay is open, THE SYSTEM SHALL act on no pad press in the game or the launcher, and WHEN it closes, act on a button or key still held only once it is released and pressed again.
- **sws-6.3:** IF the bridge has no `overlayOpen`, or it throws or answers anything but `true`, THEN THE SYSTEM SHALL play as if the overlay were closed.
- **sws-6.4:** WHEN the page gets a key press or a pointer press while the last state it was told is open, THE SYSTEM SHALL take the overlay as closed until it is next told that it opened.
- **sws-6.5:** WHEN a window opens while the overlay is already open, THE SYSTEM SHALL answer `overlayOpen()` with `true` from that page's first frame.
- **sws-6.6:** WHEN the app runs on the operator's Windows host as app 480 and Shift+Tab opens the overlay with the right arrow held, THE SYSTEM SHALL stop the character, recorded in `docs/local-play.md` §2 with a start in which the overlay is opened, closed and opened again, and with what `document.hasFocus()` answers in each window while the launcher stands in front of the game.
- DoD: sws-6.1 to sws-6.6 green; `just ci`, `just desktop-test` and `just desktop-e2e electron`
  green.

### sws-7 — a pad types a name in the game with Steam's on-screen keyboard

type: feature · tier: hard · size: M
touches: desktop/electron/src/steam.ts, desktop/electron/src/steam.test.ts, desktop/electron/src/steamKeyboard.ts, desktop/electron/src/steamKeyboard.test.ts, desktop/electron/src/channels.ts, desktop/electron/src/gamePreload.ts, desktop/electron/src/main.ts, desktop/launcher/src/bridge.ts, client/src/platform/shellHost.ts, client/src/platform/shellHost.test.ts, client/src/platform/keyboard.ts, client/src/platform/keyboard.test.ts, client/src/platform/overlay.ts, client/src/platform/overlay.test.ts, client/src/shell/padTyping.ts, client/src/shell/padTyping.test.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, client/src/ui/boxView.ts, client/src/ui/boxView.test.ts, client/src/ui/profileView.ts, client/src/ui/profileView.test.ts, client/src/main.ts, desktop/e2e/steamFake.cjs, desktop/e2e/steamRig.ts, desktop/e2e/pad.spec.ts, docs/refactors/client-platform.md, docs/local-play.md, ARCHITECTURE.md
after: [sws-9, sws-5, sws-6, rb-176]
blocked: operator-steam-machine (monster-realm#1131: whether Steam's keyboard types into the page takes a hand on a pad)

- What lifts the block: the operator runs
  `powershell -ExecutionPolicy Bypass -File C:\dev\mr-sws1\tools\operator-pad.ps1` with a pad connected
  and Steam in Big Picture mode, and `docs/local-play.md` §2 records the events and `code` of a letter,
  an accented letter, Backspace and Enter, whether Enter closes the keyboard, what the player's own
  dismissal reports, and a dismissal after a declined call. If the keyboard does not type into the
  field, sws-7 and sws-8 are retired with that as the reason. If the app must close the keyboard
  itself, the binding's patch gains a dismissal call and sws-1's decision is scored again.
- Measured by sws-1, and binding on the contract:
  - Started outside Steam the keyboard shows only in Big Picture mode, and no call tried tells the app
    beforehand: on a desktop `unavailable` is the usual answer.
  - The overlay's callback says open 4 to 79 ms after each show and closed after each dismissal, so
    sws-6's pause covers the keyboard. sws-6.4 must therefore not apply while a request is pending: the
    first typed key would lift the pause.
  - The binding's promise is no usable end. The pending request ends on the promise, on the overlay's
    `closed`, or on a bound of its own, whichever is first. A second call rejects the first promise
    while the keyboard stays up, so a rejected promise does not end it: only `closed` or the bound does.
  - A mouse click on the keyboard's keys goes to the page and takes the focus from the field, and a
    touch goes to the page and leaves it; the keyboard stays up either way. sws-7.3's loss of focus can
    so happen with the keyboard still drawn: the page gets its pad back, and the shell goes on
    answering `unavailable` until its own pending request ends.
  - The numbers are CSS pixels times `devicePixelRatio`, rounded, from the top of the window's drawn
    area. Only the vertical pair was seen to matter. Windows' own scaling at 150% is not measured.
  - Steam counts the first 526 rows of the window's drawn area as the top keyboard's and the last 526
    as the bottom one's. The keyboard changes place only when the field is covered where it stands and
    clear at the other place. In a window up to 1,051 rows high, a field in the band both cover stays
    covered.
- The Steam fake gains `utils.showFloatingGamepadTextInput(mode, x, y, width, height)`. It answers
  `false` at once unless the control file says a keyboard is available; else it reports the overlay
  open, lets the test type, and settles `true` with the overlay closed when the control file closes it.
- Contract: `steamKeyboard.ts` checks the caller with `senderIs`, checks the four numbers, converts
  them to the pixels above, and calls the floating keyboard in single-line mode.
  `padTyping.ts` exports `askForKeyboard(field)`, which asks only while a pad press is being routed;
  `shell/input.ts` knows that, and `lastSource` does not, because a pointer press leaves it alone.
  Its pending request is one more reason of the game's gate. `ProfileView` calls it through an
  optional callback for A on Name, which presses nothing today, and `BoxView` as the nickname row
  opens. `client/src/main.ts` passes the callbacks.
- Typed text reaches the field as ordinary key presses, so Enter commits as it does now.

- **sws-7.1:** WHEN the player presses A with the pad on Profile's Name field, or opens the nickname row with it, THE SYSTEM SHALL ask for Steam's keyboard with that field's rectangle, and WHEN a key or the pointer opened the row or pressed the field, SHALL not ask.
- **sws-7.2:** WHILE a request is pending, THE SYSTEM SHALL act on no pad press in the page.
- **sws-7.3:** WHEN the shell answers, or the field loses the focus while its window keeps it, THE SYSTEM SHALL give the pad back to the page.
- **sws-7.4:** WHEN a page asks with anything but four finite numbers from 0 to 100000, from a frame that is not its window's main frame, or while an earlier request is pending in the shell, its promise rejected or not, THE SYSTEM SHALL answer `unavailable` without calling Steam.
- **sws-7.5:** IF Steam is not running, declines or throws, or the page runs in a browser, THEN THE SYSTEM SHALL leave the field, its text and the pad as they were.
- **sws-7.6:** WHEN the Electron e2e, with a mocked pad and the Steam fake typing, opens Profile, presses A on Name and types a name and Enter, THE SYSTEM SHALL save that name on the server, and the same run SHALL save a monster's nickname.
- **sws-7.7:** WHEN the app runs on the operator's Windows host as app 480 with Steam in Big Picture mode, THE SYSTEM SHALL show Steam's keyboard clear of a field that lies outside one of its two zones, put what it types into the field, correct it with Backspace and save it with Enter, for the name and the nickname, recorded in `docs/local-play.md` §2.
- DoD: sws-7.1 to sws-7.7 green; `just ci`, `just desktop-test` and `just desktop-e2e electron`
  green.

### sws-8 — a pad types in the launcher, so a first world needs no keyboard

type: feature · tier: routine · size: S
touches: desktop/electron/src/launcherPreload.ts, desktop/electron/src/main.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/padKeys.ts, desktop/launcher/src/padKeys.test.ts, desktop/launcher/src/main.ts, desktop/e2e/pad.spec.ts, docs/local-play.md, ARCHITECTURE.md
after: [sws-7]

- Contract: `LauncherBridge` gains `showKeyboard`, answered by sws-7's handler for the launcher's
  window. `padKeys.ts` asks for it for A on a text field, in place of sws-5.2's nothing, and its
  gate gains the pending request as a reason. Enter from Steam's keyboard submits the form, as a
  typed Enter does.

- **sws-8.1:** WHEN the player presses and releases A on an editable text field of the launcher, THE SYSTEM SHALL ask for Steam's keyboard with that field's rectangle, and act on no pad press until the shell answers or the field loses the focus while its window keeps it.
- **sws-8.2:** WHEN the field is a password, THE SYSTEM SHALL pass the shell its rectangle and nothing else, and write no text of any field to a log.
- **sws-8.3:** WHEN the Electron e2e, with a mocked pad, the Steam fake typing and no world yet, names a world in the launcher and creates it, THE SYSTEM SHALL open that world and the main menu on Start, with no key pressed but the fake's.
- DoD: sws-8.1 to sws-8.3 green; `just ci`, `just desktop-test` and `just desktop-e2e electron`
  green.
