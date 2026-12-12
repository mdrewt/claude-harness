# Structure — open refactor slices

The standing backlog of structural work on the game repo: moves, extractions and interface
changes that leave behaviour unchanged, and the design slices that decide how. Every section is
a `type: refactor`, `type: design` or `type: docs` slice bound by `standards/spec-driven.md` §Refactor slices,
in build order. This file is standing: it is never
deleted and never counts toward a playtest gate, and an empty `## Slices` means nothing is open.

- **Scheduled by** the supervisor's structural share: the first unbuilt, non-`blocked:` section
  whose `after:` slices are built and whose quiet window is clear. When no earlier PLAN §9 item
  has a launchable slice, sections launch in file order.
- **Written by** a milestone spec author's structure pass (`milestone-loop-prompt.md`, at most
  three sections per spec PR), by the supervisor from a merged design slice (the next three
  extractions a plan file under the game's `docs/refactors/` lists, written per that structure
  pass as a doc-only PR), by the supervisor when a parked slice or a spec author names an
  internal-design choice nobody has recorded (one `type: design` section, doc-only PR; the
  parked slice gains it in `after:`), by the supervisor at a milestone's close, from the section
  `mr-prune close` wrote for it (the bundle's `prune_close`; one section per close, appended in
  the doc-only PR that deletes the milestone's spec), or by the operator. Never by a build run,
  and never invented to fill the share. Structural findings are not residuals.
- **Built** means the game repo's `origin/master` carries a subject naming `<slice id> —`,
  whatever its type, that no later revert undoes. A built section is deleted by the next
  doc-only PR that edits this file. Ids are never reused.
- **Section shape:** heading `### st-<n> — <title>`; then the lines
  `type: refactor · tier: routine` (a move), `type: refactor · tier: hard` (an interface or
  ownership change) `type: design · tier: hard` or `type: docs · tier: routine`, each ending
  `· size: S|M|L` (`standards/spec-driven.md`; a refactor always takes its spec'd tier), `touches:`, `after: [...]`, and `blocked: <reason>` while an operator
  decision is open; then what moves (exported symbols, never line numbers), each pin with its
  disposition, the tests that already cover the moved behaviour, and id-led `SHALL` criteria
  whose checks are test-runner invocations (a `type: docs` section moves no code: its criteria
  are checked by reading, per `standards/spec-driven.md`).
- **`touches:`** names the source and destination files literally and test families as globs
  with a literal directory prefix (`client/src/main.*.test.ts`), never a bare directory. An
  extraction sectioned from a plan file also lists that plan file and `ARCHITECTURE.md`, and its
  confirm-at-merge line includes "its plan line is gone". A new section takes the id one above
  the highest `st-<n>` in this file or in a game-repo subject.
- **Design before dependence.** A slice that depends on an internal-design choice nobody has
  recorded lists, in `after:`, the `type: design` slice that makes it. The loop builds that
  slice itself. `blocked:` is only for the operator decisions `standards/spec-driven.md`
  §Refactor slices names.
- The doc set (`ARCHITECTURE.md`, `docs/DECISIONS.md`) never counts toward a quiet window.

## Slices

### st-23 — decision log: the desktop-shell entry left by st-20

type: docs · tier: routine
touches: docs/DECISIONS.md, ARCHITECTURE.md
after: [st-20, lpw-10]
- Supervisor, 2026-11-28 (st-20's section: an entry another open slice rewrites is left for that slice, then sectioned here `after:` it). st-20 (#913) left "The desktop shell is Electron; a preload script hands the client its connection" byte-identical, because lpw-10's DoD amends it. Once lpw-10 has merged, that one entry is brought to `standards/decisions.md` on st-20's terms: the claim, the reason and what it rules out, in 10 to 25 lines with one pointer; mechanics move to `ARCHITECTURE.md` under the subsystem's heading; a measurement moves to its record (`docs/local-play.md` §2) when one exists. The entry is not merged with another or deleted, and its title stays unless lpw-10's amendment changed it.

- **st-23.1:** WHEN the slice merges, THE SYSTEM SHALL state each reason and each "rules out" clause the entry held after lpw-10's amendment, or name its removal in the PR with the reason.

- **st-23.2:** WHEN the slice merges, THE SYSTEM SHALL hold every passage it moved out of the entry in the document the PR's `moved:` row names, and every fact kept in the entry SHALL match the code at the merge base.
- DoD: st-23.1 and st-23.2 answered by the reviewer with citations; no file but the two in `touches:` changed.

### st-42 — client platform: the store reconcile

type: refactor · tier: hard · size: S
touches: client/src/net/store.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 19 of `docs/refactors/client-platform.md` §4, an interface change: the private
`#reconcileKeyed` of `client/src/net/store.ts` gains the equality function as a parameter, and the
five hand-written keep-set loops call it. Measured at `72dcc5d4`: `#reconcileKeyed(map, rows, keyOf)`
hard-codes `deepRowEq` and has seven callers (`reconcileQuestsFromView` and the six tactical
`reconcile*FromView`); each of `reconcileMonstersFromView` (`monsterId`),
`reconcileInventoryFromView` (`invId`) and `reconcileExportChunksFromView` (`chunkId`) writes the
same loop with `shallowRowEq`, and `reconcileBattlesFromView` (`battleId`) and
`reconcileTradeSessionsFromView` (`sessionId`) with `deepRowEq`. After the slice each of the five
calls `#reconcileKeyed` with its own key and the equality it uses today, and the seven existing
callers pass `deepRowEq`. `shallowRowEq`, `deepRowEq` and `nestedRecordEq` stay as they are, and
no public method's name, signature or doc comment changes beyond naming the shared helper. A loop
that differs from the helper at the run's base in anything but key and equality (another dirty
rule, an extra write) stops the run, which reports it rather than choosing one. The run measures
them again at its base.

Pins: none in a source scan. `client/vite.config.ts` names `src/net/store.ts` in its coverage list
by path, and the file does not move. Covering tests: `client/src/net/store.test.ts`,
`client/src/net/viewReconcile.test.ts`; no test is added (a private method).

- **ST42.1:** WHEN the client is type-checked and linted and its full vitest suite runs IT SHALL
  pass with every assertion unedited.

Confirmed in the diff at merge, not by a criterion: `store.ts` holds one keep-set loop, in
`#reconcileKeyed`; the five methods pass `shallowRowEq` (monsters, inventory, export chunks) or
`deepRowEq` (battles, trade sessions); no other statement in the file changed; its plan line is
gone.

### st-43 — client platform: the table registrations

type: refactor · tier: hard · size: M
touches: client/src/net/connection.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 20 of `docs/refactors/client-platform.md` §4, an interface change inside
`wireTables` in `client/src/net/connection.ts`: one local helper registers a table's insert, update
and delete handlers, each wrapped in `recoverViewsOnThrow`, and the twelve tables wired with all
three today call it in the same order. Measured at `72dcc5d4`, the twelve, in registration order:
`player`, `species_row`, `skill_row`, `item_row`, `evolution_path`, `heal_location_row`, `zoneDef`,
`npc`, `shop_row`, `shop_item_row`, `battle_challenge`, `profile`. Each passes its ingest (insert
and update call the same function on the new row) and its delete body unchanged: `player`'s
`runScope` on the own identity, `evolution_path`'s delete by `pathId` (its comment stays beside it)
and `profile`'s delete by identity hex keep their bodies. `character`, `moveEvent`,
`my_conversation`, `my_wallet`, `my_account`, the owner-view loop and `myWorldMove` keep their own
registrations, with the wallet and account TRIPWIRE comments where they are: none of them wires
the three handlers alike. The order of every `onInsert`, `onUpdate` and `onDelete` call on every
table stays as it is. A table of the twelve whose insert and update bodies differ at the run's base
stops the run, which reports it rather than choosing one. The run measures them again at its base.

Pins: `client/src/net/connection.test.ts` reads `main.ts` and `shell/account.ts`, not
`connection.ts`. `client/vite.config.ts` names `src/net/connection.ts` in its coverage list by path,
and the file does not move. Covering tests: `client/src/net/connection.runtime.test.ts`,
`client/src/net/connection.test.ts`, `client/src/net/viewDelete.test.ts`; no test is added.

- **ST43.1:** WHEN the client is type-checked and linted and its full vitest suite runs IT SHALL
  pass with every assertion unedited.
- **ST43.2:** WHEN the full end-to-end suite runs (`just e2e`) IT SHALL pass with every spec
  unedited.

Confirmed in the diff at merge, not by a criterion: the twelve tables register through the one
helper in the measured order; each delete body is the one it replaced; the seven named
registrations are unchanged; its plan line is gone.

### st-44 — client platform: the battle panel parts

type: refactor · tier: hard · size: M
touches: client/src/tactics/panelParts.ts, client/src/tactics/panelParts.test.ts, client/src/tactics/clock.ts, client/src/tactics/hud.ts, client/src/tactics/deployPanel.ts, client/src/tactics/results.ts, client/src/tactics/tacticsBattle.ts, docs/refactors/client-platform.md, ARCHITECTURE.md
after: []

Extraction 21 of `docs/refactors/client-platform.md` §4, an interface change.
`client/src/tactics/panelParts.ts` is created with three helpers: one element helper, the battle
root with its title, and the "Still there?" countdown line. Measured at `72dcc5d4`:

- Element helpers: `hud.ts` and `deployPanel.ts` each declare a private `el(tag, className, text?)`
  (`deployPanel.ts`'s typed by `HTMLElementTagNameMap`), `clock.ts` an `el(tag, className)` without
  text, `tacticsBattle.ts` a `div(className)`, and `results.ts` builds its elements inline. The new
  helper takes `deployPanel.ts`'s typed signature; the four private copies are deleted and their
  callers re-pointed.
- Root and title: `DeployPanel`, `ResultsPanel` and `TacticsBattle` each build a hidden
  (`display: none`) `div` with the classes `mr-frame mr-shell mr-shell--top mr-shell--battle` plus
  their own (`tactics-deploy`, `tactics-results`, `tactics-battle`), and an `h2.tactics-title` with
  `data-testid="battle-title"` and `tabindex="-1"`, the anchor `client/src/ui/overlayRegistry.ts`
  and the end-to-end selectors name. The helper builds that pair from the panel's own class; each
  panel still appends its own children in the order it does today.
- Countdown: `DeployPanel.setCountdown` paints a `p.tactics-countdown` as the root's last child and
  `TacticsBattle.setCountdown` a `div.tactics-countdown` into its field; both text
  `s.stillThere(seconds)`, skip an unchanged value and remove the line on `null`. The helper keeps
  each panel's tag and parent (as parameters or by leaving that part in the panel); a slice that
  would change either tag stops and reports it.

The `button` and `span` closures inside `TacticsBattle`, `hud.ts`'s `chip` and `results.ts`'s
`line` stay. Every class list, attribute, element order and starting `display` stays as it is. The
run measures them again at its base.

Pins: `client/src/tactics/strings.test.ts` reads every tactics file and must pass over
`panelParts.ts` unedited (the helpers resolve no string themselves; the countdown takes its text
from the caller or from `strings.ts` as the panels do today). Covering tests:
`client/src/tactics/deployPanel.test.ts`, `client/src/tactics/results.test.ts`,
`client/src/tactics/tacticsBattle.test.ts`, `client/src/tactics/hud.test.ts`,
`client/src/tactics/clock.test.ts`, `client/src/tactics/strings.test.ts`; the run adds
`client/src/tactics/panelParts.test.ts` for the three exports.

- **ST44.1:** WHEN the client is type-checked and linted and the six covering suites run THEY SHALL
  pass with every assertion unedited.
- **ST44.2:** WHEN the client's full vitest suite runs IT SHALL pass, with
  `client/src/tactics/panelParts.test.ts` passing.
- **ST44.3:** WHEN the end-to-end specs that select `battle-title` run
  (`client/e2e/encounter-battle.spec.ts`, `battle-dpad.spec.ts`, `controls.spec.ts`,
  `tactics-wild.spec.ts`, `a11y.spec.ts`, `recruit.spec.ts`) THEY SHALL pass unedited.

Confirmed in the diff at merge, not by a criterion: none of the five files declares an element
helper of its own; the three roots and titles come from `panelParts.ts`; both countdown lines keep
their tag and parent; `panelParts.ts` registers nothing on `store`, `window` or `document`; its plan
line is gone.
