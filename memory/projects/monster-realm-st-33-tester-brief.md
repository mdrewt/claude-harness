# st-33 tester brief — `client/src/shell/menu.test.ts` + the UIF15C.1 source path

Worktree: `/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-33`. Write ONLY there,
and only to the two files below. You have no shell: the orchestrator runs everything and sends back failures.

`type: refactor`, a move: the menu and the sign-in gate leave `client/src/main.ts` for a new `client/src/shell/menu.ts`
(it does not exist yet; your tests are the red run: they fail to import `./menu`). The code under test is
`client/src/main.ts` lines 736-970 at base (`renderMenu` … `handleMenuPointer`), plus the badge part of the notices
listener at `main.ts:2091-2095`. READ THEM: the module's bodies are those bodies verbatim, apart from the three host edits
in the Contracts. Specs: `specs/monster-realm-v2/structure.spec.md` §st-33 (harness root
`/home/mdrewt/projects/ai-apps/claude-harness/`); criteria ST33.1, ST33.2.

## Contracts — `client/src/shell/menu.ts`

Runtime exports, exactly these 14:
`menuState` (`export let`, `MainMenuState`; read-only to importers), `renderMenu(): void`, `openMenu(): void`,
`profileSectionOf(tab: AccelPath['tab']): ProfileSection | undefined`,
`applyMenuStep(step: MainMenuStep, tab?: AccelPath['tab']): void`, `handleMenuPointer(input: MenuPointerInput): void`,
`signInGateView: () => SignInGateView | undefined`, `showSignInGate(): void`,
`applySignInGate(event: SignInGateEvent): void`, `holdSignInGate(): void`, `applyWorldGate(event: WorldGateEvent): void`,
`followRequestBadge(badged: boolean): void` (base 2092-2095: compare to the last value; on a flip, store it and repaint
an open menu (`menuView?.visible`); otherwise do nothing),
`lowerGateOnJoin(): void` (base 959-963, the listener body: nothing while `identity === ''` or the own player row is not
in the store; otherwise a `joined` event to each gate that is up),
`installMenuHost(host: MenuHost): void`.
Type export: `interface MenuHost { readonly locale: string; readonly worldAccess: boolean }`.

The host is installed once by `main.ts`. Until then, any read of it throws an `Error` whose message contains
`shell/menu: the menu host is not installed`. Three reads use it:
- `applyMenuStep`'s `signIn` effect: `worldGate.phase !== 'hidden' && host().worldAccess` → `conn?.checkIn()`, else
  `commandPort.dispatch({ kind: 'claimSignIn' })`.
- `signInGateView`: `(host().worldAccess ? buildWorldGateView(worldGate, formatGateTime) : undefined) ?? buildSignInGateView(signInGate, SIGN_IN_OFFER)`.
- `formatGateTime(ms)`: `new Intl.DateTimeFormat(host().locale, { dateStyle: 'medium', timeStyle: 'short' }).format(new Date(ms))`.
  It appears in the world gate's line when the character moved to another client. See `shell/session.ts`
  `buildWorldGateView`/`worldStatusLine` and `net/worldTicket.ts` `worldGateStep`.

Private (not exported): `menuBadged`, `socialTabOf`, `openMenuTarget`, `signInGate`, `worldGate`, `saidGateLine`,
`formatGateTime`, `gatesDown`, `lowerSignInGate`, `syncGateFrame`.

It imports `ui/` models and these shell modules: `config`, `views`, `feedback`, `session`, `screenContext`,
`commandPort`, `notices`, `frames`, `account`, `screens`. Module scope builds `menuState = openMainMenu(EMPTY_NAV_MEMORY)`
and the two gates' initial states. It registers nothing on `store`/`window`/`document`, writes nothing to the
document and resolves no catalog string.

## Rules

- **No module mock** (`vi.mock`/`vi.doMock` forbidden: "no mock added"). Follow `client/src/shell/screens.test.ts` and
  `client/src/shell/account.test.ts` exactly for the harness: `vi.resetModules()` + dynamic imports of `./menu` and of
  every shell module it reads, in the same registry. Fakes enter only through `mountViews` (a recording `menuView` and
  whatever frames you open), `adoptConnection` (a link with a `checkIn` spy), `installCommandPort`, `installHintHost`
  and `installMenuHost`. Spies go on globals and dependency instances only (`console.error`, the store's `player`
  through a real row, `window.open` or whatever `platform/handoff.openExternal` calls: read it).
