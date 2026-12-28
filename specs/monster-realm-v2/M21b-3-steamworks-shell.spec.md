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

1. **The game cannot tell that the overlay opened** (built: sws-6, monster-realm#1142). The page gets no `blur` and no `keyup`, so a
   direction held when Shift+Tab opens the overlay stays held and the character walks on
   (measured, `docs/local-play.md` §2, "What the page sees when the overlay opens").
2. **Nobody had measured what a pad does under Steam** (measured: sws-2, monster-realm#1138). The
   client reads pads through the browser's Gamepad API. Started from the Steam library with Steam
   Input on, the page listed one Xbox pad and one press gave one press. Two pads that report one
   press count as two presses (`gamepadSource.test.ts`, "two pads"); no start has shown that case.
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
| Overlay opened or closed | **No.** `SteamCallback` has ten members, none of them the overlay's | The Rust crate under it has `GameOverlayActivated`, in the revision the binding pins too, and the binding does not expose it. The build the app loads on Linux x64 and Windows x64 lists it (sws-9, monster-realm#1134); the app registers for it after every start of Steam (sws-6, monster-realm#1142). The Tauri app gets it from the same crate, 0.13.1 (measured) |
| On-screen keyboard | **Yes:** `utils.showFloatingGamepadTextInput(mode, x, y, width, height)`, and `utils.showGamepadTextInput(…)`, which Valve documents as needing Big Picture | Valve says the floating keyboard sends OS key presses to the game window, so no text would cross the binding; not measured. Started outside Steam it draws only while Steam is in Big Picture mode (measured): in desktop mode Steam declines, and the promise settles `false` within 1 ms. A shown keyboard's promise stayed unsettled for the 10.2 s it was watched, until Big Picture mode was left. A second call rejects the first (`Error: Panic in async function`) and the app stays up. After a decline the callback stays registered with nobody listening, so by the source a later dismissal panics (`tx.send(true).unwrap()`) in the main process, which also hosts the player's world; not reproduced, and sws-9's patch (built) removes it. The binding has no call that dismisses the keyboard |
| Steam started again | **With a fault** | When `init` is called again after Steam has gone, the callback pump runs with no client and the process aborts (measured in a script under Node, not in the app). `steamTickets` makes that call after a failed ticket. sws-9's patch (built) removes it |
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
(`worldSettings.ts`). These seven are today's; the keyboard of sws-7 and sws-8 serves every
editable text field by one rule, so a later field joins with no code of its own.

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

- _Two pads, one press._ Each pad's press counts. sws-2's run listed one pad, so the table's second
  row did not fire and no fix is owed; the rule is neither confirmed nor reversed.
- _Two routes, one press._ The client reads pads from one place. If a bridge read is ever built
  (the table's fourth row), it replaces `navigator.getGamepads` in both the game's `getPads` and the
  launcher's; the two are never merged.

**Decided by sws-2 (monster-realm#1138): the first row.** The start from the Steam library with
Steam Input on decided; the other starts are recorded beside it. The record is the game's
`docs/local-play.md` §2, "What a pad looks like to the page under Steam", and the decision its
`docs/DECISIONS.md`, "Under Steam the game reads the pad through the browser's Gamepad API, and the
app calls no Steam Input API". Its limits: one pad model (an Amazon Luna pad, vendor 0x1949), on a
non-Steam shortcut whose Steam Input setting the operator forced by hand, so neither Steam's default
for an entry nor a Steam app's own entry was read; and only A, B, Down on the D-pad, the left stick
pushed down, the right stick with its click, and the triggers were pressed. Outside Steam and with
Steam Input off the page listed no pad, but the logs do not show that ten presses were made there
(`R-sws-2-sws-2.1`). The other rows stay as the answer to a pad that behaves otherwise.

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
issues"). The Tauri app is owed nothing of its own here, and no slice edits `desktop/tauri/`; the
page's own keyboard is in the shared bundles, so it gets that. Its page
already gets `blur` when its overlay opens. It offers none of the verbs below, so the client's
browser defaults run in it. sws-5's launcher and focus rules are in the shared bundle, so they
reach it with no code of its own; its desktop e2e must stay green.

## Contracts

Shared by the slices that name them. Each follows an existing pattern.

- **`client/src/input/padGate.ts`** (sws-5, monster-realm#1130, merged; pure, no import of a shell module): given
  the reasons the pad may be elsewhere, each a `() => boolean`, it answers whether any holds now
  and whether that has just begun. The game and the launcher each make their own. Both hold two
  reasons: a window without the focus (the game in the desktop shell only) and the open overlay
  (`overlayReason`, `client/src/platform/overlay.ts`, sws-6, monster-realm#1142). sws-7 (monster-realm#1153, merged)
  added the game's pending keyboard request; sws-8 adds the launcher's.
- **The overlay's state** is built (sws-6). Each preload keeps it (`watchOverlay`): the window's
  arguments, then the main process's messages. A key press that is no repeat, or a pointer press,
  that reaches the page while it reads open makes it closed until the page is next told open; the
  slices below call this the press rule. While a keyboard request of the window is pending a key press does
  not count, so what Steam's keyboard types leaves the pause standing; a pointer press still ends it (sws-7).
- **What a window does with it.** Every frame it asks the gate before anything else reads the pad.
  When the pause begins it lets go of everything held (`releaseOnFocusLoss` in the game). While it
  lasts it reads the pad and calls `releaseAll()`, so a button held as it ends acts only once
  pressed again. That is what `pollPad` already does at a session-terminal phase change.
- **The window gaining the focus lets go too.** A covered or minimised window runs no animation
  frames, so the gate cannot see that the pad was away. `padWindowFocused` (`shell/input.ts`,
  desktop shell only, on `window`'s `focus`) and the launcher's `windowFocused` (`padKeys.ts`) let
  go of everything held. The launcher also acts on nothing for its first 30 pad reads
  (`SETTLE_READS`; a read is an animation frame, so 30 are 0.21 s at the operator's 144 frames a
  second). In sws-2's start with Steam Input on, three pages of three opened under a held button
  listed the pad at read 1 with the button down, so 30 were enough there and the rule is needed. If
  they prove too few elsewhere, the fix counts time, not reads. The game's
  page has no such rule: a direction already held when A is let go on a world is a press there once
  the page lists the pad.
- **The bridge verbs** follow `openExternal`: a port under `client/src/platform/` holds the
  browser's answer, `readShellHost` lists the verb, `gamePreload.ts` implements it, and the check
  behind it is in `desktop/electron/src/`. They are Electron's alone, as `accountToken` is, so
  their checks are TypeScript and not in `shell-core`.

| Verb | Shape | Browser default | Slice |
| --- | --- | --- | --- |
| `overlayOpen` | `() => boolean`: the overlay's state as the shell last told this window; also on `LauncherBridge` | `false` | sws-6 (built) |
| `showKeyboard` | `(field: {x, y, width, height}) => Promise<'closed' \| 'unavailable' \| 'busy'>`, in CSS pixels of the page; also on `LauncherBridge`. `closed`: Steam's keyboard was shown and the request has ended. `unavailable`: Steam drew none, and the page shows its own. `busy`: an earlier request is pending, so Steam's may still be drawn and the page shows nothing | `'unavailable'` | sws-7 (built), the launcher's half sws-8 |

- **The page's own keyboard** (sws-10; sws-8 mounts it in the launcher): one module that both bundles
  import, with no import of a shell, a store or the catalog. The caller hands it the words it shows.
  sws-10's section holds its behaviour.

## What each check can prove

| Proved by | Covers |
| --- | --- |
| Unit tests | The launcher's key mapping, the gate, the shell's argument checks, and the rule that only the window in front acts: Playwright emulates focus in every page, so no hosted e2e can show a window without it (on the Windows host the answer was read as each window's own, over two starts of the app: `docs/local-play.md` §2, "The overlay opening in the app") |
| The browser e2e, on Linux with a mocked `navigator.getGamepads` | The page's own keyboard typing a name that is saved |
| The hosted e2e, on Linux with the Steam fake (`desktop/e2e/steamFake.cjs`) and a mocked `navigator.getGamepads` | The launcher and the game on the pad alone; the overlay's state reaching the page and stopping the player; the keyboard being asked for with the right field; typed text being saved |
| The operator's Windows host only | That Steam posts the overlay's state in the app; that its keyboard draws and types into the page; what a real pad looks like to the page. These are sws-1, sws-2 and sws-6 (built), and sws-11 |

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
| An action set of the game's own (per-action rebinding in Steam, Steam's glyphs), an official controller configuration, and the pad check repeated on the game's own app id, with what sws-2's run could not show: a pad the page lists without Steam Input (an Xbox pad), its ten presses made in all three starts, whether the page then lists it beside Steam's pad, and the first `navigator.getGamepads()` after a covered window is shown again | Follow-up row `R-m21b3-spec-NOTE3AE36C` | Each needs the game's own app (acs-11) and a page of the Steamworks site only the operator can edit |
| The overlay, the pad and the keyboard on Linux, the Steam Deck and macOS | The same row | No such machine is available; `docs/local-play.md` §2 lists them as unmeasured |
| Answering the shell's native windows with a pad: the box that asks before a world is deleted, the save dialog, and the box that says why a world closed or did not open | Follow-up row `R-m21b3-spec-NOTEB02A8E` | They are the operating system's windows, and moving them into the pages is work of its own. sws-5.3 keeps the pad from opening the first |
| The pad's keycaps staying up while Steam's keyboard types | None, by design | Its key presses look like any keyboard's, so the hint bar shows key names until the next pad press puts it right |
| Glyphs per pad vendor | `R-close-M-gamepad-PADGLYPHS` (open) | Presentation only; Steam's emulated pad is an Xbox pad, whose glyphs are the ones shown |
| Prediction, a language's own layout and an input method (Japanese, Chinese, Korean) on the page's own keyboard | None, by design | It types the characters sws-10.2 names. Steam's keyboard has the rest where it is offered |
| Lobbies, P2P, achievements | M-steam-features | PLAN §9 |

## Post-integration verification

On `master` once the last slice has merged: `just ci`, `just desktop-test`, `just desktop-e2e
electron` and `just desktop-e2e tauri` are green; the bindings are unchanged (no slice touches the
module); the e2e journeys of sws-5 to sws-8 pass in one run; `docs/local-play.md` §2 holds a row
for each live criterion.

## Risks and decisions

- `decision-defaulted:sws-steam-input-route=browser-gamepad-path`. Confirmed by sws-2 (row 1); the
  game's `docs/DECISIONS.md` holds it and what reopens it.
- `decision-defaulted:sws-two-pads=each-pad-counts-until-measured`. Stands: one pad was listed, so
  sws-2's run neither confirmed nor reversed it. A start that shows two takes the table's second row.
- `decision-defaulted:sws-unfocused-window=pad-ignored`, in the desktop shell only. The launcher
  can stand beside a game window, and one press would otherwise act in both. A browser tab is
  unchanged.
- `decision-defaulted:sws-launcher-b=escape`. B does what Escape does in the launcher, which on its
  first page ends the app. It is the keyboard's rule there (M-local-play, Notes).
- `decision-defaulted:sws-keyboard-trigger=explicit`. Steam's keyboard appears when the player
  presses A on a field or opens the nickname row, never because the cursor passed over a field:
  Profile puts the focus on Name as it opens. The page's own keyboard follows the same rule.
- **The page has a keyboard of its own** (operator, 2026-12-27), for any text field and wherever
  Steam's is not offered, a browser included. It reverses this spec's first deferral of one. Steam
  draws its own only in Big Picture mode or on a Steam Deck, so without it a pad cannot type on a
  desktop. The operating systems' keyboards are no substitute: Windows 11's touch keyboard has a pad
  layout the player must choose, and no Linux desktop was found to offer one a pad can work.
- **A pad left dead.** Two pauses end only when Steam says so. The overlay's also ends on any key or
  pointer press, which the page does not get while the overlay is open (the press rule); a closing the page never hears leaves a player who has only a pad paused until such a press. The keyboard's
  also ends when the field loses the focus (sws-7, built). Steam's answer to a shown keyboard cannot be
  counted on (sws-1), so sws-7's pending request ends on the overlay's `closed` and on a bound of 120 s too.
- **The published binding can take the app down** ("What exists", the last two rows). sws-9
  (built) replaced it on Linux x64 and Windows x64 with a build without the two faults; macOS keeps
  it. sws-7's handler never asks twice. The build's keyboard fix has been read and never run. With the
  patched build the app outlived an orderly shutdown of Steam on Windows (sws-6: the game's window
  closed, the launcher came back, and it ran on through Steam's next sign-in). That build named no
  account service, so it made no second start of Steam; that path is proved only by unit tests and
  the hosted e2e with the Steam fake.
- **Limits sws-6 keeps.** `initSteam` says closed at every call, so an overlay that is open during a
  later start reads closed until Steam's next report. The handle `callback.register` returns is not
  kept: a binding whose handle disconnects when dropped would need it kept.
- `decision-defaulted:sws-overlay-signal=patched-binding`: sws-1's judge put it at 85 of 105 against
  81 for a native module of our own. What reopens it is in the game's `docs/DECISIONS.md`, "The Steam
  overlay's state comes from Steam's callback, through the project's own build of the binding".
- **A desktop layout.** Started outside Steam, or with Steam's desktop layout active, a pad may
  also send keys and mouse moves. The page cannot tell those from a real keyboard. In
  sws-2's run it did not happen with Steam Input on. A `keyup` with `key` "Unidentified" and mouse
  moves reached the page in the start outside Steam, and no log names their sender.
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
  `R-lpw-14-QUITFLAKE` (MED, a friends-server test) is closed (#1136). `R-sws-1-NOTE9F3936` (MED, the abort above) is fixed (#1134).
  `R-sws-1-NOTE60B5D7` (LOW, Shift+Tab types a tab into a focused field on Windows) stays with the
  review, and so do sws-6's three, all LOW: `R-sws-6-NOTEB9A01B` (a touch begun before the overlay opens
  still presses B), `R-sws-6-NOTE6B0BE2` (Enter held as the overlay closes presses the focused button at
  each repeat) and `R-sws-6-NOTEA5CA14` (one start with its launcher beside its game was not read, nor
  which of the two windows the overlay draws over), and sws-2's `R-sws-2-NOTEAAD023` (LOW: a pad button
  held as the overlay opens read as let go 15 ms before the page was told, so sws-6's pause does not
  cover it, and in the launcher A presses the focused control and B is Escape; whether Steam or the
  thumb let go is not logged). The rest are LOW.
- **Test census** (2026-12-26): no duplicate, orphan or protected-churn row on these paths.

## Slices

### sws-10 — the page's own keyboard: a pad types in any text field of the game where Steam draws none

type: feature · tier: hard · size: M
touches: client/src/ui/padKeyboard.ts, client/src/ui/padKeyboard.test.ts, client/src/shell/padTyping.ts, client/src/shell/padTyping.test.ts, client/src/shell/input.ts, client/src/shell/input.test.ts, client/src/main.input.test.ts, client/src/main.ts, client/src/platform/keyboard.ts, client/src/platform/keyboard.test.ts, client/src/platform/overlay.ts, client/src/platform/overlay.test.ts, client/src/styles.css, client/index.html, client/src/ui/i18n/messageIds.ts, client/src/ui/i18n/catalog.en.ts, client/src/ui/i18n/catalog.fr.ts, client/src/ui/i18n/catalog.test.ts, client/src/ui/sessionModel.test.ts, client/e2e/pad-typing.spec.ts, desktop/electron/src/steamKeyboard.ts, desktop/electron/src/steamKeyboard.test.ts, desktop/electron/src/gamePreload.ts, desktop/e2e/pad.spec.ts, docs/refactors/client-platform.md, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [sws-7]
closes: R-sws-7-sws-7.5, R-sws-7-sws-7.9, R-sws-7-sws-7.10, R-sws-7-sws-7.11, R-sws-7-sws-7.2, R-rb-180-UNREACHABLECOPY

- **What sws-7 left** (monster-realm#1153): a pad's A on a focused editable text field asks the shell and
  goes nowhere else. Where the shell answers `unavailable` or `busy`, and in a browser, nothing opens.
  Before sws-7 that press reached the screen (in the nickname row it was the commit). In a browser
  `padTyping.ts` asks nothing at all: its `AskShell` answers `undefined` where the bridge has no verb.
  This slice must open the page's keyboard on that branch too.
- **What to build on:** `padTyping.ts` holds the one pending request; `shell/input.ts` finds the field
  (`askForField`, with `router.ts`'s `isEditableTextField`) and ends a poll that leaves a request pending.
- **The page's own keyboard**, `client/src/ui/padKeyboard.ts`. It opens when the shell answers
  `unavailable`, if the field still has the focus. The focus stays in the field throughout, no key of
  the keyboard can take it, and a real keyboard goes on typing.
  - Buttons: the D-pad and the stick move over the keys and wrap at the ends, A types the key, X deletes
    the character before the caret, Y types a space, LB and RB move the caret, Start is Done, and B
    closes the keyboard and keeps the text. Shift and the page of symbols are keys. The player's pad
    table applies, and the keyboard shows the glyphs of the buttons it uses as the hint bar does. It
    reads the pad ahead of the router, so no press acts twice.
  - Typing edits the field's value at its selection, respects `maxLength` and dispatches `input`, so a
    view reacts as it does to typed text. Done closes the keyboard and dispatches a `keydown` of Enter at
    the field, so each view commits as it does now.
  - It is drawn along the bottom of the window, or along the top where the field would be covered, and
    scales with `--mr-ui-scale`. The pointer can press its keys.
  - It closes, keeping the text, when the field loses the focus while its window keeps it, is hidden,
    disabled or removed, or its frame closes. While the overlay is open or the window is not in front,
    the gate holds the pad and the keyboard stays.
- `busy` opens nothing: Steam's keyboard may still be drawn.
- **The bound** (`KEYBOARD_BOUND_MS`, 120 s): when it ends a request while Steam's keyboard is still drawn,
  the next key typed there ends the overlay's pause, and presses meant for that keyboard act in the page
  too. The press rule must stay suspended for keys until the overlay is reported closed.
- **One line of text, folded in from rb-180** because this slice edits both catalogs:
  `chrome.session.unreachable.body` says the game keeps retrying in the background. Nothing retries on that
  terminal until the player presses Retry. `catalog.test.ts` and `sessionModel.test.ts` hold the English line.
- **Not in this slice:** `R-sws-7-sws-7.4` (LOW). If Steam never reports a closing, the handler answers
  `busy` until the next report, and a pad then gets neither keyboard. Nothing seen so far shows such a
  closing for the overlay's callback.
- Four lines of `client/src/shell/input.ts` have no test that fails without them (sws-4's note): the `capturing`
  argument of `pressEdges`, the release in the `finally` after a capture began, the `syncStack`
  after the accelerators, and the focus guard of a waiting Pad cell. An edit to one of them is
  checked by a test the slice adds, or by reading.

- **sws-10.1:** IF Steam is not running, declines or throws, or the page runs in a browser, THEN THE SYSTEM SHALL open the page's own keyboard for the field, with the field's text as it was.
- **sws-10.2:** WHEN the player works the page's own keyboard with the pad, THE SYSTEM SHALL type at the caret every printable ASCII character and every accented letter of French in both cases, delete, move the caret, and exceed no `maxLength`.
- **sws-10.3:** WHEN the player presses Start or the Done key, THE SYSTEM SHALL close the page's own keyboard and commit the field as Enter does, and WHEN the player presses B, or the field loses the focus while its window keeps it, is hidden or is removed, SHALL close it and keep the text, with no press acting in the screen beneath.
- **sws-10.4:** WHEN the browser e2e, with a mocked pad, no shell and no key pressed, opens Profile and types a name on the page's own keyboard, THE SYSTEM SHALL save that name on the server, with the field uncovered at 1280 by 720 and at 1280 by 800.
- **sws-10.5:** WHEN the bound has ended a request while the overlay is still reported open, and a key then reaches the page, THE SYSTEM SHALL keep the pad paused until the overlay is reported closed or the pointer presses.
- **sws-10.6:** WHILE the terminal for an unreachable sign-in service shows, THE SYSTEM SHALL offer Retry and Continue as guest in its text and claim no retry in the background, in English and in French.
- DoD: sws-10.1 to sws-10.6 green; `just ci`, `just desktop-test` and `just desktop-e2e electron` green.

### sws-8 — a pad types in any text field of the launcher, so a first world needs no keyboard

type: feature · tier: routine · size: S
touches: desktop/electron/src/channels.ts, desktop/electron/src/steamKeyboard.ts, desktop/electron/src/steamKeyboard.test.ts, desktop/electron/src/launcherPreload.ts, desktop/electron/src/main.ts, desktop/launcher/src/bridge.ts, desktop/launcher/src/padKeys.ts, desktop/launcher/src/padKeys.test.ts, desktop/launcher/src/main.ts, desktop/launcher/src/style.css, client/src/ui/padKeyboard.ts, client/src/ui/padKeyboard.test.ts, desktop/e2e/pad.spec.ts, desktop/e2e/shell.spec.ts, docs/local-play.md, ARCHITECTURE.md
after: [sws-7, sws-10]

- Contract: `LauncherBridge` gains `showKeyboard`, on a channel of its own with its own
  `ipcMain.handle` line behind `fromLauncher`: no registration answers two pages. Both lines call
  sws-7's one handler, which holds the one pending request, so it is built in `main` itself and handed
  to each page's part where those exist. The handler must be told which window
  asked: sws-7's reads the scale of the game window alone (`main.ts`: its display's scale times its zoom),
  and the launcher's rectangle is converted at the launcher's. The launcher's key lists in `desktop/e2e/shell.spec.ts`
  gain the member. `padKeys.ts` asks for it for A on a text field, in place of sws-5.2's nothing, and its
  gate gains the pending request as a reason. Enter from either keyboard submits the form, as a
  typed Enter does. On `unavailable` the launcher opens sws-10's `padKeyboard.ts`, styled in its own
  sheet, with the default pad table, and feeds it the pad's edges ahead of the page's own. "Editable
  text field" is sws-7's rule, so the read-only invite is none. Tauri's launcher has no such verb and
  opens the page's keyboard.

- **sws-8.1:** WHEN the player presses and releases A on an editable text field of the launcher, THE SYSTEM SHALL ask for Steam's keyboard with that field's rectangle, act on no pad press until the shell answers or the field loses the focus while its window keeps it, and on `unavailable` open the page's own keyboard for that field.
- **sws-8.2:** WHEN the field is a password, THE SYSTEM SHALL pass the shell its rectangle and nothing else, show its text nowhere but masked in the field, and write no text of any field to a log.
- **sws-8.3:** WHEN the Electron e2e, with a mocked pad, the Steam fake typing and no world yet, names a world in the launcher and creates it, THE SYSTEM SHALL open that world and the main menu on Start, with no key pressed but the fake's.
- **sws-8.4:** WHEN the Electron e2e, with a mocked pad, no Steam and no key pressed, types in each of the launcher's five fields and creates a world, THE SYSTEM SHALL hold in each field what was typed and open that world.
- DoD: sws-8.1 to sws-8.4 green; `just ci`, `just desktop-test` and `just desktop-e2e electron`
  green.

### sws-11 — Steam's keyboard over the built app, and outside Big Picture, on the operator's host

type: feature · tier: hard · size: M
touches: desktop/electron/src/steam.ts, desktop/electron/src/steam.test.ts, desktop/electron/src/steamKeyboard.ts, desktop/electron/src/steamKeyboard.test.ts, desktop/electron/src/main.ts, desktop/e2e/steamFake.cjs, desktop/e2e/pad.spec.ts, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md
after: [sws-7, sws-8]
closes: R-sws-7-sws-7.7, R-sws-7-sws-7.12

- **The first sitting was held** on 2026-12-27 (monster-realm#1151 has the log): start `op-20261227T2214` of
  `C:\dev\mr-sws7\tools\operator-keyboard.ps1`, the app built at `dc053647`, app 480, Steam in Big Picture
  mode. A copy of its summary and captures is in the harness's `memory/projects/gates/sws-7.probe/out`.
  - **Steam's keyboard types into the built app, so the request to Steam stays.** It was shown for both
    fields, its keys reached the focused field as trusted events, Enter closed it, and the request then
    answered `closed`.
  - **It is clear of both fields.** In the captures it covers rows 194 to 718 of 720; Name is at rows 133 to
    154 and Nickname at 94 to 115. The log says "not read" because the script's colour threshold (30) misses
    dark keys over the dark page; the rows above come from the same comparison with the threshold at 6.
  - **Nickname:** q, w, e, Backspace, Enter; the server held "qw". All of sws-11.1.
  - **Name:** q, w, e, one more key that added a character, then Enter, with no Backspace. The capture taken
    after it shows the player's name as "qwe". The log's "the server holds the text: no" compares with "qw",
    the text the script had asked for. So typing and saving are shown for Name, and Backspace is not.
  - **No pad's A was seen.** The page listed no pad (a start outside the library, as sws-2 found), so the
    script made both requests through the bridge, 25 s after asking for the press.
- **What sws-11.1 still needs:** Backspace on Name, as one more step of the second sitting, taken with Steam in
  Big Picture mode (the sitting's other steps are in desktop mode), and the record in `docs/local-play.md`
  §2, whose paragraph "Not measured: Steam's keyboard over the built app" is out of date. That sitting
  starts from the library, so the same step can show whether a pad's A makes the game ask.
- **The second sitting's script is not written.** The run that takes this slice writes one for the three
  routes below, tries what it can without a hand, and asks for the rest.
- **Steam's desktop keyboard, measured 2026-12-27 on the operator's host** (Steam in desktop mode; the
  probe was in `C:\dev\mr-bpm1`, which was gone from the host on 2026-12-28; no pad was used):
  - `steam://open/keyboard?XPosition=&YPosition=&Width=&Height=&Mode=0` draws Steam's keyboard in a
    window of its own only while no process of the game has started Steam. It takes the foreground for
    a window of Steam's, and h, i, Backspace and Enter clicked on it did not reach the page, also
    after Electron's `focus()` had answered that the window was focused.
  - Once the process has called `init`, the same address draws nothing and the game's window still
    loses the focus. So it was outside the library, and in one library start with the overlay loaded.
  - `showFloatingGamepadTextInput` answered `false` in a start outside the library. In a library start
    with the overlay loaded, in desktop mode, it has not been called.
- **The attempt at Steam's keyboard outside Big Picture (sws-11.2)** is bounded: one sitting on the host,
  desktop mode, a start from the Steam library with the overlay loaded, and three routes, each asked
  once with a field focused: the floating call; `showGamepadTextInput`, whose text comes back through
  the binding; and the address above followed by bringing the game's window to the front, read from
  `GetForegroundWindow` and not from Electron. The run writes nothing into Steam's directories or
  settings; the library entry it needs is the operator's `mr-sws2-probe`, or a step in the operator's
  script. A route works when typed text lands in the field, the game has the foreground at the end, and
  closing is told to the app. The first that works is built into the handler ahead of `unavailable`; if
  none does, nothing is built and the record says so. No route may take the focus from a player for
  whom it then draws nothing.

- **sws-11.1:** WHEN the app runs on the operator's Windows host as app 480 with Steam in Big Picture mode, THE SYSTEM SHALL show Steam's keyboard clear of a field that lies outside one of its two zones, put what it types into the field, correct it with Backspace and save it with Enter, for the name and the nickname, recorded in `docs/local-play.md` §2.
- **sws-11.2:** WHEN the app runs on the operator's Windows host from the Steam library with Steam in desktop mode, THE SYSTEM SHALL have tried the three routes named above, with what each did recorded in `docs/local-play.md` §2, and SHALL use the first that works ahead of the page's own keyboard.
- DoD: sws-11.1 and sws-11.2 recorded; if code changed, `just ci`, `just desktop-test` and `just desktop-e2e electron` green.
