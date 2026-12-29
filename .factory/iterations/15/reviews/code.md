# Code review: iteration 15
Reviewer: code-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `a9b7c95` against `a002dfa` (`git diff a002dfa a9b7c95 -- src project.godot i18n tests/unit tools JUHEND.md RUNBOOK.md`):
`machine_settings.gd`, `core.gd`, `catalog.gd`, `main.gd`, `ui.gd`, `ui_controls.gd`, `ui_graphics.gd`, `ui_settings.gd`, `ui_overlay.gd`,
`quality.gd`, `world.gd`, `click-exe.ps1`, `check_export.gd`, the new unit tests. I read no other report of this iteration.
The iteration 14 verdict assigns no item to the code review.

The suites ran on a copy of the project in the session scratchpad (without `build/` and `.factory/iterations/`), so nothing in the project changed.

| Check | Result |
|---|---|
| Lock: `sha256sum -c tests/acceptance/.lock` | 51 `OK`, nothing else; no file under `tests/acceptance/` (without `.uid`) is missing from the lock; `git diff --stat a002dfa -- tests/acceptance` is empty |
| Lint: `check_scripts.gd` (GDScript has no separate typecheck step) | `checked 74 scripts, 0 with errors` |
| Unit: `tests/unit/runner.gd` | `==== Unit tests: 121 tests, 0 failed checks ====` |
| Unit: `node --test tests/unit/*.test.mjs` | `tests 7 · pass 7 · fail 0` |
| Acceptance (game): `tests/acceptance/game/runner.gd` | `==== Acceptance summary: 286 tests, 286 passed, 0 failed ====` |
| Acceptance (static), with delivered exe, `bench.json`, pictures and the developer's `clicks.json` | `tests 60 · pass 60 · fail 0 · skipped 0` |
| Delivered files | exe SHA-256 `092712ad…9d0` equals the dev report and `clicks.json`; `plan.mjs` gives game hash `300098f7…9bc9` and answers `hold` |
| Traceability | every FR, NFR and SEC ID of REQUIREMENTS.md appears in TRACEABILITY.md; FR-037 to FR-039 have a row for every AC |
| Scan | `scans/review/SUMMARY.md`: COMPLETE, the one known finding (factory's own script); not repeated |

**Not done:** I did not start the exe or click in it (the 19 clicks in `clicks.json` are the developer's run, in a 1280 x 720 window), did not run
the display checks of FR-039 AC-3 and AC-5 (they need a real window; headless they prove only the value set in the engine), did not run
`check-export.sh`, did not repeat the speed measurement, listen to the voices or look at GitHub CI. The five findings below come from reading the
code; none was reproduced by a run.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-57 | low | - (FR-018 AC-3) | `src/core/core.gd:1139-1142`: `close_controls()` calls `_voice.clear()`, which also drops queued entries with `explain: true`; `_read` in `open_controls()` (`:1135`) interrupts the same way when read-aloud is on. `speak_name()` keeps these entries on purpose. | A first explanation is already marked in `explained` when it starts. Pause during it, open "Juhtimine" and go back: it is gone and never comes again. | In `close_controls()` keep the explanation: `_voice = _voice.filter(func(v): return v["explain"])`, and in `open_controls()` keep it behind the page's texts. Add a test. |
| CODE-58 | low | - (NFR-003) | `src/game/ui.gd` `_focus_menu()` with `ui_controls.gd:25-26`: `_home` is not set, so the focus goes to the first control of the first row, which is the speaker button added by `head()`, not "Tagasi". | With keyboard or gamepad, Enter or A on the page starts the reading instead of going back. Esc and B still work. | Let `back_button()` return the button and set `ui._home` to it on this page. |
| CODE-59 | low | SMB-MNT-* | `src/core/machine_settings.gd:114-120` (`parts()` with "oma" calls `_ask()`), used every frame by `main.gd` `_apply_machine_settings()`; on the graphics page `ui.gd` `_screen_key()` also calls `settings()` and `graphics_options()` every frame, three system queries in all. | With own choices the game asks Windows for window position, frame, work area and DPI 60 times a second to clamp one number. | Cache the answer of `_ask()` and renew it on a choice and on the window's `size_changed`; or have `parts()` ask only when the stored resolution is above 100. |
| CODE-60 | low | SMB-MNT-* | `src/game/ui_controls.gd:77`: `parent.get_child_count() > 2` decides whether a key cap is a round gamepad button ("the third in the row is the gamepad"). | One more control in the row (an icon, a spacer) silently draws keyboard keys round or gamepad buttons square. | Pass `is_pad: bool` to `_ways()` from `_row()`. |
| CODE-61 | low | SMB-MNT-* | `src/core/machine_settings.gd:150`: `_own = parts()` takes the clamped resolution. The header (`:3-4`) says a value that does not suit this screen "is kept but not used". | A stored 150 % is kept only until another part is changed on a screen that does not offer it; then the clamped value is saved. The behaviour fits FR-039 AC-2, the comment promises more. | Say this in the comment, or copy the stored `_own` when the level is already "custom". |

**Checked and found in order**
- FR-037: the focus is released only after the left button is let go, and no screen is rebuilt under a held button. A screen that changes in the core
  meanwhile (trip, reminder) is safe: the old buttons call functions that check the screen or the place themselves. Losing the application's focus
  resets the held state.
- `seaded.json`: size limit, parse errors and every value checked on its own against a fixed list; strange and too large values give the usual ones.
- The three levels set the same scale, smoothing, shadow size, reach and grass as before the change.
- The new unit tests check behaviour (strange files, when the window is touched, a real held click while a trip ends). They are not tautological and
  mock nothing of the game.

**Gaps in proof, not findings:** `click-exe.ps1 -FullScreen`, which RUNBOOK.md step 7 asks for, has never run to the end (dev report); full screen is
the default, and for it there is the film with clicks of 4 frames. The display checks of FR-039 are the developer's statement.

**Still open:** CODE-1 and CODE-8 (medium); CODE-3 to 7, 9 to 12, 35, 41, 42, 45, 46, 49, 55, 56 and the rest of CODE-24 (low); not re-checked here.
`ui.gd` has grown to about 1200 lines (part of CODE-1), though the two new pages and the machine settings went into files of their own.

## Strengths worth keeping
- Moving the machine settings out of `core.gd` into one checked class with an injected screen query.
- A level is now only a named row of parts, so levels and own choices share one code path.
- One `key_cap()` for the explanation box and the controls page.

## Simplification
No dependency added. No dead code found. `world.set_quality()` is now only a shorthand for `set_picture(Catalog.LEVEL_PARTS[level])`; its callers
(`world.gd:87`, `src/tools/stage.gd`) keep it in use.

## Summary
The three changes of version 7 do what the automated tests ask; all suites pass in my own runs and the lock is intact. Five new low findings, none
blocks. The display checks and the full-screen click run in the exe are not proven by me.

REVIEW_DONE: code — verdict=pass, critical=0, high=0