- Pin spec'd values as literals: the store URL (`https://store.steampowered.com/`, from `ui/claimModel.ts:444`), the
  `claimSignIn` command, the `connect-failure` channel where observable, the host error message.
- Forbidden: tests that read source text, config text or doc prose in `menu.test.ts`. Never use a literal `secret:`
  with 8+ chars. No `describe.sequential`. One fixture per scope.
- Inertness test: snapshot `document.documentElement.outerHTML` and the `<html>`/`<body>` attributes after a macrotask;
  count `store.onBatchApplied` calls and wrap `addEventListener` on `window` and `document` (undo afterwards); spy the
  resolver (`ui/i18n/resolver` `t`/`tf` via the fresh registry: copy `screens.test.ts`'s way) to show no string is
  resolved at import. Note that one document per file pre-sets attributes, so strip, snapshot and restore.
- Each behaviour test must FAIL on a plausible wrong implementation; name the wrong implementation it kills in a
  comment (`// KILLS: …`). Mutants to kill include:
  - the host's three reads inverted or ignored;
  - `followRequestBadge` repainting without a flip, or with the menu hidden, or not storing;
  - `lowerGateOnJoin` with either guard dropped, or sending `joined` to a hidden gate;
  - `showSignInGate`'s `saidGateLine` once-per-line announce dropped or always-on;
  - `lowerSignInGate`'s `menuState.gate === undefined` guard dropped;
  - `openMenu`'s battle flag dropped;
  - `applyMenuStep`'s announce-once (`feedbackAnnouncement`) dropped;
  - `handleMenuPointer`'s covered check dropped;
  - `openMenuTarget`'s `identity === ''` guard dropped;
  - `socialTabOf`/`profileSectionOf` mappings wrong;
  - `holdSignInGate` closing instead of B;
  - `applyWorldGate`'s same-state early return dropped;
  - `syncGateFrame` lowering while one gate is still up.

## Required groups

1. The export roster (`Object.keys` sorted, equal to the 14) and `expectTypeOf` on each contracted signature and on `MenuHost`.
2. Inertness at import, and the host missing: a read throws with the message.
3. The menu: `openMenu` (the root list on the last entry; read-only over a battle; the gate instead while a gate view
   exists), `renderMenu` (a standing world hint outranks the menu's line; the Social badge follows `livePending`),
   `applyMenuStep` (each effect: none/open/close/signIn both branches/store; an announcement once per change of the
   line), `profileSectionOf`, the open targets (a Social tab and a Profile section reach the frame they name; identity
   `''` opens nothing), `handleMenuPointer`, and `menuState` as the importer sees it after a step.
4. The badge: `followRequestBadge`.
5. The sign-in gate: `applySignInGate` transitions shown in the menu frame; the line announced once; `showSignInGate`'s
   no-op before identity, its error-line path for a target with no view (`connect-failure`), and closing other frames
   first; `lowerSignInGate` through a `joined`; `holdSignInGate` on top versus under Help.
6. The world gate: `applyWorldGate` with `worldAccess: true` showing its view (and its time in the host's locale:
   pin a `fr` format against `en`); with `worldAccess: false` the world gate shows no view but its status line;
   `signIn` on the world gate calling `checkIn`.
7. `lowerGateOnJoin`.

## Second file: `client/src/ui/screens/mainMenuScreen.test.ts`

In the test `UIF15C.1 main.ts (comments stripped) reads no level …` (lines 622-638), change ONLY the source read so that
`src` is `main.ts` and `../../shell/menu.ts` read and joined with `'\n'`. Every other line, the title, each `expect` and
its message must stay byte-identical. Any line you change must contain `readFileSync(`, `fileURLToPath(` or `path.join(`.
Prefer a shape that keeps the old `const src = readFileSync(` line count small.

Report: the tests written, per group; each `KILLS:` mutant; and, apart from the tests, any **defect** (base behaviour
that looks wrong: do not "fix" it in a test) or **question**.
