# st-31 tester brief — `client/src/shell/account.ts` (refactor, tier hard)

You write the gating tests for a behaviour-preserving extraction. You have no shell: write the files, and the
orchestrator runs every red and green proof. Write directly in the slice worktree
`/home/mdrewt/projects/ai-apps/claude-harness/projects/monster-realm/.claude/worktrees/st-31` (paths below are relative
to it). Read `standards/testing-tdd.md` §Behavior-preserving changes and §Forbidden shapes
(`/home/mdrewt/projects/ai-apps/claude-harness/standards/testing-tdd.md`) first. The plan is
`/home/mdrewt/projects/ai-apps/claude-harness/memory/projects/monster-realm-st-31-plan.md`.

## What moves

20 top-level names leave `client/src/main.ts` for a new `client/src/shell/account.ts`, bodies byte-identical. Read them
at base in `/tmp/st-31-work/base-main.ts` (= `client/src/main.ts` today; the worktree has no code change yet):
`SIGN_IN_OFFER` (:455-459), `claimModelState`, `sessionModelState` (:518-520), the block :624-842 (`renderSession`,
`applySession`, `renderClaim`, `applyClaim`, `privacyModelState`, `lastPrivacyCountdown`, `livePrivacyCountdown`,
`lastPrivacyStatusLabel`, `renderPrivacy`, `exportAssembly`, the export recompute listener :706-724,
`downloadExportBundle`, `applyPrivacy`, `sendPrivacy`, `profileOpen`, `showProfile`, `ownNameModel`, the Name repaint
listener :821-825, `openProfile`; `claimRaised` :646-651 stays in `main.ts`). Four owner functions take over the writes
`main.ts` makes: the claim view's `onDismissed` body (:3496-3501), the two `onReconnect` resets (:3766, :3809) and the
frame loop's privacy step (:4087-4133). The two listener bodies become named functions `main.ts` registers.

## Contracts

**Module:** `client/src/shell/account.ts`, imported in tests as `./account`.

**Runtime exports — exactly these 14, no others** (sorted):
`SIGN_IN_OFFER`, `applyClaim`, `applyPrivacy`, `applySession`, `cancelArmedDecline`, `downloadExportBundle`,
`dropExportAssembly`, `forgetPrivacyCountdown`, `openProfile`, `pumpPrivacyCountdown`, `recomputeExportAssembly`,
`renderClaim`, `repaintOwnName`, `sessionModelState`.

```ts
export const SIGN_IN_OFFER: SignInOffer;      // signInOffer(OIDC_ISSUER, VITE_MR_OIDC_PROVIDER_NAME ?? '') at import
export let sessionModelState: SessionModelState;   // SESSION_INITIAL at import; written only by applySession
export function applySession(event: SessionEvent): void;
export function renderClaim(): void;
export function applyClaim(event: ClaimEvent): void;
export function downloadExportBundle(): void;
export function applyPrivacy(event: PrivacyEvent): void;
export function openProfile(section: ProfileSection): void;
export function recomputeExportAssembly(): void;   // the recompute listener's body (main registers it on the store)
export function repaintOwnName(): void;            // if (profileView?.visible === true) renameView?.renderCurrentName(ownNameModel())
export function cancelArmedDecline(): void;
//   if (!claimModelState.confirmPending) return;
//   claimModelState = claimStep(claimModelState, { kind: 'decline-cancelled' }).next;
//   claimView?.render(buildClaimViewModel(claimModelState, SIGN_IN_OFFER));
export function dropExportAssembly(): void;        // exportAssembly = undefined
export function forgetPrivacyCountdown(): void;    // lastPrivacyCountdown = undefined
export function pumpPrivacyCountdown(paint: {
  readonly renderPrivacyCountdown: (label: string | null) => void;
}): void;                                          // the frame loop's privacy step, verbatim (base :4087-4133)
```

Types come from `../ui/claimModel` (`SignInOffer`, `ClaimEvent`), `../ui/sessionModel` (`SessionModelState`,
`SessionEvent`), `../ui/privacyModel` (`PrivacyEvent`), `../ui/screens/profileScreen` (`ProfileSection`).

Private (never exported; reach them only through behaviour): `claimModelState` (CLAIM_INITIAL), `privacyModelState`
(PRIVACY_INITIAL), `lastPrivacyCountdown`, `livePrivacyCountdown`, `lastPrivacyStatusLabel`, `exportAssembly`,
`renderSession`, `renderPrivacy`, `sendPrivacy`, `profileOpen`, `showProfile`, `ownNameModel`.

