# st-34 tester brief — `client/src/shell/interact.test.ts`, the `views.test.ts` cases, the catalogParity pin

Worktree: `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-34`. Write ONLY there,
and only to the three files below. You have no shell: the orchestrator runs everything and sends back failures.

`type: refactor`, an interface change: the world interaction leaves `client/src/main.ts` for a new
`client/src/shell/interact.ts` (it does not exist yet; your tests are the red run: they fail to import `./interact`).
The code under test is `client/src/main.ts` lines 462-708 and 745-754 at base (`interactCandidatesFn` …
`interactChipText`, `ownPartyIds`, `eligibleChallengeIds`) plus the inline batch listener at 492-494. READ THEM: the
module's bodies are those bodies verbatim. Also read `main.ts:439-441` and `:2668-2692` (the `evolutionNoticeOk` let
and its boot assignment) and `client/src/shell/views.ts`. Spec: `specs/monster-realm-v2/structure.spec.md` §st-34
(harness root `/home/mdrewt/projects/ai-apps/claude-harness/`); criteria ST34.1, ST34.2. Plan:
`memory/projects/monster-realm-st-34-plan.md` (harness root).

## Contracts — `client/src/shell/interact.ts`

Runtime exports, exactly these 13:
- `countInteractBatch(): void` — the listener body (base 492-494): `interactBatch++`. `main.ts` registers it as its
  first `store.onBatchApplied` listener.
- `facedChip(live: boolean): InteractChip | null`
- `hintChips(stack: Stack, chip: InteractChip | null, notices: readonly Notice[], pending: readonly RequestNotice[]): readonly HintChip[]`
- `worldPort: WorldPort` (type from `ui/screens/index.ts`): `candidates` is the private `worldCandidates`, `run` is the
  private `runInteract`, plus `challengeSizes` and `notices` as at base 623-653.
- `interactVerb(action: InteractAction): string`
- `sizeRowLabel(key: string): string`
- `closeRowLabel(): string`
- `requestRowLabel(key: string): string`
- `interactName(c: InteractCandidate): string`
- `interactKeycap(): string`
- `interactChipText(chip: InteractChip): string`
- `ownPartyIds: () => bigint[]`
- `eligibleChallengeIds: () => bigint[]`

Private (not exported): `interactCandidatesFn`, `lastInteractErrorMessage`, `reportInteractError`, `interactBatch`,
`interactMemo`, `worldCandidates`, `runInteract`. Reach them through `worldPort.candidates` / `worldPort.run`.

It imports the wasm export `interact_candidates_coded` (`../../../client-wasm/pkg/client_wasm.js`, the REAL pkg is
built and loads in vitest, as `shell/menu.test.ts:194` shows), `ui/` models, the resolver as `{ t as i18nT, tf }`, and
the shell modules `config`, `views`, `inputState`, `feedback`, `session`, `screenContext`, `commandPort`, `notices`,
`battleFrame`, `frames`, `movement`, `screens`. Module scope: three `let` inits, the `worldPort` object literal, two
const arrows. It registers nothing on `store`/`window`/`document`, writes nothing to the document and resolves no
catalog string at import.

## Contracts — `client/src/shell/views.ts` (additions)

- `export interface MountHandles extends ViewHandles { evolutionNoticeOk: HTMLButtonElement }`
- `export let evolutionNoticeOk: MountHandles['evolutionNoticeOk'] | undefined;` (undefined until mounted)
- `mountViews(handles: Partial<MountHandles>): void` mounts `evolutionNoticeOk` when present, like every other handle;
  a call that omits it keeps its value.
- `ViewHandles` is UNCHANGED (still the 23 keys): `views.test.ts`'s `ROSTER` is `Record<keyof ViewHandles, …>` and its
  counts (23/20/22/21/3) must keep passing unedited.
- `main()` mounts it right after the banner: `mountViews({ evolutionNoticeOk: noticeMount.querySelector('button') ?? undefined })`,
  where `noticeMount` is `#evolution-notice` (the banner adopts its OK button by id `evolution-notice-ok`; read
  `client/src/ui/evolutionNotice.ts:184-290`).

