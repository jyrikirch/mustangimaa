# Code review: iteration 4
**Verdict: PASS** · critical=0 · high=0

## Evidence (run by me)
- Lock: the lock check over all 17 entries printed only OK lines. No mismatch.
- Lint/typecheck: `checked 28 scripts, 0 with errors`
- Unit: `==== Unit tests: 46 tests, 0 failed checks ====`
- Acceptance (game): `==== Acceptance summary: 114 tests, 114 passed, 0 failed ====`
- Acceptance (static): node --test: tests 27, pass 26, fail 0, skipped 1 (NFR-007, release-only)
- Review scan: only SCAN-133d25ca (known false positive, scan.mjs:46), no new finding.

## Rework items for my role
- UX-17 (walking character): world.gd `walk/_step` moves per axis in steps of at most 0.05 s, undoes a blocked axis, clamps to BOUNDS. Colliders are registered in `_solid()` at build time, so drawn and blocking shapes cannot drift. core.gd `arrive_on_foot` is small, guarded by `_can_walk()` and the PLACES catalog, and does not bypass the math gate. test_farm_walk.gd builds the real World scene and tests real behaviour (collision from all sides, bounds, routes, gates), not mocks.
- UX-18/19 (jump opens pause): the fix is FOCUS_NONE on the ride and brushing views plus focus release in `_rebuild`. test_input_focus.gd sends real key and joypad events through the viewport, and it was shown red before the fix. Meaningful.

## Findings
| ID | Severity | Location | Finding | Fix |
|---|---|---|---|---|
| CODE-10 | low | src/game/world.gd:_step (~114-121) | If the character ever starts inside a grown collider (e.g. after a future SPOT or ZONE edit), every step on both axes is undone and the player is stuck silently. Today the tests show spawn spots and routes are clear. | Add a unit assertion that every SPOT is not `blocked()`; optionally let `_step` allow moves that increase the distance from the obstacle. |
| CODE-11 | low | src/game/ui.gd (822 lines), src/core/core.gd (1267 lines) | Files keep growing; focus and walk-mode logic is spread over ui.gd and main.gd. A 3 a.m. patch needs to read both. | Later: split ui.gd per screen and add a comment block that says where the focus rules live. |
| CODE-12 | low | .factory/requirements/TRACEABILITY.md:30-32 | FR-004 AC-1/AC-3 rows still say MANUAL or PARTIAL, but test_farm_walk.gd now automates movement and collision. | Update the rows to cite test_farm_walk.gd. |

## Simplification
No dependencies added. Nothing to delete. No TODO or FIXME found in src.