The module's scope registers nothing on `store`, `window` or `document`, writes nothing to the document and resolves
no catalog string at import.

**Dependencies the tests drive, all real (same registry as the module):**
- `./session`: `store` (rows through `store.upsertPlayer`, `store.upsertAccount`, `store.reconcileExportChunksFromView`,
  `store.flushBatch` — read `client/src/net/store.ts` for the row shapes, `ownAccount`, `ownExportChunks` and the
  identity match), `adoptIdentity`, `adoptConnection` (a fake connection cast to the connection type, with the members
  the moved code calls: `join()`, `continueAnonymously()`, `reconnectNow()`, `live()` returning `{ reducers: {
  deleteAccount, cancelAccountDeletion, requestDataExport } }` each `(args) => Promise<void>` you settle on demand).
- `./views`: `mountViews({ claimView, privacyView, profileView, renameView, sessionView })` with recording fakes
  (`claimView.render(vm)`; `privacyView.render(vm)` and a settable `visible`; `profileView.visible`, `show(section)`
  — which MUST set `visible = true`, or `openFrame`'s `syncStack` pops the frame at once (`frames.ts:203-206`) —,
  `hide()` (sets it false), `focusSection`, `closeRow`; `renameView.render(vm)`, `renameView.renderCurrentName(vm)`; `sessionView.render(vm)`). Read
  `client/src/shell/views.ts` for `ViewHandles` and the real view classes for the members `openFrame` and
  `frameOpenOf` touch (`client/src/shell/frames.ts`).
- `./frames` (`contextStack`, `openFrame` through `openProfile`), `./feedback`: an announcement is
  `liveRegion.announce(text, now)` — spy on the fresh registry's `feedback.liveRegion.announce` as
  `client/src/shell/feedback.test.ts:452-500` does; `reportError(kind, text)` routes `text` to its channel, logs
  `console.error('[status]', text)` and pushes `{ source: 'reducer', message: text }` onto `errorRing` (records have
  `source` and `message`, no kind: `ui/errorRing.ts:16-21`); `./config` (`URI`, `DB`).
- `../net/claimCode` (`claimCode.read`, `claimCode.hasSeenFirstRunNudge`, the storage the delete clears) over
  happy-dom's storage.
- `../platform/handoff`'s real `saveFile`: spy on the globals it calls (`URL.createObjectURL`, `URL.revokeObjectURL`,
  `HTMLAnchorElement.prototype.click`) to read the file name, the MIME type and the text, and make
  `createObjectURL` throw for the blocked path. Read `client/src/platform/handoff.ts`.
- The sign-in offer: `OIDC_ISSUER` is non-empty only for an `official` or `test` target with `VITE_MR_OIDC_ISSUER` set
  (`client/src/shell/config.ts:53-67`); read `client/src/main.targetKindGate.test.ts` (~260-320) for how a test sets the
  target kind (the shell document) and stubs the env before the fresh import.
- The privacy step: `deriveDeletionCountdown` reads `Date.now()` (spy it, integral values) and the grace constant from
  `./config` (`DELETION_GRACE_MS_DEFAULT`); read `client/src/ui/privacyModel.ts`, `client/src/ui/privacyBanner.ts`
  (`privacyBannerLabel`, `buildPrivacyViewModel`), and `client/src/main.privacyCountdown.test.ts` for account rows that
  put the countdown in `active` / `grace` with each permission.

## Harness

- `// @vitest-environment happy-dom`. Copy the fresh-registry pattern of `client/src/shell/movement.test.ts` /
  `client/src/shell/frames.test.ts`: `vi.resetModules()`, then dynamic imports of `./session`, `./views`, `./feedback`,
  `./frames`, `../net/claimCode`, … and `./account` in one `fresh()` helper, so every test reads the instances the
  module reads. Install the world hint's host in `fresh()` as `frames.test.ts:44-47` does (`reportError` routes through
  it).
- **No `vi.mock`, no `vi.doMock`, no module mock of any kind** (`testing-tdd.md`: a mock of the destination is the moved
  code not running). Fakes enter only through `mountViews` and `adoptConnection`. Allowed, because they replace no
  module: `vi.spyOn` on a global (`Date.now`, `URL.*`, `HTMLAnchorElement.prototype.click`, `console.*`), on an instance
  method of a dependency object taken from the fresh registry, and `vi.stubEnv` before the fresh imports. Never spy on an
  export of `./account` itself.
