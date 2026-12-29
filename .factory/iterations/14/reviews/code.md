# Code review: iteration 14
Reviewer: code-reviewer · Date: 2026-12-29 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

## Method (what you did, including commands run and tools that were unavailable)
Reviewed commit `ea47674` against `9e4c867` (`git diff 9e4c867 -- src tests`): `walker.gd`, `world.gd`, `follow_camera.gd`, `buildings.gd`,
`farm_map.gd`, `test_farm_walk.gd`. Nothing outside `.factory/` differs from `ea47674`. I read no other report of this iteration.

| Check | Result |
|---|---|
| Lock: `sha256sum -c tests/acceptance/.lock` | 45 of 45 `OK`; 45 lines, 45 non-`.uid` files besides the lock; `git diff --stat 9e4c867` shows nothing under `tests/acceptance/` |
| Lint: `check_scripts.gd` (GDScript has no separate typecheck step) | `checked 70 scripts, 0 with errors` |
| Unit: `tests/unit/runner.gd` | `==== Unit tests: 118 tests, 0 failed checks ====` |
| Unit: `node --test tests/unit/*.test.mjs` | `tests 7 · pass 7 · fail 0` |
| Acceptance (game): `tests/acceptance/game/runner.gd` | `==== Acceptance summary: 258 tests, 258 passed, 0 failed ====` |
| Acceptance (static), with delivered exe, `bench.json`, pictures | `tests 56 · pass 56 · fail 0 · skipped 0` |
| Delivered files | exe SHA-256 `293259c9…7b12390c` and `plan.mjs` game hash `bf2adabf…eac2b` equal the dev report; `plan.mjs` answers `hold` |
| Traceability | every FR, NFR and SEC ID of REQUIREMENTS.md appears in TRACEABILITY.md |
| Scan | `scans/review/SUMMARY.md`: COMPLETE, the one known finding (factory's own script); not repeated |

Probes:
- `code-screens/probe_way_dense.gd` (new): routes to all four places from the edges of all 183 solid things, corners included, and from random
  places. Edges: 15000 routes, 0 with a stretch that is not `clear()`, slowest 51 ms (the run ended at my time limit, after 3750 places; a first,
  denser run I started was too slow to finish and I stopped it). Random: 4000 routes, 0 not clear, slowest 71 ms.
- Iteration 13 `probe_way.gd`: `0 of 233` (before 69).
- Iteration 13 `probe_care.gd`: the first picture after grooming heads 90 degrees (north). It also still prints `5 of 1500` places without a way from
  the yard: that is a way ending at a random place, which the game never asks for (every destination is a fixed open place).

Not done: I did not play or watch the game, did not run `check-export.sh`, did not repeat the speed measurement or compare the pictures, did not check
the led horse's way (its code is unchanged) and did not look at GitHub CI for `ea47674` (the dev report says it has not run there).

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-55 | low | SMB-MNT-* | `src/game/world.gd:185-187` with `walker.gd:66-67`: when `way()` returns `[]`, `route()` silently goes straight from the character to `pts[2]`. | This silent fallback is what hid CODE-51. I found no place that reaches it now, but a later map change could bring the walk through walls back without any message. | `push_warning` in `route()` when `way()` is empty. |
| CODE-56 | low | SMB-MNT-* | `src/game/world.gd:498-510`: `_on_foot = not empty and not mounted and not _grooming(core)` repeats the three conditions of the `if`/`elif` chain below it. | A new camera case added to the chain only would be taken for walking, or the other way round. | Set `_on_foot` in the branches (false in the three standing or riding ones, with `_turn.cut` in one small helper), or choose one view name first and switch on it. |

**Closed:**
- CODE-50: the turn is cut only when the character was put elsewhere. The new test grooms, walks all four ways and checks the first picture and the
  turning limits. Riding and standing keep `_turn` at `_face`, so getting off behaves as before (the CODE-47 test passes).
- CODE-51: `_free_cells` starts the way in a free cell the character sees. The new test and both probes confirm it.
- CODE-52 in the main (eaves stand in `Map.BUILDINGS`; the stable's widening follows its `_building` call), CODE-53 (`at_walls` argument), CODE-54
  (limit back at 1.0 m and it passes).

**Still open:** CODE-49, CODE-46, CODE-45 (low), and the older carried findings listed in `iterations/13/approval.md`, which I did not re-check.

**Other changes checked:** removing the `p.y < 1.6 and blocked()` test in `camera_blocked` changes nothing (the camera line is at least 1.62 m above the
flat ground). The building solids are the same values as before.

## Strengths worth keeping
- The trip test walks every solid thing from every side to every place and checks each stretch, against the real world and walker.
- The CODE-50 test checks the behaviour of the picture (direction, turning rate), not internal state alone.
- The UX-50 change makes a test fail instead of skipping a named place without saying so.

## Simplification
No dependency added, no dead code added; one unreachable check was removed. Nothing else to delete in this diff.

## Summary
Both faults of iteration 13 are fixed and the three small code findings are dealt with. All suites pass in my own runs and the lock is intact. Two new
low findings, both about maintainability.

REVIEW_DONE: code — verdict=pass, critical=0, high=0
