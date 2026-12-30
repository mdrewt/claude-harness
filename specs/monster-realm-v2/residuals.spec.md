# Residuals — open follow-ups only

Open residuals only — a closed item's section is deleted; git history is the record;
categories/severity per standards/testing-tdd.md protected categories. When this file and the
append-only registry (mr-residuals.jsonl) disagree on category/severity, THIS file is the triage
record and wins.

New sections are written by `mr-gates residuals promote` from a DEFER that carried a
`[category/SEVERITY]` tag, and removed by `mr-gates residuals close` (or `residuals sweep
--apply`). Sections whose status says "carried by triage" descend from rb-* slices, so `promote`
refuses them by design (no follow-up chains): schedule them by HAND — fold into a milestone spec
or add a roadmap slice — and delete the section in that same doc-only PR. Every section carries
`EARS:` and `touches:` lines so a scheduled slice seeds a real acceptance ledger. Findings about
the checking apparatus are never tracked here.

<!-- PROMOTED SECTIONS APPEND BELOW THIS LINE -->

### rb-185 — Steam's keyboard accepted and never drawn leaves a pad unable to type for two minutes (from sws-11 NOTE3B636C, deferred 2026-12-28)
`touches: desktop/electron/src/steamKeyboard.ts, desktop/electron/src/steamKeyboard.test.ts, desktop/e2e/steamFake.cjs, desktop/e2e/pad.spec.ts, client/src/platform/keyboard.ts, client/src/shell/padTyping.ts, docs/local-play.md, docs/DECISIONS.md, ARCHITECTURE.md`
`after:` — · source: sws-11 · residual: R-sws-11-NOTE3B636C
`category: gameplay · severity: MED`

type: feature · tier: routine · size: S
closes: R-sws-11-NOTE3B636C, R-sws-11-sws-11.1

**The operator's sitting** (2026-12-30, answer to monster-realm#1164; app built at `3b7e0f91`, app 480,
one pad model). The record is `C:\dev\mr-sws11\out\op-20261230T164647.summary.txt`, with the captures
and `*.main.jsonl` logs of the same prefix beside it; read them there (`/mnt/c/dev/mr-sws11/out/`).

- **The defect happens with a pad in the hand.** Big Picture mode, started from the library: the page
  listed a standard pad, A on Name made the page ask Steam, the call was accepted, and nothing was drawn
  (capture difference 0.1, no overlay reported, the page's own keyboard not opened). The window was closed
  9 s later with the request still unanswered.
- **Backspace on Name is done.** Big Picture mode, started outside Steam, the script asking: the keyboard
  was drawn at rows 915 to 1439, clear of the field at 281 to 302; q, w, e, Backspace, Enter arrived as
  trusted events, the call answered `closed`, and the server holds "qw".
- **Desktop mode, from the library, with a pad.** Steam answered `false` within 1 ms to the launcher and
  to the game, and the page's own keyboard opened each time; a world was named and made on it in the
  launcher. The dialog and the address drew nothing; the address took the foreground from the game, which
  did not get it back.
- **A game window closed under Steam's keyboard** leaves it up over the launcher, as before. New: it types
  into the launcher's field, and its Enter made a world and ended the request (`true`, then the overlay
  reported closed).

**When Steam does draw**, the overlay was reported open 16, 44, 65 and 75 ms after the call (four calls,
two sittings, one machine; a Steam Deck is not measured). `showKeyboardHandler` keeps that report in
`overlayOpen` and does not use it to tell a drawn keyboard from none, so an undrawn request lasts until
`KEYBOARD_BOUND_MS`, 120 s. `shell/padTyping.ts` already opens the page's own keyboard at `'unavailable'`
when the field still has the focus, and the launcher asks through the same handler.

EARS:

- **rb-185.1** (R-sws-11-NOTE3B636C) WHEN Steam accepts a request and no open overlay is reported within a
  named wait of the call, THE SYSTEM SHALL answer `'unavailable'` and hold no request, so that the page's
  own keyboard opens over the field, in the game and in the launcher. Default for the wait: 1000 ms, a
  constant with the four measured times beside it.
- **rb-185.2** WHEN a request ended that way, THE SYSTEM SHALL answer the next ones `'unavailable'` at once
  without asking Steam, until the overlay is next reported open; so the wait is paid once, and a late or
  settled promise of the ended request SHALL end or dismiss nothing.
- **rb-185.3** WHILE the overlay has been reported open since the call, THE SYSTEM SHALL end the request as
  today: Steam's `true`, the overlay reported closed, or the bound.
- **rb-185.4** (R-sws-11-sws-11.1) WHEN the slice merges, THE SYSTEM SHALL have the sitting recorded in
  `docs/local-play.md` section 2, with "Not measured over the built app" cut to what is still open: a pad's
  A that makes Steam draw its keyboard, and a start from the game's own library entry. The DECISIONS entry
  "Where Steam draws no keyboard, a pad types on the page's own" SHALL state the new rule in place of
  "then neither opens" and of the reopening condition it meets, and SHALL say what a keyboard drawn after
  the wait does.

Watch for: a report of the overlay may arrive before the call returns, so count any open report from the
call on; a binding that lists no overlay callback reports nothing, and there a drawn keyboard would read as
undrawn (the project's build lists it: say so at the constant); tests that rest at the bound with no open
report now need one first, which changes their setup and not what they assert.

Tests: one vitest case each for .1, .2 and .3 with fake timers, seen red first where the behaviour is new;
in `pad.spec.ts` one case for .1, with a stand-in state in `steamFake.cjs` that accepts and draws nothing: A
on Name opens the page's own keyboard and the name is saved. .4 by reading. No pad and no Steam is needed.
Lens: `reviewer`.
