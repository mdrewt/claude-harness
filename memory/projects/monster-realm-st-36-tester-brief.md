# st-36 tester brief — `client/src/shell/commands.test.ts`, the catalogParity pin, comment re-points

Worktree: `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-36`. Write ONLY there,
and only to the files this brief names. You have no shell: the orchestrator runs everything and sends back failures.

`type: refactor`, an interface change: the commands leave `client/src/main.ts` for a new `client/src/shell/commands.ts`
(it does not exist yet; your new test file is the red run: it fails to import `./commands`). The code under test is
`client/src/main.ts` lines 466-912 and 947-960 at base: `DONE`, `careInFlight`, `ActionKinds`, `actionFeedback`,
`SHOP_BUY`, `SHOP_SELL`, `RENAME`, `dispatch`, `refusedShopQty`, `refusedInBattle`, `applyStack`, `closeFrame`,
`endedLine`. READ THEM: the module's bodies are those bodies verbatim. Also read `main.ts:2505-2512` (the reconnect
path's `careInFlight.clear()`, which becomes `clearCareInFlight()`), and `client/src/shell/commandPort.ts`. Spec:
`specs/monster-realm-v2/structure.spec.md` §st-36 (harness root `/home/mdrewt/projects/ai-apps/claude-harness/`);
criteria ST36.1, ST36.2. Plan: `memory/projects/monster-realm-st-36-plan.md` (harness root).

## Contracts — `client/src/shell/commands.ts`

Runtime exports, exactly these 3:
- `dispatch(command: Command, line?: OutcomeLine): Promise<void>` — base `main.ts:502-862` verbatim. `Command` from
  `ui/screens/types.ts`, `OutcomeLine` from `ui/boxView.ts`.
- `applyStack(prev: Stack, next: Stack): void` — base `:891-894` (closes every frame `next` drops, top first, through
  the private `closeFrame`, then `syncStack()`). `Stack` from `ui/contextStack.ts`.
- `clearCareInFlight(): void` — NEW, the owner function: `careInFlight.clear()`. `main()`'s `onReconnect` calls it
  where it called `careInFlight.clear()`.

Private (not exported): `DONE`, `careInFlight` (a `Map<bigint, object>`), `ActionKinds`, `actionFeedback`,
`SHOP_BUY`, `SHOP_SELL`, `RENAME`, `refusedShopQty`, `refusedInBattle`, `closeFrame`, `endedLine`. Reach them through
`dispatch` and `applyStack`.

It imports `Identity` from `spacetimedb`; `tactics/draft` (`isAlreadyActing`), `tactics/strings` (`queueTooLate`);
`ui/` modules (`battlePolicy`, `boxModel`, `careAction`, `contextStack`, `feedbackPolicy` type, `i18n/resolver` as
`{ t as i18nT, tf }`, `screens/types` type, `shopModel`, `statusModel`, `tradeSessionModel`); and the shell modules
`account`, `battleFrame`, `bugReport`, `config`, `feedback`, `frames`, `interact`, `menu`, `notices`, `screens`,
`session`, `views`. NOT `commandPort` (it is the dispatcher). Module scope: `DONE = Promise.resolve()`, the empty map,
three sink closures (`actionFeedback(...)` returns a function; no string is resolved). It registers nothing on
`store`/`window`/`document`, writes nothing to the document and resolves no catalog string at import.

## Rules

- **No module mock** (`vi.mock`/`vi.doMock` forbidden in `commands.test.ts`: "no mock added"). Follow
  `client/src/shell/interact.test.ts` (closest sibling: same harness, recording views, a recording link) and
  `client/src/shell/screens.test.ts` / `menu.test.ts` / `bugReport.test.ts`: `vi.resetModules()` + dynamic imports of
  `./commands` and of every shell module you drive, in the same registry. Fakes enter only through `mountViews`
  (recording views), `mountFeedback` (a real status element and a real toast, to read what the toast shows),
  `adoptConnection` (a link whose `live().reducers.*` record calls and return promises you control, and whose
  `linkFrozen()` you control), `adoptIdentity`, `installCommandPort({ dispatch, applyStack })` with the FRESH
  module's own two functions, as `main.ts:415` does (some paths reach the port, e.g. `closeTradeEditor`; never a
  recording stand-in for the module under test), `installHintHost`, `installMenuHost`, `installBattlePort`, and real
  store rows (`store.upsert*` + the store's batch flush). Spies go on globals and dependency instances only
  (`console.error`, `performance.now`). A fresh registry per test (`beforeEach`): `careInFlight`, `contextStack` and
  the toast are module state.
- **Reach states for real.** A battle base on the stack comes from the real `frames`/`battleFrame` state (a store
  battle row + `reconcileStack()`, as `frames.test.ts` / `interact.test.ts` do), never a fabricated stack value. An
  upper frame comes from a real open (`openFrame`, or the screen's own open) so `applyStack` closes a frame that is shown.
- Pin spec'd values as literals: every en catalog line the moved functions resolve (`client/src/ui/i18n/catalog.en.ts`:
  `raising.feedback.cared`, `chrome.status.partyFull`, `chrome.rename.updated`, `menu.disabled.inBattle`,
  `dialogue.ended.{walkedAway,leftZone,npcGone}`, `shop.feedback.{buy,sell}.{item,count}` with their placeholders), each
  reducer's argument shape, and the message kinds (`shop-buy-ok`, `shop-sell-ok`, `shop-rejected`, `rename-saved`,
  `rename-rejected`, `care-success`, `care-rejected`, `link-down-send`, `party-full`, `dialogue-ended`) where an
  observable channel carries the kind (read `ui/feedbackPolicy.ts` and `shell/feedback.ts`: `route` only tells a
  `hint` kind from the rest, so a swap between two toast kinds — `shop-buy-ok` vs `rename-saved` — shows nothing
  different; assert on what shows, never on a spy of `route`, and list such swaps as equivalent in your report).
