# st-31 plan — client platform: the account screens (`shell/account.ts`)

Spec: `structure.spec.md` §st-31 (`type: refactor · tier: hard`). Base `4abf558d` (= origin/master, after st-30).
Worktree `.claude/worktrees/st-31`, branch `slice/st-31`. Work dir `/tmp/st-31-work` (base copy `base-main.ts`).

## Measured at base 4abf558d

- `client/src/main.ts` is 4170 lines. All 20 names are top-level there, as the spec measured (7 `let`, 2 `const`,
  11 `function`): `SIGN_IN_OFFER` :456 (const), `claimModelState` :519, `sessionModelState` :520,
  `renderSession` :625, `applySession` :629, `renderClaim` :641, `applyClaim` :653, `privacyModelState` :666,
  `lastPrivacyCountdown` :669, `livePrivacyCountdown` :676, `lastPrivacyStatusLabel` :678, `renderPrivacy` :680,
  `exportAssembly` :696, `downloadExportBundle` :729, `applyPrivacy` :753, `sendPrivacy` :779, `profileOpen` :799
  (const), `showProfile` :805, `ownNameModel` :816, `openProfile` :833. No `shell/account.ts`.
- The two listeners: the export-assembly recompute (:706-727, `store.onBatchApplied(() => {…})`) and the Name repaint
  (:823-825). Both register between the interact batch counter (:591) and the sign-in gate's lowering (:1405); no other
  registration sits between them (client-shell "Registration order" 1-4).
- `claimRaised` (:646-651) sits inside the block but stays in `main.ts` (client-shell "What `main.ts` keeps").
- Writers outside the block: the claim view's `onDismissed` handler (:3497-3501, `claimModelState`); `onReconnect`
  (:3766 `exportAssembly = undefined`, :3809 `lastPrivacyCountdown = undefined`); the frame loop's privacy step
  (:4087-4133, writes `livePrivacyCountdown` and `lastPrivacyCountdown`, reads `privacyModelState` and
  `lastPrivacyStatusLabel`, calls `renderPrivacyCountdown`, a local of `main()` built at :3651).
- Readers outside the block: `terminalPhase` (:2390-2394) reads `sessionModelState`; `signInGateView` (:1343) and
  `dispatch`'s `claimSignIn` (:1797) read `SIGN_IN_OFFER`; calls of `applyClaim`, `applySession`, `applyPrivacy`,
  `openProfile`, `renderClaim`, `downloadExportBundle` from the menu, `dispatch`, the view handlers and the `connect`
  callbacks.
- Catalog keys the moved code resolves: `chrome.status.exportBlocked` (`i18nT`, `downloadExportBundle`) and
  `privacy.export.complete` (`tf`, the recompute listener). Neither is resolved anywhere else in `main.ts`.
- Source pins that read a moved name: E1-MAIN (`client/src/net/connection.test.ts:936-968`) and PARITY-02
  (`client/src/ui/i18n/catalogParity.test.ts:805`). Every other file-reading test checked (grep of `readFileSync` +
  `main.ts` across `client/src` and `evals/`): none reads a moved name (`main.dispatch.test.ts` so2 reads
  `shell/frames.ts`; `mainMenuScreen.test.ts` reads `main.ts` for `menuState`, length floor 5000; the whole-tree
  string scans exempt no file and key nothing on `main.ts` but the presence roster).
- Baselines: full client vitest 266 files / 7475 tests; `main.*` family 36 files / 989 tests.
- `signInOffer` (ui/claimModel.ts:291) resolves no string: building `SIGN_IN_OFFER` at the module's import (before
  `main.ts`'s locale block) changes nothing.

## Design

