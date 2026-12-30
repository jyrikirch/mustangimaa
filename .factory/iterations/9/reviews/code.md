# Code review: iteration 9
Reviewer: code-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `2081009` against `f72f954` (working tree clean outside `.factory/`): the game code, the sound tools,
release rules, unit tests and the changed lines of the existing acceptance tests. No other reviewer's report was read.

| Command | Result |
|---|---|
| `godot --headless --path . -s res://tools/ci/check_scripts.gd` | `checked 64 scripts, 0 with errors` |
| `godot --headless --path . -s res://tests/unit/runner.gd` | `==== Unit tests: 89 tests, 0 failed checks ====` |
| `node --test tests/unit/*.test.mjs` | `tests 2, pass 2, fail 0` |
| `godot --headless --path . -s res://tests/acceptance/game/runner.gd` | `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====` (one run) |
| `node --test tests/acceptance/static/*.test.mjs` with `MUSTANGIMAA_EXE`, `_BENCH`, `_LOOK` set to `mustangimaa-valjund/` | `tests 56, pass 56, fail 0, skipped 0` |
| `python -B tools/voice/make_voice.py --check` | `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` |
| `sha256sum -c tests/acceptance/.lock` | 42 of 42 OK; 42 files besides `.lock` and `*.uid` |
| `node tools/release/plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", game hash `f3b6ec30…` (equals the dev report) |

**Lock:** intact. **Changed existing tests:** the picture count 13 to 16 (three tests) and the text colour of a chosen
button in the contrast check, as approved in F551A051. No assertion was weakened. The unit test that wanted a separator in
a clock answer was turned round (decision 8CA34B6B, UX-36).

**Traceability:** the FR-036, FR-020 AC-5 to AC-7 and FR-026 AC-6 rows name tests that exist and pass. FR-020 AC-1 is
checked by which file plays and at what pitch; that the game stays in the part of the current gait is not (CODE-38).

**Not done:** I did not play, look at the pictures or video, listen, or run the sound and picture tools (they need
downloaded files or a screen). CODE-37 and CODE-39 are by reading, not reproduced. The role guard does not allow a scratch
copy, so the suites ran in the project folder (they write only their ignored temporary folders).

## Items of the last gate that fall to this role
| Item | State | How checked |
|---|---|---|
| CODE-32 | closed | `tests/unit/script_errors.gd`, used by `runner.gd:29-49` |
| CODE-33 | closed | `core.gd:504` clears `_voice`; `test_menu_keys.gd` |
| CODE-34 | closed | `tack.gd:203`; `test_models.gd` checks horse and pony |
| CODE-35 | open (low) | the developer says it was left |
| CODE-36 | closed in part | focus code is in `ui_focus.gd` and the spacing is fixed; `ui.gd` still grew (CODE-41) |

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-37 | low | - | `src/game/place_sounds.gd:46` only jumps back when `position >= from + seconds`. The canter part ends at 28.4 s and only 0.6 s of repeat follows it, to the end of the file; `_loop` sets `stream.loop = true`, so the player then wraps to 0, which is the walk part. | If the main thread stalls for more than 0.6 s while cantering (window drag, slow disk) and the audio goes on, the walk and then the trot are heard during a canter for up to about 28 s. A long stall in walk or trot corrects itself. | Treat a position before the part as outside it too, and jump to `from + fposmod(position - from, seconds)`. Guard the frame right after `play(from)`, when the position may still read low. |
| CODE-38 | medium | SMB-MNT-2 | No test runs the part logic. `tests/unit/test_place_sounds.gd` reads the files and the `PARTS` constants only; `test_fr020_sounds.gd::t_hooves` compares file names and pitch after 0.3 s. `get_playback_position` and `seek` occur in no test. | Deleting or breaking `place_sounds.gd:46-47` keeps every suite green, and a walk would run into the trot after about 10 s. | Move the "where to jump" calculation into a static function and unit-test it: inside a part, past its end, and after the file has wrapped (CODE-37). |
| CODE-39 | low | - | `src/tools/pictures.gd:269-271`: `_set_settings` takes `current_task()` left by picture 15. With `--only=16` no task exists, so `t["choices"]` fails. `_set_gate_task` (`:263-268`) keeps a random task without a word if 500 tries find no apple task. | `--only=16`, which the file header offers, gives a wrong picture 16 or none, with only a script error in the log. The user judges these pictures (NFR-015). | Answer only when `current_task()` is not empty; `push_error` and quit with 1 when a set-up fails. |
| CODE-40 | low | SMB-MNT | `tools/audio/cut_recordings.mjs` reads `bsb-*.mp3`, `muusika-happiness.mp3` and `muusika-valss.mp3`. `RUNBOOK.md:46-48` explains only the `bsb-` names. No hash of any source recording is kept. | Someone rebuilding the sounds must read the script to name the music files, and cannot tell whether a page now serves another file (the cut times are fixed). | Name the two music files in the RUNBOOK and record the SHA-256 of the nine downloads (in the script or `ASSETS.csv`), checked at start. |
| CODE-41 | low | SMB-MNT | `src/game/ui.gd` is 1089 lines (1021 before, although focus and style moved out). `_error` (`ui.gd:615-621`) holds two colours of its own, though `ui.gd:5` says the look is in `ui_style.gd`. | Harder to patch in a hurry. | Move the screens of the side panel (farm, ride, naming) into a file of their own, as was done for settings and the gate; move the two colours to `ui_style.gd`. |

**Simplification:** the synthesiser, the icon script and Open Sans were removed, and no run-time dependency was added. I
found no new dead code. `tools/audio/` adds about 390 lines of hand-written sound processing and an Ogg page editor with no
tests of their own; the finished files are tested, so this is acceptable for a tool that is run by hand.

Carried, not re-checked here: CODE-1, CODE-8 (medium); CODE-3 to CODE-7, CODE-9 to CODE-12, the rest of CODE-24 (low).

## Strengths worth keeping
- `ui_style.gd` puts the whole look in one theme with named kinds; `ui_focus.gd` is small and easy to follow.
- `plan.mjs` still fails closed, and the new SEC-F-17 rule has tests for both the hold and the ways out of it.
- The unit runner now fails on script errors.
- `ogg_cut.mjs` and the gait table say why they exist, not only what they do.
