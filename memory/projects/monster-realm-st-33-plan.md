# st-33 plan — client platform: the menu and the sign-in gate (`shell/menu.ts`)

Status: first written as a park (below). The supervisor asked for a build, so this plan builds the narrowest adaptation and records it under plan-delta for adjudication at merge.

Spec: `structure.spec.md` §st-33 (`type: refactor · tier: routine`, a move). Base `a5cdc22e` (= origin/master).
Worktree `.claude/worktrees/st-33`, branch `st-33` (no commits beyond base).

## Measured at base a5cdc22e

- The sixteen names are top-level in `client/src/main.ts` as the spec says: 4 `let` (`menuState` :562,
  `menuBadged` :750, `signInGate` :878, `saidGateLine` :884), 1 `const` (`signInGateView` :895), 11 `function`
  (`renderMenu` :736, `openMenu` :754, `profileSectionOf` :772, `socialTabOf` :777, `openMenuTarget` :794,
  `applyMenuStep` :844, `showSignInGate` :903, `lowerSignInGate` :922, `applySignInGate` :937, `holdSignInGate` :953,
  `handleMenuPointer` :966). No `shell/menu.ts`. Every writer of the four lets is among the moved code (confirmed).
- **The blocker.** The moved code reaches seven `main.ts` bindings that are not in the list, and `main.ts` keeps two of them
  under the shell rules:
  - `worldGate` (:882, mutable): read by `applyMenuStep` (:861), `signInGateView` (:896), `showSignInGate` (:908) and
    the gate-lowering listener body (:962); written only by `applyWorldGate` (:944-949), which the moved listener body
    calls (:962) and `main()`'s `connect` callback registers (`onWorldGate: applyWorldGate`, :2982).
  - `syncGateFrame` (:931-934), called by the moved `applySignInGate` (:939); it calls `lowerSignInGate` and
    `showSignInGate`.
  - `gatesDown` (:891), called by `showSignInGate` (:904) and `syncGateFrame`.
  - `formatGateTime` (:887-888), read by `signInGateView` and `showSignInGate`; it reads `LOCALE`.
  - `LOCALE` (:386): the boot locale block, which `client-shell.md` "What `main.ts` keeps" keeps in `main.ts`.
  - `WORLD_ACCESS` (:422-440): built at `main.ts`'s import with a side effect (`oidc.consumeReturnLeg()`), read by
    `applyMenuStep` (:861), `signInGateView` (:896) and the `connect` call (:2981).
- Origin: lpw-24 (`b1fde336`, #907) added the world gate after `192b8b3d` (#893), the base the plan's row 10 was
  measured at. The spec's re-measure at a5cdc22e checked where the sixteen names are declared, but not what they reach.

## Why this cannot be built as specified

`standards/spec-driven.md` §Refactor slices: a moved body changes only in how it reaches its former same-file
neighbours (an import, or one explicit parameter object). A routine move never relocates code that writes a mutable binding the old
file keeps. Changing a signature, adding a port or owner function, or deciding which module owns shared mutable state
is `tier: hard` with the decision recorded in the spec. `shell/menu.ts` cannot import from `main.ts`. So each
arrangement is outside a routine move:
- Leaving the world gate in `main.ts`: the moved listener body calls `applyWorldGate`, which writes `worldGate`, a
  binding `main.ts` keeps. That needs a port, so it is an interface change.
- Moving the five world-gate names along (`worldGate`, `applyWorldGate`, `syncGateFrame`, `gatesDown`,
  `formatGateTime`; every `worldGate` writer would then be in the module) decides who owns `worldGate`, and
  `LOCALE` and `WORLD_ACCESS` still stay in `main.ts`. Reaching them needs a parameter added to `applyMenuStep` and
  `signInGateView`, which is a signature change with five call sites, or an installed host (a port), or moving
  `WORLD_ACCESS` to `shell/config.ts` (outside touches, and its import side effect would leave `main.ts`'s boot order).
  Swapping `LOCALE` for `currentLocale()` changes behaviour: it tracks `setLocale`, while `LOCALE` is fixed at boot.

## Resolution for the spec (supervisor)

Re-spec st-33 as `tier: hard` (or put a design line in the spec) that records:
(1) `shell/menu.ts` takes the world gate's five names as well;
(2) how it reaches `WORLD_ACCESS` and the boot locale: an install like the hint host, `WORLD_ACCESS` moved to
`shell/config.ts` with `touches:` widened, or a parameter object;
(3) the revised "no owner function" claim.
Then re-run.

## Build (adapted; plan-delta)

1. **The world gate's five names move too**: `worldGate`, `formatGateTime`, `gatesDown`, `syncGateFrame`,
   `applyWorldGate`. They have the same shape as `signInGate`/`applySignInGate`, which the spec moves: one writer
   (`applyWorldGate`), called by the moved listener and registered by `main()`'s `connect` (`onWorldGate`), just as
   `applySignInGate` is called from `onAccountRequired`/`onOwnershipRefused`. After the move, `main.ts` neither reads
   nor writes `worldGate`.
2. **`LOCALE` and `WORLD_ACCESS` stay in `main.ts`**, and the module reaches them through one parameter object that
   `main.ts` installs once: `installMenuHost({ locale: LOCALE, worldAccess: WORLD_ACCESS !== undefined })`. It sits
   beside `installHintHost` and before the first listener registers. Until the install, a read throws (the hint-host
   and command-port pattern). Body edits: `WORLD_ACCESS !== undefined` becomes `host().worldAccess` (`applyMenuStep`); the
   `WORLD_ACCESS === undefined ? undefined : X` ternary becomes `host().worldAccess ? X : undefined` (`signInGateView`);
   `LOCALE` becomes `host().locale` (`formatGateTime`). This is the one non-move element (a port), and it is flagged in the PR.
3. **The two listener bodies become named exports**, registered by `main.ts` at their place:
   - `followRequestBadge(badged: boolean)`: the compare, write and repaint, called inside the notices listener's `try`.
   - `lowerGateOnJoin()`: the gate-lowering listener's body, registered as `store.onBatchApplied(lowerGateOnJoin)`.

## Contracts (`client/src/shell/menu.ts`)

Exports:
- `let menuState: MainMenuState`
- `renderMenu(): void`
- `openMenu(): void`
- `profileSectionOf(tab: AccelPath['tab']): ProfileSection | undefined`
- `applyMenuStep(step: MainMenuStep, tab?: AccelPath['tab']): void`
- `handleMenuPointer(input: MenuPointerInput): void`
- `signInGateView(): SignInGateView | undefined` (the const arrow)
- `showSignInGate(): void`
- `applySignInGate(event: SignInGateEvent): void`
- `holdSignInGate(): void`
- `applyWorldGate(event: WorldGateEvent): void`
- `followRequestBadge(badged: boolean): void`
- `lowerGateOnJoin(): void`
- `interface MenuHost { readonly locale: string; readonly worldAccess: boolean }`
- `installMenuHost(host: MenuHost): void`

Private: `menuBadged`, `socialTabOf`, `openMenuTarget`, `signInGate`, `worldGate`, `saidGateLine`, `formatGateTime`,
`gatesDown`, `lowerSignInGate`, `syncGateFrame`.

Shell imports: `config`, `views`, `feedback`, `session`, `screenContext`, `commandPort`, `notices`, `frames`, `account`,
`screens` (module-map row 14). The module resolves no catalog string, so `catalogParity`'s roster is unchanged.
UIF15C.1 reads `main.ts` and `shell/menu.ts` joined by a newline; only the source-read lines change.