`client/src/shell/account.ts` — the session terminal, the claim prompt and Profile's three sections (module-map row 12).
Imports exactly `config`, `views`, `feedback`, `session`, `frames` among shell modules (row 12's column), plus
`net/claimCode`, `platform/handoff`, the `ui/` models it calls, and the i18n resolver (`t as i18nT`, `tf`).

### Exports (14 runtime names)

| Export | Kind | main.ts use |
|---|---|---|
| `SIGN_IN_OFFER` | `export const` (moved) | `signInGateView`, `dispatch`'s `claimSignIn` |
| `sessionModelState` | `export let` (moved, read only) | `terminalPhase` |
| `applySession`, `renderClaim`, `applyClaim`, `applyPrivacy`, `downloadExportBundle`, `openProfile` | functions (moved) | the menu, `dispatch`, the view handlers, the `connect` callbacks |
| `recomputeExportAssembly(): void` | NEW: the recompute listener's body, verbatim | `store.onBatchApplied(recomputeExportAssembly)` at the listener's place |
| `repaintOwnName(): void` | NEW: the Name repaint listener's body, verbatim | `store.onBatchApplied(repaintOwnName)` right after it |
| `cancelArmedDecline(): void` | NEW owner fn (event): the dismissed handler's body, verbatim | `onDismissed: () => cancelArmedDecline()` |
| `dropExportAssembly(): void` | NEW owner fn (reset): `exportAssembly = undefined` | `onReconnect`, at the assignment's place |
| `forgetPrivacyCountdown(): void` | NEW owner fn (reset): `lastPrivacyCountdown = undefined` | `onReconnect`, at the assignment's place |
| `pumpPrivacyCountdown({ renderPrivacyCountdown }): void` | NEW pump: the frame loop's privacy step, verbatim | the frame loop, at the block's place: `pumpPrivacyCountdown({ renderPrivacyCountdown })` |

The pump's parameter object carries the banner paint, a local of `main()` (client-shell "Pumps"). The parameter is
destructured under the same name, so the step's body is byte-identical. It reads the wall clock (`Date.now()`) as the
block does; it takes no frame clock.

Private (12): `claimModelState`, `privacyModelState`, `lastPrivacyCountdown`, `livePrivacyCountdown`,
`lastPrivacyStatusLabel`, `exportAssembly`, `renderSession`, `renderPrivacy`, `sendPrivacy`, `profileOpen`,
`showProfile`, `ownNameModel`. None has a reader in `main.ts` once the listeners, the handler, the resets and the pump
are the module's.

Module scope: `signInOffer(OIDC_ISSUER, VITE_MR_OIDC_PROVIDER_NAME ?? '')`, the three model inits, `frameOpenOf(() =>
profileView)` (pure: returns an object). Registers nothing, writes no DOM, resolves no string at import.

### The only rewrites (everything else byte-identical, `export` added where the table says)

1. The recompute listener `store.onBatchApplied(() => {` … `});` → `export function recomputeExportAssembly(): void {`
   … `}` (body unchanged; its A3-D2/A3-D10 comment moves above it). Same for the Name repaint → `repaintOwnName`.
2. The dismissed handler's three lines move into `cancelArmedDecline`, dedented 6; the handler's comment stays in
   `main.ts` above `onDismissed: () => cancelArmedDecline(),`.
3. The frame loop's privacy step (from `const privacyAccount = …` to the closing `}` of the change-detection `if`)
   moves into `pumpPrivacyCountdown`, dedented 4. The comment that explains the block's position ("ABOVE the render path
   on purpose…") stays in the frame loop above the call, prefixed "The privacy step (shell/account.ts):" and reflowed.
4. `onReconnect`: `exportAssembly = undefined;` → `dropExportAssembly();` (its comment's "main.ts state" →
   "shell/account.ts state"); `lastPrivacyCountdown = undefined;` → `forgetPrivacyCountdown();`.
5. `main.ts` at the block's place (after `worldCandidates`): `claimRaised` (verbatim), then a comment and the two
   registrations, in base order.
6. Imports pruned/added (biome sorts; `claimView`, `privacyView` and `renameView` leave `main.ts`'s views import:
   it names them only as `mountViews` keys). The account module's header comment; the `onReconnect` comment "the
   cached artifact is main.ts state" says `shell/account.ts`.

Registration order: unchanged (two listeners, same position relative to every other registration).
Evaluation order: `account.ts`'s module scope runs while `main.ts`'s imports evaluate (it sorts first among the shell
imports), so `shell/frames.ts` (and through it `battleFrame.ts`) and `config`/`feedback`/`session`/`views` evaluate as
its dependencies, and `SIGN_IN_OFFER` and `profileOpen` are built before `main.ts`'s body. Each shell module's scope is
inert (rule 5); `signInOffer` and `frameOpenOf` are pure. To confirm in review.

## Pins

- E1-MAIN (`connection.test.ts`): source-path lines only. E1-MAIN-02 reads `shell/account.ts` (a shadowing `const
  code = stripComments(readFileSync(accountPath, 'utf8'))` as its first line, so no expectation line changes);
  E1-MAIN-01's `code` is `main.ts`'s and `account.ts`'s stripped sources joined by a newline; E1-MAIN-03/-04's `raw`
  is the two raw sources joined. Titles, expectations and messages byte-identical. Any line that changes holds a
  `readFileSync(`, `fileURLToPath(` or `resolve(` call (ST31.2's CHECK filters on exactly that).
- PARITY-02 (`catalogParity.test.ts`), st-27/st-30's shape: roster gains `'shell/account.ts',`; `main.ts`'s pinned list
  loses `chrome.status.exportBlocked` and `privacy.export.complete`; a pinned assertion that `shell/account.ts`
  resolves exactly `literal t chrome.status.exportBlocked` and `literal tf privacy.export.complete` and nothing
  through a11yCopy; the union is taken over the new file; both union lists byte-identical.

## Tests (tester, opus) — `client/src/shell/account.test.ts`, no module mock

Real `./session` store/identity/connection slot, real `./views` (`mountViews` with fakes), real `./frames`, real
`./feedback` (hint host installed), real `net/claimCode` over happy-dom storage, real `platform/handoff` (globals spied:
`URL.createObjectURL`, anchor `click`). Brief: `monster-realm-st-31-tester-brief.md`.

Base reach sweep (`/tmp/st-31-work/sweep.py` + `mutants.py`, 70 applicable mutants of the moved code run in base
`main.ts` against `main.*` + `connection.test.ts`): 45 killed, 25 survive — C6, C7, C8, D1(=D2), O1, O2, O3, O6, N2,
N3, N4, P5, P6, P7, P8, R2, K3, K4, K10, K11, K12, E6, E7, E8, E10, H2. They are the must-kill list (required:
C7, O1, O2, O3, O6, N2, N3, N4, P5, P6, P7, P8, K3, K4, K10, K11, K12, E6, E7, E8; optional: C6, C8, D1, R2, E10).
H2 (`onReconnect` without the countdown forget) is a `main.ts` call-site gap: the frozen `main.*` suites cannot gain
it; `account.test.ts` pins what `forgetPrivacyCountdown` does, and the call site stays as unpinned as at base.

## Characterization (testing-tdd §Behavior-preserving changes)

`./account` cannot be imported at base, so the new file's protected-behaviour tests first run after the move. What
stands in for "watched green against the unmoved code": `normdiff.py` (each moved body equals its base range, token
for token modulo whitespace and the token `export `, and `main.ts` outside its imports equals base with only the
declared call sites), and the head re-run of the base mutant set against `main.*` (same survivors as base, killed counts
equal: the move kept every old check). Mutants equivalent by construction (no test, reasons in the brief): K3, K4,
K10, K11 (the permission flags are a function of the phase, `ui/privacyModel.ts:79-134`), P8 (`which` is read only as
`=== 'cancel'`, :327-345), E6 (`artifact` present iff complete, `ui/exportAssembly.ts:63-64,131-148`; also a `tsc`
error).

## New boot suite for the new call sites

The head reach sweep (scratch tree, `main.*` only) leaves three `main.ts` call sites unpinned, as their base
equivalents were: X2 (the `repaintOwnName` registration; base N4), X6 (`forgetPrivacyCountdown()` in `onReconnect`;
base H2) and X3 (the two registrations swapped; equivalent: the listeners touch disjoint state). A new
`client/src/main.accountWiring.test.ts` (inside touches; no existing `main.*` assertion edited) boots `main.ts` through
the shared harness and pins X2 (a batch with Profile open repaints the Name section's current name) and X6 (after a
reconnect, the first frame re-pumps the privacy model: an in-flight lock from before the drop clears).

## Docs (inside touches)

- `client-platform.md`: §4 row 8 and item 8 gone; §1 host-access rows for `SIGN_IN_OFFER` (`VITE_MR_OIDC_PROVIDER_NAME`)
  and `applyClaim`/`openProfile` (claim-code storage) name `shell/account.ts`; §2.1 names `shell/account.ts` as the holder
  of `SIGN_IN_OFFER` and `ownNameModel`; §2.3 row 11 "none: built".
- `client-shell.md`: Pumps row names `pumpPrivacyCountdown` and `renderPrivacyCountdown`; Owners: `claimModelState`
  readers none, `sessionModelState` readers `input` (`terminalPhase`, which the map puts in `input.ts`; wrong at base),
  `claimView`/`privacyView`/`renameView` readers `account` only; the two account rows leave "Owner functions the
  extractions add"; Registration order 2 and 3 name the two functions; the `connection.test.ts` row states the realised
  disposition (main.ts and shell/account.ts, per the spec, not every shell module).
- `ARCHITECTURE.md` §Client: a `shell/account.ts` passage after `shell/movement.ts`'s.

## Proofs beyond the suites

- `move.py` builds both head files from base line ranges; `normdiff.py` strips `export ` and the declared rewrites
  and diffs the moved ranges against the module.
- The same mutant set re-run at head (anchors identical) against `account.test.ts` + `main.*` + `connection.test.ts`,
  and against `main.*` alone (equal to base's kills = the move kept the old coverage). Reach sweep of each new
  `main.ts` call site (removed at head).

## Gates

- ST31.1: tsc + biome + `main.*` (but the new `main.accountWiring.test.ts`) & `test-util` byte-identical to the
  merge-base, nothing untracked there, every changed or untracked file within the nine touched paths, the `main.*`
  family via vitest JSON → `ST31.1-GREEN files 37/37 tests M/M` (989 + the new suite's).
- ST31.2: full vitest JSON; `account.test.ts` all passing; the unique `PARITY-02: I18N-27` title passing; the four
  `E1-MAIN-0` tests passing; `connection.test.ts` outside the E1-MAIN block byte-identical to base and, inside it,
  equal to base after dropping source-read lines, and its source-read lines exactly the seven the brief prescribes; `'shell/account.ts',` once in the
  parity file, no fewer `expect(` than base; both union lists equal to base's; the four new or edited test files at their
  reviewed sha256 (pinned once final) → `ST31.2-GREEN files 267/267 tests T/T account N/N parity-02 passed e1-main 4/4
  path-only union same content pinned`.

## Expected not met / left for later (filed as notes)

- Comments outside touches naming `main.ts` as the home of moved account code (to list after the move).
- Head survivors that are pre-existing coverage gaps outside the protected categories.
