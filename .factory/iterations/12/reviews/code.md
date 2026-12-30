# Code review: iteration 12
Reviewer: code-reviewer · Date: 2026-12-28 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `820c906` (`git diff HEAD~1`): `src/`, unit tests, check scripts, `JUHEND.md`, and the changes to two existing acceptance tests.
I read no other reviewer's report.

Lint, unit and game suites ran in a copy of the project in the session scratch folder (Godot 4.8.stable), with piped output and no log files.
The static suite ran in the project folder against the delivered files.

| Check | Result |
|---|---|
| Lock: `sha256sum -c tests/acceptance/.lock` | 45 of 45 `OK`; every non-`.uid` file under `tests/acceptance/` except the lock is listed |
| Lint: `check_scripts.gd` (GDScript has no separate typecheck step) | `checked 70 scripts, 0 with errors` |
| Unit: `tests/unit/runner.gd` | `==== Unit tests: 113 tests, 0 failed checks ====` (the three `ERROR` lines come from the missing-text-file test) |
| Unit: `node --test tests/unit/*.test.mjs` | `tests 7 · pass 7 · fail 0` |
| Acceptance (game): `tests/acceptance/game/runner.gd` | `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====`, no `SCRIPT ERROR` line |
| Acceptance (static), with delivered exe, `bench.json`, pictures | `tests 56 · pass 56 · fail 0 · skipped 0` |
| `check-export.sh` on the delivered exe | `1254 texts, 80 screens looked at, 0 faults`; `The exe starts and ends without an error.` |
| Delivered files | exe SHA-256 `29145af9…a51d81b` and game hash `19137ff6…1fade` equal the dev report; `plan.mjs` answers `hold` |

Not done: I did not play the game, listen to it, or repeat the speed measurement (the dev report says it was taken with the screen locked).
CODE-47 is from reading the code; I did not run it. Carried findings older than CODE-43 were not re-checked.

**Changed acceptance tests.** `test_fr020_sounds.gd` now asks for quieter chewing in the paddock instead of "outside sounds differ", and
`test_ui_everywhere.gd` measures walking by the direction on the screen. Both follow requirements version 6 (FR-020 AC-2, AC-8; FR-004 AC-5);
neither is weaker than what the requirement now says.

**Tests and traceability.** FR-004 AC-4 to AC-8 and FR-020 AC-2, AC-8, AC-9 have tests that drive the real scene with real input and measure
camera and sound. None is covered only in name, apart from the path in CODE-47. The new unit tests use the real world, camera and core.

## Findings
Severity uses the one scale in `standards/security-maintainability-baseline.md` (section SEV): critical, high,
medium or low. Nothing else goes in the Severity cell.
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-47 | low | - (FR-004 AC-8) | `src/game/world.gd` `_show_camera`: `_cut` is set only by `_show_player` for a trip or a change of place, not when the rider gets off. `follow()` then cuts only if the target moved more than `CUT` (8 m). `ui.gd` offers "Tule maha" before a course is chosen, when the horse stands at its spot and the character may be a few metres away. The locked test gets off only far down the course. | Getting off within 8 m of where the character stands, the camera glides for about half a second instead of being behind the character at once. A stale `_down` tilt can ease in too. | Remember that the last picture showed the ride and pass `cut = true` in the first frame on foot, e.g. `var was_riding := _camera_rode` in `_show_camera`. Add a unit test: mount a few metres from the horse, dismount, compare the camera after one frame and after 2 s. |
| CODE-48 | low | SMB-MNT | `src/game/follow_camera.gd` `follow()`: about 45 lines for two behaviours, chosen by `view.has("lag")` in three places. `lag` is both a turning speed and the flag "this is the ride view". | Someone who adds `lag` to the foot view to soften its turn would silently switch off the look-ahead and the tilt. | Name the mode (a `"rides": true` key or a `rides` variable) and move the foot part (look-ahead, tilt) into its own function. |
| CODE-49 | low | SMB-MNT | `tests/unit/test_farm_walk.gd`, `test_the_camera_stays_out_of_every_building`: `for k in 5: _buildings.solids[k]` with `k in [2, 3]` meaning silo and windmill. The file is named for walking and now also holds the camera tests. | A new building or another build order makes the test check the wrong rectangles or skip one, and it still passes. | Look the rectangles up by building name (or keep a name beside each solid) and move the camera tests to `test_follow_camera.gd`. |

**Closed since iteration 11:** CODE-43 (both check scripts remove their temporary folder, with a unit test) and CODE-44 (`check_export.gd` fails
below 60 screens).

**Still open:** CODE-45 (no test of the stop without texts), CODE-46 (`TRACEABILITY.md` does not mention the export check). Both low.

## Strengths worth keeping
- `view_turn.gd` is pure numbers in 57 lines, with fixed substeps and unit tests at several frame rates.
- `_farm_walk` separates the direction on the screen from the direction in the world, and the comment says why.
- Chewing is one small static function with named constants; `_fade` now handles one file and is simpler than before.
- Magic numbers in the camera are named and carry their units.

## Simplification
No dependency was added and I found no dead code in the diff.

## Summary
The change does what version 6 asks, all suites pass in my own runs and the lock is intact. Three low findings; none blocks. No critical or high.

REVIEW_DONE: code — verdict=pass, critical=0, high=0