## Rules

- **No module mock** (`vi.mock`/`vi.doMock` forbidden in `interact.test.ts`: "no mock added"). Follow
  `client/src/shell/menu.test.ts` and `client/src/shell/screens.test.ts` for the harness: `vi.resetModules()` + dynamic
  imports of `./interact` and of every shell module it reads, in the same registry. Fakes enter only through
  `mountViews` (recording views: `healView`, `tradeSessionView`, whatever frames you open; a real `HTMLButtonElement`
  as `evolutionNoticeOk`), `mountFeedback` (if you need the toast), `adoptConnection` (a link whose `live().reducers`
  records calls), `adoptIdentity`, `installCommandPort` (a recording `dispatch`), `installHintHost`, and real store rows
  (`store.upsert*` + `flushBatch`). Spies go on globals and dependency instances only (`console.error`,
  `performance.now`).
- `views.test.ts`: it already has module mocks; do not add any. ADD new `it` cases only: insert them; do not change,
  move or delete any existing line (the CHECK requires the diff to have zero removed lines).
- Pin spec'd values as literals: every en catalog word the moved functions resolve (read
  `client/src/ui/i18n/catalogs/en*` or wherever `CATALOGS` comes from), the `openTradeSession` command shape, the
  `talk` reducer argument (`{ npcEntityId }`), the memo key's five parts.
- Forbidden: tests that read source text, config text or doc prose in `interact.test.ts`/`views.test.ts`. Never use a
  literal `secret:` with 8+ chars. No `describe.sequential`, no `{ sequential: true }` on a NEW describe. One fixture
  per scope. New comments state current behaviour: no slice or criterion ids (`ctl-10a`, `ST34.1`, …), no history
  wording ("now", "no longer", "moved", "used to", "after the move").
- Inertness test: snapshot `document.documentElement.outerHTML` and the `<html>`/`<body>` attributes after a
  macrotask; count `store.onBatchApplied` calls and wrap `addEventListener` on `window` and `document` (undo
  afterwards); spy the resolver (via the fresh registry, as `screens.test.ts` does) to show no string is resolved at
  import. One document per file pre-sets attributes, so strip, snapshot and restore.
- Each behaviour test must FAIL on a plausible wrong implementation; name the wrong implementation it kills in a
  comment (`// KILLS: …`). Mutants to kill include:
  - `countInteractBatch` a no-op, or the memo key without the batch; the memo dropped (a fresh array per call); the memo
    key missing any one of identity, zone, x, y, facing;
  - `worldCandidates` reading the authoritative tile while a prediction exists (only if `shell/movement.ts`'s exports
    let you drive a prediction without mocks; otherwise say so in the report);
  - `reportInteractError`'s once-per-message dedup dropped or inverted (only if you can make the REAL wasm export throw
    from store rows; otherwise say so);
  - `facedChip` ignoring `live` or `screenHost.sheetOpen`;
  - `hintChips` passing the wrong target word (a single chip's verb vs `chrome.chip.ok` for a choice), or the picker /
    `requestWaiting` flags wrong;
  - each `runInteract` arm: talk/shop not sending `talk` with the npc id; heal not binding the location or not opening
    `healView`; trade not opening the existing session's editor, sending while an unexpired open for the same partner
    is pending, or not clearing `held` before the dispatch; challenge sending anything;
  - `challengeSizes` over the whole party instead of the eligible ids;
  - `notices.dismiss`: `'error'` not dismissing the error toast; `'evolution'` not clicking the mounted button (and
    throwing when none is mounted); a request key not dismissing every key `dismissKeys` gives;
  - `notices.view` opening Social when `overlayVerdict` refuses, or the wrong tab;
  - each verb/row label/name mapping swapped; `sizeRowLabel`'s `n` wrong; the keycap not following the last-used
    device; any word resolved once at import (switch locale after import and read again);
  - `ownPartyIds` dropping a fainted/traded party monster or including a boxed one; `eligibleChallengeIds` including a
    fainted, traded or boxed one, or out of slot order.

## Required groups

1. `interact.test.ts` — the export roster (`Object.keys` sorted, equal to the 13) and `expectTypeOf` on each
   contracted signature.
2. Inertness at import.
3. The candidates: `worldPort.candidates` with the real wasm rule (a faced NPC gives its candidate; the memo and its key;
   `countInteractBatch`), `facedChip`.
4. `hintChips`.
5. `worldPort.run`, every arm; `worldPort.challengeSizes`; `worldPort.notices` (`notices`, `pending`, `dismiss` x3,
   `view`).
6. The words: `interactVerb`, `sizeRowLabel`, `closeRowLabel`, `requestRowLabel`, `interactName`, `interactKeycap`,
   `interactChipText`, in `en` and after a locale switch.
7. `ownPartyIds`, `eligibleChallengeIds`.
8. `views.test.ts` (added cases): a boot on the real shell mounts `evolutionNoticeOk` as the banner's OK button (the
   `#evolution-notice-ok` element inside `#evolution-notice`), also with no `#app`; `mountViews` mounts it, mounts
   nothing else with it, and keeps it when a later call omits it; it is not a `ViewHandles` key (a compile-time check,
   e.g. `expectTypeOf<'evolutionNoticeOk'>().not.toMatchTypeOf<keyof ViewHandles>()` or equivalent).

