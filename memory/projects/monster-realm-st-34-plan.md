# st-34 plan — client platform: the world interaction (`shell/interact.ts`)

Spec: `structure.spec.md` §st-34 (`type: refactor · tier: hard`, an interface change). Base `1d505bec` (= origin/master).
Worktree `.claude/worktrees/st-34`, branch `slice/st-34`.

## Measured at base 1d505bec

- The nineteen names are top-level in `client/src/main.ts` as the spec says: 3 `let` (`lastInteractErrorMessage` :473,
  `interactBatch` :491, `interactMemo` :495), 3 `const` (`worldPort` :623, `ownPartyIds` :745,
  `eligibleChallengeIds` :753), 13 `function` (`interactCandidatesFn` :463, `reportInteractError` :474,
  `worldCandidates` :497, `facedChip` :539, `hintChips` :545, `runInteract` :582, `interactVerb` :656,
  `sizeRowLabel` :673, `closeRowLabel` :679, `requestRowLabel` :684, `interactName` :690, `interactKeycap` :695,
  `interactChipText` :699). `evolutionNoticeOk` is a fourth `let` (:441), assigned only at :2692 in `main()` and read
  only by `worldPort.notices.dismiss` (:639). The batch listener is :492-494. No `shell/interact.ts`.
- **No hidden dependency** (st-33's failure mode checked): every binding the moved bodies read is declared in a shell
  module or a `ui/`/`net/`/wasm module, and the shell ones are exactly module-map row 15's import column:
  `config` (PARTY_SLOT_NONE), `views` (healView, + evolutionNoticeOk), `inputState` (keycap, held), `feedback`
  (pushError, dismissErrorToast), `session` (store, identity, conn, sendGuarded), `screenContext` (bindHealLocation),
  `commandPort`, `notices` (noticeInput, livePending, dismissRequest), `battleFrame` (battleHint, tradedIds), `frames`
  (screenHost, openFrame, frameOpenOf, overlayVerdict), `movement` (predictor), `screens` (openTradeEditor,
  pendingTradeOpen, tradeOpenExpired, openSocial). The only `main.ts` binding is `evolutionNoticeOk`, which the
  spec's interface change takes.
- Readers left in `main.ts`: `dispatch` (`eligibleChallengeIds` :962, `ownPartyIds` :971), the screen-adapter seam
  (`worldPort` :1280), `paintPrompt` (`facedChip`, `interactKeycap`, `interactChipText`, `requestRowLabel`,
  `interactName`, `sizeRowLabel`, `closeRowLabel`, `interactVerb`), the frame loop (`hintChips`).
- **Spec error (catalog keys):** `interact.choose` is resolved twice: in `interactChipText` (moves, :707) and in
  `paintPrompt` inside `main()` (stays, :3014, the listbox's accessible name). `interact.confirm.challenge` (:2983) and
  `interact.entry` (:3007) are also `main()`'s. So `main.ts`'s pinned list KEEPS `interact.choose`; it loses 14 keys,
  not 15; `shell/interact.ts`'s list has 15. The union is unchanged. (Spec note.)
- **views.test.ts constraint:** its `ROSTER` is `Record<keyof ViewHandles, …>` and seven assertions count 23/20/22/21/3
  handles. Adding a key to `ViewHandles` reds typecheck, and adding the roster row reds the counts — an assertion edit
  the refactor rules forbid ("the whole gate passes with every assertion as it was, across the diff").

## Build

1. **`client/src/shell/interact.ts`** (new) takes the nineteen declarations verbatim, in base order, with `export` on
   the thirteen `main.ts` reads (below), and the listener body as `countInteractBatch` (rule 4: a named export, which
   `main.ts` registers by name). Imports: `../ui/i18n/resolver` as `{ t as i18nT, tf }` (bodies verbatim), the wasm
   `interact_candidates_coded`, the `ui/` models, and shell modules `config`, `views`, `inputState`, `feedback`,
   `session`, `screenContext`, `commandPort`, `notices`, `battleFrame`, `frames`, `movement`, `screens`.
   Module scope: three `let` inits, `worldPort` object literal, two const arrows — registers nothing, writes no
   document, resolves no string.
2. **`client/src/shell/views.ts`**: `export interface MountHandles extends ViewHandles { evolutionNoticeOk:
   HTMLButtonElement }`; `export let evolutionNoticeOk: MountHandles['evolutionNoticeOk'] | undefined;` beside
   `evolutionNoticeBanner`; `mountViews(handles: Partial<MountHandles>)` mounts it beside the banner. `ViewHandles`
   keeps the 23 view handles (measured constraint above).
3. **`client/src/main.ts`**: the 19 declarations, the `evolutionNoticeOk` `let` and the inline listener are gone;
   `store.onBatchApplied(countInteractBatch)` stands where the inline listener stood (1st batch listener);
   `evolutionNoticeOk = noticeMount.querySelector('button');` becomes
   `mountViews({ evolutionNoticeOk: noticeMount.querySelector('button') ?? undefined });` (a null button stays
   undefined; `?.click()` is a no-op either way). Unused imports drop.
4. **Docs**: `client-platform.md` §4 row 11 + item 11 gone, §2.2 "`runInteract` from `shell/interact.ts`", §2.3 row 14
   "none: built"; `client-shell.md` command-port row + paragraph line 91 (`interact.ts` caller), Registration order 1
   names `countInteractBatch`; `ARCHITECTURE.md` a `shell/interact.ts` passage after `shell/menu.ts`'s, the views
   passage names the OK button.

## Contracts — `client/src/shell/interact.ts`

Runtime exports, exactly these 13:
`countInteractBatch(): void`, `facedChip(live: boolean): InteractChip | null`,
`hintChips(stack: Stack, chip: InteractChip | null, notices: readonly Notice[], pending: readonly RequestNotice[]): readonly HintChip[]`,
`worldPort: WorldPort`, `interactVerb(action: InteractAction): string`, `sizeRowLabel(key: string): string`,
`closeRowLabel(): string`, `requestRowLabel(key: string): string`, `interactName(c: InteractCandidate): string`,
`interactKeycap(): string`, `interactChipText(chip: InteractChip): string`, `ownPartyIds: () => bigint[]`,
`eligibleChallengeIds: () => bigint[]`.
Private: `interactCandidatesFn`, `lastInteractErrorMessage`, `reportInteractError`, `interactBatch`, `interactMemo`,
`worldCandidates` (reached as `worldPort.candidates`), `runInteract` (reached as `worldPort.run`).

`client/src/shell/views.ts` adds: `interface MountHandles extends ViewHandles { evolutionNoticeOk: HTMLButtonElement }`,
`let evolutionNoticeOk: HTMLButtonElement | undefined`, `mountViews(handles: Partial<MountHandles>)`.

## Tests (tester, opus)

- `client/src/shell/interact.test.ts` (new): export roster + types; inertness; every export's behaviour through the
  real store/session/frames/views registry (no module mock), the candidate memo key through `worldPort.candidates`
  and the real wasm rule, the run arms through `worldPort.run`.
- `client/src/shell/views.test.ts`: added cases only (no line removed): the boot mounts `evolutionNoticeOk` as the
  banner's OK button; `mountViews` mounts it and keeps it when omitted; it is not a `ViewHandles` key.
- `client/src/ui/i18n/catalogParity.test.ts` (the named pin): roster gains `shell/interact.ts`; 14 keys leave
  `main.ts`'s list; a `shell/interact.ts` block pins its 15.
- Red run: `interact.test.ts` fails to resolve `./interact`; the new views cases fail at base; PARITY-02 fails at base.

## Risks / what might not be met

- New `main.ts` call sites (`countInteractBatch` registration, the button mount) may be unpinned by `main.*`: measure
  by deliberate local breaks; the views boot case kills the mount; if the registration survives, report it.
- `ViewHandles` unchanged vs the spec's "ViewHandles has no button handle" measurement: plan-delta.
- Comments outside touches naming `main.ts` as home of moved code: `client/src/ui/screens/worldScreen.test.ts:275`
  ("main.ts's runInteract arm"): spec note.
