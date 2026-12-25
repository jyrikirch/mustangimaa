# Code review: iteration 8
Reviewer: code-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `f72f954` against `eecde70` (working tree clean outside `.factory/`): the game code, project files,
release rules, unit tests and the changed lines of the acceptance tests. No other reviewer's report was read.

| Command | Result |
|---|---|
| `godot --headless --path . -s res://tools/ci/check_scripts.gd` | `checked 60 scripts, 0 with errors` |
| `godot --headless --path . -s res://tests/unit/runner.gd` | `==== Unit tests: 86 tests, 0 failed checks ====`, no `SCRIPT ERROR` |
| `godot --headless --path . -s res://tests/acceptance/game/runner.gd` | `==== Acceptance summary: 221 tests, 221 passed, 0 failed ====` (one run) |
| `node --test tests/acceptance/static/*.test.mjs` | `tests 53, pass 50, fail 0, skipped 3` |
| the same with `MUSTANGIMAA_EXE`, `_BENCH`, `_LOOK` set to the files in `mustangimaa-valjund/` | `tests 53, pass 53, fail 0, skipped 0` |
| `python tools/voice/make_voice.py --check` | `1254 texts ... 0 still silent placeholders` |
| `sha256sum -c tests/acceptance/.lock` | 35 of 35 OK; the locked file names equal the tracked files under `tests/acceptance/` |
| `node tools/release/plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", game hash `2f00730c…cda46b` |

**Lock:** intact. The CI-style `find | sha256sum` differs on this PC only by the untracked, git-ignored `*.uid` files.

**Test changes:** removed lines in the changed tests are moves into `ui_suite.gd` or wider versions (FR-013 AC-2 now runs
for all older groups). The unit test that demanded an empty hint now demands a picture.

**Not done:** I did not play, look at the pictures or video, listen, or re-time the path finder. The role guard did not
allow a scratch copy, so the suites ran in the project folder (they write only their ignored temporary folders).

## Items of the last gate that fall to this role
| Item | State | How checked |
|---|---|---|
| CODE-25 (FR-011 AC-3) | closed | `ui_task_pictures.gd:17-19` (shape), `:111-113` (full hour), `ui_gate.gd:25-27`; screen test over all 22 stages passes |
| CODE-26 (test gap) | closed | `test_ui_tasks.gd` covers shape, clock, all stages; passes |
| CODE-27 (FR-018 AC-3) | closed | action `skip` in `project.godot`, `ui.gd:396-399`; screen tests with mouse, key and pad pass |
| GATE-2 (reins) | tests pass | `tack.gd` `_ray(..., true)`, bits sorted by side; `t_ac4_reins` horse and pony. The look itself was not judged here |
| CODE-28 | closed | `_form` reset on `start`; `test_menu_keys.gd` |
| CODE-29 | closed | `core.gd` `result_speech` reads seconds and tenths |
| CODE-30 | closed in code | `walker.gd:66-73` looks far first; timing is the developer's figure |
| CODE-31 | closed | the `say` event now carries `on_screen`, so it shows once |

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-32 | low | SMB-MNT-2 | `tests/unit/runner.gd:47` calls each test with `suite.call` and counts only failed `check()`s. By reading: a GDScript runtime error ends the method and adds no failure. The developer also reports 0 failed checks when a script does not load. (Older than this iteration; today's run printed no `SCRIPT ERROR`.) | A unit test that crashes half-way counts as passed. CI's lint step finds parse errors only, not runtime errors. | Attach an error logger (the acceptance runner has `error_logger.gd`) and fail on any engine error, or fail a test that made no check. |
| CODE-33 | low | - | By reading: `_close_profile` (`src/core/core.gd`, from line 502) does not empty `_voice`; the only clear is in `_voice_play`. `ui.gd:396` now takes `E` while an explanation box is shown. | Switch player during an explanation: the other child's explanation goes on over the start screen and the name form for up to 15 s, and the first `E` typed in the name is taken as "skip". | Call `skip_explanation()` (or clear `_voice`) in `_close_profile`, with a unit test. |
| CODE-34 | low | - | `src/game/tack.gd:196`: with `first = true`, `_ray` starts at `INF` and returns it when no triangle is hit; `:281` uses it for a bridle point without a check. `test_models.gd` checks the horse's bridle only. | With today's models every ray hits. A replaced or scaled model could give a strap at infinity with no error. | `return 0.0 if is_inf(best) else best`; run the bridle unit test for the pony too. |
| CODE-35 | low | SMB-MNT-2 | Two fixes found while playing have no test: the panel height after full screen (`ui.gd:214-218`) and the name not spoken after a press (`ui.gd:508-509`). The dev report says no locked test covers them. | Both can come back with every suite green. | A unit test for each (resize `_root` after the first layout; press a button under the mouse and wait 0.6 s). |
| CODE-36 | low | SMB-MNT | `src/game/ui.gd` grew from 929 to 1021 lines; `ui.gd:438` `_panel =PanelContainer.new()`; `_link_rows` (`ui.gd:509-530`) uses `row_` and a three-level loop with a `reduce` lambda. | Harder to patch in a hurry. | Fix the spacing; move the focus functions (`_focus_menu`, `_link_rows`, `_focus_first`, `_focus_fid`) into a file of their own, as was done for the gate and overlay. |

**Simplification:** no dependency was added and I found no new dead code; the old `surface()`, `answer_name` and the sound
code in `main.gd` were removed with their replacements. The duplicates of CODE-24 are still the candidate for deletion.

Carried, not re-checked here: CODE-1, CODE-8 (medium); CODE-3 to CODE-7, CODE-9 to CODE-12, the rest of CODE-24 (low).

## Strengths worth keeping
- `plan.mjs` fails closed on a damaged or missing withdrawn list, and the CI step stops when a pre-release has no
  `release.json`.
- `place_sounds.gd` is a small separate file that replaced state spread over `main.gd`.
- `test_menu_keys.gd` sends real events through the viewport, so it tests behaviour and not the helpers.
- Comments say why (held keys and pause, stick pushes, which side the bits are on).

## Summary
The three must criteria that were unmet in iteration 7 (hints, skipping, reins) are now covered by screen or 3D tests that
pass, and lint, unit, acceptance and static suites are green with the lock intact. Five low findings, none of which blocks.
