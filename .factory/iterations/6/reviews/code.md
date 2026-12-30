# Code review: iteration 6
Reviewer: code-reviewer · Date: 2026-12-24 · Verdict: pass · Critical: 0 · High: 0 · ESCALATE_RECOMMENDED: no

It covers the working tree on top of `a2bfc04` (59 changed or new paths outside `.factory/`).

**For the gate to judge: CODE-19.** The menu for ages 3-6 does not offer the arena and the meadow the way FR-004 AC-2
says. It is older than this iteration. I rate it medium; the reason is in the finding.

## Method (what you did, including commands run and tools that were unavailable)
Read the diffs of `src/core`, `src/game/main.gd`, `src/game/ui.gd`, CI, install script, SBOM script, export preset,
`project.godot`, licence records and `JUHEND.md`; read the new files under `src/game`, `src/tools`, `tools/import`,
`tools/art/prepare_models.py` and the three new unit test files; read parts of the new acceptance tests.
Not read line by line: the shaders, `tools/art/make_textures.gd`, `make_far_trees.gd`, the new acceptance scene suites.

Results of my own runs (Godot 4.8.stable, Node 26.13.0):
- Lock: `sha256sum -c tests/acceptance/.lock`: 26 of 26 `OK`; the lock lists every acceptance file (`.uid` files aside).
- Lint/typecheck: `checked 53 scripts, 0 with errors`
- Unit: `==== Unit tests: 63 tests, 0 failed checks ====`
- Acceptance (game and 3D): `==== Acceptance summary: 158 tests, 158 passed, 0 failed ====`. The two `ERROR: Could not
  create directory ... blocker` lines come from the read-only save test, which provokes them.
- Acceptance (static) with `MUSTANGIMAA_EXE`, `MUSTANGIMAA_BENCH`, `MUSTANGIMAA_LOOK`: `tests 34, pass 34, fail 0, skipped 0`.
  The exe is newer than every file in `src/game`. The benchmark and pictures are the developer's files; I did not
  make my own (that needs a screen).
- Voice guard: `1254 texts, 0 placeholders added, 0 removed, 0 still silent placeholders`
- Review scan (`SUMMARY.md`): COMPLETE, findings 1, blocking 1 (SCAN-133d25ca, the known `scan.mjs:46` item).
- CI history (`gh run view`): the last `test` job took 63 s, so the new 12-minute limit leaves room.

Not run: the changed `ci.yml` and `install-godot.sh` on GitHub, Node 24, a fresh clone (my role cannot make one), the
export, and a windowed play session. CODE-17 to CODE-20 are traced in the code; my role cannot add a test script.

## Previous gate items for my role
The iteration 5 verdict was PASS, so there was no rework list. Follow-ups:
- CODE-13 done (`tools/release/sbom.mjs:36`; the space after `?` was lost in the edit).
- CODE-14 done (the NFR-011 row names the voice exception).
- CODE-15 done: `src/tools/bench.tscn` exists, a test runs it headless, a second test checks the reference PC numbers.
- CODE-16 open: `tests/acceptance/README.md` (release-only check) still gives the folder command.

