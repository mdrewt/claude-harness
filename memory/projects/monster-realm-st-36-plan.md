# st-36 plan — client platform: the commands (`shell/commands.ts`)

Spec: `structure.spec.md` §st-36 (`type: refactor · tier: hard`, an interface change). Base `72e43d3d` (= origin/master).
Worktree `.claude/worktrees/st-36`, branch `slice/st-36`. Scratch: `/tmp/st-36-work.4ksvDI`.

## Measured at base 72e43d3d

- The thirteen names are top-level in `client/src/main.ts` as the spec says: six `const` (`DONE` :474,
  `careInFlight` :476, `actionFeedback` :489, `SHOP_BUY` :494, `SHOP_SELL` :495, `RENAME` :496), one `interface`
  (`ActionKinds` :480), six `function` (`dispatch` :502, `refusedShopQty` :867, `refusedInBattle` :878,
  `applyStack` :891, `closeFrame` :896, `endedLine` :949). No `client/src/shell/commands.ts`.
- Between them, `main.ts` keeps `STOP_TYPING_TARGETS`/`stopTyping` (:913-934, row 14's) and `protocolMismatchLine`
  (:936-945, stays per client-platform.md §2.1). The block is two ranges: 466-912 (the seam comment 466-471 + the
  twelve) and 947-960 (`endedLine` + its doc).
- `careInFlight`'s one write outside `dispatch` is `careInFlight.clear()` in `onReconnect` (:2511). No other reader.
- **No hidden dependency.** Every binding the moved bodies read is declared in a shell module or a `ui/`/`tactics/`
  module, and the shell ones are exactly module-map row 17's import column: `config` (PARTY_SIZE), `views`
  (helpView), `feedback` (route, reportError, reportPaintError, paintToast, announceNow), `session` (store,
  identity, conn, liveReducers, sendGuarded, privacyLinkLive), `notices` (markAnswered, releaseAnswered),
  `battleFrame` (tacticsBattle, continueOutcome), `frames` (contextStack, overlayVerdict, worldIsBare, syncStack,
  hideFrame), `account` (SIGN_IN_OFFER, applyClaim, applyPrivacy), `screens` (openHelp, openTradeEditor,
  notePendingTradeOpen, dropPendingTradeOpen, shopOpen, stepShopOpen), `menu` (openMenu, holdSignInGate,
  signInGateView), `interact` (eligibleChallengeIds, ownPartyIds), `bugReport` (downloadBugBundle). No `main.ts`
  binding but `careInFlight`, which moves.
- `main.ts`'s remaining readers: `installCommandPort({ dispatch, applyStack })` (:415), the router's `command` effect
  (:1056), the accelerator's `applyStack` (:1116), view handlers in `main()` (:2144-2231), the frame loop's
  results auto-advance `dispatch({ kind: 'pop' })` (:2752), the reconnect clear (:2511).
- **Spec error (DECISIONS):** "Four message channels, chosen by one policy table" (`docs/DECISIONS.md:1695`) names no
  file at base: the decision-log docs slices moved its mechanics to `ARCHITECTURE.md`. The sender sentence is
  `ARCHITECTURE.md:1839` ("`main.ts`'s care, shop and rename outcomes name a kind"). So `docs/DECISIONS.md` gets no
  edit; the pointer moves in `ARCHITECTURE.md`. (Spec note.) `client-shell.md`'s "Prose that … follows" bullet that
  names the DECISIONS entry is false at base too.
- Catalog keys: `main.ts`'s pinned list loses exactly the spec's 11 (`chrome.rename.updated`,
  `chrome.status.partyFull`, `dialogue.ended.{leftZone,npcGone,walkedAway}`, `menu.disabled.inBattle`,
  `raising.feedback.cared`, `shop.feedback.{buy,sell}.{count,item}`) and keeps 6 (`chrome.status.privateHostNotice`,
  `chrome.status.serverNewer`, `chrome.status.serverOlder`, `interact.choose`, `interact.confirm.challenge`,
  `interact.entry`). No moved key is also resolved by what stays. Union unchanged.
- Mocks in `main.*` suites: `./ui/i18n/resolver` (one suite), `./ui/boxView`, `./ui/screens/index` etc. are keyed by
  module, so they reach `commands.ts` as they reached `main.ts`. `commands.ts` imports no wasm export: no stub change.
- Module evaluation order: `commands.ts` sorts after `./shell/commandPort`; at that point account, battleFrame,
  bugReport, movement, frames, session, feedback, config, views, inputState, screenContext, commandPort have run.
  It pulls notices, screens, interact, menu in the same relative order they ran in at base (inside
  `./shell/interact`, then `./shell/menu`). New earlier evaluations: possibly `tactics/draft`, `tactics/strings`,
  `ui/careAction`, `ui/shopModel`, `ui/statusModel`, `ui/tradeSessionModel`, `ui/battlePolicy`, `ui/boxModel`
  (before `./shell/config`'s no-op import instead of at `./tactics/draft`) — red-team checks for import-time effects.

## Build

1. **`client/src/shell/commands.ts`** (new): a header comment, the imports, then base lines 466-912 and 947-960
   copied verbatim by script, in base order, with `export` added to `dispatch` and `applyStack` only; then the owner
   function at the end:
   ```ts
   // --- the owner function main.ts calls ---
   /** The reconnect's clear of the care in flight: the SDK never settles a reducer promise after a drop, so a care
    *  sent before it would hold its monster's slot for the life of the page. `onReconnect` calls it. */
   export function clearCareInFlight(): void { careInFlight.clear(); }
   ```
   Module scope: `DONE`, the `careInFlight` map, three sink closures — registers nothing, writes no document,
   resolves no string. `careInFlight` stays unexported (nothing outside the module reads it).
2. **`client/src/main.ts`**: the two ranges are gone; one import `{ applyStack, clearCareInFlight, dispatch }` from
   `./shell/commands` (biome's slot: after `./shell/commandPort`); `careInFlight.clear();` → `clearCareInFlight();`
   on the same line, comment kept. Unused imports drop (37 measured by probe; tsc/biome confirm).
   `installCommandPort({ dispatch, applyStack })` unchanged. Outside the import block, head `main.ts` is byte-identical
   to the scripted removal plus that one call site.
3. **Comments the move makes false** (comment-only; `touches-delta:`), production files (implementer):
   `ui/i18n/catalog.en.ts` + `catalog.fr.ts` (the care, rename `main.ts:2801`, buy×2, sell×2, refusedInBattle, endedLine×3
   call-site lines), `ui/i18n/messageIds.ts:486`, `ui/screens/types.ts:4`, `ui/shopModel.ts:9`, `ui/helpView.ts:6`,
   `ui/renameView.ts:15`, `ui/dialogueModel.ts:17`, `ui/overlayRegistry.ts:15`, `ui/careAction.ts:13-14`,
   `tactics/tacticsBattle.ts:534`, `shell/bugReport.ts:3-4`, `shell/screens.ts:4-7` + `:572`. Test files (tester):
   `ui/shopModel.test.ts:1041`, `ui/i18n/catalog.test.ts:958`, `main.controls.test.ts:4782`, plus any `main.*`
   comment naming `main.ts` as the home of a moved name (not "main.ts" meaning the booted app).
4. **Docs**: `client-platform.md` §4 row 13 + item 13 gone, §2.3 row 16 "none: built"; `client-shell.md` shared
   collections row `careInFlight` → its writers are `dispatch` and `clearCareInFlight`, the proposals table loses the
   `commands.ts` row, the "Prose that follows" list loses the DECISIONS bullet and `dispatch`/`applyStack` from the
   ARCHITECTURE bullet; `ARCHITECTURE.md` a `shell/commands.ts` passage after `shell/bugReport.ts`'s, and the passages
   the move makes false (notices :1219-1220, battleFrame :1239-1243, account :1303-1305, screens :1332-1346, menu
   :1358-1359, interact :1383, bugReport :1392, UI :1789-1790, feedback channels :1839).

## Contracts — `client/src/shell/commands.ts`

Runtime exports, exactly these 3:
`dispatch(command: Command, line?: OutcomeLine): Promise<void>`, `applyStack(prev: Stack, next: Stack): void`,
`clearCareInFlight(): void`.
Private: `DONE`, `careInFlight`, `ActionKinds`, `actionFeedback`, `SHOP_BUY`, `SHOP_SELL`, `RENAME`,
`refusedShopQty`, `refusedInBattle`, `closeFrame`, `endedLine`.

## Tests (tester, opus)

- `client/src/shell/commands.test.ts` (new): export roster + types; inertness at import (no store/window/document
  registration, no document write, no catalog resolve); `clearCareInFlight` (the interface): a never-settling care
  holds the slot, the clear frees it, the stale care's late settle does not free the newer one; `dispatch` through
  the real registry (no module mock): the battle refusal, the shop-qty refusal, the shop/rename/care sinks and kinds,
  party full, the conversation-ended lines + dismiss, the sync arms' settled promise; `applyStack`/`closeFrame`: top
  first, text entry, dialogue dismiss, battle continue, default hide, then sync.
- `client/src/ui/i18n/catalogParity.test.ts` (the named pin, PARITY-02): roster gains `shell/commands.ts`; 11 key
  lines leave `main.ts`'s list; a `shell/commands.ts` block pins its 11; the union spread gains `...commands.calls`;
  the fixed union list byte-identical.
- Comment edits listed in Build 3 (test files).
- Red run: `commands.test.ts` fails to resolve `./commands`; PARITY-02 fails on the roster.

## Plan review (red-team, round 1)

- Module evaluation order: measured identical for all 185 existing modules (scratch `order.mjs`); `commands.ts`
  evaluates 179th of 186, first-new neighbour `ui/careAction.ts` (no top-level statements). My "new earlier" list was
  wrong: those modules already run through interact/menu/screens.
- `import type` for `OutcomeLine` and `SinkKind` (factory-only `./ui/boxView` mocks in `main.dispatch`/`main.claimCode`);
  keep `t as i18nT`.
- Whole-file absence scans that read `main.ts` by path, NOT pins of the moved code (their subjects stay):
  `net/connection.test.ts` E1-MAIN-01/03/04 (no `joinGame`, no `reducers[` in main.ts + shell/account.ts; subject:
  the claim join in `applyClaim`, `client-shell.md`'s table: "Follows account.ts … none"); `ui/screens/mainMenuScreen.test.ts`
  UIF15C.1 (no `menuState.level`/`MenuLevel`/`menuOptions` in main.ts + shell/menu.ts; the moved code reads no
  menuState). Precedent: st-31..35 moved reducer-calling code (sendGuarded, sendIntent, runInteract, the screens' sends)
  out of E1-MAIN's sight with no edit. Disposition: none; PR confirms by grep that head `commands.ts` holds no
  `joinGame`, no `reducers[`, no `menuState`. Follow-up note: E1-MAIN covers two of the shell's reducer-calling files.
- `clearCareInFlight()`'s deletion is killed by `main.controls.test.ts:5194`; its position inside `onReconnect` is not
  pinned by any test (not a regression; the PR says so).

## Risks / what might not be met

- The one new `main.ts` call site (`clearCareInFlight()`) must be killed by `main.*`:
  `main.controls.test.ts` QF9-3-BOOT-CARE-GUARD-CLEARED-ON-RECONNECT should red when it is deleted — measure.
- The import moving earlier (module evaluation order) — red-team.
- DECISIONS spec error — spec note; no edit.