## Third file: `client/src/ui/i18n/catalogParity.test.ts` (the named pin, test `PARITY-02: I18N-27`, from line 805)

- The resolver roster (`toEqual([` at ~820) gains `'shell/interact.ts'` in sorted position (after `'shell/account.ts'`),
  with a one-line comment like its neighbours (what the module resolves: the world chip, its rows and words).
- `main.ts`'s list (`'main.ts i18n-bound literal keys'`, ~964) LOSES exactly these 14 entry lines and no other line:
  `chrome.chip.ok`, `interact.challenge.size`, `interact.chip`, `interact.healer`, the five `interact.verb.*`,
  `kit.sheet.close`, `notice.sheet.accept`, `notice.sheet.decline`, `notice.sheet.view`, `prompt.no`.
  It KEEPS `interact.choose` (measured: `main()`'s `paintPrompt` resolves it too, at `main.ts:3014`, for the listbox's
  accessible name), `interact.confirm.challenge` and `interact.entry`. You may ADD comment lines to the comment block
  above it (say these keys are `shell/interact.ts`'s, pinned below, and why `interact.choose` is in both), but do not
  change or delete any existing comment line.
- Add `const interact = census.find((f) => f.file === 'shell/interact.ts');` with its `throw` like the others, and a
  block like `shell/screens.ts`'s: `expect(Array.from(new Set(interact.calls.filter((c) => c.module === 'i18n').map((c) => \`${c.kind} ${c.orig} ${String(c.literal)}\`))).sort(), 'shell/interact.ts resolves exactly the world interaction keys, as literal keys').toEqual([…15 sorted entries…])`
  — the message string EXACTLY as written here (the gate parses it) — and an a11y-none check. The 15 entries, sorted:
  `literal t chrome.chip.ok`, `literal t interact.healer`, `literal t interact.verb.challenge`,
  `literal t interact.verb.heal`, `literal t interact.verb.shop`, `literal t interact.verb.talk`,
  `literal t interact.verb.trade`, `literal t kit.sheet.close`, `literal t notice.sheet.accept`,
  `literal t notice.sheet.decline`, `literal t notice.sheet.view`, `literal t prompt.no`,
  `literal tf interact.challenge.size`, `literal tf interact.chip`, `literal tf interact.choose`.
  Check every other test in that file that names `main.ts` or counts keys per file still holds, and say which.
- The union of the two lists equals the base `main.ts` list. Edit nothing else in the file.

Report: the tests written, per group; each `KILLS:` mutant; any mutant you could not kill and why; and, apart from the
tests, any **defect** (base behaviour that looks wrong: do not "fix" it in a test) or **question**.
