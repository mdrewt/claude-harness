## What this does

A single-player world or a friends server checks a player's account itself (lpw-23, lpw-42, lpw-43). This is the client half.

- **First contact.** Toward a `local` or `private` target, a connection reads its own `my_world_account` and `my_world_move` rows before it joins. If the world knows the identity, it calls `join_game` and asks the account service nothing. If it does not, and the client has a ticket source, it gets a one-use ticket (`POST /ticket`), hands it to `check_account`, and joins only when the world answers that the account owns the game.
- **The gate.** When that cannot be done, the menu frame shows why, with one action:
  - the account service cannot be reached on a first visit: *Try again*;
  - the account does not own the game: the existing not-owned message, *Sign in again* and the store row;
  - the character is playing on another client since a given time: *Sign in again*, which runs the check and brings the character back;
  - the world refused the check: its short reason and *Try again*.
- **A browser keeps nothing past its session.** A page in a browser keeps the reconnect token per tab for every kind, and removes the token an earlier build left in `localStorage` for that target. The desktop shell keeps it on the device, so a relaunch resumes the identity with no ticket request. The shell says so with a new shell-document field, `host: 'desktop'`.
- **No request without a world.** `official` and `test` targets subscribe neither view and build no ticket source. Booting any page requests nothing from the account service.

New module: `client/src/net/worldTicket.ts` (the world's name, the `TicketSource` interface and the source that holds an ID token, first contact, the gate reducer). Wiring: `net/connection.ts`, `main.ts`, `shell/session.ts` (the gate's view), `net/authToken.ts`, `net/connectionConfig.ts`. Twelve catalog keys `world.gate.*` in English and French.

## Two things a reader should know first

1. **No shipped build has a ticket source yet.** The one source built here is a page that signs in to the account service itself. It is built only when the build sets the new value `VITE_MR_WORLD_TICKET_ISSUER`, toward a `local` or `private` target, outside the desktop shell. The shell's source (acs-12) and a gate-served page's (R-lpw-19-BUILD) are later implementations of the same interface. Until one exists, a world is joined as before and the module's answer is shown; the one visible change is that a refusal from a world that does not know the identity reads "a first visit needs the account service" instead of "not owned".
2. **lpw-1.1 and lpw-1.4 hold unless that build value is set.** With it set, OIDC requests are made only during a first contact, through an OIDC client `main.ts` builds apart from `connect`. `connect` still gets `signIn: 'off'` and no account token reaches the world.

## Acceptance

Acceptance: 8/8 met, 0 deferred, 0 unmet — lpw-24 seed:57f0e30726502f56
touches-widened: (files this run granted itself via mr-touches; whoever merges judges each reason)
- client/src/shell/config.ts — main.ts reads the resolved shell document only through shell/config.ts's exports (it destructures uri, db and kind alone); probe: importing a new DESKTOP_SHELL from ./shell/config in main.ts fails tsc with TS2305 'has no exported member'
- client/src/ui/i18n/catalogParity.test.ts — named pin: catalogParity.test.ts PARITY-02 pins the exact literal i18n keys shell/session.ts resolves (toEqual of one call, 'chrome.status.disconnected') and the union main.ts, shell/feedback.ts and shell/session.ts resolve together; the world gate's strings resolve in shell/session.ts, which touches: names

Every gate's CHECK runs the named vitest files and requires an exact count of passing tests tagged with that criterion, with zero failed, pending or todo.

## Verification

- **`just ci`**: green on the final head `e4516448` (exit 0). Three earlier attempts on that head stopped at `account-service/src/deployment.test.ts` with `ECONNREFUSED` on its freshly published Docker port. That file passes alone (14 of 14), this pull request changes no file under `account-service/`, and a full run was also green on `8aeb664c` before the last comment-only commits.
- **Client suite**: 260 files, 7285 tests. `tsc` clean, biome clean of errors, `check-secrets` clean.
- **e2e** `client/e2e/local-identity.spec.ts` on the final head, against a SpacetimeDB of its own: 60 of 60 (`--repeat-each=5`, twice). It bites: with the token rule set back to "local keeps it on the device", `LPW24-6-TAB` fails.
- **Red first**: the tester's files failed 198 tests against inert skeletons before any implementation (`$MEM/gates/lpw-24.red-proof.log`).
- **Mutants**: the red-team ran 66 wrong implementations; 56 were killed, 4 survivors are equivalent to the code, and 6 were test gaps. A second tester round closed those, and 16 targeted mutants of the round-two tests are all killed.

## For the supervisor: the development recipe

The recipe this slice's section asks for needs `justfile` and `client/vite.config.ts`, both outside its files (follow-up R-lpw-24-NOTE77AC36). The dev server's shell document is always kind `test` with no fingerprint, so two things are needed.

