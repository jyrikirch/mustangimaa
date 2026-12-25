# Code review: iteration 7
Reviewer: code-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers the uncommitted working tree on top of `b1e2441` (requirements version 3). No other reviewer's iteration-7 work
was used, except the UI stub, which I opened.

**For the gate to judge:** CODE-25 (FR-011 AC-3, must) and CODE-27 (FR-018 AC-3, must) are unmet on the screen for some
tasks or input devices, and no test fails on either.

## Method (what you did, including commands run and tools that were unavailable)
Read the diff of `src/core`, `src/game` (the changed parts), `src/tools/bench.gd`, `tools/release/`, `ci.yml`,
`export_presets.cfg`, `RUNBOOK.md` (release parts), the unit tests and parts of the screen tests and TRACEABILITY. I ran
the suites in the project folder.

| Command | Result |
|---|---|
| `godot --headless --path . -s res://tools/ci/check_scripts.gd` | `checked 58 scripts, 0 with errors` |
| `godot --headless --path . -s res://tests/unit/runner.gd` | `==== Unit tests: 76 tests, 0 failed checks ====` |
| `godot --headless --path . -s res://tests/acceptance/game/runner.gd` | `==== Acceptance summary: 190 tests, 190 passed, 0 failed ====` |
| `node --test tests/acceptance/static/*.test.mjs` with `MUSTANGIMAA_EXE`, `_BENCH`, `_LOOK` set to `mustangimaa-valjund/` | `tests 48, pass 48, fail 0, skipped 0` |
| `python tools/voice/make_voice.py --check` | `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` |
| `sha256sum -c tests/acceptance/.lock` | 29 of 29 OK |
| `node tools/release/plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", game hash `ca97ea2a…52ff49d6` (the hash in the dev report) |

- **Lock integrity:** intact. A plain `find` over `tests/acceptance` also lists `*.gd.uid` files that the lock does not.
  They are ignored by git and are made by the import, which CI runs after its lock check, so this is not a mismatch.
- **Route probe:** `world.route()` from a 5.3 m lattice of standable points to all four places, 3396 routes: no route
  without a way, no blocked stretch. Time per route: median 10 ms, 95th percentile 57 ms, maximum 198 ms (CODE-30). The
  probe script was temporary and is deleted.
- **Not done:** I did not play the game in a window, look at the pictures or video, or listen to sound. The new CI `plan`
  job has never run on GitHub. I did not run a separate type checker; GDScript has only the parse check above.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-25 | medium | - (FR-011 AC-3) | `src/game/ui_task_pictures.gd:21` returns `[]` for shape tasks; `clock` has no branch in the `match` (falls to `[]` at line 45), and `clock()` colours the minute way only when `m > 0`. `src/game/ui_gate.gd:26-31` still shows the label "Vihje". `tests/unit/test_task_pictures.gd:30-32` asserts the empty hint for both kinds. | A player who is under half right gets the word "Vihje" and no picture on every shape task (ages 3-4) and on every full-hour clock task (ages 7-9). The requirement says every task gets a picture hint. Ages 3-4 cannot read the word. | Give both a real hint, for example the wanted shape once more, large and marked, and for a full hour a coloured hour hand with its number. Show the label only when `lines` is not empty or the clock is marked. Change the unit test to demand a visible difference between hinted and unhinted. |
| CODE-26 | medium | SMB-MNT-2 (FR-010 AC-3) | No file under `tests/` looks for `shapes/` on the gate. The new shape picture is at `src/game/ui_gate.gd:21-22`. `tests/unit/test_task_pictures.gd:54-66` only counts one `TextureRect` wider than 200 px, so a blank or wrong clock face passes. The dev report names this gap. | Both bugs the developer found (no clock, no shape to find, so the task could not be solved from the screen) can come back with every suite green. The FR-010 AC-3 row is covered on screen for ages 5-6 stage 1 only. | test-designer: a screen test for the shape stage of ages 3-4 (the wanted shape is shown outside the answer buttons) and for the clock stage (a face with numbers, whose picture differs between two times). |
| CODE-27 | medium | - (FR-018 AC-3) | `src/game/ui_overlay.gd:128`: the "Edasi" button is `FOCUS_NONE` on every screen except the gate, and `skip_explanation()` has no other caller in the game (only line 129 there, and `src/tools/pictures.gd`). | The care, helmet and riding explanations can be skipped only with a mouse. A child of 7-12 playing with keyboard or gamepad (the persona in the requirements) cannot skip them. | Map one action that is not used on those screens (for example Enter or gamepad X) to `core.skip_explanation()` while the box is shown, and name the key on the button. Keep Space and gamepad A for jump and brush. |
| CODE-28 | low | - | `src/game/ui.gd:647-655`: `_form["panel"]` is erased only when the location is not the stall, or by "Tagasi". `_form` is reset only after a new profile is made (`ui.gd:632`). | Open the cabinet (or food), press Esc, "Vaheta mängijat" and pick another player: that player's stall opens on the panel. The food case is older; the cabinet is new. | Clear `_form` in `_rebuild` when the screen is `start`. |
| CODE-29 | low | - (FR-015 AC-1) | `src/core/core.gd:1031` (`result_speech`): `int(_last_result["time"])` cuts the decimals. | 45,9 s is on the screen and "45 sekundit" is read, also by the speaker button of that same text. | `roundi(...)`, or read the decimal too. |
| CODE-30 | low | SMB-MNT | `src/game/walker.gd:66-69` calls `clear()` from the last corner to every further step, sampling each line every 0.1 m in GDScript. Probe: median 10 ms, p95 57 ms, max 198 ms per route on the reference PC. | A trip from a far corner can freeze the picture for up to about a fifth of a second when it starts. | Sample `clear()` at a coarser step that is still finer than `RADIUS`, or test only every few path points and step back on the first failure. |
| CODE-31 | low | SMB-MNT | `src/core/core.gd:1019-1021` emits `course_unlocked` and then `say` with the same key; `main.gd:96-98` shows a message for each. | The same message is set twice. A reader has to check whether that is meant. | Delete line 1021; the `course_unlocked` event already shows the message. |

**Earlier findings of this role**
- Closed, checked in the code: CODE-16, CODE-17 and CODE-18 (unit tests added), CODE-19 (picture buttons for every place,
  screen test), CODE-20 (the jump carries its obstacle number, unit test), CODE-21 (path finder, unit test and my probe),
  CODE-22 (grass list made on demand), CODE-23 (`bench.gd` rounds up, with a comment).
- CODE-24 partly open (low): `LOGIC_STOP` and `_build_sun` are fixed; the duplicate ray loops and lowest-point functions
  remain.
- Carried, not re-checked here: CODE-1, CODE-8 (medium); CODE-3 to CODE-7, CODE-9 to CODE-12 (low).

## Strengths worth keeping
- `tools/release/plan.mjs` is small, reads only local files and holds the release on anything unknown or damaged. A broken
  `release.json` stops the workflow instead of counting as "no release yet".
- The three view bugs of iteration 6 each got a test that drives the real world scene, not a copy of its logic.
- The screen tests press the real controls and read what is visible, which closes the "logic only" gap of iteration 6.
- Splitting the gate and the overlay out of `ui.gd` was the right seam. `ui.gd` is still about 930 lines; the farm and
  ride builders are the next candidates.

## Summary
PASS. Every suite I ran is green, the lock is intact, and there is no critical or high finding. The iteration-6 checklist
items in code are done. CODE-25 and CODE-27 are small fixes to must criteria that the tests do not catch. No dependency was
added. Deletable: the extra `say` event (CODE-31) and the duplicates in CODE-24.

Before a merge: the new files (among them `ui_gate.gd`, `ui_overlay.gd`, `ui_task_pictures.gd`, `tools/release/plan.mjs`,
`followup.mjs`, `release/approvals.json` and the new tests) are still uncommitted or untracked and must be in the commit.
