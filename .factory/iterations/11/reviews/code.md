# Code review: iteration 11
Reviewer: code-reviewer · Date: 2026-12-27 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed `git diff a2138cc 83859e2` outside `.factory/`: `texts.gd`, `main.gd`, `ui.gd`, `ui_overlay.gd`, `ui_style.gd`, the import
and export settings, CI, the two new check scripts, the new unit tests and the RUNBOOK. No other review was used (the scan folder
and the UI stub were listed with the scan summary). No item of the iteration 10 gate is assigned to this role.

| Command | Result |
|---|---|
| `godot --headless --path . -s res://tools/ci/check_scripts.gd` | `checked 68 scripts, 0 with errors` (lint and type check in one) |
| `godot --headless --path . -s res://tests/unit/runner.gd` | `==== Unit tests: 104 tests, 0 failed checks ====` (the two ERROR lines in the log are provoked by `test_a_missing_text_file_is_an_error`) |
| `node --test tests/unit/*.test.mjs` | `tests 6, pass 6, fail 0` |
| `godot --headless --path . -s res://tests/acceptance/game/runner.gd` | `==== Acceptance summary: 239 tests, 239 passed, 0 failed ====` (one run) |
| `node --test tests/acceptance/static/*.test.mjs` with `MUSTANGIMAA_EXE`, `_BENCH`, `_LOOK` set to `mustangimaa-valjund/` | `tests 56, pass 56, fail 0, skipped 0` |
| `bash tools/ci/check-export.sh .../mustangimaa-valjund/Mustangimaa.exe` (SHA-256 `f25e90a5…1a242d`) | `==== Exported game: 1254 texts, 80 screens looked at, 0 faults ====`, `The exe starts and ends without an error.`, exit 0 |
| `python tools/voice/make_voice.py --check` | `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders` |
| `sha256sum -c tests/acceptance/.lock` | 42 of 42 `OK`; git tracks the same 42 files and the lock |
| `git diff --stat a2138cc HEAD -- tests/acceptance .factory/requirements` | empty |
| `node tools/release/plan.mjs --root .` | `hold`, game hash `16a6b624…0ed5ec` (equals the dev report) |

**Lock:** intact. No acceptance test changed.

**The main fault is fixed.** The final exe holds all 1254 texts, and the check of the exe, run by me, passes. `texts.gd` now reads
the one form that is in the exe, in the project and in the game alike, and an empty result is no longer silent.

**Unit tests:** the new ones run the real code. `test_texts.gd` compares every row of the CSV with the imported translation.
`test_first_look.gd` compares the first and the settled size of each card and moves a real mouse; neither is tautological or mocked.
`export_check.test.mjs` only checks the order of steps in the workflow, which is all it claims.

**Not done:** I did not play, look at the pictures or video, or listen. I did not repeat the developer's negative runs (old pack,
pack with a file left out, unit tests failing before the fix). The new CI steps have not run on GitHub as far as the dev report says,
and I did not look. CODE-44 and CODE-45 are by reading. My run of the exe check left `/tmp/tmp.YMg3TqeDqp` behind (CODE-43).

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-43 | low | SMB-MNT | `tools/ci/check-export.sh:11`: `empty="$(mktemp -d)"` is never removed, and for an exe the whole 173 MB file is copied into it. On the reference PC `/tmp/tmp.*/game` now holds 38 folders, 3.5 GB together. | Each local check (RUNBOOK step 6) leaves up to 173 MB on the disk. CI runners are thrown away, so CI is not affected. | After the line add `trap 'cd /; rm -rf "$empty"' EXIT`. |
| CODE-44 | low | - | `tools/ci/check_export.gd:68`: the run through the game happens only `if ResourceLoader.exists("res://src/core/core.gd")`, with no else branch, and nothing requires `_looked > 0` before `quit(0)` at line 75. | If that path moves, the check passes with "0 screens looked at" and nobody sees that the screens are no longer checked. | Drop the condition (`load(MAIN)` already needs the game), or add `_fault` in an else branch. |
| CODE-45 | low | SMB-UX-4 | `src/game/main.gd:63`: an Estonian sentence is written into the code, while NFR-010 puts all texts in one translation file. No test runs `_stop_without_texts`; only the developer's one manual exe did. | The exception is sensible (the file is missing), but it is recorded only in a code comment, and the stop path can break unnoticed. | Name the exception in the requirements or an ADR at the next change. Add a unit test or a step in the export check that starts a pack without the translation and expects exit code 1. |
| CODE-46 | low | - | `.factory/requirements/TRACEABILITY.md`: the tests for NFR-010, FR-003 and FR-019 AC-4 all run from the project folder; they passed while the delivered exe had no texts. `check-export.sh`, the only check of the delivered game, is not listed. | These requirements were covered only for the source tree. A reader of the matrix cannot tell. | At the next test-design round add the export check to the matrix for these IDs. |

**Still open:** CODE-42 (low): `src/tools/` did not change. CODE-41 (low): `ui.gd` grew again (1142 lines). `_play` in
`check_export.gd` is one function of about 70 lines that reaches into private members (`_core._cur`, `_main._voice`,
`_main.ui._open_panel`); a rename will show as a script error in the check, which is acceptable.

**Read and found right:** `_stop_without_texts` turns off processing and input, so nothing touches the missing `world` or `ui`, and
`_exit_tree` still runs; the name label ignores the mouse, is hidden on rebuild, leave and press, and stays inside the screen;
buttons with written names lose only a tooltip that repeated them; the release job checks the exe before the checksum, the
provenance and the release.

**Simplification:** the useless `include_filter` is gone. No dependency was added and I found no new dead code.

Carried, not re-checked here: CODE-1, CODE-8 (medium); CODE-3 to CODE-7, CODE-9 to CODE-12, CODE-35, the rest of CODE-24 (low).

## Strengths worth keeping
- The export check loads the game from the pack in an empty folder, so it sees what a player gets and not what the project folder holds.
- The comments say why: the import behaviour of Godot, `compress=0`, and why the pictures' names are not ordinary tooltips.