1. In `client/vite.config.ts`, two more inputs of the shell-document plugin, for example `VITE_STDB_KIND` and `VITE_STDB_FINGERPRINT`, written into `connection.kind` and `connection.fingerprint`.
2. A recipe along these lines (the module must be a dev-enforcing build, which asks hosted-dev's `/world/check`; a procedure cannot reach a loopback account service):

```make
# A local world whose page checks an account at hosted-dev. `fingerprint` is any 1..128 characters
# of A-Z a-z 0-9 - _ ; `client_id` and the page's origin must be registered at hosted-dev.
world-dev fingerprint client_id db="mr-world-dev": wasm
    cargo build -p monster-realm-module --release --target wasm32-unknown-unknown --no-default-features --features dev_issuers
    spacetime publish -s local --delete-data -y --bin-path target/wasm32-unknown-unknown/release/monster_realm_module.wasm {{db}}
    spacetime call -s local {{db}} set_world_names '["spki:{{fingerprint}}/{{db}}"]'
    cd client && VITE_STDB_URI=ws://127.0.0.1:3000 VITE_STDB_DB={{db}} VITE_STDB_KIND=local VITE_STDB_FINGERPRINT={{fingerprint}} \
      VITE_MR_WORLD_TICKET_ISSUER=https://auth.monster-realm.spookyowltech.com \
      VITE_MR_OIDC_CLIENT_ID={{client_id}} VITE_MR_OIDC_REDIRECT_URI=http://localhost:5173/ npm run dev
```

I did not run this recipe.

## touches-delta

- Widened (reasons in the ledger render above): `client/src/shell/config.ts`, `client/src/ui/i18n/catalogParity.test.ts`.
- Sibling tests of declared files: `client/src/net/connection.runtime.test.ts`, `client/src/net/connectionConfig.test.ts`, `client/src/shell/config.test.ts`, `client/src/shell/session.test.ts`, `client/src/main.protocolCheck.test.ts` (its two 30-query pins are 32 for a `local` document), and a one-line mock addition (`checkIn`) in `client/src/main.a11yFocus.test.ts`, `main.battle-reseed.test.ts`, `main.frameErrorWiring.test.ts`, `main.i18nBoot.test.ts`, `main.privacyCountdown.test.ts`, `main.reducedMotionWiring.test.ts`.
- Doc set: `docs/DECISIONS.md`, `ARCHITECTURE.md`. No entry was minted. Five entries were rewritten in place to the built state; the token-storage entry is retitled "The desktop shell keeps a single-player or friends world's reconnect token on the device; a browser keeps every target's per tab".
- Named in `touches:` and not changed: `client/src/net/store.ts`, `store.test.ts`, `client/src/net/oidc.ts`, `oidc.test.ts`, `client/src/net/connection.test.ts`. The join gate reads the SDK cache, and the OIDC client already returns the ID token and keeps its flow per tab.

## boyscout-delta

none

## plan-delta

- The plan's `connection.identity: 'device'` became top-level `host: 'desktop'`, accepted with every kind: it describes the page's host and asks for nothing (plan review).
- `worldNameFor` gives `spki:` only to a `local` target on loopback. A fingerprint in a browser page's document for a `private` target names nothing: a browser enforces no pin (plan review, both lenses).
- One automatic first contact per page load. An account gets ten tickets a minute across every world, and a host that drops the link would otherwise draw one per reconnect (plan red-team).
- `this server checks no account` joins as before instead of blocking (plan review, both lenses).
- After the code lenses: a 15-second limit on a ticket request; a sign-in that cannot start is reported as the service out of reach; a later snapshot says again what the gate was last told; a world's ownership refusal never withholds a later join.
- Tester questions, answered: the resolved document always carries `fingerprint` and `desktop`; an answer that lands after the link dropped is dropped whatever it says; extra keys beside `ticket` in the service's answer are ignored; a `my_world_account` row with `entitled: false` counts as known (the join's refusal raises the not-owned gate); a drop while the automatic contact is pending still spends it (the player presses the gate's row once).

## Review lenses

- Plan: reviewer and red-team. Thirteen findings, all folded into the design before tests were written.
- Code: reviewer (no blocker; four should-fix, all fixed), red-team (mutants above; two low defects, one fixed by the re-said gate state and one filed as R-lpw-24-NOTE4F1CBB), `/simplify` (one redundant kind test and a duplicated condition removed in `main.ts`), verifier (PASS on test integrity, evidence, ledger and scope; its one blocking item, the e2e run on the final head, is done above).
- Not run: `reducer-security-auditor` and `desync-guard`. The diff changes no server module, schema, bindings or game-core file.

## comment-scan

CLEAN

## Risks

- A player whose browser held a device-kept token for a `local` or `private` world loses that identity on the next load (the token is removed, not carried over). On a world that checks accounts the character follows the account; on an open dev world it is a new character.
- The gate re-uses the menu frame's sign-in gate, so a world's gate and a server's sign-in gate share one frame. They cannot both be raised with a ticket source present.
- Follow-ups filed: R-lpw-24-NOTE42964F (tokens under other targets' keys stay in `localStorage`), R-lpw-24-NOTE4F1CBB (the gate does not follow the two views while connected), R-lpw-24-NOTE77AC36 (the development recipe). Six spec notes are pending for the fold.

## not-verified

- The whole path against a live account service (a real `POST /ticket`, the world's redeem, a character moving between two clients). It runs only against hosted-dev and needs the recipe above.
- The desktop shell: it is not built (lpw-11). `host: 'desktop'` is exercised by unit, boot and e2e tests that serve the shell's document to a browser.
- Remote CI (gitleaks, cargo-audit, the e2e job) had not run when this was written.

Items: none

🤖 Generated with [Claude Code](https://claude.com/claude-code)
