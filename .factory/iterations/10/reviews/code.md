# Code review: iteration 10
Reviewer: code-reviewer · Date: 2026-12-25 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed `git diff 2081009 7e33bff` outside `.factory/`: game code, the picture command, the sound script, unit tests, the
RUNBOOK and `ASSETS.csv`. No other reviewer's report was read.

| Command | Result |
|---|---|
| `godot --headless --path . -s res://tools/ci/check_scripts.gd` | `checked 65 scripts, 0 with errors` |
| `godot --headless --path . -s res://tests/unit/runner.gd` | `==== Unit tests: 98 tests, 0 failed checks ====` |
| `node --test tests/unit/*.test.mjs` | `tests 4, pass 4, fail 0` |
| `godot --headless --path . -s res://tests/acceptance/game/runner.gd` | `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====` (one run) |
| `node --test tests/acceptance/static/*.test.mjs` with `MUSTANGIMAA_EXE`, `_BENCH`, `_LOOK` set to `mustangimaa-valjund/` | `tests 56, pass 56, fail 0, skipped 0` |
| `python tools/voice/make_voice.py --check` | `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` |
| sorted `sha256sum -b` of `tests/acceptance` (without `.lock`, `*.uid`) against `.lock` | equal, 42 files |
| `git diff --stat 2081009 HEAD -- tests/acceptance` | empty |
| `node tools/release/plan.mjs --root .` | `hold`, "the user has not said yes to anything yet", game hash `b7044439…` (equals the dev report) |

**Lock:** intact. No acceptance test changed.

**Unit tests:** the new ones run the real code (the real player is sought past each part, every text is laid out as a
message, both tiles of a pair are measured). They are not tautological. `test_escape_and_gamepad_b_leave_the_settings`
calls `_unhandled_input` directly, so it does not cover the menu consuming the key first. The exit code of the picture
command has no automated test; only `set_up_fault` has one.

**Not done:** I did not play, look at the pictures or video, listen, or run the sound and picture commands. CODE-42 is by
reading, not reproduced. The new tests have not run on GitHub; `test_the_player_comes_back_into_the_part` waits up to
1 s for the audio thread, so a slow runner is the place where it would show if it were unsteady.

## Items of iteration 9 that fall to this role
| Item | State | How checked |
|---|---|---|
| UX-39 (code) | closed | `ui_overlay.gd:70-79`; `test_screens.gd`, every text in three letter styles |
| UX-40 (code) | closed | `core.gd:1299-1304`, `ui.gd` `_confirm`; `test_screens.gd` |
| CODE-37 | closed | `place_sounds.gd:50-62`; function and real-player tests in `test_place_sounds.gd` |
| CODE-38 | closed | same tests; the jump is no longer untested |
| CODE-39 | closed for the pictures | `pictures.gd` `_take_pictures`, `_end`, `set_up_fault`; the video process is CODE-42 |
| CODE-40 | closed | RUNBOOK table, SHA-256 in `ASSETS.csv`, checked in `cut_recordings.mjs`; `source_hashes.test.mjs` |
| CODE-41 | open (low) | left as the gate allowed; `ui.gd` is now 1114 lines |

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-42 | low | - | `src/tools/pictures.gd`: `_ready` returns for `--film` before `ScriptErrors` is installed, and `_start_film`/`_next_scene` do not check that the game is on the course. In `_process`, `on_course == false` only moves on to the next scene, and an empty list ends with `quit()` (exit 0). Also `_end` calls `_stage.close()`, which needs `_stage` to be assigned. | A video with wrong scenes, or with a script error that does not stop the frames, can end with exit code 0, although the RUNBOOK says exit 1 means the video could not be made. The user still watches the video (NFR-015). A script error inside `Stage.new` would leave the command running. | Install the logger in the film process too and quit with 1; in `_next_scene` require `core.screen() == "ride"`; write `if _stage != null: _stage.close()`. |
| CODE-41 | low | SMB-MNT | `src/game/ui.gd` is 1114 lines (1089 in iteration 9). | Harder to patch in a hurry. | Move the side-panel screens (with `tile`, `_level`, `_action`) into a file of their own. |

**Read and found right:** the written task sentences (`ui_gate.gd` `sentences`) split at `task.*` keys, so large numbers are
still joined; Esc and B on the delete question give the safe answer; `_level` covers every side-panel tile (both callers of
`_action`), and the other tiles keep their height; a hash mismatch in the sound script still removes its temporary folder
(`finally`).

**Simplification:** no dependency was added and I found no new dead code.

Carried, not re-checked here: CODE-1, CODE-8 (medium); CODE-3 to CODE-7, CODE-9 to CODE-12, CODE-35, the rest of CODE-24 (low).

## Strengths worth keeping
- `place_in` is a small static function, so the awkward timing case is tested without the player.
- The picture command now stops at the first fault and names the picture.
- The comments say why (label width before text, the old place reported after a jump).