- Forbidden: tests that read source text, config text or doc prose. Never a literal `secret:`/`password:`/`api_key:`
  with 8+ chars. No `describe.sequential`; use `describe('…', { sequential: true }, …)` only if the file needs it (a
  bare `describe(` token must appear in the file: `motionPreference.test.ts` S7T-SCAN). One happy-dom document per file:
  restore what you change. New comments state current behaviour: no slice or criterion ids (`qf-9`, `ST36.1`, …) in
  comments (allowed only as a trailing token of a test title), no history wording ("now", "no longer", "moved", "used
  to", "after the move", "the old", "was").
- Inertness test: snapshot `document.documentElement.outerHTML` and the `<html>`/`<body>` attributes after a
  macrotask (strip, snapshot, restore: one document per file pre-sets attributes); count `store.onBatchApplied` calls
  on the fresh store and wrap `addEventListener` on `window` and `document` (undo afterwards); spy the fresh resolver
  (as `interact.test.ts` does) to show no string is resolved at import.
- Each behaviour test must FAIL on a plausible wrong implementation; name it in a comment (`// KILLS: …`). Never a
  vacuous refusal: with no adopted connection `sendGuarded` and `performCare` never call a reducer, so every "nothing
  was sent" assertion runs over a recording LIVE link (`live()` returns the recording reducers, `linkFrozen()` false)
  and is paired, in the same test or a sibling, with a control where the same setup minus the refusing condition sends
  exactly once (so a dispatch that never sends cannot pass). A path that throws must not be swallowed by the test.
- Inertness: import every dependency first, then take the counts, then import `./commands`, and compare (so the
  dependencies' own import effects are neither counted nor hidden).

## Required groups

1. **Roster + types.** `Object.keys(module).sort()` equals `['applyStack', 'clearCareInFlight', 'dispatch']`;
   `expectTypeOf` on each signature.
2. **Inertness at import.**
3. **`clearCareInFlight` (the interface change), through `dispatch({ kind: 'care', monsterId })`:**
   - a care whose reducer promise never settles holds its monster's slot: a second care for the same monster calls the
     reducer zero more times and resolves (the settled promise); a care for ANOTHER monster still sends (control);
   - after `clearCareInFlight()`, the next care for the first monster sends;
   - the stale care's late settle (resolve or reject it after the clear and a newer care) does NOT free the newer
     care's slot: a further care for that monster still sends nothing while the newer one is pending;
   - a settled care releases its slot (resolved and rejected both) without any clear.
   - KILLS: `clearCareInFlight` a no-op; clearing only one monster; the token check dropped
     (`careInFlight.delete(monsterId)` unconditionally); the `has` guard dropped; the slot taken after the send.
4. **`dispatch`, the moved helpers through it** (choose stack and link setups from `frames.test.ts` / `interact.test.ts`):
   - the battle refusal: with a battle base on the stack, a command that is not battle-safe
     (`battleRefused`, `ui/battlePolicy.ts`) sends nothing, shows the `menu.disabled.inBattle` line on the toast and
     announces it at once; the same command with no battle sends (control); a battle-safe command is not refused;
   - the shop quantity refusal: `buy`/`sell` with a quantity `validShopQty` rejects (e.g. `0`, `-1`, `1.5`, `NaN`,
     `2 ** 32`) sends nothing, shows no shop line, and logs one `console.error` naming the kind; a valid `qty: 1` sends;
   - the shop lines: an accepted buy/sell shows the `shop.feedback.*.item` line with qty, name and gold when the shop
     item and item definition rows are loaded, else the `.count` line; a rejected one shows the server's reason (its
     `reduceErrorMessage`); a frozen link shows the disconnected line and calls no reducer;
   - rename: an accepted `setProfileName` shows `chrome.rename.updated`; a rejection its reason;
   - care: with an outcome `line` passed, the line receives `(message, 'ok')` / `(message, 'error')` and the toast shows
     nothing; with no line, the toast shows the care line;
   - party full: `setPartySlot` with every slot taken reports `chrome.status.partyFull` and sends nothing; with a
     free slot it sends `setPartySlot` with the resolved slot;
   - the conversation-ended line: an `advanceDialogue` whose reducer rejects with each refusal `conversationEndReason`
     maps (read `ui/statusModel.ts`) shows the matching `dialogue.ended.*` line and requests the dismiss (the shop-open
     step's dismiss: observe it the way `screens.test.ts` does), only while the same conversation row is current; a
     changed conversation row shows nothing; any other rejection keeps `sendGuarded`'s report;
   - the synchronous arms return an already-settled promise (`pop`, `openTradeEditor`, `dismissDialogue`, `pickShop`,
     `claimSignIn`): `await` resolves within a microtask and nothing is sent;
   - `markAnswered`/`releaseAnswered`: answering a challenge or cancelling a trade session leaves the request out of
     `livePending` while the answer is in flight, and a rejected answer puts it back.
5. **`applyStack` / `closeFrame`:** from a stack with frames above the base to a shorter one, every dropped frame
   closes top first through its own path, then the stack is synced: a text-entry frame closes nothing; the dialogue
   frame is ended through the dismiss (not hidden); the battle frame continues its outcome (`continueOutcome`); any
   other frame's view is hidden (`hideFrame`); after the call the frames' stack lists exactly what is shown.

## Second file: `client/src/ui/i18n/catalogParity.test.ts` (the named pin, test `PARITY-02: I18N-27`, from line 805)

- The resolver roster (`toEqual([` at ~820) gains `'shell/commands.ts'` in sorted position (after
  `'shell/bugReport.ts'`, before `'shell/interact.ts'`), with a one-line comment like its neighbours (what it resolves:
  the care, shop and rename outcome lines, the party-full and battle-refusal lines, the conversation-ended lines).
- `main.ts`'s list (`'main.ts i18n-bound literal keys'`, ~980) LOSES exactly these 11 entry lines and no other line:
  `chrome.rename.updated`, `chrome.status.partyFull`, `dialogue.ended.leftZone`, `dialogue.ended.npcGone`,
  `dialogue.ended.walkedAway`, `menu.disabled.inBattle`, `raising.feedback.cared`, `shop.feedback.buy.count`,
  `shop.feedback.buy.item`, `shop.feedback.sell.count`, `shop.feedback.sell.item`. It keeps
  `chrome.status.privateHostNotice`, `chrome.status.serverNewer`, `chrome.status.serverOlder`, `interact.choose`,
  `interact.confirm.challenge`, `interact.entry`. You may ADD comment lines to the comment block above it (say these keys
  are `shell/commands.ts`'s, pinned below), but do not change or delete any existing comment line. (A removed entry
  line's trailing comment goes with it.)
- Add `const commands = census.find((f) => f.file === 'shell/commands.ts');` with its `throw` like the others, and a
  block like `shell/bugReport.ts`'s, with the message string EXACTLY
  `'shell/commands.ts resolves exactly the command outcome keys, as literal keys'` (the gate parses it), and an
  a11y-none check. The 11 entries, sorted:
  `literal t chrome.rename.updated`, `literal t chrome.status.partyFull`, `literal t dialogue.ended.leftZone`,
  `literal t dialogue.ended.npcGone`, `literal t dialogue.ended.walkedAway`, `literal t menu.disabled.inBattle`,
  `literal t raising.feedback.cared`, `literal tf shop.feedback.buy.count`, `literal tf shop.feedback.buy.item`,
  `literal tf shop.feedback.sell.count`, `literal tf shop.feedback.sell.item`.
- The union's spread gains `...commands.calls,` (after `...bugReport.calls,`), with one added comment line like the
  interact/bugReport ones. The fixed union list is byte-identical. Edit nothing else in the file; check every other
  test in it that names `main.ts` or counts keys per file still holds, and say which.

## Comment re-points (test files; comment-only, a line for a line)

Comments the move makes false: each names `main.ts` as the home of a moved name or its behaviour. Change only the
file name (and the possessive), keep the line otherwise; one line out, one line in, no line added or removed:
- `client/src/ui/shopModel.test.ts:1041` ("main.ts's dispatch call site …") → `shell/commands.ts`'s.
- `client/src/ui/i18n/catalog.test.ts:958` ("the dispatch refusal line (main.ts)") → `(shell/commands.ts)`.
- `client/src/main.controls.test.ts:4782` ("so main.ts holds one care guard PER MONSTER") → `shell/commands.ts`.
- Any other comment in `client/src/main.*.test.ts`, `client/test-util/mainBootHarness.ts` or a test under
  `client/src` that names `main.ts` as the HOME of one of the thirteen names (e.g. "main.ts's dispatch",
  "`refusedInBattle` (main.ts)"). NOT a comment where "main.ts" means the booted app ("the booted main.ts", "main.ts
  hands a view …", "every view callback main.ts hands"), and NOT a stale `main.ts:NNNN` line citation. List every one
  you change, and every candidate you left with the reason.
No assertion, test title, string literal or code line changes in any existing test file.

Report: the tests written, per group; each `KILLS:` mutant; any you could not kill and why; the comment re-points; and,
apart from the tests, any **defect** (base behaviour that looks wrong: do not "fix" it in a test) or **question**.
