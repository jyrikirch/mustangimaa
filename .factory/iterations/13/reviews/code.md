# Code review: iteration 13
Reviewer: code-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `9e4c867` against `820c906` (`git diff 820c906 -- src tests`): `follow_camera.gd`, `world.gd`, `walker.gd`, `buildings.gd`,
`plants.gd`, `test_farm_walk.gd`. All suites ran in the project folder with piped output; they write only their temporary folders.
I read no other reviewer's report. The scan was not repeated; `SUMMARY.md` of the review scan shows the one known finding.

| Check | Result |
|---|---|
| Lock: `sha256sum -c tests/acceptance/.lock` | 45 of 45 `OK`; 45 non-`.uid` files besides the lock; no change under `tests/acceptance/` since `820c906` |
| Lint: `check_scripts.gd` (GDScript has no separate typecheck step) | `checked 70 scripts, 0 with errors` |
| Unit: `tests/unit/runner.gd` | `==== Unit tests: 116 tests, 0 failed checks ====` (the `ERROR` lines come from the missing-text-file test) |
| Unit: `node --test tests/unit/*.test.mjs` | `tests 7 · pass 7 · fail 0` |
| Acceptance (game): `tests/acceptance/game/runner.gd` | `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====` |
| Acceptance (static), with delivered exe, `bench.json`, pictures | `tests 56 · pass 56 · fail 0 · skipped 0` |
| Delivered files | exe SHA-256 `9c171b15…1bedc02` and game hash `a40f5fb1…6b0b24` equal the dev report; `plan.mjs` answers `hold` |

Probes (mine, not part of the project): `reviews/code-screens/probe_care.gd` (CODE-50) and `probe_way.gd` (CODE-51).

Not done: I did not play the game or watch it, did not run `check-export.sh`, did not repeat the speed measurement (the dev report says the
screen was locked) and did not run the game of iteration 12 beside this one; what it did differently is read from the diff. I did not repeat the
developer's camera statistics.

**Tests and traceability.** The three new unit tests use the real world, camera and core and would fail on the old behaviour they name. UX-47 is
not an acceptance criterion, so `TRACEABILITY.md` needs no new row. No test takes a step while the camera still looks at the groomed horse
(CODE-50): the locked FR-004 AC-8 test looks at the standing character.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-50 | medium (confirmed) | - (FR-004 AC-4, AC-8) | `src/game/world.gd:497-518`: the first walking frame after any other camera is a `cut`, and `_turn.cut(_face)` then takes the direction of the step just made. Probe, taking a step within 3.4 s after grooming: standing north, key down, view in the next frame heads south (180°); key right, east; key left, west. New in this iteration: before, `_turn` was held at the standing direction while grooming and then turned gently. | Brush the horse, then walk with the keys while the camera still looks at it: the view begins behind the new direction, not behind the standing character, and jumps up to 180° with no turn. The character seems to walk "away" whatever key was pressed. | Keep the two cuts apart. In the branches that are not on foot call `_turn.cut(_face)` and set `_low` as before; cut the turn on foot only for `_cut`. The camera position already cuts after `stand()` (`_target` is INF); only riding needs a flag (`_rode`) to cut the position after getting off. Add a unit test: groom, `walk()` down, one frame, the view still heads north. |
| CODE-51 | medium (confirmed; older than this iteration) | - (FR-032 AC-5, FR-004 AC-3) | `src/game/walker.gd:58-69` and `world.gd:185-187`: `way()` returns `[]` when the start lies in a grid cell whose centre is inside a grown rectangle, and `route()` then skips `pts[1]` and goes straight to `pts[2]`. Probe: from 69 of 233 standing places pressed against a thing, the route to the stable goes through something solid. From random open places: 5 of 1500. The code is unchanged since iteration 12. | A small child walks against a wall or fence with the keys, presses "Kuhu lähme?", and the character walks through buildings, fences or trees. | In `way()`, when the start (or end) cell is solid, start from the nearest free cell that `a` sees clearly, and keep it as the first corner. Test: route from a place pressed against each building and fence; every stretch is `clear()`. |
| CODE-52 | low | SMB-MNT | `src/game/buildings.gd:77-80`: `_building()` overrides its own `eaves` parameter by model name, although `_init` passes `0.35` for every one. `buildings.gd:137` then patches `solids[-1]` from `_stable()`. | The argument at the call site is not what is used; a reader tuning eaves changes the wrong line, and `solids[-1]` breaks if `_stable` adds a solid before it. | Put the eaves beside each building in `Map.BUILDINGS` (or a small table), pass it in, and drop the two `if`s; keep the rect returned by `_building` for the stable. |
| CODE-53 | low | SMB-MNT | `src/game/follow_camera.gd` `_free`: `if view != RIDE` tells walking from riding by comparing dictionary contents. | A blended or edited ride view would silently get the walking rule. Same kind of hidden switch as `lag` in CODE-48. | Pass the rule in as an argument (`may_start_blocked: bool`) from `walk()` and `ride()`. |
| CODE-54 | low | SMB-MNT | `tests/unit/test_farm_walk.gd`, `test_the_camera_stays_out_of_every_building`: the allowed camera jump per frame went from 1.0 m to 1.8 m with no comment. The dev report says jumps over 1.5 m rose from 8 to 21. | The test now accepts a much bigger jump, and nobody can tell which place needs it. | Keep 1.0 m and give the one place that needs more its own limit, with the reason. |

**Closed since iteration 12:** CODE-47 (a test dismounts at 2, 5 and 20 m; its fix causes CODE-50). CODE-48 in the main: `ride()` and `walk()` are
separate and `lag` is gone.

**Still open:** CODE-49 (building numbers in a camera test; the new `test_the_camera_fits_between_a_wall_and_the_character` adds a second case,
`w.solids()[k]` matched to scenery order by index), CODE-45, CODE-46. All low. Older carried findings were not re-checked.

## Strengths worth keeping
- One `near`/`far` pair per view replaces `from`, `nearest` and the special case for height; the ride keeps the same numbers.
- Camera constants are named, with units and the reason.
- `test_the_camera_fits_between_a_wall_and_the_character` checks against the real triangles of the models, not the rectangles the code uses.

## Simplification
No dependency added and no dead code found in the diff. `walk()` and `ride()` are clear enough; nothing more to delete.

## Summary
The camera round does what the dev report says, all suites pass in my own runs and the lock is intact. One new fault: the fix for CODE-47 also
makes the view jump when the first step ends the look at the groomed horse (CODE-50, medium, a few lines). CODE-51 is older and was found now.
Neither is critical or high.

REVIEW_DONE: code — verdict=pass, critical=0, high=0