- Clean storage (`localStorage.clear()`) and env (`vi.unstubAllEnvs()`) between tests.
- The file's top-level suite uses the literal `describe(` token (a tripwire in `render/motionPreference.test.ts` scans
  for it): use `describe('…', { sequential: true }, () => …)` if you need sequencing, never `describe.sequential`.
- The inertness test: copy `client/src/shell/movement.test.ts:466-545` (spy `store.onBatchApplied`, wrap
  `addEventListener` on `window` and `document`, and compare `document.documentElement.outerHTML` before and after the
  import with every `<html>` and `<body>` attribute stripped first and restored in `finally`).

## What to test (behaviour reached through `./account`)

The red run is the seam: every test fails until `shell/account.ts` exists (the import does not resolve). Beyond that,
each test must fail on a wrong implementation of the moved code. The orchestrator ran a reach sweep at base
(`/tmp/st-31-work/mutants.py` holds each mutant's exact text): these mutants of the moved code **survive every existing
client test** (`main.*` + `net/connection.test.ts`), so your file is their first executing check. Describe the wrong
implementation each test kills in a comment above the `it` (an id like `O1` may appear only after the words, e.g.
`kills: an open on Name that resets a claim in progress (O1)`).

**Required:**
- **Profile's open (client state integrity)**
  - O1: an open on another section while a claim is in progress (`claimModelState.phase` not `hidden`, e.g. after
    `applyClaim({ kind: 'claim-pending', code })`) leaves the claim model as it is: the claim view's next render shows
    the same phase (not the prompt the open would step to).
  - O2: an open on Account steps the claim model (`claim-ui-opened`) even when the phase is not hidden.
  - O3: the first open of the session on Name (phase hidden) steps the claim model too; it marks the first-run nudge
    seen (`claimCode.hasSeenFirstRunNudge` true afterwards) and the step reads the nudge as already seen on a second
    session's open.
  - O6: `openProfile` on a frame already open (`profileView.visible` true) does NOT re-render the Name section
    (`renameView.render` not called: the draft being typed survives), but repaints the claim and privacy sections.
- **The Name section**: N4 (`repaintOwnName` while Profile is visible calls `renameView.renderCurrentName` once with the
  own player row's name and tag), N2 (it never calls `renameView.render`: the draft survives), N3 (the tag is the row's
  `discriminator`, not 0; a missing own row gives name `''` and tag 0 — read `ui/renameModel.ts`), and nothing while
  Profile is hidden (N1, killed at base by `main.*` too; one assertion is enough).
- **The claim prompt**: C7 (with an issuer and a provider name, the claim view renders the sign-in label from
  `SIGN_IN_OFFER`, i.e. `buildClaimViewModel(state, { kind: 'provider', name })`; with no issuer, none). C7 mutates
  `renderClaim`'s own paint (`claimView?.render(vm)`, base :644), so the test must reach that line: Profile already
  visible, or a hidden phase — never through the auto-open, whose paint is `showProfile`'s (:808). And
  `SIGN_IN_OFFER` itself: `{ kind: 'none' }` with no issuer; `{ kind: 'provider', name: <provider> }`; the issuer as
  the name when the provider name is unset.
- **The privacy sends (protected: personal data / account deletion)**: each of the three effects calls its own reducer
  (`deleteAccount`, `cancelAccountDeletion`, `requestDataExport`) once with `{}` (P2 is killed at base; one test per
  reducer is cheap). A rejected send: P5 (one `errorRing` record `{ source: 'reducer', message }` whose message is the
  `${where}: ${message}` line `reduceErrorMessage` composes, and a `console.error('[status]', …)` of it), P6 (the
  model gets `request-failed` with that message — observable in the next privacy render: `inFlight` back to none and
  the rejected notice; a rejected cancel whose message is the already-deleted one shows the permanently-deleted notice,
  read `ui/privacyModel.ts` ~333-345), P7 (the message is prefixed by the reducer's `where`: `delete-account: …`,
  `cancel-account-deletion: …`, `request-data-export: …`, written as literals).
- **The privacy step (`pumpPrivacyCountdown`)**: the model is re-pumped (`account-changed`, which clears `inFlight`)
  on a phase change and never on a pump with nothing changed (an in-flight lock set by a request survives a second pump
  with the same countdown — the double-submit guard). K12 (the phase comparison dropped) dies only on **grace → due**:
  it is the one phase change that moves no permission flag (the four flags are a function of the phase,
  `ui/privacyModel.ts:79-134`). So: a cancel requested during grace is in flight; `Date.now()` moves past the deadline;
  the next pump reads `due` and must re-pump, clearing the lock (observable in the next privacy render). Also: the banner paint gets `privacyBannerLabel(countdown)` every pump; the open Privacy
  section repaints only when its status label moves (R2, optional below); the grace announcement fires once on an
  `active` → `grace` change and never on a first pump that reads `grace`.
- **The resets**: `forgetPrivacyCountdown` makes the next pump re-pump `account-changed` with an unchanged countdown (an
  in-flight lock clears); `dropExportAssembly` makes the download do nothing (no `createObjectURL`) and the next
  `recomputeExportAssembly` stay silent (no `privacy.export.complete` announcement for the replayed chunks).
- **The export (protected: personal data)**: the download saves nothing unless the assembly is complete (an
  `incomplete` or absent assembly never reaches `createObjectURL`); E7 (a blocked save — `createObjectURL` throws —
  pushes one `errorRing` record whose message is the `chrome.status.exportBlocked` line, and `console.error` is called
  with `'[data-export] download blocked'` and the `[status]` line, and with no argument containing the artifact), E8 (the file name is
  `exportBundleFilename(requestId, Date.now())` of the complete request — write the expected name as a literal for a
  fixed `Date.now()`), and the announcement edge: `privacy.export.complete` once per new complete request (none for the
  first assembly since import or since `dropExportAssembly`, none for the same complete request again, one for a newer
  complete request).
- **The owner function `cancelArmedDecline`**: with a decline armed (`applyClaim({ kind: 'decline-requested' })` from the
  prompt), it disarms and paints the claim view directly (never `showProfile`: `profileView.show` not called); with
  nothing armed it does nothing (no render — D1, optional below, is this half).
- **Roster and inertness**: `Object.keys(await import('./account')).sort()` equals the 14 names; `expectTypeOf` on every
  contracted signature; the inertness test; a fresh module's state (`sessionModelState` is `SESSION_INITIAL`).

**Equivalent — write no test for them** (no observable difference; reasons checked): K3, K4, K10, K11 (each
permission flag is a function of the phase, `ui/privacyModel.ts:79-134`, so a flag never changes without the phase and
the phase comparison still fires); P8 (`request-succeeded` ignores `which`, and `request-failed` reads only
`which === 'cancel'`, `ui/privacyModel.ts:327-345`, so `'export'` and `'delete'` behave alike); E6 (`artifact` is
present iff `status === 'complete'`, `ui/exportAssembly.ts:63-64,131-148`; the mutant also fails `tsc`).

**Optional** (write when the fixture is already there): C6 (an auto-open paints the claim view once, through
`showProfile`, not twice), C8 (no auto-open while `profileView` is unmounted), D1, R2 (two pumps with the same label
render the open Privacy section once), E10 (MIME type `application/json`).

**Killed at base by `main.*`** (no need to duplicate, but a test of the owner function may hit them): S1-S5, C1-C5, C2b,
O4, O5, O7-O11, N1, P1-P4, R1, R3, K1, K2, K5-K9, K13, E1-E5, E9, G1, G2, H1.

## The two pin edits (the only edits outside the new file)

1. **E1-MAIN** (`client/src/net/connection.test.ts`, the `describe('E1-MAIN …` block at :935-965): the source paths are
   the only edit; every title, expectation and message stays byte-identical, and nothing outside the block changes.
   - add `const accountPath = resolve(dirname(fileURLToPath(import.meta.url)), '../shell/account.ts');` beside
     `mainPath`;
   - E1-MAIN-01's describe-level `code` reads both, in exactly these two lines (each under 100 columns):
     `const mainCode = stripComments(readFileSync(mainPath, 'utf8'));` then
     ``const code = `${mainCode}\n${stripComments(readFileSync(accountPath, 'utf8'))}`;``;
   - E1-MAIN-02 reads `shell/account.ts`: its first body line is a shadowing `const code =
     stripComments(readFileSync(accountPath, 'utf8'));`, so none of its expectation lines changes;
   - E1-MAIN-03 and -04: ``const raw = `${readFileSync(mainPath, 'utf8')}\n${readFileSync(accountPath, 'utf8')}`;``.
   These seven lines (the two path consts, the two `code` lines, the -02 shadow, the two `raw` lines) are the ONLY lines
   that differ from base: ST31.2's CHECK requires the block's lines holding `readFileSync(`, `fileURLToPath(` or
   `resolve(` to be exactly these seven, in this order, and every other line of the file byte-identical to base.
2. **PARITY-02** (`client/src/ui/i18n/catalogParity.test.ts:805`), in st-30's shape for `shell/movement.ts`: the
   resolver roster gains `'shell/account.ts',` (with a one-line comment like its neighbours: "The account screens'
   owner: the export download's blocked line and the export-complete announcement."); `main.ts`'s pinned list loses
   `'chrome.status.exportBlocked'` and `'privacy.export.complete'` (with a comment line like the `zoneEntered` one: the
   module that resolves them is `shell/account.ts`'s, pinned below); a `census.find` for `shell/account.ts` with its
   throw; a pinned assertion that `shell/account.ts` resolves exactly `['literal t chrome.status.exportBlocked',
   'literal tf privacy.export.complete']` (sorted set of `kind orig literal`) and makes no a11y-bound call; the union
   is taken over the new file too (`...account.calls`), and its two message strings name `shell/account.ts`. **Both
   union `toEqual([...])` lists stay byte-identical** (ST31.2's CHECK compares them with base), and no other assertion
   in the file changes.

## The boot suite — `client/src/main.accountWiring.test.ts` (new)

Two `main.ts` call sites this slice creates are reached by no existing test, as their base equivalents were not (the
reach sweep removed each and every `main.*` suite stayed green): the registration `store.onBatchApplied(repaintOwnName)`
and the call `forgetPrivacyCountdown()` in `onReconnect`. Pin both through the booted page, in a NEW file — never edit
an existing `client/src/main.*.test.ts` (ST31.1 requires them byte-identical) or `client/test-util/`.

- Boot exactly as `client/src/main.exportTransport.test.ts` does: the same `vi.mock` set every `main.*` suite uses
  (the wasm package stub, `./net/connection` capturing the options `connect` gets, `./observability/telemetry`,
  `./render/world`) from `client/test-util/mainBootHarness.ts`, the real `index.html` body, the frame driver
  (`runFrame`), the store delivery helper. Copy what you need from that file into yours (do not import from another
  test file). These module mocks replace the boot's I/O only and are the shared `main.*` shape; add no other mock.
- **X2 (the Name repaint is registered):** with Profile open on Name (open it as a player does — read
  `main.privacyWiring.test.ts` / `main.exportTransport.test.ts` for the open path and `ui/renameView.ts` for the
  current-name element), a batch that renames the own player row (`store.upsertPlayer` with a new name and tag, then
  `store.flushBatch()`) repaints the section's current name and tag, and a draft typed into the field stays as typed.
  Positive control in the same test: before the batch the old name shows.
- **X6 (the reconnect forgets the countdown memo):** a guest (no `my_account` row: the countdown phase is `unknown`,
  export permitted) requests the export from Privacy, so the export control is locked while the reducer call is pending
  (the fake `requestDataExport` never settles, as the SDK never settles a call on a dropped link); then
  `opts.onReconnect(<same identity>)`, one frame, and Profile re-opened on Privacy: the export control is operable
  again. Positive control: before the reconnect, two frames leave it locked (the double-submit guard holds while the
  memo stands).
- Describe the wrong implementation each test kills above its `it`, as in the main file.

## Doctrine

- Forbidden shapes (`testing-tdd.md`): no test that reads a hand-authored file's text (the two pins above are the
  spec's named dispositions, not new scans), no prose pins, no checker tests. Numbers the code's contract states (the
  three reducer `where` prefixes, the file name for a fixed clock) are literals in the test, never imported.
- `scripts/check-secrets.mjs` (in `just ci`) flags `(password|secret|api_?key)\s*[:=]\s*["'][^"']{8,}["']` on any
  line, tests included: no such fixture literal.
- `mr-comment-scan` flags criterion or slice ids in comments (allowed only as the trailing token of a test title, and
  after the words in a `kills:` comment as above) and history words ("no longer", "the old", "used to", "was",
  "previously"). Comments state current behaviour.
- Biome formats the file (`client/biome.json`): 2-space indent, single quotes, trailing commas, line width 100.
- Report findings apart from the tests: a **defect** (a behaviour of the moved code that looks wrong — report, do not
  test it as right or wrong), or a **question** about the contract.