## Findings
| ID | Severity | Baseline ID | Evidence (file:line / output) | Impact | Fix |
|---|---|---|---|---|---|
| CODE-17 | medium | - (FR-030, FR-031) | `src/game/world.gd:345-346` draws the character at `GROOM_PLAYER` while `_grooming()` is true, which lasts 3.4 s after grooming ends (`CONTENT_SECONDS`). `walk()` (`world.gd:195`) does not check this, and `ui.care_progress` leaves no menu focus, so walking is allowed. Status: confirmed (code trace). | After every brushing, arrow keys or the stick seem dead for up to 3.4 s: the hidden `walk_pos` moves, the drawn character and camera stand still, then the character jumps to where it "walked". A child will press keys right then. | End the grooming view on the first movement: in `walk()`, after the dead-zone check, set `_care_left = 0.0`. Set `walk_pos = Map.GROOM_PLAYER` when grooming starts, so the character does not jump. Add a test: brush, walk 1 s, the drawn character has moved. |
| CODE-18 | medium | - (FR-030 AC-7) | `src/game/horse.gd:192`: `if lying or _lie_phase > 0.0 and speed < 0.1` reads as `lying or (... and speed < 0.1)`. `core.lead_horse_to` (`core.gd:530`) does not refuse a horse with tummy ache. Status: confirmed (code trace). | A child who gives four treats and then leads the horse sees it glide across the farm lying down. | `if (lying or _lie_phase > 0.0) and speed < 0.1:` so it walks while led and lies down where it stops. Add a unit test with `lying = true` and `speed = 1.6`. Whether a sick horse may be led at all is a rule question, not needed for the fix. |
| CODE-19 | medium | - (FR-004 AC-2) | `src/game/ui.gd:657-665`: travel buttons are built only for places outside `OUTSIDE_GATE`; arena and meadow exist only as text buttons "lead the horse" from the paddock. The locked test (`test_fr003_fr005_letters_farm_horses.gd`, FR-004 / AC-2) calls `core.travel_to` directly, so it passes although no button does that. The same lines are in `HEAD`. Status: confirmed. | A MUST criterion is covered only in name for two of its four places: a 3-6 year old needs two steps and a button with words to reach the arena or meadow. Medium, not high: the places are reachable in two steps and by walking, nothing is lost and no security control is involved. In iteration 3 a wholly missing must function was rated high, so the gate should confirm this judgement. | Either show all four picture buttons for ages 3-6 (`core.where_to_go_options()`, which the UI never calls) and bring the horse along through the gate where needed, or have the human amend AC-2. Then a UI-level test that presses the buttons. |
| CODE-20 | low | - (FR-033 AC-3) | `src/game/ride_view.gd:118-119` takes the obstacle from `obstacles_cleared` at the frame after the press. Input is handled before `core.advance` in that frame; if the step passes the obstacle first, the index is already the next one. Needs a press just before the 0.3 m limit and a frame longer than 0.05 s. Status: confirmed (code trace). | On a slow PC a late jump is not shown, and the wrong rail can fall later. | Let the logic's `jump` event carry the obstacle number (as `cause` was added to `horse_reaction`), or remember the last `obstacles_cleared` seen by `step()` and use it in `press()`. |
| CODE-21 | low | - | `src/game/world.gd:301` builds a trip as `route(walk_pos, _at, ...)`. `_at` stays the last place entered, so from open ground (for example north of the stable, `_at = "stall"`) the first leg is a straight line to `(-18, 12)`, through the building. The FR-032 / AC-5 test starts from the spots only. Status: confirmed (code trace). | The character can be shown walking through a building or a tree at the start of a trip. | Outside every zone (`Map.place_at(walk_pos) == ""`), start the route at `HUB`, or show only the arrival part of the trip. |
| CODE-22 | low | SMB-MNT | `src/game/plants.gd:264-270` rebuilds `scenery["grass"]`, one Dictionary per drawn tuft (up to 92 000), at every quality change; only the tests read it. `_grass_entries` keeps a second copy of the transforms. Status: confirmed; I did not measure the cost. | Memory and load time spent for tests on the player's PC, on a minimum PC that has not been measured. | Build the list inside `scenery("grass")` when asked, from the MultiMeshes and `visible_instance_count`; drop `show_grass`'s list code. |
| CODE-23 | low | SMB-MNT | `src/tools/bench.gd:66` adds `+ 0.01` to the measured `worst1_ms` with no comment. Status: confirmed. | A measured number is adjusted and the next reader cannot tell why (rounding against the test's bound, presumably). | Remove it, or say in a comment why, or round with `snappedf` only after `ceil` to the step. |
| CODE-24 | low | SMB-MNT | Copies: the ray-against-faces loop in `tack.gd:189` and `horse_hair.gd:83`; lowest-vertex-of-a-bone in `horse.gd _find_soles` and `person.gd _lowest_points`; `_list` in `buildings.gd` and `plants.gd`. `ride_view.gd:11 LOGIC_STOP` repeats `Riding.REFUSE_BEFORE` and needs a test to keep them equal. `landscape.gd:71 _build_sun` only wraps `build_sun`. Status: confirmed. | A fix made in one copy is missed in the other. | One small `mesh_probe.gd` with the ray and sole functions; `const LOGIC_STOP := Riding.REFUSE_BEFORE`; inline `_build_sun`. |

Carried from earlier iterations and not addressed here (none critical or high): CODE-1 and CODE-8 (medium);
CODE-3 to CODE-7, CODE-9 to CODE-12 and CODE-16 (low).

## Simplification
No dependency was added. Deletable: `landscape.gd _build_sun`, the test-only grass list (CODE-22), the duplicates in
CODE-24. `src/game/ui.gd` is now over 900 lines; its screen builders are the natural split when it is next changed.

## Strengths worth keeping
The 3D view reads the logic and never changes its rules, so the logic tests still hold. `world.gd` was split by subject
and each file says what it is for and why. Numbers carry their unit and reason. The new unit tests check behaviour
(hooves above ground, rails that fall, turn direction) without mocks. Download scripts are still hash-checked.

## Summary
PASS. Every suite I ran is green and the lock is intact. No critical or high finding. CODE-17 and CODE-18 are small
view bugs that children are likely to meet and are each a few lines to fix. CODE-19 needs a judgement from the gate.
The changed CI files have not run on GitHub.
